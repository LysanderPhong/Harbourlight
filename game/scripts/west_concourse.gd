extends "res://scripts/west_depot.gd"

func build():
 trace_layout="west"
 radius=REGION
 theme=ENAMEL
 polished_storeys=LEVELS
 deck(B3,Vector4(6.,9.,6.2,.779),LIGHT)
 polish(G,.298)
 open_sky()
 roof_structure()
 decks()
 boards()
 trading()
 services()
 passengers()
 depot()
 for s in [-1.,1.]:
  var pos=Vector3(15.71*s,G,84.722)
  for k in [-1.,1.]:
   block(pos+Vector3(k*2.36,1.588,.0),Vector3(.174,3.254,1.927),SILVER,METAL)
   strip(pos+Vector3(k*2.182,1.422,-.845),Vector3(.096,2.793,.074),WHITE,1.91)
  panel(pos+Vector3(.0,3.024,-.948),5.197,"↑   港鐵    "+("柯士甸站" if s>0 else "九龍站"),"MTR    "+("Austin" if s>0 else "Kowloon"),PI,AMBER,1.021,"113454")
  panel(pos+Vector3(.0,3.024,-1.081),5.197,"↑   港鐵    "+("柯士甸站" if s>0 else "九龍站"),"MTR    "+("Austin" if s>0 else "Kowloon"),.0,AMBER,1.021,"113454")
 if not publish_surfaces:
  car_system=preload("res://scripts/express_stock.gd").new()
  add_child(car_system)
  car_system.spawn_trains(self)
  car_system.view_platform(Vector3(.0,G,PORT))
 start=Vector3(.0,G+.039,PORT-3.81)
 if e.wek_spot.is_finite():
  start=e.wek_spot
  look=e.wek_yaw
  e.wek_spot=Vector3.INF
 tilt=.016
 board_time=e.wektime
 current_deck=level(start)
 detail=LEVEL_NAME[current_deck]
 weather()
 print("WEST  ",primitives," pieces ",flights.size()," stair lanes ",plates.size()," floor plates")

var zone_visibility=-1
var regular_labels=false
func cull_decks(eye:Vector3):
 # Only the seven stair wells reveal the train shed from departures.
 # Always keep the structural soffit, stair landings and roof shadows.
 var see_tracks=eye.y<11.9 and eye.z< -29.
 var see_hall=eye.y>4.6 or eye.z> -102.
 var mask=int(see_tracks)+2*int(see_hall)
 if mask==zone_visibility:return
 zone_visibility=mask
 if not regular_labels:
  regular_labels=true
  for node in get_children():
   if node is Label3D or node is OmniLight3D:
    if node.position.y<=5.43 and node.position.z< -42.:
     level_groups[1].append(node)
    elif node.position.y>6.42 and node.position.z> -58.:
     level_groups[2].append(node)
 for node in level_groups[1]:node.visible=see_tracks
 for node in level_groups[2]:node.visible=see_hall
 for person0 in e.occupants:
  person0.visible=see_hall if person0.position.y>5.691 else see_tracks

func adapt():
 g.cam.far=radius
 weather()
func height_at(q:Vector3)->float:return ground_height(q,LEVELS)
func fit(q:Vector3):
 return Vector3(clampf(q.x,-53.686,53.686),clampf(q.y,.181,52.46),clampf(q.z,DEEP+.257 if q.y<5.333 else -98.52,85.77))

func level(q:Vector3):
 return clampi(roundi(q.y/6.582),0,4)
func exit_link():
 var p=local()
 if p.y>G-.25 and p.z>79.22 and absf(absf(p.x)-15.71)<2.456:return "AUS" if p.x>.0 else "KOW"
 return ""
func label()->String:
 if exit_link()!="":return "经连廊换乘 "+("柯士甸站" if exit_link()=="AUS" else "九龙站")
 if close_to_lounge(local()):return "进入候车室"
 var k=near_checkout(local())
 if k>=0:return "选购  "+SHOP_SIGN[tills[k][2]][0]
 return guide_label()
func hints()->String:
 var nav=platform_hint(local())
 if not nav.is_empty():return nav+"    ·    F  改签"
 return ["沿站台前往列车","前往检票闸口乘车","前往侧廊下至 B3","沿中庭扶梯下至 B3","沿楼梯进入票务大堂"][current_deck]+"    ·    Q  出站"
func interact():
 if exit_link()!="":
  e.metro.from_west(e,exit_link())
  return
 if close_to_lounge(local()):
  e.wek_spot=LOUNGE+Vector3(2.59,.033,.0)
  e.wek_yaw=-PI*.5
  e.west_lounge(true)
  return
 var k=near_checkout(local())
 if k>=0:
  order_at(k)
  return
 guide_action()
func use():
 if near_checkout(local())>=0 or close_to_lounge(local()):interact()
 else:screen()
func action():e.leave()
func tick(dt:float):
 total+=dt
 station_clock(dt)
 if car_system:
  var eye=g.cam.position-e.ORIGIN
  car_system.view_platform(eye)
  cull_decks(eye)
 current_deck=level(local())
 detail=LEVEL_NAME[current_deck]
 e.wektime=board_time
 if e.wek_route>=0:detail+="   ·   "+SERVICES[e.wek_route][0]
 check_boarding(dt)
 if e.interior!=self:return
 var p=local()
 if p.z>84.86 and g.motion.z>.16 and exit_link()!="":
  e.metro.from_west(e,exit_link())
  return
