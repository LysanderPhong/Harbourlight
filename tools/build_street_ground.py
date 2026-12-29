"""Find dry arterial streets incorrectly classified as inland water on HK02 terrain."""

import argparse
import json
import struct
import zlib
from pathlib import Path

import numpy as np
from build_pavement_grade import ground
from build_street_fixtures import hkm
from scipy.spatial import cKDTree


def build(world, out):
    land = np.unpackbits(
        np.frombuffer(
            zlib.decompress((world / "coast.hkd").read_bytes()[4:]), np.uint8
        ),
        bitorder="little",
    ).reshape(-1, 3025 * 8)
    heights = np.frombuffer(
        zlib.decompress((world / "altitudes.hkd").read_bytes()[4:]), "<u2"
    ).reshape(4177, 6049)
    terr = world / "territory"
    query = {}
    for path in sorted(terr.glob("t*.hkm")):
        buf = zlib.decompress(path.read_bytes()[8:])
        if buf[8:15] != b"terrain" or struct.unpack_from("<I", buf, 15)[0] != 9409:
            continue
        points = np.frombuffer(buf, "<f4", 3 * 9409, 23).reshape(-1, 3)
        rgb = np.frombuffer(buf, np.uint8, 4 * 9409, 23 + 40 * 9409).reshape(-1, 4)
        # Low urban cover, no park vegetation, no sand or sea. Require dry
        # land throughout the interpolation neighbourhood in the coast map.
        ids = np.flatnonzero(
            (rgb[:, 2] == 127)
            & (rgb[:, 1] == 0)
            & (rgb[:, 0] < 111)
            & (points[:, 1] >= 0.1)
        )
        if not len(ids):
            continue
        x, z = ((points[ids, ::2] + [37440, 31680]) / 3).astype(int).T
        ok = (x >= 4) & (x < land.shape[1] - 4) & (z >= 4) & (z < land.shape[0] - 4)
        for i in range(-4, 5):
            for j in range(-4, 5):
                ok[ok] &= land[z[ok] + i, x[ok] + j] > 0
        if ok.any():
            query[path.stem] = (ids[ok], points[ids[ok], ::2])
    all_pts = np.vstack([p for _, p in query.values()])
    tree = cKDTree(all_pts)
    near = np.zeros(len(all_pts), bool)
    # Measure distance to the detailed grade-level road/rail strips.
    # Check neighbouring tiles in the same query to keep seams identical.
    for path in sorted(terr.glob("d*.hkm")):
        for mat, v, _ in hkm(path, heights):
            if mat not in ("road", "track"):
                continue
            eligible = np.abs(v[:, 1] - ground(v, heights)) < 0.42
            if not eligible.any():
                continue
            groups = tree.query_ball_point(v[eligible, ::2], 32.0)
            for g in groups:
                if g:
                    near[g] = True
    # The paved pedestrian court south of the Yuen Long tracks lies beyond
    # the 32 m road search. It is bracketed by two mapped walkways. Retain
    # the same dry-land, elevation and colour checks as for the road strips.
    x, z = all_pts.T
    near |= (x >= -14880) & (x <= -14844) & (z >= -16512) & (z <= -16428)
    pos = 0
    fixes = {}
    for tile, (ids, points) in query.items():
        use = ids[near[pos : pos + len(ids)]]
        if len(use):
            fixes[tile] = use.tolist()
        pos += len(ids)
    payload = json.dumps(fixes, separators=(",", ":")).encode()
    out.write_bytes(struct.pack("<I", len(payload)) + zlib.compress(payload, 9))
    print(len(fixes), near.sum(), "of", pos, "candidate vertices")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("world", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    build(args.world, args.output)
