"""Bake road-edge cell ribbons and lane crossing coverage for imported HK02 territory meshes. Requires numpy and shapely 2.1+."""

import argparse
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


def uvhkm(name):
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
        values = []
        for stride in (3, 3, 2, 2):
            values.append(np.frombuffer(b, "<f4", v * stride, p).reshape(v, stride))
            p += v * stride * 4
        p += 4 * v
        ids = np.frombuffer(b, "<i4", f, p).reshape(-1, 3)
        p += f * 4
        yield name, *values, ids


import shapely as sh, time
from functools import lru_cache
import street_links

links, rails = street_links.build(world, target)


@lru_cache(maxsize=18)
def road(key):
    if (key, "road") in links:
        return links[key, "road"][0]
    path = "territory/d" + str(key)
    if not (world / (path + ".hkm")).exists():
        return
    for n, v, norm, u, b, ids in uvhkm(path):
        if n == "road":
            return v, u, b, ids


def group(key):
    mesh = road(key)
    if mesh is None:
        return
    v, u, b, ids = mesh
    left = np.where(
        abs(u[:, 0]) < 0.005, -1, np.where(abs(u[:, 0] - b[:, 0]) < 0.005, 1, 0)
    )
    i, j, k = np.vstack((ids, ids[:, [1, 2, 0]], ids[:, [2, 0, 1]])).T
    ok = (left[i] != 0) & (left[i] == left[j]) & (b[i, 0] >= 4.45) & (v[i, 1] < 216)
    i, j, k = i[ok], j[ok], k[ok]
    if not len(i):
        return
    a = v[i]
    z = v[j]
    vec = z[:, [0, 2]] - a[:, [0, 2]]
    length = np.linalg.norm(vec, axis=1)
    normal = vec[:, ::-1] * [1, -1] / np.maximum(length[:, None], 0.0001)
    normal[((v[k][:, [0, 2]] - a[:, [0, 2]]) * normal).sum(1) > 0] *= -1
    active = (
        (length > 0.22) & (length < 7.0) & (abs(a[:, 1] - z[:, 1]) < 0.245 * length)
    )
    # Exclude streets inside existing airport projects and the original kerb field.
    x, _, y = (0.5 * (a + z)).T
    active &= ~((x < -20500) & (x > -29100) & (y > -4800) & (y < -550))
    active &= ~((x > -6238) & (x < 8095) & (y > -4591) & (y < 3190))
    if not active.any():
        return
    a, z, normal, vec = a[active], z[active], normal[active], vec[active]
    out = []
    low = a.min(0) - 9
    high = a.max(0) + 9
    for delta in [0, 1, -1, 62, -62, 63, -63, 64, -64]:
        other = road(key + delta)
        if other is None:
            continue
        v, _, _, ix = other
        x, _, y = v.T
        within = (x >= low[0]) & (y >= low[2]) & (x <= high[0]) & (y <= high[2])
        if within.any():
            out.append(v[ix[within[ix].any(1)]])
    if key in rails:
        out.append(rails[key])
    tris = np.vstack(out)
    # Outside edge must be clear on its full length. A different deck above
    # or below the verge is not an intersecting street.
    tree = sh.STRtree(sh.polygons(tris[:, :, [0, 2]]))
    end1 = a[:, [0, 2]] + normal * 0.31 + vec * 0.035
    end2 = z[:, [0, 2]] + normal * 0.31 - vec * 0.035
    ia, ib = tree.query(
        sh.linestrings(np.stack((end1, end2), 1)), predicate="intersects"
    )
    keep = np.ones(len(a), bool)
    ground = (a[ia, 1] + z[ia, 1]) * 0.5
    keep[
        ia[
            (tris[ib, :, 1].min(1) < ground + 0.55)
            & (tris[ib, :, 1].max(1) > ground - 0.55)
        ]
    ] = False
    return np.c_[a[keep], z[keep], normal[keep]].astype("<f4")


def main():
    t = time.time()
    edges = []
    for f in sorted((world / "territory").glob("d*.hkm")):
        g = group(int(f.stem[1:]))
        if g is not None:
            edges.append(g)
    edges = np.vstack(edges)
    print(
        "total",
        len(edges),
        np.linalg.norm(edges[:, 3:6] - edges[:, :3], axis=1).sum(),
        time.time() - t,
    )
    np.save(target / "kerbs.npy", edges)


if __name__ == "__main__":
    main()

from pathlib import Path

