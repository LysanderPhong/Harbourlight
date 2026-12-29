"""Locate roadside objects on suburban HK02 vehicle and rail surfaces.
Run with Python 3.10+, shapely >= 2.1, numpy, scipy; no Python dependency at runtime.
"""

import argparse
import json
import struct
import zlib
from collections import Counter, defaultdict
from pathlib import Path

import numpy as np
import shapely as sh
from build_pavement_grade import ground
from street_links import LINKS, join, seat
from survey_street_ends import surfaces


def loads(path):
    return json.loads(zlib.decompress(path.read_bytes()[4:]))


def hkm(src, levels=None):
    if levels is not None and src.stem.startswith("d"):
        tile = int(src.stem[1:])
        if any(t == tile for t, _ in LINKS):
            raw = {k: (v.copy(), u, b, f) for k, v, _, u, b, f in surfaces(src)}
            for k, m in raw.items():
                if (tile, k) in LINKS:
                    m = join(tile, k, m, levels)
                    if k == "track":
                        m = seat(m, raw["road"])
                yield k, m[0], m[-1]
            return
    buf = zlib.decompress(src.read_bytes()[8:])
    i = 4
    for _ in range(struct.unpack_from("<I", buf)[0]):
        (n,) = struct.unpack_from("<I", buf, i)
        i += 4
        key = buf[i : i + n].decode()
        i += n
        n, k = struct.unpack_from("<II", buf, i)
        i += 8
        xyz = np.frombuffer(buf, "<f4", 3 * n, i).reshape(-1, 3)
        i += n * 44
        f = np.frombuffer(buf, "<i4", k, i).reshape(-1, 3)
        i += k * 4
        yield key, xyz, f


def sources(world):
    rows = []
    # Half-extents of roadside solids; only the pole has a hard bearing
    # at ground level for road signs and lanterns.
    box = {
        "signal": (0.16, 0.16),
        "signal2": (0.16, 0.16),
        "lamp": (0.195, 0.195),
        "lantern": (0.14, 0.14),
        "bench": (0.94, 0.245),
        "litter": (0.28, 0.27),
        "hydrant": (0.24, 0.18),
        "plane0": (0.25, 0.25),
        "plane1": (0.22, 0.22),
        "palm": (0.22, 0.22),
        "shrub": (0.23, 0.23),
        "busstop": (2.29, 0.97),
        "auto": (0.28, 0.27),
    }
    for pack in [
        "range_street",
        "district_props",
        "garden_props",
        "parks_props",
        "terraces",
        "street",
    ]:
        for cell, items in loads(world / (pack + ".hkd")).items():
            for key, entries in items.items():
                pole = key.startswith(("blade", "way"))
                if key not in box and not pole and key != "railing":
                    continue
                for r in entries:
                    x, z, a, s = r[:4]
                    if -6240 <= x <= 8100 and -4596 <= z <= 3192:
                        continue
                    width, depth = (
                        (s * 0.5, 0.08)
                        if key == "railing"
                        else box.get(key, (0.195, 0.195))
                    )
                    if key in ("plane0", "plane1", "palm", "shrub"):
                        width *= s
                        depth *= s
                    rows.append([cell, key, x, z, a, width, depth, pack])
                    if key in ("plane0", "plane1", "palm"):
                        rows.append([cell, "well", x, z, a, 0.704 * s, 0.704 * s, pack])
                    if key == "lamp":
                        # Extra litter bin/hydrant placement in Scenery.load_cell.
                        x2, z2 = np.float32([x, z]) + np.float32(
                            [np.cos(a), -np.sin(a)]
                        ) * np.float32(0.841)
                        rows.append(
                            [cell, "auto", float(x2), float(z2), a, 0.28, 0.27, pack]
                        )
    return rows


def rectangles(points, angle, w, d):
    a = np.c_[np.cos(angle), -np.sin(angle)] * np.asarray(w)[:, None]
    b = np.c_[np.sin(angle), np.cos(angle)] * np.asarray(d)[:, None]
    return sh.polygons(
        np.stack(
            [points - a - b, points + a - b, points + a + b, points - a + b], axis=1
        )
    )


