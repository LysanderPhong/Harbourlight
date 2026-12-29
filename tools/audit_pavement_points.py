"""Audit baked, equal-XZ pavement corners on the complete HK02 territory.

Example:
    python tools/audit_pavement_points.py GAME --survey game/scripts/pavement_grade.hkd \
        --baseline OLD_GAME/scripts/pavement_grade.hkd --out audit

The optional PG01 baseline replaces raw heights for the "before" column,
before historical runtime repairs. The PG02 candidate includes the complete
precut mesh. Edge midpoint totals count triangle incidences. Emit a
per-corner CSV for every >4 mm difference, including preserved overpasses.
No rounding or tile-local matching is used. This is a seam test, not a test
for objects in the lane, arbitrary gaps, or collisions with moving traffic.
"""

import argparse
import csv
import json
from pathlib import Path
import struct
import zlib

import numpy as np

from build_pavement_grade import ground, surfaces


# The 20 source tiles read by test_pavement_grade.gd before its overpass test.
SAMPLE = (
    1289,
    710,
    1482,
    1483,
    1167,
    1230,
    1168,
    1231,
    776,
    839,
    1712,
    1775,
    1713,
    1776,
    1479,
    533,
    1484,
    1678,
    920,
    921,
)
EPSILON = 0.004


class Survey:
    """Read the binary patch table directly, independent of the weld builder."""

    def __init__(self, path):
        self.rows = {}
        self.extended = False
        if path is None:
            return
        self.data = path.read_bytes()
        tag, count = struct.unpack_from("<4sI", self.data)
        self.extended = tag == b"PG02"
        if tag not in (b"PG01", b"PG02"):
            raise ValueError(f"Not a pavement survey: {path}")
        for i in range(count):
            key, *record = struct.unpack_from("<6I", self.data, 8 + 24 * i)
            self.rows[key] = record
        if len(self.rows) != count:
            raise ValueError(f"Duplicate survey tile: {path}")

    def heights(self, key, v, faces):
        self.points = np.empty((0, 3), np.float32)
        self.indices = faces
        y = v[:, 1].copy()
        if key not in self.rows:
            return y
        nv, ni, size, offset, packed = self.rows.pop(key)
        buf = zlib.decompress(self.data[offset : offset + packed])
        if (nv, ni, size) != (len(y), faces.size, len(buf)):
            raise ValueError(f"Survey topology mismatch in {key}")
        n, skirt = struct.unpack_from("<II", buf)
        header = 20 if self.extended else 8
        ix = np.frombuffer(buf, "<u2", n, header)
        y[ix] = np.frombuffer(buf, "<f4", n, header + 2 * n)
        base = header + 6 * n
        bottoms = np.frombuffer(buf, "<u2", skirt, base)
        start = base + 2 * skirt
        if self.extended:
            count, extra, added = struct.unpack_from("<3I", buf, 8)
            if count:
                replaced = np.frombuffer(buf, "<u2", count, start)
                aligned = np.frombuffer(
                    buf, "<i4", 3 * (count + extra), start + count * 2
                ).reshape(-1, 3)
                self.indices = np.vstack((faces, aligned[count:]))
                self.indices[replaced] = aligned[:count]
                if aligned.min() < 0 or aligned.max() >= nv + added:
                    raise ValueError(f"Bad terrain triangle in {key}")
                start += count * 14 + extra * 12
                self.points = np.frombuffer(buf, "<f4", 3 * added, start).reshape(-1, 3)
                start += 26 * added
                nv += added
        sides = np.frombuffer(buf, "<i4", offset=start)
        if (
            len(sides) % 6
            or np.any(bottoms >= nv)
            or np.any(sides < 0)
            or np.any(sides >= nv + skirt)
            or np.any(ix[1:] <= ix[:-1])
            or not np.isfinite(y).all()
            or np.any(np.abs(y - v[:, 1]) > 0.061)
        ):
            raise ValueError(f"Unsafe indices or displacement in {key}")
        return y


