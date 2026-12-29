"""Rebuild pavement_grade.hkd from the shipped d*.hkm surface meshes.

Run with Python 3.10+, NumPy, Shapely 2 and the path to a complete game folder.
Only bit-identical XZ positions on the same surface type and level are joined.
No third-party models, road regeneration, or texture changes.
"""
import argparse
from pathlib import Path
import struct
import zlib

import numpy as np
import shapely as sh


def surfaces(asset):
    src = asset.read_bytes()
    assert src[:4] == b"HK02"
    buf = zlib.decompress(src[8:])
    offset = 4
    for _ in range(struct.unpack_from("<I", buf)[0]):
        n, = struct.unpack_from("<I", buf, offset)
        offset += 4
        name = buf[offset:offset+n].decode()
        offset += n
        count, length = struct.unpack_from("<II", buf, offset)
        offset += 8
        xyz = np.frombuffer(buf, "<f4", count*3, offset).reshape(-1, 3)
        offset += count*44
        indices = np.frombuffer(buf, "<i4", length, offset).reshape(-1, 3)
        offset += length*4
        if name in ("road", "walk"):
            yield name, xyz.copy(), indices.copy()


def ground(p, levels):
    uv = (p[:, (0, 2)].astype(float) + [37440., 31680.]) / 12.
    x, z = np.floor(uv).astype(int).T
    if x.min() < 0 or z.min() < 0 or x.max() >= 6048 or z.max() >= 4176:
        raise ValueError("Outside territory elevation grid")
    u, v = uv.T - (x, z)
    return .02 * (levels[z, x]*np.maximum(1-u-v, 0.) + levels[z+1, x+1]*np.maximum(u+v-1, 0.)
                  + levels[z, x+1]*np.minimum(u, 1-v) + levels[z+1, x]*np.minimum(1-u, v))


def ease_short_edges(verts, y, edges, group, changed, low, high):
    """Tame new steep reverse lips on compact links without moving anchors."""
    pairs = []
    for offset in range(0, len(edges), 150000):
        a, b = edges[offset:offset+150000].T
        length = np.linalg.norm(verts[a][:, (0, 2)]-verts[b][:, (0, 2)], axis=1)
        live = changed[group[a]] | changed[group[b]]
        mask = live & (length > .01) & (length < 1.25)
        pairs.append(np.column_stack((group[a[mask]], group[b[mask]], length[mask])))
    i, j, length = np.vstack(pairs).T
    i, j = i.astype(int), j.astype(int)
    for _ in range(24):
        d = y[j]-y[i]
        # Intersect allowable differences from every original copy. If a
        # link used to climb on one chart and descend on another, prefer a
        # shallow common slope. Preserve consistent existing steep terrain.
        rise = (d > .095*length) & (low[j] < high[i])
        fall = (d < -.095*length) & (high[j] > low[i])
        near = (low[j]-high[i] < .08*length) & (low[i]-high[j] < .08*length)
        steep = near & (abs(d) > .18*length)
        unsafe = (rise | fall | steep)
        if not unsafe.any():
            break
        for k in np.flatnonzero(unsafe):
            a, b = i[k], j[k]
            goal = .065*length[k]
            if abs(y[b]-y[a]) <= goal:
                continue
            excess = (y[b]-y[a]-np.sign(y[b]-y[a])*goal)
            split = .5 if changed[a] and changed[b] else 1.
            for slot, delta in ((a, excess*split), (b, -excess*split)):
                if changed[slot]:
                    y[slot] = np.clip(y[slot]+delta, high[slot]-.06, low[slot]+.06)


def crossed_edges(pts, levels):
    """Test all crossings of the terrain grid, including its diagonals."""
    a, b = pts[:, 0], pts[:, 1]
    axes = np.array([[1., 0., 1.], [0., 0., 0.], [0., 1., 1.]])
    p, q = a@axes/12., b@axes/12.
    first = np.floor(np.minimum(p, q))+1.
    last = np.ceil(np.maximum(p, q))
    hits = np.zeros(len(a), bool)
    while True:
        k, axis = np.nonzero(first < last)
        if not len(k):
            return hits
        t = (first[k, axis]-p[k, axis])/(q[k, axis]-p[k, axis])
        cut = a[k]+t[:, None]*(b[k]-a[k])
        h = cut[:, 1]-ground(cut, levels)
        hits[k[(h < .024) | (h > .19)]] = True
        first += 1.