def footprints(pts, a, w, d, kinds):
    shapes = rectangles(pts, a, w, d)
    stop = np.flatnonzero(np.array(kinds) == "busstop")
    # The aisle beneath the shelter roof is open. The stop sign itself
    # projects past the roof at the right end.
    if len(stop):
        p = pts[stop]
        r = a[stop]
        dx = np.c_[np.cos(r), -np.sin(r)]
        dz = np.c_[np.sin(r), np.cos(r)]

        def block(x, z, u, v):
            return rectangles(
                p + dx * x + dz * z, r, np.full(len(stop), u), np.full(len(stop), v)
            )

        shapes[stop] = sh.union(
            block(0.0, 0.08, 2.302, 0.999), block(2.66, 0.61, 0.33, 0.16)
        )
    return shapes


def sweep(world, rows, levels):
    data = np.array([r[2:7] for r in rows])
    pts = data[:, :2]
    y = ground(np.c_[pts[:, 0], np.zeros(len(pts)), pts[:, 1]], levels) + 0.079
    shapes = footprints(pts, *data[:, 2:].T, [r[1] for r in rows])
    tree = sh.STRtree(shapes)
    hits = {"road": set(), "track": set()}
    centers = defaultdict(set)
    tiles = set()
    for path in sorted((world / "territory").glob("d*.hkm")):
        for name, v, f in hkm(path, levels):
            if name not in hits:
                continue
            bounds = sh.box(*v[:, ::2].min(0), *v[:, ::2].max(0))
            js = tree.query(bounds)
            if not len(js):
                continue
            xz = v[:, ::2]
            polys = sh.polygons(xz[f])
            it, ib = tree.query(polys, predicate="intersects")
            if not len(ib):
                continue
            tri = v[f[it]]
            mask = (tri[:, :, 1].max(1) > y[ib] - 0.65) & (
                tri[:, :, 1].min(1) < y[ib] + 0.65
            )
            hits[name].update(ib[mask])
            inside = sh.intersects_xy(polys[it], pts[ib, 0], pts[ib, 1])
            centers[name].update(ib[mask & inside])
            if mask.any():
                tiles.add(path.stem)
    return hits, centers, tiles