d = np.load(target / "kerbs.npy")
# Only combine matching ends; keep multi-level streets independent.
p = d[:, :6].reshape(-1, 3).astype("d")
x, y, z = p.T
key = (np.round(x * 100).astype("i8") << 24) + np.round(z * 100).astype("i8")
uq, inv, n = np.unique(key, return_inverse=True, return_counts=True)
normal = d[:, 6:8].repeat(2, 0)
sy = np.bincount(inv, weights=y) / n
a = np.column_stack([np.bincount(inv, weights=w) / n for w in normal.T])
same = (
    (abs(y - sy[inv]) < 0.065)
    & (n[inv] == 2)
    & (np.linalg.norm(a[inv] - normal, axis=1) < 0.55)
)
p[same, 1] = sy[inv[same]]
normal[same] = a[inv[same]]
normal /= np.maximum(0.73, np.sum(normal**2, axis=1))[:, None]
# Drop ends to street level at intersections and pedestrian ramps.
h = np.where(same, 0.098, 0.006)
RAMPS = [
    (-23587.45, 707.42, 0.693, 6.70),
    (-14089.81, -16751.16, -0.144, 6.70),
    (-14044.75, -16716.93, 0.863, 6.70),
    (1797.8, -9637.0, 0.928, 22.68),
    (1753.41, -9454.0, 1.388, 9.88),
    (-20276.246, -10985.70, -1.814731, 6.70),
]
for cx, cz, angle, width in RAMPS:
    dx, dz = x - cx, z - cz
    along = abs(dx * np.sin(angle) + dz * np.cos(angle))
    lateral = abs(dx * np.cos(angle) - dz * np.sin(angle))
    h[(lateral < 3.35) & (along < width * 0.5 + 1.5)] = 0.004
active = h.reshape(-1, 2).max(1) > 0.01
# KTA overrides a few old ground strips outside the central survey.
ax, az = d[:, 0] - 2260, d[:, 2] + 3450
s, t = 0.720833 * ax + 0.693109 * az, -0.693109 * ax + 0.720833 * az
active &= ~((s > -620) & (s < 3550) & (t > -752) & (t < 320))
ids = np.where(active)[0]
tile = np.floor((d[ids][:, [0, 2]] + d[ids][:, [3, 5]]) / 360).astype("i4")
key = tile[:, 0] * 4096 + tile[:, 1]
order = np.argsort(key, kind="stable")
ids = ids[order]
chunks = np.split(ids, np.where(np.diff(key[order]))[0] + 1)
index = bytearray()
blobs = bytearray()
# Four corners at each end, inset into the edge by 22 mm, 20 cm top.
for ii in chunks:
    j = (ii[:, None] * 2 + np.arange(2)[None, :]).ravel()
    x, z = np.floor((d[ii[0], [0, 2]] + d[ii[0], [3, 5]]) / 360).astype(int)
    pos = p[j].copy()
    dirs = np.column_stack((normal[j, 0], np.zeros(len(j)), normal[j, 1]))
    pos[:, 0] -= x * 180
    pos[:, 2] -= z * 180
    top = h[j, None] * np.array([0, 1, 0])
    front = pos - 0.022 * dirs
    back = pos + 0.178 * dirs
    down = np.array([0, -0.178, 0])
    vertices = np.stack([front + down, front + top, back + top, back + down], axis=1)
    # Absolute positions maintain continuous world-space stone UVs.
    vertices += np.array([x * 180, 0, z * 180])
    raw = vertices.astype("<f4").tobytes()
    b = zlib.compress(raw, 6)
    index.extend(struct.pack("<hhIII", x, z, len(blobs), len(b), len(ii)))
    blobs.extend(b)
with open(target / "street_kerbs.hkd", "wb") as f:
    f.write(struct.pack("<I", len(chunks)))
    f.write(index)
    f.write(blobs)
print(
    "cells",
    len(chunks),
    "edges",
    len(ids),
    "size",
    len(blobs),
    "length",
    np.linalg.norm(d[ids, 3:6] - d[ids, :3], axis=1).sum(),
)


RAMPS = [
    (-23587.45, 707.42, 0.693, 6.70),
    (-14089.81, -16751.16, -0.144, 6.70),
    (-14044.75, -16716.93, 0.863, 6.70),
    (1797.8, -9637.0, 0.928, 22.68),
    (1753.41, -9454.0, 1.388, 9.88),
    (-20276.246, -10985.70, -1.814731, 6.70),
]


