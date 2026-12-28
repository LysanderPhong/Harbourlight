"""Audit AI traffic in a full, imported Harbourlight game directory.

Requires Python 3.10+, numpy, scipy and shapely 2 (GEOS >=3.10).
Example:
python tools/motor_audit.py --engine <godot-console> --game <game> --out <scratch-folder>

The first headless pass exports live directed lanes, building polygons, ground
levels and the static street-shell triangles. A swept-box separating-axis test
screens reachable centreline segments and continuation links. The second pass
streams candidate locations into Jolt and checks the actual collision shapes.
These are potential clearance issues, not a count of observed AI crashes.
No pedestrians, parked vehicles, steering deviations or temporary props.
"""
import argparse
import json
import os
from pathlib import Path
import subprocess
from collections import Counter

import numpy as np
import shapely as sh
from scipy.cluster.hierarchy import fclusterdata
from scipy.spatial import cKDTree

cli = argparse.ArgumentParser(description=__doc__)
cli.add_argument("--engine", type=Path, required=True)
cli.add_argument("--game", type=Path, required=True)
cli.add_argument("--out", type=Path, required=True)
cli.add_argument("--reuse-extract", action="store_true", help="Recheck existing geometry in --out")
cli.add_argument("--replay", type=Path, help="Also recheck a previous --out's real contacts on their corrected lanes")
cli.add_argument("--max-segments", type=int, help="Fail if more unique segments have contacts")
args = cli.parse_args()
work = args.out.resolve()
game = args.game.resolve()
if game == work or game in work.parents:
    cli.error("Use an output directory outside the game")
work.mkdir(parents=True, exist_ok=True)


def run(mode):
    profile = work / "profile"
    profile.mkdir(exist_ok=True)
    env = os.environ.copy()
    for name in ("APPDATA", "LOCALAPPDATA", "TEMP", "TMP", "XDG_DATA_HOME", "XDG_CACHE_HOME"):
        env[name] = str(profile)
    log = work / (mode + ".log")
    cmd = [str(args.engine.resolve()), "--headless", "--path", str(game), "--log-file", str(log),
           "--script", str(Path(__file__).resolve().with_suffix(".gd")), "--",
           work.as_posix(), mode, "--quality=2"]
    with (work / (mode + ".out")).open("wb") as stdout, (work / (mode + ".err")).open("wb") as stderr:
        subprocess.run(cmd, env=env, cwd=work, stdout=stdout, stderr=stderr, timeout=240, check=True)
    if "ERROR:" in log.read_text(encoding="utf-8", errors="replace"):
        raise RuntimeError(f"Godot reported errors in {log}")


def read(name):
    return json.loads((work / (name + ".json")).read_bytes())


def save(name, obj):
    (work / (name + ".json")).write_text(
        json.dumps(obj, ensure_ascii=False, indent=2, default=lambda x: x.item()), encoding="utf8")


def array(name, width, dtype=np.float32):
    return np.fromfile(work / (name + ".bin"), dtype=dtype).reshape(-1, width)


def reach(seeds, is_bus):
    first = np.full(len(base), np.inf)
    np.minimum.at(first, seeds[:, 0].astype(int), seeds[:, 1] + seeds[:, 2])
    # A spawn can also feed new lanes through Motorways.continue_lane.
    while True:
        changed = False
        for k, (dest, start, discard) in links.items():
            offset = start - base[dest]
            if is_bus and not bus[dest]:
                continue
            if first[k] < size[k]-1 and 0 <= offset < size[dest]-1 and offset < first[dest]:
                first[dest] = offset
                changed = True
        if not changed:
            return first


if not args.reuse_extract:
    run("extract")
specs = np.asarray([row[:3] for row in read("specs")])
base, size, bus = array("table", 3, np.int32).T
spawns = array("spawns", 3)
coach = array("coach", 1, np.uint8).ravel().astype(bool)
links = {int(k): list(map(int, v)) for k, v in read("links").items()}
first = reach(spawns, False)
bus_first = reach(spawns[coach], True)
points = array("verts", 3)[:, [0, 2]]
heights = array("height", 2)[:, 0]
faces = array("faces", 9).reshape(-1, 3, 3)
places = read("places")
nearest = cKDTree(np.array([p[1:3] for p in places]))
lots = read("buildings")
polys = np.array([sh.Polygon(np.reshape(row[3], (-1, 2))) for row in lots])
bad = ~sh.is_valid(polys)
polys[bad] = sh.make_valid(polys[bad])
estates = sh.STRtree(polys)
idx = np.arange(len(points)-1)
route = np.searchsorted(base, idx, side="right") - 1
ordinal = idx - base[route]
valid = (ordinal >= np.floor(first[route])) & (ordinal+1 < size[route])
idx, route, ordinal = idx[valid], route[valid], ordinal[valid]
line_count = len(idx)
following = idx+1
# At a join the final few points on the previous tape may be discarded.
joins = [(k, base[k]+size[k]-1-drop, start) for k, (dest, start, drop) in links.items()
         if np.isfinite(first[k]) and size[k] >= drop+2 and start >= base[dest]
         and start < base[dest]+size[dest]]