def shell_beds(world, rows):
    buf = zlib.decompress((world / "district_shell.hkd").read_bytes()[4:])
    i = 0
    owners = [
        j
        for j, r in enumerate(rows)
        if r[-1] == "district_props" and r[1] in ("plane0", "plane1", "palm")
    ]
    centers = np.array([rows[i][2:4] for i in owners])
    tree = sh.STRtree(sh.points(centers))
    bins = defaultdict(list)
    while i < len(buf):
        x, z, n = struct.unpack_from("<hhI", buf, i)
        i += 8
        p = np.frombuffer(buf, "<f4", n // 4, i).reshape(-1, 3, 3)
        keep = np.flatnonzero(np.abs(np.ptp(p[:, :, 1], axis=1) - 1.435) < 0.005)
        if len(keep):
            near = tree.nearest(sh.points(p[keep].mean(1)[:, ::2]))
            for ix, k in zip(keep, near):
                bins[owners[k]].append([x, z, int(ix), p[ix]])
        i += n
    return bins


def beds_geometry(rows, bins):
    for j, values in bins.items():
        u = np.unique(np.vstack([r[3][:, ::2] for r in values]), axis=0)
        assert len(u) == 4
        delta = u[1:] - u[0]
        a = delta[np.argsort(np.linalg.norm(delta, axis=1))[1]]
        rows[j][4:7] = [
            float(np.arctan2(-a[1], a[0])),
            float(np.linalg.norm(a) * 0.5),
            0.739,
        ]


def heights(pts, levels):
    return ground(np.c_[pts[:, 0], np.zeros(len(pts)), pts[:, 1]], levels)


def get_obstacles(world, pts, levels):
    # Keep all neighbouring triangles (including those across sector edges)
    # within the relocation envelope. Check both road and rail beds.
    search = sh.STRtree(sh.points(pts))
    layers = defaultdict(list)
    for path in sorted((world / "territory").glob("[dbv]*.hkm")):
        if path.stem[0] not in "dbv":
            continue
        for name, v, f in hkm(path, levels):
            roof = path.stem[0] == "b" and name == "roof"
            shop = path.stem[0] == "v" and name in ("stone", "plaster")
            if name not in ("road", "track") and not roof and not shop:
                continue
            bounds = sh.box(*(v[:, ::2].min(0) - 20), *(v[:, ::2].max(0) + 20))
            if not len(search.query(bounds)):
                continue
            mid = v[:, ::2][f].mean(1)
            use = search.query(
                sh.points(mid), predicate="dwithin", distance=90.0 if roof else 24.0
            )[0]
            if not len(use):
                continue
            tri = v[f[np.unique(use)]]
            if shop:
                # Free-standing planters themselves are movable.
                tri = tri[np.ptp(tri[:, :, 1], axis=1) > 1.6]
            if not len(tri):
                continue
            key = "building" if roof or shop else name
            layers[key].append(tri)
    out = {}
    for name, data in layers.items():
        tri = np.concatenate(data)
        out[name] = (
            sh.STRtree(sh.polygons(tri[:, :, [0, 2]])),
            tri[:, :, 1].min(1),
            tri[:, :, 1].max(1),
        )
    return out


def locate(world, rows, levels, coast, bins, hits):
    bad = hits["road"] | hits["track"]
    obs = get_obstacles(world, np.array([rows[i][2:4] for i in sorted(bad)]), levels)
    raw = np.array([r[2:7] for r in rows])
    owned = defaultdict(list)
    tree = sh.STRtree(sh.points(raw[:, :2]))
    for i in bins:
        for j in tree.query(sh.Point(raw[i, :2]), predicate="dwithin", distance=0.8):
            if rows[j][1] == "shrub":
                owned[i].append(j)
                bad.discard(j)
    frame = sh.STRtree(rectangles(raw[:, :2], *raw[:, 2:].T))
    accepted = defaultdict(list)

    def cell(p):
        return tuple(np.floor(p / 12.0).astype(int))

    # Use local axes so overhanging awnings can move a little toward the
    # pavement without losing their alignment with the street.
    shifts = np.array(
        [
            [0, 0],
            *[
                v
                for r in (
                    0.2,
                    0.38,
                    0.62,
                    0.9,
                    1.27,
                    1.77,
                    2.37,
                    3.2,
                    4.25,
                    5.25,
                    6.5,
                    8.0,
                    9.5,
                    11.0,
                    12.5,
                )
                for v in [
                    (np.cos(a) * r, np.sin(a) * r) for a in np.arange(16) * np.pi / 8
                ]
            ],
        ]
    )
    result = {}
    for i in sorted(
        bad,
        key=lambda k: (
            k not in bins,
            rows[k][1] != "signal",
            rows[k][1] != "busstop",
            int(k),
        ),
    ):
        _cell_key, kind, _x, _z, a, w, d, _pack = rows[i]
        if kind in ("auto", "well"):
            continue
        p = raw[i, :2]
        basis = np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]])
        offsets = shifts @ basis
        distance = np.linalg.norm(offsets, axis=1)
        # Keep adjacent objects in reach of their previous anchors.
        limit = (
            12.51
            if kind in ("signal", "signal2")
            else 9.51
            if kind == "busstop"
            else 7.0
            if i in bins
            else 5.26
        )
        # A handful of interchanges have a wide service apron or a steep
        # bank; sample these at finer intervals across the nearest verge.
        wide = tuple(p) in {
            (-6127.55, -8631.69),
            (-6102.0, -8646.68),
            (-2597.23, -4749.29),
            (-2617.69, -4757.68),
            (-3030.4, -4649.18),
            (-3007.86, -4644.36),
            (-6102.12, -8153.27),
        }
        if wide:
            grid = np.stack(np.mgrid[-15:15.2:0.45, -15:15.2:0.45], axis=-1).reshape(
                -1, 2
            )
            candidates = np.round(
                p + np.vstack(([0.0, 0.0], grid[np.linalg.norm(grid, axis=1) < 15.0])),
                3,
            )
        else:
            candidates = np.round(p + offsets[distance < limit], 3)
        cw = np.full(len(candidates), w)
        cd = np.full(len(candidates), d)
        ca = np.full(len(candidates), a)
        if i in bins:
            # The long side originally sometimes lay across the kerb.
            # Try both longitudinal and transverse alignments on a slimmer bed.
            candidates = np.tile(candidates, (3, 1))
            cw = np.r_[cw, cw * 0.76, cw * 0.76]
            cd = np.r_[cd, cd * 0.73, cd * 0.73]
            ca = np.r_[ca, ca, ca + np.pi / 2]
        h = heights(candidates, levels)
        good = np.abs(h - h[0]) < (2.0 if wide else 0.45)
        # Reject water, uneven corners, and positions in buildings or other
        # fixtures. Buildings use the full XZ roof footprint.
        coast_x, coast_z = (
            np.rint((candidates + [37440.0, 31680.0]) / 3.0).astype(int).T
        )
        good &= (coast[(coast_x >> 3) + coast_z * 3025] & (1 << (coast_x & 7))) != 0
        shapes = footprints(candidates, ca, cw, cd, [kind] * len(candidates))
        # At narrow verges keep a full-height bus flag and display in
        # preference to a full 4.6 m shelter intruding into traffic.
        if kind == "busstop":
            candidates = np.tile(candidates, (2, 1))
            ca = np.tile(ca, 2)
            cw = np.r_[cw, np.full(len(cw), 0.33)]
            cd = np.r_[cd, np.full(len(cd), 0.16)]
            h = np.tile(h, 2)
            good = np.tile(good, 2)
            shapes = np.r_[shapes, rectangles(candidates, ca, cw, cd)[len(shapes) :]]

        for name, (obj, lo, hi) in obs.items():
            margin = 0.46 if name == "track" else 0.12
            ia, ib = obj.query(shapes, predicate="dwithin", distance=margin)
            if name != "building":
                test = (lo[ib] < h[ia] + 0.75) & (hi[ib] > h[ia] - 0.6)
                ia = ia[test]
            good[ia] = False
        ia, ib = frame.query(shapes, predicate="dwithin", distance=0.11)
        omit = [i, *owned[i]]
        if kind in ("lamp", "plane0", "plane1", "palm"):
            omit.append(i + 1)
        good[ia[~np.isin(ib, omit)]] = False
        cx, cz = cell(p)
        neighbours = [
            item
            for u in range(cx - 2, cx + 3)
            for v in range(cz - 2, cz + 3)
            for item in accepted[u, v]
        ]
        penalty = (
            np.linalg.norm(candidates - p, axis=1)
            + np.abs(h - h[0]) * 2.0
            + (cw < w) * 0.32
        )
        if kind == "busstop":
            penalty += np.abs((candidates - p) @ basis[0]) * 0.45 + (cw < w) * 9.0
        if i in bins:
            penalty += np.abs(ca - a) * 0.04
        if kind == "signal":
            penalty += np.abs((candidates - p) @ basis[0]) * 0.1
        if kind == "busstop" or i in bins or kind == "bench":
            corners = sh.get_coordinates(rectangles(candidates, ca, cw, cd)).reshape(
                -1, 5, 2
            )[:, :4]
            variation = np.max(
                np.abs(
                    heights(corners.reshape(-1, 2), levels).reshape(-1, 4) - h[:, None]
                ),
                axis=1,
            )
            good &= variation < (0.27 if kind == "busstop" else 0.18)
            penalty += variation * 2.0
        for j in np.argsort(penalty, kind="stable"):
            if not good[j]:
                continue
            if neighbours and sh.dwithin(shapes[j], neighbours, 0.16).any():
                continue
            accepted[cell(candidates[j])].append(shapes[j])
            result[i] = [*candidates[j], ca[j], cw[j], cd[j], float(h[j] - h[0])]
            break
        else:
            result[i] = None
    for i, li in owned.items():
        if i not in result:
            continue
        for j in li:
            if not result[i]:
                result[j] = None
                continue
            q = raw[j, :2] - raw[i, :2]
            if result[i][2] != raw[i, 2]:
                q = np.array([q[1], -q[0]])
            result[j] = [*(result[i][:2] + q * 0.66), *raw[j, 2:], result[i][-1]]
    return result


