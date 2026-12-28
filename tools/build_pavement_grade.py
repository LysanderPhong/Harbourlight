"""Rebuild pavement_grade.hkd from the shipped d*.hkm surface meshes.

Run with Python 3.10+, NumPy, Shapely 2 and the path to a complete game folder.
Only bit-identical XZ shared edges of the same pavement type are joined.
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
    # Airports and raised structures are separate systems. In particular
    # avoid modifying the southern HKG ramp, bridge landings or mountain trails.
    for start in range(0, len(verts), 150000):
        p = verts[start:start+150000]
        x, y, z = p.T
        h = y-ground(p, levels)
        ok = (h >= .018) & (h < .18) & (y < 220.)
        ok &= (abs(x+25400.) > 4600.) | (abs(z+2500.) > 2440.)
        eligible[start:start+len(p)] = ok
    # Sort by coordinate pairs, then by undirected edge IDs. This also
    # finds seams between different d tiles without rounding X or Z.
    keys = np.ascontiguousarray(verts[:, (0, 2)]).view("<u8").reshape(-1)
    _, group = np.unique(keys, return_inverse=True)
    group = group.ravel().astype(np.int32)
    left, right = np.sort(group[edges], axis=1).T
    code = left.astype(np.int64)*len(verts)+right
    order = np.argsort(code)
    head = np.flatnonzero(np.r_[True, np.diff(code[order]) != 0])
    freq = np.diff(np.r_[head, len(order)])
    seam = head[freq == 2]
    match = edges[order[seam]]
    other = edges[order[seam+1]]
    free = edges[order[head[freq == 1]]]
    del code, order, left, right, head, freq, edges
    # Adjacent strips meet with opposite windings. Ignore stacked copies,
    # grade-separated crossings and zero-width junctions.
    keep = ((group[match[:, 0]] == group[other[:, 1]]) & eligible[match].all(1)
            & eligible[other].all(1) & (group[match[:, 0]] != group[match[:, 1]]))
    use = np.unique(group[match[keep]])
    low = np.full(len(verts), np.inf, np.float32)
    high = -low.copy()
    np.minimum.at(low, group, verts[:, 1])
    np.maximum.at(high, group, verts[:, 1])
    diff = high[use]-low[use]
    use = use[(diff >= .00095) & (diff <= .099)]
    mask = np.zeros(len(verts), bool)
    mask[use] = True
    changed = np.flatnonzero(mask[group])
    # A slight preference for the higher surface protects shallow
    # terrain cuts without introducing an extra step at the next ring.
    verts[changed, 1] = .4*low[group[changed]]+.6*high[group[changed]]
    del low, high, mask, group, keys, match, other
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
        if b == a and i == j:
            continue
        pair = free[i:j]-base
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
        u, v = slot.reshape(-1, 2).T+nv
        side = np.column_stack([q, p, u, q, u, v])
        count_edges += len(pair)
        payload = (struct.pack("<II", b-a, len(bottom)) + (changed[a:b]-base).astype("<u2").tobytes()
                   + verts[changed[a:b], 1].astype("<f4").tobytes() + bottom.astype("<u2").tobytes()
                   + side.astype("<i4").tobytes())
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
    index = bytearray(struct.pack("<4sI", b"PG01", len(result)))
    body = bytearray()
    for key, (nv, ni, size, buf) in sorted(result.items()):
        index += struct.pack("<IIIIII", key, nv, ni, size, 8+len(result)*24+len(body), len(buf))
        body += buf
    dest = opt.output or opt.game/"scripts"/"pavement_grade.hkd"
    dest.write_bytes(index+body)
    print(len(result), "chunks,", dest.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