if joins:
    k, prev, nex = np.asarray(joins).T
    route = np.r_[route, k]
    ordinal = np.r_[ordinal, prev-base[k]]
    idx, following = np.r_[idx, prev], np.r_[following, nex]
a, b = points[idx].astype(float), points[following].astype(float)
portion = np.maximum(first[route]-ordinal, 0.)
a += portion[:, None]*(b-a)
length = np.linalg.norm(b-a, axis=1)
tangent = (b-a)/np.maximum(length[:, None], .00001)
can_bus = ordinal+1 > bus_first[route]
for j, (r, _, _) in enumerate(joins):
    can_bus[line_count+j] &= bool(bus[links[r][0]])

# Merge projected triangle bounds just for spatial indexing. Both halves
# of every wall are still tested in 3D, including short walls above roads.
bounds = np.column_stack([faces.min(1)[:, [0, 2]], faces.max(1)[:, [0, 2]]])
unique, inv = np.unique(bounds, axis=0, return_inverse=True)
inv = inv.ravel()
order = inv.argsort()
offset = np.r_[0, np.cumsum(np.bincount(inv))]
walls = sh.STRtree(sh.box(*unique.T))
footprints = []
candidates = []
for start in range(0, len(a), 40000):
    part = slice(start, start+40000)
    lines = sh.linestrings(np.stack([a[part], b[part]], axis=1))
    i, j = estates.query(lines, predicate="intersects")
    for ix, lot in zip(i, j):
        cut = lines[ix].intersection(polys[lot]).length
        if cut > .001:
            footprints.append(dict(route=route[start+ix], j=ordinal[start+ix], parcel=lots[lot][:2], metres=cut))
    # Broad phase in the horizontal plane.
    limits = np.where(can_bus[part, None], specs[7], specs[:7].max(0))
    along = np.abs(tangent[part])
    pad = along*limits[:, :1]*.491 + along[:, ::-1]*limits[:, 1:2]*.4925
    low, high = np.minimum(a[part], b[part])-pad, np.maximum(a[part], b[part])+pad
    index, refs = walls.query(sh.box(*low.T, *high.T))
    counts = offset[refs+1]-offset[refs]
    segment = np.repeat(index+start, counts)
    face = order[np.repeat(offset[refs]-counts.cumsum()+counts, counts)+np.arange(len(segment))]
    for p in range(0, len(segment), 50000):
        i, j = segment[p:p+50000], face[p:p+50000]
        pts = faces[j][:, :, [0, 2]]-a[i, None, :]
        axis = tangent[i, None, :]
        x = (pts*axis).sum(-1)
        z = pts[:, :, 1]*axis[:, :, 0]-pts[:, :, 0]*axis[:, :, 1]
        box = limits[i-start]
        front, side = box[:, 0]*.491, box[:, 1]*.4925
        keep = ((length[i] > .001) & (x.max(1) >= -front) & (x.min(1) <= length[i]+front)
                & (z.max(1) >= -side) & (z.min(1) <= side))
        for col in range(3):
            nx = z[:, (col+1)%3]-z[:, col]
            nz = x[:, col]-x[:, (col+1)%3]
            proj = x*nx[:, None]+z*nz[:, None]
            extent = front*abs(nx)+side*abs(nz)
            keep &= ((proj.min(1) <= extent+np.maximum(0, nx*length[i]))
                     & (proj.max(1) >= -extent+np.minimum(0, nx*length[i])))
        candidates.extend(zip(i[keep], j[keep]))
save("footprints", footprints)