def inspect_beds(rows, bins, result, world):
    visits = defaultdict(dict)
    counts = defaultdict(dict)
    for path in sorted((world / "territory").glob("v*.hkm")):
        tile = path.stem
        for name, xyz, f in hkm(path):
            if name not in ("stone", "plaster", "solid"):
                continue
            for j, bb in bins.items():
                if j not in result:
                    continue
                _, _, x, z, a, w, d, _ = rows[j]
                if not np.all(
                    (xyz[:, ::2].min(0) < [x + 3, z + 3])
                    & (xyz[:, ::2].max(0) > [x - 3, z - 3])
                ):
                    continue
                v = (xyz[:, ::2] - [x, z]) @ np.array(
                    [[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]]
                )
                y0 = bb[0][3][:, 1].min() + 0.9
                active = (
                    (abs(v[:, 0]) < w + 0.02)
                    & (abs(v[:, 1]) < d + 0.13)
                    & (xyz[:, 1] < y0 + 0.98)
                    & (xyz[:, 1] > y0 - 0.85)
                )
                sel = active[f].all(1)
                vert = np.unique(f[sel])
                if not len(vert):
                    continue
                counts[j][name] = len(vert)
                assert not len(np.intersect1d(f[~sel], vert))
                visits[(tile, name)][j] = vert
    return visits, counts


