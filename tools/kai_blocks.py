"""Bake the short-final infill from the same structures and roads as district.gd.
Usage: python tools/kai_blocks.py path/to/game (requires shapely 2).
"""
import random, struct, sys
from pathlib import Path
import json, zlib, math
from shapely import Polygon, LineString, Point, STRtree
root = Path(sys.argv[1]) / 'world'
def obj(k):
    return json.loads(zlib.decompress((root/(k+'.hkd')).read_bytes()[4:]))
def pairs(seq):
    return list(zip(seq[::2], seq[1::2]))
def near(x,z):
    return -1960<x<2240 and -5020<z<-3290
def skip(x,z):
    a,b = x-2260,z+3450
    s,w = .720833*a+.693109*b, -.693109*a+.720833*b
    return ((s>-530 and -775<w<310) or math.hypot((x-1440)*1.07,z+4333)<137 or
            not -1550<x<2100 or not -4800<z<-3480)
rng=random.Random(1998)
existing=[Polygon(pairs(r[6])) for block in obj("structures").values()
          for r in block.get("b",[]) if near(*r[:2]) and len(r[6])>=6]
roads=[(LineString(pairs(r[0])),r[1]) for r in obj('traffic')
       if len(r[0])>=4 and any(near(*p) for p in pairs(r[0]))]
obstacles=STRtree(existing+[line.buffer(w*.5+3.3) for line,w in roads])
cells={}
homes=[]
lines=[]
for road,width in sorted(roads,key=lambda r: -r[1]):
    if road.length<17:continue
    for i in range(6,int(road.length)-4,9):
        p=road.interpolate(i)
        x,z=p.x,p.y
        if skip(x,z):continue
        q=road.interpolate(i+3)
        angle=math.atan2(q.y-z,q.x-x)
        dx,dz=math.cos(angle),math.sin(angle)
        if width>=8:lines.append([round(x,2),round(z,2),round(angle,4),width])
        if i<12:continue
        for side in [-1,1]:
            length=rng.choice([12,14,16,18,21])
            depth=rng.choice([11,13,15,17])
            offset=(width*.5+5+depth*.5)*side
            a,b=x-offset*dz,z+offset*dx
            if skip(a,b):continue
            poly=Polygon([(a+u*length*dx+v*depth*dz,b+u*length*dz-v*depth*dx)
                          for u,v in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]])
            if len(obstacles.query(poly,predicate='dwithin',distance=1.6)):continue
            r,t=math.floor(a/40),math.floor(b/40)
            if any(poly.distance(g)<1.9 for j in range(r-1,r+2)
                   for k in range(t-1,t+2) for g in cells.get((j,k),[])):continue
            cells.setdefault((r,t),[]).append(poly)
            homes.append([round(a,2),round(b,2),round(angle,4),length,depth,rng.randint(6,15)])
print('Lots',len(homes),'road samples',len(lines))
# Plant through the former lots at the hill but leave every retained
# frontage, road shoulder, lane and the runway approach clear.
cleared={221042884,922423559,428908102,428908103,444208960,444230106,563537545,
         114127075,114127078,1551978475,1551978476,1551978477,1551978521}
trees=[Polygon(pairs(r[6])) for block in obj("structures").values()
       for r in block.get("b",[]) if near(*r[:2]) and r[5] not in cleared and len(r[6])>=6]
trees.extend(line.buffer(w*.5+1.1) for line,w in roads)
for group in cells.values():
    for g in group:
        if math.hypot((g.centroid.x-1491)/166,(g.centroid.y+4410)/187)>1:
            trees.append(g)
plots=STRtree(trees)
forest=[]
for x in range(936,2060,6):
    for z in range(-4590,-3860,6):
        px,pz=x+rng.uniform(-2.68,2.68),z+rng.uniform(-2.68,2.68)
        if math.hypot((px-1491)/565,(pz+4370)/530)>1:continue
        if math.hypot((px-1491)/142,(pz+4410)/163)<1:continue
        if (px-2260)*.721+(pz+3450)*.693>-540:continue
        if len(plots.query(Point(px,pz),predicate='dwithin',distance=4.5)):continue
        forest.append([round(px,2),round(pz,2)])
print('Tree stations',len(forest))
data=json.dumps([homes,lines,forest],separators=(',',':')).encode()
(Path(__file__).resolve().parents[1]/'game/world/kai_blocks.hkd').write_bytes(struct.pack('<I',len(data))+zlib.compress(data,9))
