"""Rebuild clearance patches from the original HK02 survey. Requires numpy and shapely 2.1+. The road mesh and building packs are inputs, never overwritten. Review the aperture fixtures before replacing live game data."""

import argparse
import itertools
from pathlib import Path

arg = argparse.ArgumentParser(description=__doc__)
arg.add_argument(
    "--world", required=True, type=Path, help="Existing imported game/world directory"
)
arg.add_argument(
    "--out",
    required=True,
    type=Path,
    help="Empty scratch directory for the generated files",
)
opts = arg.parse_args()
world = opts.world.resolve()
target = opts.out.resolve()
target.mkdir(parents=True, exist_ok=True)
from pathlib import Path
import numpy as np, zlib, json, struct


def hkd(name):
    return zlib.decompress((world / (name + ".hkd")).read_bytes()[4:])


def load(name):
    return json.loads(hkd(name))


def hkm(name):
    b = zlib.decompress((world / (name + ".hkm")).read_bytes()[8:])
    n = struct.unpack_from("I", b)[0]
    p = 4
    for i in range(n):
        l = struct.unpack_from("I", b, p)[0]
        p += 4
        name = b[p : p + l].decode()
        p += l
        v, f = struct.unpack_from("II", b, p)
        p += 8
        pos = np.frombuffer(b, dtype=np.float32, count=v * 3, offset=p).reshape(-1, 3)
        p += v * 44
        ids = np.frombuffer(b, dtype=np.int32, count=f, offset=p).reshape(-1, 3)
        p += f * 4
        yield name, pos, ids


import shapely as sh, time, collections