def lanes(key):
    v, u, b, ids = road(key)
    p = v[1::3].astype("d")
    a = v[::3] - v[2::3]
    axis = a[:, [0, 2]]
    axis = axis / np.maximum(0.00001, np.linalg.norm(axis, axis=1, keepdims=True))
    mask = np.ones(len(p), bool)
    low = p.min(0) - 14
    high = p.max(0) + 14
    # Probe almost the entire cross-section. A narrow centre probe missed
    # overlapping left turns and merging slip lanes on broad divided roads.
    half = np.maximum(0.6, 0.5 * b[1::3, :1] - 0.28)
    probes = sh.linestrings(
        np.stack((p[:, [0, 2]] + axis * half, p[:, [0, 2]] - axis * half), axis=1)
    )
    if key in rails:
        tri = rails[key]
        tree = sh.STRtree(sh.polygons(tri[:, :, [0, 2]]))
        i, j = tree.query(probes, predicate="intersects")
        mask[
            i[
                (tri[j, :, 1].min(1) < p[i, 1] + 0.24)
                & (tri[j, :, 1].max(1) > p[i, 1] - 0.24)
            ]
        ] = False
    for delta in (0, -1, 1, -62, 62, -63, 63, -64, 64):
        other = road(key + delta)
        if other is None:
            continue
        verts, _, _, faces = other
        x, _, z = verts.T
        near = (x >= low[0]) & (x <= high[0]) & (z >= low[2]) & (z <= high[2])
        if not near.any():
            continue
        faces = faces[near[faces].any(1)]
        tri = verts[faces]
        tree = sh.STRtree(sh.polygons(tri[:, :, [0, 2]]))
        i, j = tree.query(probes, predicate="intersects")
        row = (faces[j, 0] // 3) * 3
        heading = (verts[row] - verts[row + 2])[:, [0, 2]]
        dp = np.abs(np.sum(axis[i] * heading, 1))
        crossing = dp < 0.963 * np.linalg.norm(heading, axis=1)
        if delta == 0:
            # The two adjoining faces of the same strip are not a junction.
            crossing &= np.all(faces[j] // 3 != i[:, None], axis=1)
        level = (tri[j, :, 1].min(1) < p[i, 1] + 0.17) & (
            tri[j, :, 1].max(1) > p[i, 1] - 0.17
        )
        mask[i[crossing & level]] = False
    for cx, cz, angle, width in RAMPS:
        dx, dz = p[:, 0] - cx, p[:, 2] - cz
        across = abs(dx * np.sin(angle) + dz * np.cos(angle))
        along = abs(dx * np.cos(angle) - dz * np.sin(angle))
        mask[(along < 3.4) & (across < width * 0.5 + 2)] = False
    # Keep coincident row ends at the same opacity across source way splits.
    if mask.all():
        return
    xy = np.round(p * 12).astype("<i4")
    _, idx = np.unique(xy.view("V12").reshape(-1), return_inverse=True)
    valid = np.ones(len(p), bool)
    valid[idx[~mask]] = False
    mask = valid[idx]
    # Keep a whole clear row beside the crossing. Never expand through a
    # cut in the index buffer to an unrelated road stored next to it.
    near_clear = mask.copy()
    left, right = ids[:, 0] // 3, ids[:, 1] // 3
    near_clear[left[~mask[right]]] = False
    near_clear[right[~mask[left]]] = False
    mask = near_clear
    original = links[key, "road"][1] if (key, "road") in links else len(v)
    mask = mask[: original // 3]
    rgba = np.empty((original, 4), "u1")
    rgba[:, :3] = [0, 255, 0]
    rgba[:, 3] = mask.repeat(3) * 255
    return original, zlib.compress(rgba.tobytes(), 6), int((~mask).sum())


def main_mask():
    lookup = bytearray()
    body = bytearray()
    count = 0
    for f in sorted((world / "territory").glob("d*.hkm")):
        key = int(f.stem[1:])
        if road(key) is None:
            continue
        data = lanes(key)
        if data is None:
            continue
        n, encoded, total = data
        lookup.extend(struct.pack("<IIII", key, n, len(body), len(encoded)))
        body.extend(encoded)
        count += total
    (target / "junction_mask.hkd").write_bytes(
        struct.pack("<I", len(lookup)) + lookup + body
    )
    print("junction rows", count, len(body))


if __name__ == "__main__":
    main_mask()
