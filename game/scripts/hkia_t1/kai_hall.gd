extends "res://scripts/terminal.gd"
# Use T1's actual island, kiosks, e-gates, passengers and LCD hardware.
# These modules are in the outdoor world, independent of the Metro room.
var site
func local()->Vector3:return to_local(g.player.position)
func counter_airport():return "KAI TAK     香港啟德機場"
func operator_at(row,j):
 return ["CX","CX","CI","CA"]["ABCD".find(row)]
func person(style:String,at:Vector3,yaw:float,sit=false,hobby=""):
 var pos=at+Vector3.UP*(.499 if sit else .018)
 var pax=e.add_passenger(style,pos,yaw,sit,false,self)
 pax.set_deck(at.y,pos.y if sit else .0)
 return pax
func mount(game,k,island):
 site=k
 g=game
 e=g.explore
 k.add_child(self)
 carts.free()
 carts=null
 h=0.
 body=StaticBody3D.new()
 body.collision_mask=0
 add_child(body)
 finishes(g.bank)
 surface.set_shader_parameter("deck",k.THR.y-.055)
 var desks=island>=0
 var axis=k.AXES*Basis(Vector3.UP,-PI*.5 if desks else 0.)
 var start=k.at([125.,158.,242.,275.][island],-.05,-464.)-axis*Vector3(73.,0.,MID) if desks else k.at(.0,-.05,-412.-MID-13.)
 transform=Transform3D(axis,start)
 schedule=k.departures.rows
 flight_pick=k.departures.selected
 if desks:
  island_row(island,0.)
  for v in [-1,1]:
   for j in 4:
    person(["lei","chi","yan","ho"][j],p(61.+j*6.204,0.,v*1.32),.0 if v>0 else PI)
 else:
  if DisplayServer.get_name()!="headless":
   lcds=preload("res://scripts/hkia_t1/gate_display.gd").new()
   add_child(lcds)
   lcds.setup(self)
  for j in 10:
   var code=schedule[j][4]
   day_picks[code]=j
   spot[j]=Vector2(k.stand(j),13.)
   pier_gate(j,code)
  for i in 2:
   var x=122.+156.*i
   var z=-1.
   var code=["A","B"][i]
   var place=p(x,0.,z)
   block(place+Vector3.UP*.54,Vector3(5.,1.08,1.12),NAVY,PANEL)
   box(place+Vector3.UP*1.12,Vector3(5.1,.093,1.24),IVORY,MARBLE)
   panel(place+Vector3.UP*3.55,8.6,"巴士登機廳 "+code+"    "+("R01 – R07" if i==0 else "R08 – R14"),"Hong Kong International   /   HKG",PI,GOLD,1.54)
   for side in [-1.,1.]:
    post(place+Vector3(side*2.26,2.1,0.),.06,2.3,SILVER)
    preload("res://scripts/display_finish.gd").monitor(self,place+Vector3(side,1.44,0.),0.,.69,.38)
    person("lei" if side>0 else "chi",place+Vector3(side,0.,1.13),PI)
  preload("res://scripts/hkia_t1/kai_lounge.gd").new().install(k,self)
 for lamp0 in lights:
  lamp0.distance_fade_enabled=true
  lamp0.distance_fade_begin=32.
  lamp0.distance_fade_length=13.
 bake()
 for node in find_children("*","VisualInstance3D",true,false):
  node.layers=2
  if node is Label3D:node.visibility_range_end=72.
  elif node is MeshInstance3D and node.visibility_range_end==0.:node.visibility_range_end=78.
func refresh():
 flight_pick=site.departures.selected
 if lcds:lcds.update()
