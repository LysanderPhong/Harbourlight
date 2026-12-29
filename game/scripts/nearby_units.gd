extends RefCounted

const BASE=800000000000
const SHOP_BASE=790000000000
const BAYS=[[17.41,70.94,-2.354415,48.18,6,true],[48.15,30.75,-2.4055936,51.21,6,false],[-58.5,-4.51,.638696,62.86,8,true]]
const TRADES=[18,25,12,1,16,26,13,2,17,27,15,3,19,24,14,0]
const MARKET=SHOP_BASE+100
const MARKET_ANCHOR=Vector2(-14094.,-16787.82)
const MARKET_ANGLE=-.274
const MARKET_TRADES=[15,13,1,14,12,17,24,18,16,0,2,27,3,25]
var directory={}
var stream:FileAccess
var loaded={}
var tiles={}
var visual={}
var address={}
var last_cell=Vector2i.MAX
var pending=[]
var elevations=preload("res://scripts/home_fronts.gd").new()

func decorate(holder,k,quality,city):
 if visual.has(k):elevations.decorate(holder,visual[k],quality,city)

func setup(city):
 elevations.load_data()
 last_cell=Vector2i.MAX
 stream=FileAccess.open("res://world/nearby_units.hkd",FileAccess.READ)
 if stream:
  var data=stream.get_buffer(stream.get_length())
  var i=0
  while i+12<=data.size():
   var key=Vector2i(data.decode_s16(i),data.decode_s16(i+2))
   var size=data.decode_u32(i+4)
   directory[key]=Vector2i(i+12,size)
   i+=12+size
 var slot=0
 for line in BAYS:
  var step=float(line[3])/line[4]
  var n=Vector2(sin(line[2]),cos(line[2]))
  var side=Vector2(n.y,-n.x)
  for j in line[4]:
   var along=-line[3]*.5+step*(j+.5)
   if line[5] and absf(along)<8.4:continue
   var p=Vector2(-23508+line[0],622+line[1])+side*along+n*.63
   var a=p-side*(step*.49)
   var b=p+side*(step*.49)
   var c=b-n*8.
   var d=a-n*8.
   var tag=SHOP_BASE+slot
   install(city,tag,p,line[2],step,city.street_y(p.x,p.y)+4.75,[a.x,a.y,b.x,b.y,c.x,c.y,d.x,d.y],TRADES[slot])
   slot+=1

 # Keep Old Market awnings and bakery, replacing hidden shell entrances.
 var axis=Vector2(sin(MARKET_ANGLE),cos(MARKET_ANGLE))
 var across=Vector2(axis.y,-axis.x)
 for i in MARKET_TRADES.size():
  var offset=-7.6-i*5.78 if i<12 else (6.916 if i==12 else .0)
  var p=MARKET_ANCHOR+across*offset+axis*(5.87 if i==13 else 1.34)
  var width=8.38 if i==13 else 5.67
  var a=p-across*width*.5
  var b=p+across*width*.5
  var c=b-axis*7.
  var d=a-axis*7.
  install(city,MARKET+i,p,MARKET_ANGLE,width,city.street_y(p.x,p.y)+4.75,[a.x,a.y,b.x,b.y,c.x,c.y,d.x,d.y],MARKET_TRADES[i])

func install(city,tag:int,p:Vector2,angle:float,width:float,top:float,poly:Array,trade:int):
 var section=Vector2i((p/56.).floor())
 var id=Vector2i((p/180.).floor())
 var shop=tag<BASE
 var kind=trade/4
 var row=[p.x,p.y,top,kind,"",tag,poly]
 var site=[tag,p.x,p.y,angle,width,2 if shop else 0,4.72 if shop else 3.65,width,8.,width*8.]
 city.fronts[tag]=site
 city.accessible[tag]=row
 city.variants[str(tag)]=trade
 city.index_gate(tag,p.x,p.y,angle,width,int(site[5]))
 if tag!=MARKET+13:
  if not visual.has(section):visual[section]=[]
  visual[section].append(site)
 address[tag]=section
 var bounds=Rect2(Vector2(poly[0],poly[1]),Vector2.ZERO)
 for i in range(2,poly.size(),2):bounds=bounds.expand(Vector2(poly[i],poly[i+1]))
 bounds=bounds.grow(3.45)
 if not tiles.has(id):tiles[id]=[]
 tiles[id].append([bounds,row])

