"""Match existing suburban portals to the original labelled HK02 facade.

Usage: python tools/build_home_fronts.py --world game/world --out game/scripts/home_fronts.hkd
Only complete, forward-facing walls are eligible. Never guess an extrusion
from a door, a nearby collision proxy, or a partial face.
"""
from pathlib import Path
import struct, zlib, argparse
import numpy as np

BASE = 800000000000


def portals(world):
    data = (world / "nearby_units.hkd").read_bytes()
    i = 0
    while i < len(data):
        x, z, n = struct.unpack_from("<hhI", data, i)
        i += 12
        end = i + n
        while i < end:
            tag, a, b, yaw, width, y, h, count = struct.unpack_from("<Q6fI", data, i)
            i += 36 + count * 8
            yield tag - BASE, a, b, yaw, width, y + h


def walls(path):
    data = zlib.decompress(path.read_bytes()[8:])
    p = 4
    for _ in range(struct.unpack_from("<I", data)[0]):
        size = struct.unpack_from("<I", data, p)[0]
        p += 4
        name = data[p:p + size]
        p += size
        v, indices = struct.unpack_from("<II", data, p)
        p += 8
        if name == b"facade":
            # Ignore clipped triangles. Survey quads have two triangles,
            # a shared diagonal, and a zero-to-metre run along the eave.
            ids = np.frombuffer(data, "<i4", indices, p + v*44).reshape(-1, 3)
            starts = np.flatnonzero((ids[1:, 0]==ids[:-1, 0]) & (ids[:-1, 2]==ids[1:, 1]))
            q = np.column_stack((ids[starts], ids[starts+1, 2]))
            pos = np.frombuffer(data, "<f4", v * 3, p).reshape(-1, 3)[q]
            normals = np.frombuffer(data, "<f4", v * 3, p + 12*v).reshape(-1, 3)[q]
            uv = np.frombuffer(data, "<f4", v * 2, p + 24*v).reshape(-1, 2)[q]
            code = np.frombuffer(data, "<f4", v * 2, p + 32*v).reshape(-1, 2)[q]
            mid = (pos[:, 0] + pos[:, 1]) * .5
            return np.column_stack((
                mid[:, 0], mid[:, 2], pos[:, 2, 1], uv[:, 1, 0], uv[:, 2, 1],
                normals[:, 0, 0], normals[:, 0, 2], code[:, 0, 0],
                (pos[:, 1, 0]-pos[:, 0, 0])*normals[:, 0, 2]
                - (pos[:, 1, 2]-pos[:, 0, 2])*normals[:, 0, 0]
            ))
        p += 44*v + indices*4
    return np.empty((0, 9))


def match(world):
    doors = list(portals(world))
    by_centre = {}
    for door in doors:
        i, a, b, yaw, w, top = door
        by_centre[round(a, 1),round(b, 1),round(top, 1)] = door
    found = {}
    for path in sorted((world / "territory").glob("b[0-9]*.hkm")):
        candidates = walls(path).astype(float)
        eligible = (candidates[:,3] >= 4.2) & (candidates[:, 4] >= 5.94)
        for x, z, roof, span, height, nx, nz, kind, direction in candidates[eligible].tolist():
            key = round(x,1),round(z,1),round(roof,1)
            door = by_centre.get(key)
            if not door:
                continue
            i, a, b, yaw, w, top = door
            if abs(x-a)+abs(z-b)+abs(roof-top) > .009:
                continue
            if np.sin(yaw)*nx + np.cos(yaw)*nz < .999 or abs(w-span) > .023:
                continue
            if abs(direction+span) > .022 or not (1 <= kind < 4 or 8 <= kind < 10):
                continue
            if span > 90 or height > 225:
                continue
            found[i] = (span, height, kind)
    return doors,found


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--world", type=Path, required=True)
    ap.add_argument("--out", type=Path, required=True)
    opt = ap.parse_args()
    entries, pairs = match(opt.world)
    # Six bytes per id. Absent and ineligible walls have zero width.
    # Store the UV calibration, not a second copy of the survey triangles.
    raw = bytearray(6 * (1 + max(d[0] for d in entries)))
    for i, (span, height, code) in pairs.items():
        struct.pack_into("<HHH", raw, 6*i, round(100*span),
                         round(100*height), round(1000*code))
    opt.out.write_bytes(b"HF23" + struct.pack("<I", len(raw)) + zlib.compress(raw,9))
    print(len(pairs), "eligible /", len(entries), "portal candidates")