def spans(ids):
    split = np.split(ids, np.flatnonzero(np.diff(ids) != 1) + 1)
    return [[int(part[0]), len(part)] for part in split]


def export(world, dest, rows, bins, hits, result):
    # Offsets apply to the actual zone records. StopLife uses those same
    # records for waiting passengers. Never move a controlled signal or
    # printed route index independently of its metadata.
    fixed = {
        (round(r[0], 2), round(r[1], 2))
        for r in loads(world / "signals.hkd")["posts"] + loads(world / "stoptext.hkd")
    }
    patches = defaultdict(lambda: defaultdict(list))
    changed = 0
    bad = hits["road"] | hits["track"]
    final = []
    for j, (cell, key, x, z, a, w, d, pack) in enumerate(rows):
        if key in ("auto", "well"):
            continue
        keep_clear = key in ("lamp", "plane0", "plane1", "palm") and (
            j in result or j + 1 in bad
        )
        if j not in result and not keep_clear:
            continue
        if key in ("signal", "signal2", "busstop"):
            assert (round(x, 2), round(z, 2)) not in fixed
        q = result.get(j, [x, z, a, w, d])
        # The narrow gap between the two junction strips is asphalted.
        # Stand this post on the paved island beside the southern rail.
        if key == "signal" and (x, z) == (-14143.8, -16621.21):
            q = [-14150.998, -16607.821, a, w, d]
        patch = [x, z]
        if q:
            patch.extend([*q[:2], keep_clear])
            compact = key == "busstop" and q[3] < 1.0
            if compact:
                patch.append("flag")
            final.append([cell, "flag" if compact else key, *q[:5], pack])
        patches[cell][key].append(patch)
        changed += 1
    visits, counts = inspect_beds(rows, bins, result, world)
    shell = defaultdict(list)
    render = defaultdict(dict)
    specs = {}
    for j in sorted(set(bins) & set(result)):
        assert counts[j] == {"plaster": 24, "solid": 336, "stone": 24}
        x, z, a, w, d = rows[j][2:7]
        q = result[j]
        specs[str(j)] = (
            [x, z, a, q[0], q[1], q[2], q[3] / w, q[4] / d, q[5]] if q else []
        )
        by_cell = defaultdict(list)
        for u, v, ix, t in bins[j]:
            by_cell[u, v].append(ix)
        for (u, v), tri in by_cell.items():
            shell[f"{u},{v}"].append([str(j), sorted(tri)])
    for (tile, name), mapping in visits.items():
        render[tile][name] = [[str(j), spans(vert)] for j, vert in mapping.items()]
    print(
        "zone patches",
        changed,
        "beds",
        len(specs),
        "visual tiles",
        len(render),
        "collision cells",
        len(shell),
    )
    payload = json.dumps(
        {"patches": patches, "shell": shell, "render": render, "specs": specs},
        separators=(",", ":"),
    ).encode()
    dest.write_bytes(struct.pack("<I", len(payload)) + zlib.compress(payload, 9))
    return final


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("world", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    world = args.world
    levels = np.frombuffer(
        zlib.decompress((world / "altitudes.hkd").read_bytes()[4:]), "<u2"
    ).reshape(4177, 6049)
    coast = np.frombuffer(
        zlib.decompress((world / "coast.hkd").read_bytes()[4:]), np.uint8
    )
    rows = sources(world)
    bins = shell_beds(world, rows)
    beds_geometry(rows, bins)
    hits, centers, tiles = sweep(world, rows, levels)
    result = locate(world, rows, levels, coast, bins, hits)
    print(
        "anchors including conditional attachments",
        len(rows),
        "road/track hits",
        len(hits["road"]),
        len(hits["track"]),
        "unique",
        len(hits["road"] | hits["track"]),
    )
    print(
        "centre hits",
        len(centers["road"] | centers["track"]),
        "sectors with hits",
        len(tiles),
    )
    print(
        "compact bus flags",
        sum(1 for i, v in result.items() if rows[i][1] == "busstop" and v and v[3] < 1),
    )
    print("moved", Counter(rows[i][1] for i in result if result[i]))
    print(
        "unplaced decorative assets",
        Counter(rows[i][1] for i in result if not result[i]),
    )
    final = export(world, args.output, rows, bins, hits, result)
    check, _, _ = sweep(world, final, levels)
    print(
        "rechecked",
        len(final),
        "remaining contacts",
        len(check["road"] | check["track"]),
    )
    assert not (check["road"] | check["track"])


if __name__ == "__main__":
    main()