def audit(items, levels, file):
    # Columns: x, y (raw), z, y (baseline), y (candidate), tile.
    v = np.vstack(items)
    keys = np.ascontiguousarray(v[:, (0, 2)]).view("<u8").ravel()
    order = np.argsort(keys, kind="stable")
    head = np.flatnonzero(np.r_[True, np.diff(keys[order]) != 0])
    count = np.diff(np.r_[head, len(v)])
    lo = np.minimum.reduceat(v[order, 3], head)
    hi = np.maximum.reduceat(v[order, 3], head)
    low = np.minimum.reduceat(v[order, 4], head)
    high = np.maximum.reduceat(v[order, 4], head)
    old, new = hi - lo, high - low
    selected = (old > EPSILON) | (new > EPSILON)
    p = v[order[head[selected]]]
    elevation = ground(p, levels) if len(p) else np.empty(0)
    lower, upper = lo[selected] - elevation, hi[selected] - elevation
    # Keep independently separated levels separate. Fail on any intermediate
    # delta or any movement of the deck relative to its original heights.
    grade = old[selected] > 2.0
    raised = ~grade & (lower > 0.5)
    named = np.where(grade, "separated", np.where(raised, "raised", "terrain"))
    broken_stack = grade & (
        (low[selected] != lo[selected]) | (high[selected] != hi[selected])
    )
    unresolved = ~grade & (new[selected] > EPSILON)
    fail = broken_stack | unresolved
    stats = {
        "vertices": len(v),
        "unique_points": len(head),
        "before": int((old > EPSILON).sum()),
        "after": int((new > EPSILON).sum()),
        "terrain": int((named == "terrain").sum()),
        "raised": int(raised.sum()),
        "separated": int(grade.sum()),
        "failed": int(fail.sum()),
        "max_same_level_before_m": float(np.max(old[selected][~grade], initial=0.0)),
        "max_same_level_after_m": float(np.max(new[old <= 2.0], initial=0.0)),
        "max_vertex_adjustment_m": float(np.max(abs(v[:, 4] - v[:, 1]))),
    }
    with file.open("w", newline="", encoding="utf-8") as out:
        rows = csv.writer(out)
        rows.writerow(
            (
                "x",
                "z",
                "tiles",
                "copies",
                "offset_min_m",
                "offset_max_m",
                "before_m",
                "after_m",
                "category",
                "failed",
            )
        )
        for j, i in enumerate(np.flatnonzero(selected)):
            tile_ids = sorted(
                {int(t) for t in v[order[head[i] : head[i] + count[i]], 5]}
            )
            rows.writerow(
                (
                    float(p[j, 0]),
                    float(p[j, 2]),
                    "|".join(map(str, tile_ids)),
                    count[i],
                    lower[j],
                    upper[j],
                    old[i],
                    new[i],
                    named[j],
                    int(fail[j]),
                )
            )
    return stats


class TerrainAudit:
    def __init__(self):
        self.stats = {
            "original_faces": 0,
            "extra_faces": 0,
            "extra_vertices": 0,
            "steep_reversal": 0,
            "steep_lip": 0,
        }

    def check(self, verts, faces, old, new, survey, levels, tile):
        stats = self.stats
        stats["original_faces"] += len(faces)
        stats["extra_faces"] += len(survey.indices) - len(faces)
        stats["extra_vertices"] += len(survey.points)
        for i in range(3):
            a, b = faces[:, i], faces[:, (i + 1) % 3]
            length = np.linalg.norm(verts[b][:, (0, 2)] - verts[a][:, (0, 2)], axis=1)
            before, after = old[b] - old[a], new[b] - new[a]
            valid = length > 0.01
            reverse = (before * after < 0) & (abs(after) > 0.10 * length)
            lip = (abs(before) < 0.08 * length) & (abs(after) > 0.20 * length)
            stats["steep_reversal"] += int((valid & reverse).sum())
            stats["steep_lip"] += int((valid & lip).sum())
            if (valid & (lip | reverse)).any():
                print(tile, "lip/reversal", verts[a[valid & (lip | reverse)]])
        for label, y in (("before", old), ("after", new)):
            v = verts.copy()
            v[:, 1] = y
            ids = faces
            if label == "after":
                v = np.vstack((v, survey.points))
                ids = survey.indices
            h = v[:, 1] - ground(v, levels)
            same = ((h >= 0.018) & (h < 0.2))[ids].all(1)
            tri = v[ids[same]].astype(float)
            for name, p in (
                ("center", tri.mean(1)),
                ("edge", ((tri + np.roll(tri, 1, axis=1)) * 0.5).reshape(-1, 3)),
            ):
                if not len(p):
                    continue
                gap = p[:, 1] - ground(p, levels)
                for kind, mask in (("buried", gap < 0), ("floating", gap > 0.22)):
                    tag = f"{name}_{kind}_{label}"
                    stats[tag] = stats.get(tag, 0) + int(mask.sum())
                    if label == "after" and mask.any():
                        print(tile, tag, mask.sum(), p[mask][0], gap[mask][0])