def split_grid(tris, ids):
    """Clip in barycentric space, reusing an exact edge on both halves."""
    basis = np.broadcast_to(np.eye(3), tris.shape).copy()
    for axis in ((1., 0., 0.), (0., 0., 1.), (1., 0., 1.)):
        values = tris @ axis
        while True:
            line = (np.floor((values.min(1)+1.e-7)/12.)+1.)*12.
            cut = line < values.max(1)-1.e-7
            if not cut.any():
                break
            signed = values[cut]-line[cut, None]
            positive = signed >= 0.
            one = np.where((positive.sum(1) == 1)[:, None], positive, ~positive)
            order = (one.argmax(1)[:, None]+np.arange(3))%3
            i = np.arange(len(order))[:, None]
            a, b, c = signed[i, order].T
            u, v = (a/(a-b))[:, None], (a/(a-c))[:, None]
            def halves(data):
                x, y, z = data[cut][i, order].transpose(1, 0, 2)
                p, q = x+(y-x)*u, x+(z-x)*v
                return np.concatenate((data[~cut], np.stack((x, p, q), 1),
                                       np.stack((p, y, z), 1), np.stack((z, q, p), 1)))
            tris, basis = halves(tris), halves(basis)
            ids = np.concatenate((ids[~cut], np.tile(ids[cut], 3)))
            values = tris @ axis
    return tris, basis, ids


def terrain_patches(verts, faces, terrain, levels, pair, base):
    """Precut buried shoulders and suspended strips against 12 m terrain."""
    selected = np.flatnonzero(terrain[faces].all(1))
    if not len(selected):
        return pair, (0, 0, 0), b""
    t = verts[faces[selected]].astype(float)
    center = t.mean(1)
    h = center[:, 1]-ground(center, levels)
    mask = (h < .024) | (h > .19)
    for j in range(3):
        mask |= crossed_edges(t[:, [j, (j+1)%3]], levels)
    if not mask.any():
        return pair, (0, 0, 0), b""
    affected = selected[mask]
    # Sidewalls on a reshaped edge would remain suspended at its old height.
    if len(pair):
        slots = np.sort(faces[affected][:, [[0, 1], [1, 2], [2, 0]]], axis=2).reshape(-1, 2)
        def edge_key(e):
            return e[:, 0].astype(np.int64)*len(verts)+e[:, 1]
        pair = pair[~np.isin(edge_key(np.sort(pair, axis=1)), edge_key(slots))]
    triangles, weights, ids = split_grid(t[mask], affected)
    flat = triangles.reshape(-1, 3)
    w = weights.reshape(-1, 3)
    original = np.max(w, axis=1) > 1.-1.e-9
    face_id = ids.repeat(3)
    index = np.empty(len(flat), np.int32)
    index[original] = faces[face_id[original], w[original].argmax(1)]
    # New points are shared within each source triangle. The two UV charts
    # of a tile seam stay independent; both resolve to the same XZ and Y.
    cuts = flat[~original]
    f = face_id[~original]
    key = np.c_[f, np.round(cuts[:, (0, 2)], 6)]
    _, first, remap = np.unique(key, axis=0, return_index=True, return_inverse=True)
    points = cuts[first].astype("<f4")
    elevation = ground(points, levels)
    points[:, 1] = np.clip(points[:, 1], elevation+.024, elevation+.19)
    index[~original] = remap.ravel()+base
    indices = index.reshape(-1, 3)
    # Keep one triangle in the old index slot and append the others.
    _, primary = np.unique(ids, return_index=True)
    picks = indices[primary]
    extra = np.delete(indices, primary, axis=0)
    assert affected.max() < 65536
    data = (affected.astype("<u2").tobytes()+picks.astype("<i4").tobytes()
            +extra.astype("<i4").tobytes()+points.tobytes()
            +faces[f[first]].astype("<u2").tobytes()
            +w[~original][first, 1:].astype("<f4").tobytes())
    return pair, (len(affected), len(extra), len(points)), data