def scan(i, j):
    # Continuous triangle vs swept vehicle box, using body dimensions
    # and centre from Impacts.setup and Mobility.make_car. Heights come
    # from District.street_y; Y in the source RD02 vertices means speed.
    h, end = float(heights[idx[i]]), float(heights[following[i]])
    h += portion[i]*(end-h)
    axis = tangent[i]
    delta = faces[j][:, [0, 2]] - a[i]
    tri = np.column_stack([delta@axis, delta@[-axis[1], axis[0]], faces[j, :, 1]-h])
    edges = np.roll(tri, -1, axis=0)-tri
    axes = np.vstack([np.eye(3), np.cross(edges[0], edges[1]),
                      np.cross(np.eye(3)[None, :, :], edges[:, None, :]).reshape(-1, 3)])
    axes = axes[np.linalg.norm(axes, axis=1) > 1e-8]
    rate = axes@[length[i], 0., end-h]
    changing = np.abs(rate) > 1e-9
    for t in range(8 if can_bus[i] else 7):
        long, wide, tall = specs[t]
        support = np.abs(axes)@[.491*long, .4925*wide, .4335*tall]
        projection = (tri-[0., 0., .518*tall])@axes.T
        lo, hi = projection.min(0)-support, projection.max(0)+support
        if np.any((~changing) & ((lo > 0) | (hi < 0))):
            continue
        lo, hi = lo[changing]/rate[changing], hi[changing]/rate[changing]
        enter, leave = max(0, np.minimum(lo, hi).max()), min(1, np.maximum(lo, hi).min())
        if enter >= leave:
            continue
        mid = .5*(enter+leave)
        point = a[i]+(b[i]-a[i])*mid
        yield dict(id=i, route=route[i], j=ordinal[i], n=size[route[i]], join=i >= line_count,
                   x=point[0], z=point[1], y=h+mid*(end-h), yaw=np.arctan2(-axis[0], -axis[1]),
                   t=t, tri=j, dist=(leave-enter)*length[i], district=places[nearest.query(point)[1]][0],
                   fraction=mid)


# Use the midpoint of the widest interval per vehicle and segment.
best = {}
for i, j in candidates:
    for hit in scan(i, j):
        key = (i, hit["t"])
        if key not in best or hit["dist"] > best[key]["dist"]:
            best[key] = hit
hits = list(best.values())
predicted = len(hits)
unavailable = []
if args.replay:
    # Revisit the same point along each lane, including lanes we no longer
    # flag geometrically. Never report a removed lane as a successful test.
    old = json.loads((args.replay / "confirmed.json").read_bytes())
    for row in old:
        if not row["shell"]:
            continue
        r, j, t = (int(row[key]) for key in ("route", "j", "t"))
        segment = idx[line_count:] if row["join"] else idx[:line_count]
        matches = np.flatnonzero(segment == base[r]+j) if row["join"] else [np.searchsorted(segment, base[r]+j)]
        match = next((int(k) for k in matches if k < len(segment) and segment[k] == base[r]+j), None)
        if match is None:
            unavailable.append([r, j, t])
            continue
        i = match + (line_count if row["join"] else 0)
        if route[i] != r or (t == 7 and not can_bus[i]) or length[i] <= .001:
            unavailable.append([r, j, t])
            continue
        f = float(row["fraction"])
        point = a[i]+(b[i]-a[i])*f
        hits.append(dict(id=i, route=r, j=j, n=size[r], join=row["join"], replay=True, fraction=f,
                         x=point[0], z=point[1], yaw=np.arctan2(-tangent[i, 0], -tangent[i, 1]),
                         t=t, district=row["district"]))
clusters = fclusterdata([[r["x"], r["z"]] for r in hits], 16, criterion="distance") if len(hits)>1 else [1]
for row, cluster in zip(hits, clusters):
    row["spot"] = cluster
save("hits", hits)
run("probe")
rows = read("confirmed")
confirmed = [r for r in rows if r["shell"]]
segments = {int(r["id"]): r for r in confirmed}
summary = dict(routes=int(np.isfinite(first).sum()), entries=len(spawns), lanes=line_count, links=len(joins),
               total_metres=length.sum(), walls=len(faces), parcels=len(lots), projected=len(footprints),
               candidates=predicted, replayed=len(hits)-predicted, unavailable=unavailable,
               jolt_hits=len(confirmed), segments=len(segments),
               affected_routes=len({r["route"] for r in confirmed}),
               districts=Counter(r["district"] for r in segments.values()),
               by_vehicle=Counter(int(r["t"]) for r in confirmed))
save("summary", summary)
print(json.dumps(summary, ensure_ascii=False, indent=2))
if args.max_segments is not None and len(segments) > args.max_segments:
    raise SystemExit(1)