def check_new_vertices(parts, points):
    # Include cut vertices in a second independent, cross-tile comparison.
    merged = np.vstack([a[:, (0, 4, 2)] for a in parts] + points)
    keys = np.ascontiguousarray(merged[:, (0, 2)]).view("<u8").ravel()
    order = np.argsort(keys)
    heads = np.flatnonzero(np.r_[True, np.diff(keys[order]) != 0])
    y = merged[order, 1]
    delta = np.maximum.reduceat(y, heads) - np.minimum.reduceat(y, heads)
    same = delta[delta < 2.0]
    return {
        "total_vertices": len(merged),
        "split_levels": int((delta >= 2.0).sum()),
        "max_same_level_m": float(same.max()),
        "failed": int((same > EPSILON).sum()),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game", type=Path)
    parser.add_argument("--survey", type=Path)
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    world = args.game / "world"
    baseline = Survey(args.baseline)
    if baseline.extended:
        raise ValueError("Baseline must be the pre-cut PG01 survey")
    candidate = Survey(args.survey or args.game / "scripts/pavement_grade.hkd")
    levels = np.frombuffer(
        zlib.decompress((world / "altitudes.hkd").read_bytes()[4:]), "<u2"
    ).reshape(4177, 6049)
    parts = {"road": [], "walk": []}
    extras = {kind: [] for kind in parts}
    report = {kind: TerrainAudit() for kind in parts}
    files = sorted((world / "territory").glob("d*.hkm"))
    for path in files:
        tile = int(path.stem[1:])
        for kind, xyz, faces in surfaces(path):
            key = tile * 2 + (kind == "walk")
            before = baseline.heights(key, xyz, faces)
            after = candidate.heights(key, xyz, faces)
            parts[kind].append(
                np.c_[xyz, before, after, np.full(len(xyz), tile, np.float32)]
            )
            extras[kind].append(candidate.points.copy())
            report[kind].check(xyz, faces, before, after, candidate, levels, tile)
    if not files or baseline.rows or candidate.rows:
        raise ValueError("Missing territory tiles for the selected survey")
    summary = {"tiles": len(files), "sample": {}, "all": {}}
    failures = 0
    for kind, arrays in parts.items():
        for scope in ("sample", "all"):
            items = (
                arrays
                if scope == "all"
                else [a for a in arrays if int(a[0, 5]) in SAMPLE]
            )
            values = audit(items, levels, args.out / f"{scope}_{kind}.csv")
            failures += values["failed"]
            summary[scope][kind] = values
    summary["terrain"] = {k: v.stats for k, v in report.items()}
    summary["including_cuts"] = {
        k: check_new_vertices(parts[k], extras[k]) for k in parts
    }
    for k in parts:
        failures += summary["including_cuts"][k]["failed"]
        failures += sum(
            value for key, value in report[k].stats.items() if key.endswith("_after")
        )
        if args.baseline:
            failures += report[k].stats["steep_reversal"] + report[k].stats["steep_lip"]
    result = json.dumps(summary, indent=2)
    (args.out / "summary.json").write_text(result + "\n", encoding="utf-8")
    print(result)
    raise SystemExit(int(failures != 0))


if __name__ == "__main__":
    main()
