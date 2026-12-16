extends "res://scripts/stationkit.gd"
func build():
 radius=80.
 detail=e.wek_board[1]+"   /   返程候车区"
 deck(.0)
 polish(.0,.217)
 start=Vector3(.0,.033,6.112)
 look=.0
 floorplate(-11.,11.,-12.,9.,.0)
 box(Vector3(0.,5.837,-1.5),Vector3(22.,.418,21.),SHELL,PANEL)
 for z in [-12.,9.]:
  block(Vector3(.0,2.804,z),Vector3(22.,5.763,.327),SHELL,PANEL)
 for s in [-1.,1.]:
  block(Vector3(11.*s,2.826,-1.5),Vector3(.421,5.763,21.),STEEL,PANEL)
  for z in [-7.925,-1.441,5.033]:
   upright(Vector3(9.645*s,.0,z),5.67,1.074,LIGHT)
   seats(Vector3(5.368*s,.0,z),7,.0,"405672")
   seats(Vector3(s*5.368,.0,z-1.033),7,PI,"405672")
   lamp(Vector3(5.242*s,4.419,z),PAPER,5.682,12.772,false,.091)
   strip(Vector3(5.141*s,5.572,z),Vector3(.114,.108,6.043),LIGHT,2.441)
   for k in [0,1]:
    visitor(["chi","wan","yat","lin","wing","ho"][posmod(int(z*2.)+int(s)*2+k,6)],Vector3(5.368*s+(k-.5)*1.25,.0,z+.021),.0,["chat","news"][k],k,true)
  for k in 8:
   box(Vector3(10.665*s,2.447,7.533-2.567*k),Vector3(.127,4.885,2.512),"99a6ae",GLASS)
  strip(Vector3(9.121*s,4.544,-1.5),Vector3(.211,.172,20.636),PAPER,1.882)
 turnstile(Vector3(.0,.0,-6.224),5,1.421,STEEL,SILVER,false)
 hanger(Vector3(.0,3.112,-5.991),7.172,.998,5.362,"往   香港西九龍","To Hong Kong West Kowloon",JADE)
 var at=Vector3(.0,3.845,-11.789)
 panel(at,11.317,e.wek_board[1],e.wek_board[2],.0,AMBER,1.822,"0e3752")
 for i in range(-2,3):
  var x=i*1.523
  block(Vector3(x,1.281,-11.514),Vector3(1.486,2.584,.17),"4a625f",GLASS)
  for sign0 in [-1.,1.]:rod(Vector3(x+.671*sign0,.0,-11.316),Vector3(x+.671*sign0,2.534,-11.316),.027,SILVER)
 lamp(Vector3(.0,4.927,.0),PAPER,6.375,17.968,false,.021)
 adapt()
func adapt():
 g.air.env.ambient_light_color=Color("e7e5de")
 g.air.env.ambient_light_energy=.387
 mood(.941,false,.0)
func fit(q:Vector3):return Vector3(clampf(q.x,-10.611,10.611),clampf(q.y,.144,5.225),clampf(q.z,-11.585,8.646))
func label()->String:return "乘高铁返回西九龙"
func hints()->String:return "穿过闸机乘车    ·    Q  快速返港"
func interact():
 e.wek_way_back=true
 e.move_west("cabin")
func use():interact()
func action():
 e.wek_route=-1
 e.wek_way_back=false
 e.move_west("hall")
func tick(dt:float):
 total+=dt
 station_clock(dt)
 if local().z< -7.381 and g.motion.z< -.128:interact()