def readwalls(pack):
    data = hkd(pack)
    i = 0
    out = []
    while i < len(data):
        x, z, size = struct.unpack_from("<hhI", data, i)
        i += 8
        out.append(np.frombuffer(data, "<f4", size // 4, i).reshape(-1, 3, 3))
        i += size
    w = np.vstack(out)
    # walls are extruded; one low and one high triangle. Keep both until merging.
    v = w[:, :, [0, 2]]
    a, b, c = v[:, 0], v[:, 1], v[:, 2]
    e = np.abs(a - b).sum(1) < 0.003
    a[e] = c[e]
    valid = (np.abs(a - b).sum(1) > 0.015) & (np.ptp(w[:, :, 1], axis=1) > 0.36)
    swap = (a[:, 0] > b[:, 0]) | ((a[:, 0] == b[:, 0]) & (a[:, 1] > b[:, 1]))
    lines = np.column_stack(
        [
            np.where(swap[:, None], b, a),
            np.where(swap[:, None], a, b),
            w[:, :, 1].min(1),
            w[:, :, 1].max(1),
        ]
    )
    unique = np.unique(lines[valid], axis=0)
    print(pack, len(w), len(unique), flush=True)
    return unique


def cross(x, y):
    return x[..., 0] * y[..., 1] - x[..., 1] * y[..., 0]


def main():
    t = time.time()
    packs = [
        "walls",
        "ranges_walls",
        "district_shell",
        "garden_shell",
        "parks_shell",
        "ridge_shell",
    ]
    ws = [readwalls(p) for p in packs]
    wall = np.vstack(ws).astype("d")
    geom = sh.linestrings(wall[:, :4].reshape(-1, 2, 2))
    tree = sh.STRtree(geom)
    results = collections.defaultdict(list)
    counts = collections.Counter()
    for group, pattern in [("paving", "*.hkm"), ("territory", "d*.hkm")]:
        for f in sorted((world / group).glob(pattern)):
            for name, v, ids in hkm(str(f.with_suffix(""))):
                if name not in ["walk", "road", "track"]:
                    continue
                counts[name] += len(ids)
                tri = v[ids].astype("d")
                pts = tri[:, :, [0, 2]]
                pairs = tree.query(sh.polygons(pts), predicate="intersects")
                if not pairs.shape[1]:
                    continue
                i, j = pairs
                hit = pts[i]
                p = wall[j, :2]
                q = wall[j, 2:4]
                uv = hit[:, 1] - hit[:, 0]
                vv = hit[:, 2] - hit[:, 0]
                D = cross(uv, vv)
                D[np.abs(D) < 1.0e-10] = np.nan

                def bary(p):
                    u, v = cross(p - hit[:, 0], vv) / D, cross(uv, p - hit[:, 0]) / D
                    return np.stack((1.0 - u - v, u, v), axis=1)

                m, n = bary(p), bary(q)
                with np.errstate(invalid="ignore", divide="ignore"):
                    low = np.maximum(0, np.where(n > m, m / (m - n), -10).max(1))
                    high = np.minimum(1, np.where(m > n, m / (m - n), 10).min(1))
                h = np.sum(
                    (m + (n - m) * (0.5 * (low + high))[:, None]) * tri[i, :, 1], axis=1
                )
                ok = (
                    (high > low)
                    & (wall[j, 4] < h + 2.25)
                    & (wall[j, 5] > h + 0.32)
                    & np.isfinite(h)
                )
                if np.any(ok):
                    results[name].append(np.c_[j[ok], low[ok], high[ok], h[ok]])
        print(group, counts, time.time() - t, flush=True)
    np.savez(
        target / "clash.npz",
        wall=wall,
        ends=np.cumsum([len(w) for w in ws]),
        **{k: np.vstack(r) for k, r in results.items()},
    )
    for kind, l in results.items():
        a = np.vstack(l)
        i = a[:, 0].astype(int)
        print(kind, len(a), len(set(i)))


if __name__ == "__main__":
    main()
raw = np.load(target / "clash.npz")
wall = raw["wall"]
ends = raw["ends"]


def groups(kind):
    p = raw[kind]
    r = []
    a = np.column_stack((wall[:, 2:4] - wall[:, :2], np.ones(len(wall))))
    length = np.linalg.norm(a[:, :2], axis=1)

    for i, l, h, y in p[np.lexsort([p[:, 1], p[:, 0]])]:
        if not r or i != r[-1][0] or l > r[-1][2] + 1.0e-3:
            r.append([int(i), l, h, y])
        else:
            r[-1][2] = max(h, r[-1][2])
    r = np.array(r)
    i = r[:, 0].astype(int)
    v = wall[i, :2] + a[i, :2] * r[:, 1, None]
    w = wall[i, :2] + a[i, :2] * r[:, 2, None]
    row = np.c_[
        i,
        (v + w) / 2,
        (r[:, 2] - r[:, 1]) * length[i],
        r[:, 3],
        wall[i, 4:],
        v,
        w,
        np.searchsorted(ends, i, "right"),
    ]
    return row[np.argsort(-row[:, 3])]


np.save(target / "road.npy", groups("road"))
r = np.load(target / "road.npy")
r = r[r[:, 3] > 0.2]
mx = r[:, 1:3]
a = (r[:, 9:11] - r[:, 7:9]) / r[:, 3, None]
d = a[:, ::-1] * [-1.0, 1.0]
P = np.array(
    [
        mx + o * d + u * a
        for o in [-12, -6, -3, -1, 0, 1, 3, 6, 12]
        for u in [-1.25, 0, 1.25]
    ]
).reshape(-1, 2)
tree = sh.STRtree(sh.points(P))
hits = np.zeros(len(P), dtype=np.uint8)
for group, pattern in [("paving", "*.hkm"), ("territory", "d*.hkm")]:
    for f in sorted((world / group).glob(pattern)):
        for name, v, ids in hkm(str(f.with_suffix(""))):
            if name != "road":
                continue
            tri = v[ids].astype("d")
            pts = tri[:, :, [0, 2]]
            i, j = tree.query(sh.polygons(pts), predicate="intersects")
            if not len(i):
                continue
            ok = abs(tri[i, :, 1].mean(1) - r[j % len(mx), 4]) < 2.8
            hits[j[ok]] = 1
ok = hits.reshape(9, 3, len(mx)).transpose(2, 0, 1)
np.save(target / "depth.npy", ok)
for width in [1, 3]:
    for h in [1, 2, 3, 4]:
        idx = (ok[:, 4 - h : 5 + h].sum(2) >= width).all(1)
        print(width, h, idx.sum(), np.bincount(r[idx, -1].astype(int)))
from collections import defaultdict, Counter

r = np.load(target / "road.npy")
r = r[r[:, 3] > 0.2]
ok = np.load(target / "depth.npy")
w = wall[: ends[1]]
idx = (ok[:, 2:7].sum(2) == 3).all(1) & (r[:, -1] < 2) & (r[:, 3] >= 2.45)
by = defaultdict(list)
for i in np.where(idx)[0]:
    by[int(r[i, 0])].append(i)


def poskey(a, b):
    return tuple(sorted((tuple(a), tuple(b))))


def gen():
    hits = set(map(tuple, w[list(by), 4:]))
    groups = defaultdict(list)
    for j, (a, b) in enumerate(w[:, 4:]):
        if (a, b) in hits:
            groups[a, b].append(j)
    for (bot, top), ids in groups.items():
        ids = np.array(ids)
        pts = w[ids, :4].reshape(-1, 2, 2)
        edges = {poskey(a, b): i for (a, b), i in zip(pts, ids)}
        for poly in sh.get_parts(sh.polygonize(sh.linestrings(pts))):
            if not poly.is_valid or len(poly.interiors) > 0:
                continue
            boundary = list(poly.exterior.coords)
            ids = [edges[poskey(a, b)] for a, b in zip(boundary, boundary[1:])]
            span = [i for j in ids for i in by.get(j, [])]
            if span:
                yield poly, bot, top, ids, span


ls = list(gen())
bounds = sh.STRtree([a[0].envelope.buffer(6) for a in ls])
bins = defaultdict(list)
for group, pattern in [("paving", "*.hkm"), ("territory", "d*.hkm")]:
    for f in sorted((world / group).glob(pattern)):
        for name, v, ids in hkm(str(f.with_suffix(""))):
            if name != "road":
                continue
            tri = v[ids].astype("d")
            for j in bounds.query(
                sh.box(*tri.min((0, 1))[[0, 2]], *tri.max((0, 1))[[0, 2]])
            ):
                a, b, c, d = ls[j][0].bounds
                sub = tri[
                    (tri[:, :, 0].max(1) > a - 5)
                    & (tri[:, :, 0].min(1) < c + 5)
                    & (tri[:, :, 2].max(1) > b - 5)
                    & (tri[:, :, 2].min(1) < d + 5)
                ]
                if len(sub):
                    bins[j].append(sub)
roads = {j: np.vstack(v) for j, v in bins.items()}
rows = [a for g in load("structures").values() for a in g.get("b", [])]
rowmap = {tuple(a[6]): a for a in rows}
fronts = {int(a[0]): a for a in load("fronts") + load("range_fronts")}


def polykey(poly):
    return tuple(sorted(tuple(np.round(p, 2)) for p in list(poly.exterior.coords)[:-1]))


tags = {
    tuple(sorted(map(tuple, np.array(k).reshape(-1, 2)))): a for k, a in rowmap.items()
}


def through(j, margin=1.3):
    poly, low, top, ids, span = ls[j]
    if len(span) < 2:
        return
    tri = roads[j]
    sy = r[span, 4].mean()
    tri = tri[abs(tri[:, :, 1].mean(1) - sy) < 3.0]
    if not len(tri):
        return
    verts = tri[:, :, [0, 2]]
    # Join lanes across the surveyed triangulation seams, not across medians.
    surface = sh.union_all(sh.polygons(verts), grid_size=0.006).buffer(
        0.08, quad_segs=1
    )
    if surface.is_empty:
        return
    cuts = []
    mouths = set()
    for a, b in itertools.combinations(span, 2):
        p, q = r[[a, b], 1:3]
        length = np.linalg.norm(q - p)
        if length < 1.2 or abs(r[a, 4] - r[b, 4]) > 3.8:
            continue
        d = (q - p) / length
        if any(
            abs(
                np.cross(np.r_[d, 0], np.r_[(r[ii, 9:11] - r[ii, 7:9]) / r[ii, 3], 0])[
                    2
                ]
            )
            < 0.44
            for ii in (a, b)
        ):
            continue
        line = sh.LineString([p, q])
        if poly.intersection(line).length < length * 0.98:
            continue
        path = sh.LineString([p - 2.25 * d, q + 2.25 * d])
        if not surface.covers(path.buffer(0.94, cap_style="flat")):
            continue
        mouths.update([a, b])
        # Limit the opening to this lane group rather than carving unrelated roads in the lot.
        strip = path.buffer(max(r[a, 3], r[b, 3]) * 0.68 + 1.3, cap_style="square")
        part = surface.intersection(strip)
        for sub in sh.get_parts(part):
            if sub.contains(path):
                cuts.append(sub)
    if not cuts:
        return
    corridor = (
        sh.union_all(cuts)
        .buffer(margin, join_style="mitre", mitre_limit=1.35)
        .simplify(0.075)
    )
    hole = poly.intersection(corridor)
    if hole.area > poly.area * 0.88:
        return
    ymax = max(
        r[list(mouths), 4].max(),
        np.max(tri[sh.intersects(sh.polygons(verts), hole), :, 1], initial=-1e3),
    )
    ceiling = np.ceil((ymax + 5.45) * 10) / 10
    if ceiling > top - 0.95:
        return
    return poly.difference(corridor), hole, ceiling, sorted(mouths)


if __name__ == "__main__":
    out = {}
    doors = []
    counts = Counter()
    for j, (poly, low, top, ids, span) in enumerate(ls):
        plan = through(j)
        if plan is None:
            continue
        rem, hole, ceiling, ports = plan
        row = tags.get(polykey(poly))
        if row and row[5] in fronts:
            f = fronts[row[5]]
            if sh.Point(f[1:3]).distance(hole) < f[4] * 0.5 + 2.0:
                doors.append(j)
                continue
        group = int(r[span[0], -1])
        counts[group] += 1
        out[j] = plan
        if 165297 in ids or 336088 in ids:
            print(
                "key",
                j,
                hole.area,
                ceiling,
                "tag",
                row and row[5],
                len(ports),
                hole.bounds,
            )
    print(
        "through",
        len(out),
        sum(len(x[-1]) for x in out.values()),
        counts,
        "doors",
        len(doors),
    )
    print("complex", Counter(len(ls[j][3]) // 30 for j in out))


def segments(poly):
    p = list(poly.exterior.coords)
    for a, b in zip(p, p[1:]):
        yield a, b


# These five entrances have a second, adjoining wall or a protruding
# corner inside the road width. Survey the adjoining parcel separately.
def adjacent():
    for case, mid, source, ceiling, clip in [
        (431, 304912, 431, 28.6, None),
        (517, 516080, 517, 8.2, (-11073, -15410, -11012, -15306)),
        (512, 516611, 512, 5.26, None),
        (796, 458046, 495, 6.0, None),
        (797, 781445, 686, 119.6, None),
    ]:
        if case >= len(ls):
            group = np.where((w[:, 4:] == w[mid, 4:]).all(1))[0]
            q = w[group, :4].reshape(-1, 2, 2)
            edges = {poskey(a, b): i for (a, b), i in zip(q, group)}
            for poly in sh.get_parts(sh.polygonize(sh.linestrings(q))):
                ids = [edges[poskey(a, b)] for a, b in segments(poly)]
                if mid in ids:
                    assert len(ls) == case
                    ls.append((poly, *w[mid, 4:], ids, []))
                    break
        poly = ls[case][0]
        assert mid in ls[case][3]
        tri = roads[source]
        surf = (
            sh.union_all(sh.polygons(tri[:, :, [0, 2]]), grid_size=0.005)
            .buffer(1.35, join_style="mitre", mitre_limit=1.25)
            .simplify(0.12)
        )
        if clip:
            surf = surf.intersection(sh.box(*clip))
        mask = sh.union_all(
            [
                sh.Polygon(p.exterior)
                for p in sh.get_parts(poly.intersection(surf))
                if p.area > 0.5
            ]
        )
        # Keep existing pedestrian entrances and the upper occupied floors.
        out[case] = poly.difference(mask), mask, ceiling, []


adjacent()
# Two back-to-back parcels share a wall on the b904/b905 cell boundary.
# Include both lots, taking each half of that wall from its own datum.
p = ls[523][0]
assert 518161 in ls[523][3]
street = sh.union_all(sh.polygons(np.vstack([roads[521], roads[523]])[:, :, [0, 2]]), grid_size=.005)
cut = p.intersection(street.buffer(1.36).simplify(.04))
out[523] = p.difference(cut), cut, 7.6, sorted(ls[523][-1])
p = ls[521][0]
cut = p.intersection(street.buffer(1.36).simplify(.04))
out[521] = p.difference(cut), cut, 7.6, sorted(ls[521][-1])


# The remaining service streets cross shared property boundaries. Treat each
# connected run as one carriageway and intersect it with each parcel in turn.
# Otherwise one of the twin walls can close off the far end of the passage.
def local_run(cases,clip,level,keep=None,pad=.92):
    tri=np.vstack([roads[j] for j in cases if j in roads])
    tri=tri[abs(tri[:,:,1].mean(1)-(level-5.5))<1.6]
    street=sh.union_all(sh.polygons(tri[:,:,[0,2]]), grid_size=.005)
    if clip is not None:
        street=street.intersection(sh.box(*clip))
    corridor=street.buffer(pad,join_style="mitre",mitre_limit=1.22).simplify(.035)
    for j in cases:
        p=ls[j][0]
        raw=p.intersection(corridor)
        mask=sh.union_all([sh.Polygon(ring.exterior) for ring in sh.get_parts(raw) if ring.area>.075])
        ports=out[j][3] if j in out else []
        if keep is not None:
            for mouth in ls[j][4]:
                if mouth in keep and mouth not in ports:ports.append(mouth)
        if j==204:mask=sh.union_all([mask,out[j][1]])
        assert not mask.is_empty and mask.area < p.area*.81, j
        out[j]=p.difference(mask),mask,level,ports

# Eastern access lanes behind the office towers and their low south return.
local_run([53,248,42],(3628,-3458,3646,-3432),5.6,{5606,5617,6740})
# The two adjoining shop footprints meet on the diagonal edge of a road.
local_run([88,39,95],None,5.6,{4455,1055,1104,*ls[95][-1]})
# Continue both Convention Centre crossings through the east annex.
local_run([235,93],(219,1237,418,1381),5.6,{1815,2035,1290,2106,1814})
# The western edge of Elements and both Cullinan towers share two long faces.
local_run([313,314,204],(-972,-1214,-887,-1043),5.6,{2599,3091,3897,4511})



def extract():
    needed = defaultdict(list)
    for j, (rem, hole, ceil, ports) in out.items():
        poly, low, top, ids, span = ls[j]
        for a, b in segments(poly):
            line = sh.LineString([a, b])
            # Compute cuts from the original buffered corridor, retain clean flush end jambs.
            cuts = []
            for c in sh.get_parts(line.intersection(hole.buffer(0.003))):
                if c.length < 0.02:
                    continue
                x, y = sorted(
                    [
                        line.project(sh.Point(q), normalized=True)
                        for q in [c.coords[0], c.coords[-1]]
                    ]
                )
                cuts.append([x, y])
            if cuts:
                needed[poskey(a, b)].append((j, a, b, low, top, ceil, cuts))
    return needed


def scan(needed):
    geom = sh.linestrings(np.array(list(needed)))
    tree = sh.STRtree(geom)
    maps = defaultdict(list)
    for group, pattern in [("blocks", "*.hkm"), ("territory", "b*.hkm")]:
        for f in sorted((world / group).glob(pattern)):
            file = group + "/" + f.name
            for name, v, ix in hkm(str(f.with_suffix(""))):
                if (
                    name not in ("facade", "foyer", "casting")
                    or not len(v)
                    or len(v) % 4
                ):
                    continue
                if not len(tree.query(sh.box(*v.min(0)[[0, 2]], *v.max(0)[[0, 2]]))):
                    continue
                quads = v.reshape(-1, 4, 3)
                i1, i2 = tree.query(sh.linestrings(quads[:, :2, :][:, :, [0, 2]]))
                for i in np.unique(i1):
                    a, b, c, d = quads[i].astype("d")
                    k = poskey(a[[0, 2]], b[[0, 2]])
                    if k not in needed:
                        continue
                    maps[k].append(
                        [file, name, int(i), a, b, c, d, ix[2 * i : 2 * i + 2] - 4 * i]
                    )
    return maps


needed = extract()
maps = scan(needed)
# These two tiles contain a degenerate source triangle. Address the
# intact wall pairs by their own index and vertex offsets, not i*6 and i*4.
for j, tile, offsets in [(627, "b2046", [2896, 2900]), (648, "b2047", [5977, 5981])]:
    for name, v, ix in hkm("territory/" + tile):
        if name != "facade":
            continue
        for tri in offsets:
            anchor = int(ix[tri, 0])
            a, b, c, d = v[anchor:anchor+4].astype("d")
            key = poskey(a[[0, 2]], b[[0, 2]])
            assert key in needed and not maps[key]
            assert np.array_equal(ix[tri:tri+2]-anchor, [[0, 1, 2], [0, 2, 3]])
            maps[key].append(["territory/" + tile + ".hkm", name, [anchor, tri*3],
                              a, b, c, d, ix[tri:tri+2]-anchor])
import base64


def encoded(verts, fmt="<f4"):
    return base64.b64encode(np.asarray(verts, dtype=fmt).tobytes()).decode()


def kai(pt):
    x, z = np.subtract(pt, [2260, -3450])
    s = 0.720833 * x + 0.693109 * z
    t = -0.693109 * x + 0.720833 * z
    return (
        (-530 < s < 845 and -600 < t < 280)
        or (-42 < s < 3425 and abs(t) < 134)
        or (80 < s < 320 and -750 < t < -550)
    )


def pack(x, z, x2, z2, y, t):
    return (poskey((x, z), (x2, z2)), y, t)


lookup = {}
for key, vals in needed.items():
    for j, a, b, bot, top, h, cuts in vals:
        lookup[key, bot, top] = j
# The low Sha Tin deck spans five lanes. The taller MTR tower has its own
# footprint and roof. Index only the lower 12 walls for removal.
podium, base_y, roof_y, podium_ids, _ = ls[689]
assert len(podium_ids) == 12 and abs(roof_y - 25.36249) < 0.0001
for a, b in segments(podium):
    lookup[poskey(a, b), base_y, roof_y] = 689
coll = defaultdict(list)
for pn in ("walls", "ranges_walls"):
    data = hkd(pn)
    i = 0
    while i < len(data):
        x, z, n = struct.unpack_from("<hhI", data, i)
        i += 8
        tris = np.frombuffer(data, "<f4", n // 4, i).reshape(-1, 3, 3)
        i += n
        tri = tris.astype("d")
        pos = tri[:, :, [0, 2]]
        a, b, c = pos[:, 0], pos[:, 1], pos[:, 2]
        same = (a == b).all(1)
        a[same] = c[same]
        for m in np.where(np.isin(tri[:, :, 1].max(1), [k[2] for k in lookup]))[0]:
            k = poskey(a[m], b[m]), tri[m, :, 1].min(), tri[m, :, 1].max()
            if k in lookup:
                coll[k].append((pn, str(x) + "," + str(z), m, len(tris)))
shells = load("grounded_shells")
deck = load("decks")
under = {
    str(i): deck[str(rowmap[tuple(p)][5])]
    for i, p in enumerate(shells)
    if tuple(p) in rowmap and str(rowmap[tuple(p)][5]) in deck
}
index = {
    tuple(sorted(map(tuple, np.array(row).reshape(-1, 2)))): i
    for i, row in enumerate(shells)
}
plan = {
    "mesh": {},
    "walls": {},
    "ranges_walls": {},
    "solids": {},
    "under": under,
    "occlusion": [],
}
for a, b in segments(podium):
    shell = coll[poskey(a, b), base_y, roof_y]
    assert len(shell) == 2
    for pk, tile, m, n in shell:
        record = plan[pk].setdefault(tile, {"size": n, "omit": [], "add": []})
        record["omit"].append(int(m))
extra = defaultdict(list)
reasons = Counter()
portals = []


def point(p, y):
    return [p[0], y, p[1]]


def quad(a, b, y, h):
    p, q, u, v = point(a, y), point(b, y), point(b, h), point(a, h)
    return [p, q, u, p, u, v]


def trims(a, b, cuts):
    start = 0.0
    for s, t in cuts:
        if s > start + 0.0001:
            yield start, s, False
        yield s, t, True
        start = t
    if start < 0.9999:
        yield start, 1.0, False


def polygon_parts(geom):
    return [
        p for p in sh.get_parts(geom) if p.geom_type == "Polygon" and p.area > 0.005
    ]


from functools import lru_cache


@lru_cache(maxsize=6)
def panels(f):
    for name, v, ix in hkm(f[:-4]):
        if name == "facade" and len(v) % 4 == 0 and len(ix) * 2 == len(v):
            quads = v.astype(float).reshape(-1, 4, 3)
            lines = sh.linestrings(quads[:, :2, :][:, :, [0, 2]])
            return sh.STRtree(lines), quads, ix
    return None


def ground_panels(file, left, right, ceiling, low, source):
    # The upper floors span the entrance, but the ground floor is exported
    # as separate quads to the left and right of each actual shop entrance.
    data = panels(file)
    if data is None:
        return
    tree, quads, ix = data
    wall_line = sh.LineString((left[[0, 2]], right[[0, 2]]))
    for k in tree.query(wall_line, predicate="dwithin", distance=.002):
        p, q, u, v = quads[k]
        if (k == source or u[1] < low - .02 or u[1] > left[1]+.005
                or p[1] >= ceiling or u[1] < p[1]+.05):
            continue
        a, b = p[[0, 2]], q[[0, 2]]
        if max(wall_line.distance(sh.Point(a)), wall_line.distance(sh.Point(b))) > .003:
            continue
        if not (np.array_equal(a, v[[0, 2]]) and np.array_equal(b, u[[0, 2]])
                and p[1] == q[1] and u[1] == v[1]):
            continue
        if set(ix[k*2:k*2+2].ravel()) != set(range(k*4, k*4+4)):
            continue
        yield int(k), p, q, u[1], wall_line.project(sh.Point(a), normalized=True), wall_line.project(sh.Point(b), normalized=True)


# Some indexed core-city tiles share corners. Others split the collider
# at a door while the visible wall spans two or more such pieces.
INDEXED = {
    53:"6_-7",248:"6_-7",42:"6_-7", 80:"-8_3", 88:"-8_2",95:"-8_2",39:"-8_2",
    235:"0_2",93:"0_2",292:"3_-9", 204:"-2_-3",313:"-2_-3",314:"-2_-3",213:"3_-7",
    43:"11_-3", 73:"8_-6", 83:"13_-1", 125:"4_1", 131:"8_-6",
    141:"6_-8", 160:"-1_-1", 171:"13_6", 173:"-1_0", 202:"6_-9",
    210:"1_-4", 231:"8_-6", 259:"-4_1",
    341:"3_-3", 342:"3_-3", 360:"1_-9", 390:"12_6", 405:"9_-5",
}


def indexed_panels(file, poly, hole, ceiling, low):
    # Intersect the actual vertical panels with a through-road hole. Restrict
    # the operation to panels collinear with the owning parcel's boundary.
    boundary = poly.boundary.buffer(.006, quad_segs=1)
    aliases = []
    for name, v, ix in hkm(file[:-4]):
        if name != "facade":
            continue
        quads = v[ix].astype(float)
        candidates = sh.dwithin(sh.polygons(quads[:, :, [0, 2]]), hole, .003)
        candidates &= (quads[:, :, 1].min(1)<ceiling) & (quads[:, :, 1].max(1)>low)
        for tri in np.flatnonzero(candidates):
            if tri+1>=len(ix):
                continue
            a, c, b = ix[tri].tolist()
            a2, d, c2 = ix[tri+1].tolist()
            if a!=a2 or c!=c2:
                continue
            p, q, u, t = v[[a,b,c,d]].astype(float)
            if not (p[1]==q[1] and t[1]==u[1] and u[1]>p[1]+.05
                    and np.array_equal(t[[0,2]],p[[0,2]])
                    and np.array_equal(u[[0,2]],q[[0,2]])):
                continue
            line=sh.LineString([p[[0,2]],q[[0,2]]])
            common=line.intersection(boundary)
            if common.length < min(line.length*.95, .5):
                continue
            sliced=[]
            for piece in sh.get_parts(common.intersection(hole.buffer(.003))):
                if piece.length < .02:
                    continue
                sliced.append(sorted(line.project(sh.Point(pt),normalized=True)
                                     for pt in [piece.coords[0],piece.coords[-1]]))
            if sliced:
                aliases.append([[a,int(tri*3),[a,b,c,d]],*p,*q,min(ceiling,u[1]),sorted(sliced)])
    return aliases


def build(j, rem, hole, ceiling, ports):
    if tags.get(polykey(ls[j][0]), [None] * 6)[5] == 184284415:
        return "removed"
    poly, low, top, ids, span = ls[j]
    # 213 is Fuk Lung Garden on the existing road grid, outside the
    # present runway and apron reservation. Do not cut the active airfield.
    if j!=213 and any(kai(a) for a in poly.exterior.coords):
        return "airport"
    if j == 519:  # Sub-centimetre sliver left by the union of adjacent lanes.
        assert sum(sh.Polygon(ring).area for q in polygon_parts(hole)
                   for ring in q.interiors) < .0001
        hole = sh.union_all([sh.Polygon(q.exterior) for q in polygon_parts(hole)])
    if (ceiling - low > 17 and j not in (264, 292, 300, 382, 390, 415, 419, 431, 692, 699)) or any(
        len(q.interiors) > 0 for q in polygon_parts(hole)
    ):
        return "layer"
    rows = []
    for a, b in segments(poly):
        k = poskey(a, b)
        for owner, v1, v2, bot, yt, c, cut in needed.get(k, []):
            if owner != j:
                continue
            shell = coll[k, low, top]
            if not shell or len(shell) % 2:
                return "collision"
            if j in INDEXED:
                f = f"blocks/{INDEXED[j]}.hkm"
                rows.append((shell, f, "facade", None, np.array(point(a, low)), np.array(point(b, low)), cut))
                continue
            vis = [
                m
                for m in maps[k]
                if (abs(m[5][1] - top) < .002 or (len(maps[k]) == 1 and m[5][1] > ceiling + .25))
                and m[1] == "facade" and m[5][1] > m[3][1]
            ]
            if len(vis) != 1:
                return "mesh"
            f, kind, i, p, q, u, v, ix = vis[0]
            # 422,428,435 are the original service and arrival roads in
            # b1586 outside the new T2 pier and apron, never the terminal.
            if f=="territory/b1108.hkm" or (f=="territory/b1586.hkm" and j not in (422,428,435)):
                return "airport"
            if tuple(p[[0, 2]]) != a:
                cut = [[1 - t, 1 - s] for s, t in reversed(cut)]
            rows.append((shell, f, kind, i, p, q, cut))
    if not rows:
        return "empty"
    f = rows[0][1]
    base = plan["mesh"].setdefault(f, {"facade": []})
    keys = set()
    if j in INDEXED:
        base["facade"].extend(indexed_panels(f,poly,hole,ceiling,low))

    def faces(cell, verts):
        cell["add"].extend(verts)

    for shell, file, kind, i, p, q, cut in rows:
        assert file == f and kind == "facade"
        record = [i, *p, *q, ceiling, cut]
        if i is not None and p[1] < ceiling:
            base["facade"].append(record)
        if p[1] > low + 1.5 and file.startswith("blocks/"):
            for k, x, z, top_y, ta, tb in ground_panels(file, p, q, ceiling, low, i):
                slices = []
                if abs(tb-ta) < .000001:
                    continue
                for a, b in cut:
                    s, t = sorted([(a-ta)/(tb-ta), (b-ta)/(tb-ta)])
                    s, t = max(0., s), min(1., t)
                    if t-s > .0001:
                        slices.append([s, t])
                if slices:
                    base["facade"].append([k, *x, *z, min(ceiling,top_y), sorted(slices)])
        for pn, tile, m, n in shell:
            obj = plan[pn].setdefault(tile, {"size": n, "omit": [], "add": []})
            obj["omit"].append(int(m))
        for pn, tile in {(a, b) for a, b, _, _ in shell}:
            obj = plan[pn][tile]
            keys.add((pn, tile))
            a, b = p[[0, 2]], q[[0, 2]]
            for s, t, up in trims(a, b, cut):
                faces(
                    obj,
                    quad(a + s * (b - a), a + t * (b - a), ceiling if up else low, top),
                )

    def inner(tris, code):
        for p in tris:
            extra[f].append([*p, code])

    # Return faces of the reveal, including plinth and a continuous soffit.
    innerfaces = []
    polygons = polygon_parts(hole)
    for part in polygons:
        for triangle in sh.get_parts(sh.constrained_delaunay_triangles(part)):
            tri = [point(p, ceiling) for p in list(triangle.exterior.coords)[:3]]
            inner(tri, 0)
            innerfaces.extend(tri)
        for a, b in segments(part):
            line = sh.LineString([a, b])
            if line.length < 0.003:
                continue
            ext = line.interpolate(0.5, normalized=True).distance(poly.boundary) < 0.002
            if ext:
                # Narrow lintel below the spandrel, tucked under the wall.
                n = (np.array(b) - a) / line.length
                d = np.array([-n[1], n[0]]) * 0.19
                if not part.covers(sh.Point((np.array(a) + b) * 0.5 + d)):
                    d = -d
                inner(
                    [point(q, ceiling - 0.025) for q in [a, b, b + d, a, b + d, a + d]],
                    4,
                )
                continue
            innerfaces.extend(quad(a, b, low, ceiling))
            for y1, y2, code in [
                (low, ceiling - 4.65, 1),
                (ceiling - 4.65, ceiling - 4.53, 2),
                (ceiling - 4.53, ceiling - 0.42, 3),
                (ceiling - 0.42, ceiling - 0.34, 4),
                (ceiling - 0.34, ceiling, 1),
            ]:
                if y2 > y1:
                    inner(quad(a, b, y1, y2), code)
    # Only the cells hosting a cut wall need the new short returns.
    for pk, cell in keys:
        faces(plan[pk][cell], innerfaces)
    ident = index.get(polykey(poly))
    if j in (88,39,204):ident={88:579,39:573,204:7230}[j]
    if ident == None and f.startswith("blocks/"):
        # A facade may split a straight edge at a detail vertex.
        for i, row in enumerate(shells):
            if not poly.envelope.buffer(0.1).covers(sh.Point(row[:2])):
                continue
            if (
                poly.symmetric_difference(sh.Polygon(np.array(row).reshape(-1, 2))).area
                < 0.75
            ):
                ident = i
                break
    if ident in (579,573):
        # The accessible lot boundaries predate the offset shared shop wall.
        # Use the same lane cut on both sides of its original position.
        street_mask=sh.union_all([out[i][1] for i in (39,88,95)]).buffer(.32)
        street_mask=sh.union_all([street_mask,sh.Polygon([(-4182.42,1258.44),(-4174.69,1252.01),(-4175.915,1251.656),(-4178.555,1247.948)])])
        polygons=polygon_parts(street_mask)
    if ident != None:
        plan["solids"][str(ident)] = [
            ceiling,
            [
                np.array(q.buffer(0.04, join_style="mitre").exterior.coords)[:-1]
                .round(4)
                .ravel()
                .tolist()
                for q in polygons
            ],
        ]
    for a in ports:
        portals.append([j, *r[a, 1:5], ceiling, *r[a, 7:11], f])
    return "done"


done = []
for j, params in out.items():
    reason = build(j, *params)
    reasons[reason] += 1
    if reason == "done":
        done.append(j)
    if j in (384, 458, 431, 517, 512, 796, 797, 204):
        print("key", j, reason)
# Several shared party walls appear on both boundaries. Emit their union
# once, while the original index and UV frame are still intact.
for data in plan["mesh"].values():
    unique={}
    for row in data["facade"]:
        offset=row[0][1] if isinstance(row[0],list) else row[0]*6
        if offset in unique:
            prev=unique[offset]
            assert prev[:8]==row[:8]
            merged=[]
            for a,b in sorted(prev[8]+row[8]):
                if merged and a<=merged[-1][1]+.0001:merged[-1][1]=max(b,merged[-1][1])
                else:merged.append([a,b])
            prev[8]=merged
        else:unique[offset]=row
    data["facade"]=list(unique.values())

# Foyer infills consist of five paired quads each. These old recesses are
# replaced by the reveal on the far side of the lane. Keep every unrelated
# shop, body and roof on the same tile.
for k,groups in {
    "-8_3":[10],
    "-8_2":[670,680,1100,1110,1360,1370],
    "3_-9":[230,240,250],
    "-2_-3":[20,70],
    "6_-7":[90,150],
    "0_2":[80],
}.items():
    f=f"blocks/{k}.hkm"
    for name,v,ix in hkm(f[:-4]):
        if name=="foyer":
            plan["mesh"][f]["foyer"]=[[t,*v[ix[t,0]].tolist()] for t in groups]
            break
print(reasons, len(portals), len(plan["solids"]), len(plan["under"]))
for f, data in plan["mesh"].items():
    data["lining"] = encoded(extra[f])
for pn in ("walls", "ranges_walls"):
    for tile, data in plan[pn].items():
        data["add"] = encoded(data["add"])
        data["omit"] = sorted(data["omit"])
# Old opaque proxy walls must not occlude the newly visible street beyond.
vis = np.frombuffer(hkd("visibility"), "<f4").reshape(-1, 4, 3)
tree = sh.STRtree([out[j][1].buffer(0.25) for j in done])
pairs = tree.query(sh.linestrings(vis[:, :2, :][:, :, [0, 2]]), predicate="intersects")
for i in np.unique(pairs[0]):
    y = max(out[done[t]][2] for t in pairs[1, pairs[0] == i])
    if y > vis[i, :, 1].min():
        plan["occlusion"].append([int(i), float(y)])
raw = json.dumps(plan, separators=(",", ":")).encode()
(target / "street_passages.hkd").write_bytes(
    struct.pack("<I", len(raw)) + zlib.compress(raw, 9)
)
print(
    "manifest",
    len(raw),
    len(zlib.compress(raw, 9)),
    len(plan["mesh"]),
    len(plan["occlusion"]),
)
(target / "mouths.json").write_text(json.dumps(portals, separators=(",", ":")))


# The Lok Fu setback has two additional probes at the former walls.
for i in np.where(np.isin(r[:, 0], [163818, 165297]))[0]:
    portals.append([384, *r[i, 1:5], 60.0, *r[i, 7:11], "blocks/3_-9.hkm"])
# Six approach and exit lanes plus the bend beside the former fruit shop.
for i in np.where(np.isin(r[:, 0], podium_ids) & (r[:, 3] > 2.0))[0]:
    portals.append([689, *r[i, 1:5], 60.0, *r[i, 7:11], "territory/b1231.hkm"])
with (target / "street_mouths.csv").open("w", encoding="utf8", newline="") as f:
    f.write("case,x,z,span,y,ceiling,x0,z0,x1,z1,tile\n")
    for j, *rest in portals:
        f.write(
            str(j)
            + ","
            + ",".join(f"{v:.4f}" for v in rest[:-1])
            + ","
            + rest[-1]
            + "\n"
        )