func update(city,pos:Vector3,force:bool):
 var key=city.cell(pos.x,pos.z)
 if key!=last_cell:
  last_cell=key
  pending.clear()
  for k in loaded.keys():
   if (k-key).length_squared()>13:
    for entry in tiles.get(k,[]):
     var tag=entry[1][5]
     if tag<BASE:continue
     var site=city.fronts[tag]
     var q=Vector2i(floori(site[1]/city.DOOR_CELL),floori(site[2]/city.DOOR_CELL))
     var gates=city.main_gates[q]
     for i in range(gates.size()-1,-1,-1):
      if gates[i][0]==tag:gates.remove_at(i)
     if gates.is_empty():city.main_gates.erase(q)
     var section=address[tag]
     visual[section].erase(site)
     if visual[section].is_empty():visual.erase(section)
     address.erase(tag)
     city.fronts.erase(tag)
     city.accessible.erase(tag)
     city.variants.erase(str(tag))
    tiles[k]=tiles.get(k,[]).filter(func(e):return e[1][5]<BASE)
    if tiles[k].is_empty():tiles.erase(k)
    loaded.erase(k)
  for dx in range(-2,3):
   for dz in range(-2,3):
    var k=key+Vector2i(dx,dz)
    if directory.has(k) and not loaded.has(k):pending.append(k)
  pending.sort_custom(func(a,b):return (a-key).length_squared()>(b-key).length_squared())
 while not pending.is_empty():
  var k=pending.pop_back()
  load_block(city,k)
  if not force and (pending.is_empty() or (pending[-1]-key).length_squared()>2):break

func load_block(city,key):
 loaded[key]=true
 var part=directory[key]
 stream.seek(part.x)
 var data=stream.get_buffer(part.y)
 var i=0
 while i+36<=data.size():
  var tag=data.decode_u64(i)
  var p=Vector2(data.decode_float(i+8),data.decode_float(i+12))
  var angle=data.decode_float(i+16)
  var width=data.decode_float(i+20)
  var y=data.decode_float(i+24)
  var height=data.decode_float(i+28)
  var count=data.decode_u32(i+32)
  i+=36
  var end=i+8*count
  if end>data.size():break
  if preload("res://scripts/yul_clearance.gd").DOORS.has(tag):
   i=end
   continue
  var delta=p-MARKET_ANCHOR
  if delta.length_squared()<6000.:
   var axis=Vector2(sin(MARKET_ANGLE),cos(MARKET_ANGLE))
   var along=delta.cross(axis)
   if along> -74. and along<10. and absf(delta.dot(axis))<3.8:
    i=end
    continue
  var front=p+Vector2(sin(angle),cos(angle))*1.34
  var ground=city.street_y(front.x,front.y)
  if city.is_land(front.x,front.y) and ground>=y-2.5 and ground<y+height-2.65:
   var trade=[0,3,4,6,5][posmod(tag,5)]*4+posmod(tag/5,4)
   if height>14.:trade=20+posmod(tag,4)
   install(city,tag,p,angle,minf(width-.24,3.52),y+height,Array(data.slice(i,end).to_float32_array()),trade)
  i=end

func nearest(p:Vector2,limit:float):
 var key=Vector2i((p/180.).floor())
 var found=null
 for dx in range(-1,2):
  for dz in range(-1,2):
   for item in tiles.get(key+Vector2i(dx,dz),[]):
    if not item[0].has_point(p):continue
    var row=item[1]
    var poly=row[6]
    var a=Vector2(poly[-2],poly[-1])
    for i in range(0,poly.size(),2):
     var b=Vector2(poly[i],poly[i+1])
     var ds=Geometry2D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)
     if ds<limit:
      limit=ds
      found=row
     a=b
 return found