def match_cuts(out, kind):
    """Match new interior terrain-grid corners, even across tile boundaries."""
    tiles = []
    parts = []
    for key, (_, _, _, packed) in out.items():
        if key%2 != int(kind == "walk"):
            continue
        data = zlib.decompress(packed)
        welds, bottoms, count, extra, n = struct.unpack_from("<5I", data)
        if not n:
            continue
        start = 20+6*welds+2*bottoms+14*count+12*extra
        parts.append(np.frombuffer(data, "<f4", n*3, start).reshape(-1, 3).copy())
        tiles.append((key, start))
    v = np.vstack(parts)
    keys = np.ascontiguousarray(v[:, (0, 2)]).view("<u8").ravel()
    _, group = np.unique(keys, return_inverse=True)
    group = group.ravel()
    low = np.full(len(v), np.inf, np.float32)
    high = -low.copy()
    np.minimum.at(low, group, v[:, 1])
    np.maximum.at(high, group, v[:, 1])
    gap = high[group]-low[group]
    uses = (gap > .00095) & (gap < .099)
    v[uses, 1] = .4*low[group[uses]]+.6*high[group[uses]]
    print(kind, int(uses.sum()), "extra grid corners matched")
    i = 0
    for (key, start), part in zip(tiles, parts):
        end = i+len(part)
        if uses[i:end].any():
            nv, ni, size, packed = out[key]
            data = bytearray(zlib.decompress(packed))
            data[start:start+part.nbytes] = v[i:end].tobytes()
            out[key] = (nv, ni, size, zlib.compress(data, level=7))
        i = end


