"""List disconnected, facing ends of same-width strips. Never auto-connect through a wall or water."""

import argparse
import csv
import struct
import zlib
from pathlib import Path
import numpy as np
from scipy.spatial import cKDTree


def surfaces(path):
    buf = zlib.decompress(path.read_bytes()[8:])
    offset = 4
    for _ in range(struct.unpack_from("<I", buf)[0]):
        (n,) = struct.unpack_from("<I", buf, offset)
        offset += 4
        name = buf[offset : offset + n].decode()
        offset += n
        nv, ni = struct.unpack_from("<II", buf, offset)
        offset += 8
        arrays = []
        for width in (3, 3, 2, 2):
            arrays.append(
                np.frombuffer(buf, "<f4", width * nv, offset).reshape(nv, width)
            )
            offset += 4 * nv * width
        offset += 4 * nv
        idx = np.frombuffer(buf, "<i4", ni, offset).reshape(-1, 3)
        offset += 4 * ni
        if name in ("road", "track"):
            yield name, *arrays, idx


def survey(world, out):
    out.mkdir(parents=True, exist_ok=True)
    bins = {"road": [], "track": []}
    for file in sorted((world / "territory").glob("d*.hkm")):
        key = int(file.stem[1:])
        for name, p, _, uv, attr, ij in surfaces(file):
            # Only examine real ends of strips, not the internal triangle cuts.
            assert len(p) % 3 == 0
            row = ij // 3
            a, b = np.unique(row.min(1)), np.unique(row.max(1))
            head, tail = np.setdiff1d(a, b), np.setdiff1d(b, a)
            ends = np.r_[head, tail]
            direction = np.r_[np.ones(len(head)), -np.ones(len(tail))].astype(int)
            i = ends * 3 + 1
            axis = p[i] - p[i + 3 * direction]
            axis /= np.maximum(0.001, np.linalg.norm(axis[:, (0, 2)], axis=1))[:, None]
            bins[name].append(np.c_[key + np.zeros(len(i)), ends, p[i], axis, attr[i]])
    for name, batches in bins.items():
        ends = np.vstack(batches)
        xz = ends[:, [2, 4]]
        keep = cKDTree(xz).query_ball_point(xz, 0.13, return_length=True) == 1
        unique = ends[keep]
        print(name, "strip endpoints", len(ends), "unpaired", len(unique))
        xz = unique[:, [2, 4]]
        a, b = cKDTree(xz).query_pairs(50, output_type="ndarray").T
        axis = xz[b] - xz[a]
        length = np.linalg.norm(axis, axis=1)
        axis /= length[:, None]

        def dot(u, v):
            return (u * v).sum(1)

        heading = unique[:, [5, 7]]
        front = dot(heading[a], axis)
        back = dot(heading[b], -axis)
        along = np.minimum(front, back)
        same = (abs(unique[a, 8] - unique[b, 8]) < 0.01) & (
            unique[a, 9] == unique[b, 9]
        )
        ok = (
            same
            & (along > 0.987)
            & (abs(unique[a, 3] - unique[b, 3]) < 0.14 * length + 0.12)
            & (length > 1.0)
        )
        lateral = length * np.sqrt(np.maximum(0, 1 - along**2))
        ok &= lateral < np.clip(unique[a, 8] * 0.4, 2.0, 3.0)
        print("near-collinear candidates", int(ok.sum()))
        rows = np.c_[unique[a, :5], unique[b, :5], length, lateral, unique[a, 8:]]
        with (out / (name + "_gaps.csv")).open("w", newline="") as fp:
            w = csv.writer(fp)
            w.writerow(
                "file1 row1 x1 y1 z1 file2 row2 x2 y2 z2 length lateral width kind".split()
            )
            w.writerows(rows[ok].round(4))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("world", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    survey(args.world, args.out)
