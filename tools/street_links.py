"""Restore surveyed missing carriageway and light rail strips in territory meshes.

The tuples are pairs of *row* indices from survey_street_ends. Both source
cross-sections stay in place. A segment is attached to the very same three
vertices at each end. Keep stations, water crossings and stacked decks separate.
"""

from pathlib import Path
import struct, zlib
import numpy as np
import shapely as sh
from build_pavement_grade import ground
from survey_street_ends import surfaces

# End -> start, in the UV direction of the imported strip.
LINKS = {
    (1231, "road"): [(7045, 8569), (1120, 6992)],  # Sha Tin, below the removed podium
    (839, "track"): [(768, 582), (111, 773)],  # Yuen Long
    (838, "track"): [(203, 351), (618, 204)],
    (960, "track"): [(62, 393), (392, 269), (261, 63), (166, 216)],  # Tuen Mun
}


def join(key, kind, source, levels):
    v, u, b, idx = source
    for start, stop in LINKS.get((key, kind), []):
        a, z = start * 3, stop * 3
        assert np.array_equal(b[a], b[z]) and np.allclose(
            u[a : a + 3, 0], u[z : z + 3, 0], atol=0.005
        )
        assert start in idx.max(1) // 3 and stop in idx.min(1) // 3
        assert start not in idx.min(1) // 3 and stop not in idx.max(1) // 3
        dist = np.linalg.norm(v[a + 1] - v[z + 1])
        assert 1.0 < dist < 51.0 and abs(v[z + 1, 1] - v[a + 1, 1]) < 0.16 * dist
        count = int(np.ceil(dist / 1.25))
        t = np.linspace(0, 1, count + 1)[1:-1, None, None]
        first = v[a : a + 3].astype(float)
        last = v[z : z + 3].astype(float)
        p = (first + t * (last - first)).reshape(-1, 3)
        p[:, 1] = ground(p, levels) + (0.080 if kind == "road" else 0.069)
        uv = np.tile(u[a : a + 3], (count - 1, 1))
        uv[:, 1] += np.repeat(t.ravel() * dist, 3)
        base = len(v)
        v = np.vstack((v, p.astype("<f4")))
        u = np.vstack((u, uv))
        b = np.vstack((b, np.tile(b[a : a + 3], (count - 1, 1))))
        spans = np.r_[a, np.arange(base, len(v), 3), z]
        left, right = spans[:-1], spans[1:]
        new = np.stack(
            (
                left,
                right,
                left + 1,
                left + 1,
                right,
                right + 1,
                left + 1,
                right + 1,
                left + 2,
                left + 2,
                right + 1,
                right + 2,
            ),
            axis=1,
        )
        idx = np.vstack((idx, new.reshape(-1, 3).astype("<i4")))
    return v, u, b, idx


def heights(tris, xy):
    # Each intersection polygon is convex. The worst height difference
    # of two affine triangle planes occurs on one of its vertices.
    p = tris[:, 0]
    n = np.cross(tris[:, 1] - p, tris[:, 2] - p)
    return p[:, 1] - ((xy - p[:, [0, 2]]) * n[:, [0, 2]]).sum(1) / n[:, 1]


def seat(track, road):
    v, u, b, idx = track
    r = road[0][road[-1]].astype(float)
    t = v[idx].astype(float)
    rp = sh.polygons(r[:, :, [0, 2]])
    tp = sh.polygons(t[:, :, [0, 2]])
    i, j = sh.STRtree(rp).query(tp, predicate="intersects")
    valid = (t[i, :, 1].min(1) < r[j, :, 1].max(1) + 0.25) & (
        r[j, :, 1].min(1) < t[i, :, 1].max(1) + 0.25
    )
    i, j = i[valid], j[valid]
    shape = sh.intersection(tp[i], rp[j])
    xy, owner = sh.get_coordinates(shape, return_index=True)
    i, j = i[owner], j[owner]
    with np.errstate(divide="ignore", invalid="ignore"):
        delta = heights(r[j], xy) - heights(t[i], xy)
    # Exclude multi-level geometry and long bridge approaches.
    ok = np.isfinite(delta) & (delta > -0.20) & (delta < 0.17)
    lift = np.zeros(len(t))
    np.maximum.at(lift, i[ok], delta[ok] + 0.009)
    rise = np.zeros(len(v))
    np.maximum.at(rise, idx, lift[:, None])
    # Adjacent ways can have duplicate ends with slightly different heights.
    _, group = np.unique(v[:, [0, 2]], axis=0, return_inverse=True)
    group = group.reshape(-1)
    high = np.full(len(v), -np.inf)
    np.maximum.at(high, group, v[:, 1] + rise)
    low = np.full(len(v), np.inf)
    np.minimum.at(low, group, v[:, 1])
    dy = np.where((high - low)[group] < 0.205, high[group] - v[:, 1], rise)
    v[:, 1] += dy
    return v, u, b, idx


def encode(out, records):
    # Count-guarded patches for the original vertex streams. Existing road
    # vertices are corrected by the generic pavement survey, not duplicated.
    body = bytearray()
    for (k, kind), (data, nv, nf) in records.items():
        v, u, b, idx = data
        body.extend(
            struct.pack(
                "<IIIIII",
                k,
                int(kind == "track"),
                nv,
                nf * 3,
                len(v) - nv,
                (len(idx) - nf) * 3,
            )
        )
        if kind == "track":
            body.extend(v[:nv, 1].astype("<f4").tobytes())
        for chunk in (v[nv:], u[nv:], b[nv:]):
            body.extend(chunk.astype("<f4").tobytes())
        body.extend(idx[nf:].astype("<i4").tobytes())
    (out / "street_links.hkd").write_bytes(
        struct.pack("<I", len(body)) + zlib.compress(body, 9)
    )


def build(world, out):
    levels = np.frombuffer(
        zlib.decompress((world / "altitudes.hkd").read_bytes()[4:]), "<u2"
    ).reshape(4177, 6049)
    records = {}
    rails = {}
    for k in sorted({tile for tile, kind in LINKS}):
        raw = {
            n: (v.copy(), uv, meta, idx)
            for n, v, _, uv, meta, idx in surfaces(world / "territory" / f"d{k}.hkm")
        }
        for kind in ("road", "track"):
            if (k, kind) not in LINKS:
                continue
            mesh = raw[kind]
            data = join(k, kind, mesh, levels)
            if kind == "track":
                data = seat(data, raw["road"])
                rails[k] = data[0][data[-1]]
            records[k, kind] = (data, len(mesh[0]), len(mesh[-1]))
    encode(out, records)
    return records, rails
