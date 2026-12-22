extends RefCounted
# A local favour. No collision proxy and no dependency on the inter-station
# delivery slot. The invitation is live only while the stall is streamed.
const Errands=preload("res://scripts/suburb_partner/errands.gd")
const THANKS=["放喺窗邊，間屋都光晒。","趕上船喇，唔該晒！","今晚可以寫封信喇。","帶返去畀阿媽試吓。","熱辣辣，正呀！","飲完啱啱好去睇戲。","趁熱食，最香！"]
enum { BROWSE, ASK, PICKED, THANK }
var state=BROWSE
var customer
var parcel
var rest=.0
var elapsed=.0
var side=1.
var item=0
var idx=0
var at=.0
var kframe
var weather=-1.
var reach=.0
var carry=.0
var kit

func build(k,g,shop):
 kit=k
 kframe=k.frame
 idx=shop.SITES.keys().find(shop.code)
 # Stay on the open side of the counter. Test both sides in the local
 # frame, including the short approach and the customer's waiting spot.
 for sign0 in [1.,-1.]:
  var free=true
  for j in 6:
   var point=shop.counter*Vector3(sign0*(1.34+.18*j),.0,1.45+.095*j)
   var base=g.city.grounded(point.x,point.z)
   if absf(base.y-point.y)>.48 or not g.city.is_land(point.x,point.z) or g.city.in_shell(base):free=false
  if free:
   side=sign0
   break
  if sign0<.0:return
 customer=preload("res://scripts/human.gd").new()
 k.add_child(customer)
 customer.build(["chi","yan","ho","lin","wing","wai","wan"][idx],false)
 customer.accessorise(g.bank,true)
 customer.transform=kframe.rotated_local(Vector3.UP,-side*2.13)
 customer.set_deck(customer.position.y)
 parcel=MeshInstance3D.new()
 parcel.mesh=BoxMesh.new()
 parcel.mesh.size=Vector3(.31,.24,.21)
 parcel.mesh.material=StandardMaterial3D.new()
 parcel.visible=false
 customer.add_child(parcel)
 Errands.decorate(parcel)
 for mesh in customer.find_children("*","MeshInstance3D",true,false):
  mesh.layers=2
  mesh.visibility_range_end=46.
  mesh.visibility_range_end_margin=5.
 place(.0)
 reset()
 customer.animate(.016,.0,false,false,.0)

func place(t):
 customer.position=kframe*Vector3(side*lerpf(1.34,2.24,t),0,lerpf(1.45,1.925,t))
 customer.position.y=kit.ground(customer.position)

func reset():
 state=BROWSE
 rest=.0
 reach=.0
 carry=.0
 if parcel:parcel.visible=false
 if customer and customer.suit and customer.suit.get_blend_shape_count()>=3:customer.suit.set_blend_shape_value(1,.0)

func tick(g,dt,shop):
 if not customer:return
 elapsed+=dt
 if elapsed>.25:elapsed=.25
 var r=customer.global_position.distance_squared_to(g.player.global_position)
 if r>2500. or (r>144. and elapsed<.12):return
 var step=elapsed
 elapsed=.0
 if step<=.0:return
 if weather!=g.air.showers:
  weather=g.air.showers
  customer.weather(g.bank,weather)
  if customer.cover:customer.cover.layers=2
 rest+=step
 var cycle=7. if g.air.clock_id in [0,2] else 12.
 var out=state==THANK or (state==BROWSE and fmod(rest,cycle)>cycle*.53)
 var prev=at
 if r>.94:at=move_toward(at,1. if out else .0,step*.87)
 place(at)
 var destination=shop.counter.origin-customer.global_position
 if absf(prev-at)>.0001:
  destination=kframe.basis*Vector3(side*.9,0,.475)*signf(at-prev)
 elif r<8.4:destination=g.player.global_position-customer.global_position
 customer.rotation.y=rotate_toward(customer.rotation.y,atan2(destination.x,destination.z),step*4.2)
 customer.observe(g.player.global_position,step,r<16.)
 customer.animate(step,absf(at-prev)/step,false,false,.0)
 # Offer the left palm while waiting and ease the elbow down under
 # the bag's weight. The right hand stays available for the umbrella.
 var receiving=state==PICKED and r<5.6
 reach=move_toward(reach,1. if receiving else .0,step*3.2)
 carry=move_toward(carry,1. if parcel.visible else .0,step*3.8)
 var weight=maxf(reach,carry)
 if weight>.0:
  var swing=.064*sin(rest*3.5)*carry
  pose("ArmL",Vector3(-.16-.42*reach+swing,.012,.16),weight)
  pose("ElbowL",Vector3(-.32-.81*reach,-.08,.0),weight)
  pose("HandL",Vector3(.16*reach,-.21,.06),weight)
  if customer.suit and customer.suit.get_blend_shape_count()>=3:
   customer.suit.set_blend_shape_value(1,.89*carry)
 if parcel.visible:parcel.position=customer.palm("L")-Vector3.UP*.235

func pose(name0,angles,weight):
 var joint=customer.bones[name0]
 var current=customer.rig.get_bone_pose_rotation(joint)
 var goal=customer.initial[name0]*Quaternion.from_euler(angles)
 customer.rig.set_bone_pose_rotation(joint,current.slerp(goal,smoothstep(.0,1.,weight)))

func close(g,shop):
 if not customer or state==THANK or shop.choice>=0 or Errands.current(g.districts.memory)!="":return false
 var p=shop.counter.affine_inverse()*g.player.position
 return (p.x*side>=1.49 or p.z>=2.42) and customer.global_position.distance_squared_to(g.player.global_position)<2.89

func request(g):
 return posmod(idx+g.air.clock_id+int(g.air.showers>.01),2)

func hint(g,shop):
 if state==PICKED:return "递给街坊  ·  "+shop.site[6+item]
 if state==ASK:return "再按取消  ·  到柜台"+("右边" if item else "左边")+"取"+shop.site[6+item]
 return "街坊搭单  ·  "+shop.site[6+request(g)]

func talk(g,shop):
 if state==BROWSE:
  state=ASK
  item=request(g)
  g.notice(("落雨喇，" if weather>.01 else "唔好意思，")+"可唔可以幫我買"+shop.site[6+item]+"？   柜台"+("右边" if item else "左边"),4.)
 elif state==ASK:
  reset()
  g.notice("已取消搭单",2.)
 else:
  state=THANK
  parcel.mesh.material.albedo_color=Color(shop.site[8+item]).lerp(Color("fff0cc"),.42)
  parcel.position=customer.palm("L")-Vector3.UP*.235
  parcel.visible=true
  var memory=g.districts.memory
  var key="neighbour_"+shop.code
  var title="街坊回礼" if not memory.has(key) else "老街坊"
  memory[key]=true
  var count=0
  for code in shop.SITES:
   if memory.has("neighbour_"+code):count+=1
  g.notice(THANKS[idx]+"    "+title+"  %d / %d"%[count,shop.SITES.size()],4.2)
