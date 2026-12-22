extends RefCounted
# Each mesh is instanced once per cabin class. Local -Z is the passenger view.
const SEASONS={"JX 234":12,"JX 236":13,"CI 904":10,"CI 916":10,"BR 892":11,"BR 852":11}
const THREADS={
 10:["665269","ffe6ed","db83af","eadbe6","41334c"],
 11:["335854","fbd6da","df9eab","ffe4e5","254740"],
 12:["3f5654","f9efda","d3b77b","d6ece6","3a463c"],
 13:["664746","fae6cc","d29954","f8dfc6","493333"]}
var batches={}
var theme=-1
var windows:Array[Vector2]=[]
# Pack the open-window exposure in the fractional part of the side
# channel. Shared armrest, load and selected-seat channels stay intact.
func exposure(c,seat):
 var upper=seat.y>2.
 var wall=c.upper_width() if upper else 2.27*(1.24 if c.is_widebody() else .81)
 var falloff=1.-smoothstep(.13,1.76,wall-absf(seat.x))
 if falloff<=.0:return .0
 var light=.0
 for port in (c.upper_windows if upper else windows):
  var delta=absf(port.x-seat.z-.146)
  if delta<.83:light+=1.-smoothstep(.065,.83,delta)
 return .39*falloff*minf(light,1.35)/1.35
func prepare(c):
 theme=SEASONS.get(c.flight[1],-1)
 if theme>=0:
  var data=THREADS[theme]
  for i in 5:c.pal[["fabric","head","band","mood","panel"][i]]=data[i]
  c.pal.carpet=c.pal.panel
func place(c,p,premium,x,row,taken=false):
 var wide=c.is_widebody()
 var style=("suite" if wide else "club") if premium else ("tour" if wide or c.flight[1].begins_with("CI") else "slim")
 if not batches.has(style):batches[style]=[]
 var w=(1.315 if wide else 1.195) if premium else (.976 if wide else 1.04)
 var b=Basis.IDENTITY.scaled(Vector3(w,1.,1.))
 var shared=premium and not wide and (x< -1. or (x>0. and x<1.))
 var reach=.24
 if not premium:
  var layout=c.ECONOMY_WIDE if wide else c.ECONOMY_NARROW
  var index=layout.find(x)
  shared=index+1<layout.size() and layout[index+1]-x<.55
  if index>0 and x-layout[index-1]<.55:reach=(x-layout[index-1])*.5/w
 var light=float((row+roundi(absf(x)*8.))%5)*.25
 batches[style].append([Transform3D(b,p),Color(light+(2. if taken else .0),float(shared),reach,1. if x>0. else 0.)])
 # Visual seat shells project beyond the thin walking collider. The lens
 # needs the full upper back and privacy screens, without narrowing the aisle.
 if not c.airborne:
  var half=.352 if style=="suite" else .252 if premium else .211
  var top=1.406 if style=="suite" else 1.256
  c.store_solid(AABB(p-c.origin+Vector3(-half,.32,.075),Vector3(2.*half,top-.32,.391)))
  if style=="suite":
   for s in [-1.,1.]:c.store_solid(AABB(p-c.origin+Vector3(.33*s-.052,.39,-.124),Vector3(.104,.98,.656)))
 var near_aisle=(wide and (absf(absf(x)-1.44)<.02 or absf(absf(x)-.68)<.02)) or (not wide and absf(x)<.55)
 c.hull(p+Vector3(0,.62,.359),Vector3(.10 if near_aisle else .26,1.15,.077))
 if premium and wide:
  var side=signf(x)
  var offset=.448 if absf(x)>1. else .42
  var ctr=p+Vector3(side*offset,.321,-.062)
  if c.model==0:c.hull(ctr,Vector3(.129,.641,.79))
var locations={}
func finish(c):
 for style in batches:
  var premium=style in ["suite","club"]
  var m=MultiMesh.new()
  m.transform_format=MultiMesh.TRANSFORM_3D
  m.use_custom_data=true
  m.mesh=c.b.model("seat_"+style)
  m.instance_count=batches[style].size()
  var pts=PackedVector3Array()
  for i in m.instance_count:
   var rec=batches[style][i]
   m.set_instance_transform(i,rec[0])
   if c.airborne:pts.append(rec[0].origin-c.origin)
   var custom:Color=rec[1]
   custom.a+=exposure(c,rec[0].origin-c.origin)
   m.set_instance_custom_data(i,custom)
  if c.airborne:locations[style]=pts
  var mat=c.b.mats.upholstery.duplicate()
  var shell="867c71" if premium else ("969899" if style=="slim" else "474b54")
  var belt="22665d" if c.flight[1].begins_with("5J") else "242e3a"
  var values={"fabric":Color(c.pal.fabric).lightened(.014 if premium else .061),"cap":Color(c.pal.head),
   "rim":Color(c.pal.band),"shell":Color(shell),"belt":Color(belt),"weave":c.b.tex("pierwear.png"),
   "emblem":c.surface.get_shader_parameter("brand_logo"),"motifs":c.b.mats.aero.get_shader_parameter("festival_ink"),
   "theme":float(theme),"premium":premium,"value_service":c.value_service()}
  values["cove_tint"]=Color(c.mood_tint)
  for key in values:mat.set_shader_parameter(key,values[key])
  var node=MultiMeshInstance3D.new()
  node.name="Seats_"+style
  node.layers=2
  node.multimesh=m
  node.material_override=mat
  c.add_child(node)
 batches.clear()