def inspect(tiles, levels, kind, out):
    # Compact the real boundary indices first. A shared interior edge in
    # the original index buffer already has identical heights at both ends.
    xyz, edge, parts = [], [], []
    base = 0
    for key, verts, faces in tiles:
        e = np.vstack([faces[:, [i, (i+1)%3]] for i in range(3)])
        lo, hi = np.sort(e, axis=1).T
        _, first, count = np.unique(lo.astype(np.int64)*len(verts)+hi, return_index=True, return_counts=True)
        edge.append(e[first[count == 1]] + base)
        parts.append((key, base, len(verts), faces.size))
        xyz.append(verts)
        base += len(verts)
    verts = np.vstack(xyz)
    edges = np.vstack(edge)
    del xyz, edge
    eligible = np.zeros(len(verts), dtype=bool)
    # Keep sidewalls off runways, high trails and elevated structures. This
    # exclusion is for sidewalls only. A seam can also be a single shared
    # corner at a junction or high trail, with no common edge.
    on_ground = np.zeros(len(verts), dtype=bool)
    for start in range(0, len(verts), 150000):
        p = verts[start:start+150000]
        x, y, z = p.T
        h = y-ground(p, levels)
        on_ground[start:start+len(p)] = (h >= .018) & (h < .18)
        ok = on_ground[start:start+len(p)] & (y < 220.)
        ok &= (abs(x+25400.) > 4600.) | (abs(z+2500.) > 2440.)
        eligible[start:start+len(p)] = ok
    # Sort by coordinate pairs, then by undirected edge IDs. This also
    # finds seams between different d tiles without rounding X or Z.
    keys = np.ascontiguousarray(verts[:, (0, 2)]).view("<u8").reshape(-1)
    unique, group = np.unique(keys, return_inverse=True)
    group = group.ravel().astype(np.int32)
    left, right = np.sort(group[edges], axis=1).T
    code = left.astype(np.int64)*len(verts)+right
    order = np.argsort(code)
    head = np.flatnonzero(np.r_[True, np.diff(code[order]) != 0])
    freq = np.diff(np.r_[head, len(order)])
    free = edges[order[head[freq == 1]]]
    # Existing opposite edges already had a common height. Keep those
    # established control points stable while easing the remaining links.
    seam = head[freq == 2]
    match, other = edges[order[seam]], edges[order[seam+1]]
    keep = ((group[match[:, 0]] == group[other[:, 1]]) & eligible[match].all(1)
            & eligible[other].all(1) & (group[match[:, 0]] != group[match[:, 1]]))
    anchors = np.zeros(len(unique), bool)
    anchors[group[match[keep]]] = True
    del match, other, keep, seam
    del code, order, left, right, head, freq
    # Compute min/max over every copy, including junction fans split across
    # tiles. Reject a whole group if it spans multiple levels. All observed
    # terrain-following offsets are below 82 mm, and duplicate raised deck
    # offsets are below 7 mm. Never pull either half towards the terrain.
    low = np.full(len(unique), np.inf, np.float32)
    high = -low.copy()
    np.minimum.at(low, group, verts[:, 1])
    np.maximum.at(high, group, verts[:, 1])
    diff = high-low
    ground_only = np.ones(len(unique), bool)
    np.logical_and.at(ground_only, group, on_ground)
    same_level = (diff >= .00095) & (diff <= np.where(ground_only, .099, .008))
    changed = np.flatnonzero(same_level[group])
    # A slight preference for the higher surface protects shallow
    # terrain cuts without introducing an extra step at the next ring.
    y = np.where(same_level, .4*low+.6*high, low)
    # Include interior links, as well as the outer boundary.
    all_edges = np.vstack([np.vstack([f[:, [i, (i+1)%3]] for i in range(3)])+part[1]
                           for (_, _, f), part in zip(tiles, parts)])
    ease_short_edges(verts, y, all_edges, group, same_level & ~anchors, low, high)
    del all_edges, anchors
    verts[changed, 1] = y[group[changed]]
    del edges, y
    del low, high, same_level, group, keys, unique, ground_only
    free = free[eligible[free].all(1)]
    skirts = []
    for start in range(0, len(free), 100000):
        e = free[start:start+100000]
        p = verts[e]
        center = p.mean(1)
        depth = center[:, 1]-ground(center, levels)
        length = np.linalg.norm(p[:, 1]-p[:, 0], axis=1)
        keep = (depth > .12) & (depth < .42) & (length > .22) & (length < 12.)
        skirts.append(e[keep])
    free = np.vstack(skirts)
    free = free[free[:, 0].argsort(kind="stable")]
    print(kind, len(verts), "vertices,", len(changed), "welded,", len(free), "exposed edges")
    count_edges = 0
    for (key, base, nv, ni), (_, _, faces) in zip(parts, tiles):
        a, b = changed.searchsorted([base, base+nv])
        i, j = free[:, 0].searchsorted([base, base+nv])
        pair, sizes, patches = terrain_patches(verts[base:base+nv], faces, on_ground[base:base+nv],
                                                levels, free[i:j]-base, nv)
        if b == a and not len(pair) and not sizes[0]:
            continue
        if len(pair):
            # Suppress edges running through another street or crossing.
            xz = verts[base:base+nv][:, (0, 2)]
            left, right = xz[pair].transpose(1, 0, 2)
            vec = right-left
            across = vec[:, ::-1]*[-1., 1.]*.045/np.maximum(.001, np.linalg.norm(vec, axis=1)[:, None])
            center = .5*(left+right)
            tree = sh.STRtree(sh.polygons(xz[faces]))
            plus = tree.query(sh.points(center+across), predicate="within")[0]
            minus = tree.query(sh.points(center-across), predicate="within")[0]
            pair = np.delete(pair, np.intersect1d(plus, minus), axis=0)
        assert nv <= 65535 and (not len(pair) or (pair.min() >= 0 and pair.max() < nv)), (key, nv)
        # All new indices address a contiguous extension of the original
        # vertex stream. UVs are inherited from the exact same edge slots.
        bottom, slot = np.unique(pair.ravel(), return_inverse=True)
        p, q = pair.T
        u, v = slot.reshape(-1, 2).T+nv+sizes[2]
        side = np.column_stack([q, p, u, q, u, v])
        count_edges += len(pair)
        payload = (struct.pack("<5I", b-a, len(bottom), *sizes) + (changed[a:b]-base).astype("<u2").tobytes()
                   + verts[changed[a:b], 1].astype("<f4").tobytes() + bottom.astype("<u2").tobytes()
                   + patches + side.astype("<i4").tobytes())
        out[key] = (nv, ni, len(payload), zlib.compress(payload, level=7))
    print(kind, count_edges, "skirts excluding overlapping junctions")


def main():
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("game", type=Path)
    args.add_argument("--output", type=Path)
    opt = args.parse_args()
    world = opt.game/"world"
    levels = np.frombuffer(zlib.decompress((world/"altitudes.hkd").read_bytes()[4:]), "<u2").reshape(4177, 6049)
    tiles = {"road": [], "walk": []}
    for path in sorted((world/"territory").glob("d*.hkm")):
        for kind, verts, faces in surfaces(path):
            key = int(path.stem[1:])*2 + (kind == "walk")
            tiles[kind].append((key, verts, faces))
    result = {}
    for kind, data in tiles.items():
        inspect(data, levels, kind, result)
        match_cuts(result, kind)
    save(result, opt.output or opt.game/"scripts"/"pavement_grade.hkd")


def save(result, dest):
    index = bytearray(struct.pack("<4sI", b"PG02", len(result)))
    body = bytearray()
    for key, (nv, ni, size, buf) in sorted(result.items()):
        index += struct.pack("<IIIIII", key, nv, ni, size, 8+len(result)*24+len(body), len(buf))
        body += buf
    dest.write_bytes(index+body)
    print(len(result), "chunks,", dest.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
