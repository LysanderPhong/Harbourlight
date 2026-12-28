extends "res://scripts/terminal.gd"
# Use T1's actual island, kiosks, e-gates, passengers and LCD hardware.
# These modules are in the outdoor world, independent of the Metro room.
var site
var signs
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
 b=g.bank
 surface=k.terminal_finish.material
 signs=k.get_node_or_null("KaiWayfinding")
 if signs==null:
  signs=preload("res://scripts/hkia_t1/kai_signs.gd").new()
  signs.name="KaiWayfinding"
  k.add_child(signs)
  signs.setup(self)
 var desks=island>=0
 # The 10 gates share one local x-axis. Use interior.gd's 86 m bins to
 # frustum-cull distant furniture. Each check-in island stays a single set.
 annex=not desks
 var axis=k.AXES*Basis(Vector3.UP,-PI*.5 if desks else 0.)
 var start=k.at([125.,158.,242.,275.][island],-.05,-464.)-axis*Vector3(73.,0.,MID) if desks else k.at(.0,-.05,-412.-MID-13.)
 transform=Transform3D(axis,start)
 schedule=k.departures.rows
 flight_pick=k.departures.selected
 if desks:
  island_row(island,0.)
  clear_old_signs()
  for v in [-1,1]:
   for j in 4:
    person(["lei","chi","yan","ho"][j],p(61.+j*6.204,0.,v*1.32),.0 if v>0 else PI)
 else:
  if DisplayServer.get_name()!="headless":
   lcds=preload("res://scripts/hkia_t1/kai_display.gd").new()
   add_child(lcds)
   lcds.setup(self)
  for j in 10:
   var code=schedule[j][4]
   day_picks[code]=j
   spot[j]=Vector2(k.stand(j),13.)
   var first=get_child_count()
   pier_gate(j,code)
   gate_signs(j,code,first)
  for i in 2:
   var x=122.+156.*i
   var z=-1.
   var place=p(x,0.,z)
   block(place+Vector3.UP*.54,Vector3(5.,1.08,1.12),NAVY,PANEL)
   box(place+Vector3.UP*1.12,Vector3(5.1,.093,1.24),IVORY,MARBLE)
   coach_sign(i,place)
   for side in [-1.,1.]:
    post(place+Vector3(side*2.26,2.1,0.),.06,2.3,SILVER)
    preload("res://scripts/display_finish.gd").monitor(self,place+Vector3(side,1.44,0.),0.,.69,.38)
    person("lei" if side>0 else "chi",place+Vector3(side,0.,1.13),PI)
  preload("res://scripts/hkia_t1/kai_lounge.gd").new().install(k,self)
 signs.flush()
 for lamp0 in lights:
  lamp0.distance_fade_enabled=true
  lamp0.distance_fade_begin=32.
  lamp0.distance_fade_length=13.
 bake()
 for node in find_children("*","VisualInstance3D",true,false):
  node.layers=2
  if node is Label3D:node.visibility_range_end=72.
  elif node is MultiMeshInstance3D and annex:
   node.visibility_range_end=204.
   node.visibility_range_end_margin=35.
  elif node is MeshInstance3D and node.visibility_range_end==0.:node.visibility_range_end=78.
func refresh():
 flight_pick=site.departures.selected
 if lcds:lcds.update()

# The end towers, their suspension hardware and directions belong to the
# wider joinery built by kai_lounge. Keep the original solid footprint.
func island_logo(_row,_at,_yaw,_width):
 pass

func old_sign(pos):
 # Retire the T1 queue boards, which sit at eye height across the new LCDs.
 if absf(absf(pos.z-MID)-4.109)<.01 and pos.y>.82 and pos.y<1.8:return true
 return (absf(pos.x-55.656)<1.042 or absf(pos.x-89.761)<1.042) and absf(pos.z-MID)<1.543 and pos.y>.8

func clear_old_signs():
 for key in groups:groups[key]=groups[key].filter(func(item):return not old_sign(item[0].origin))
 for node in get_children():
  if node is Label3D and old_sign(node.position):node.free()

func desk_type(row,j,at,yaw,lower):
 var ax=Basis(Vector3.UP,yaw)
 var index="ABCD".find(row)
 signs.mount(self,"class%d%d"%[index,j/10],at-ax.x*.273,yaw,1.75,.79)
 signs.mount(self,row+"%02d"%(j+1),at+ax.x*.875,yaw,.545,.79)
 signs.mount(self,operator_at(row,j),lower,yaw,1.446,.402)
 box(at-ax.y*.412,Vector3(2.31,.026,.044),"657789",METAL,yaw)
 strip(at+ax*Vector3(1.019,-.411,.025),Vector3(.056,.012,.011),"56c2b3",.93,yaw)

func gate_signs(j,code,first):
 var plane=Basis(Vector3.UP,PI)
 var base=p(spot[j].x,0.,spot[j].y)
 var q=base+plane*Vector3(-5.371,0.,1.111)
 # Remove the duplicate T1 number, giant arrows and temporary lane labels.
 for node in get_children().slice(first):
  if node is Label3D and (node.text==code or node.text in ["←","→","登機閘口   Gate","登機閘   Gate"] or node.text.contains("\n") or node.text.begins_with("登機閘口    GATE")):node.free()
 # Oak panels carry the counter and leave the gate number on the pylon.
 var fascia=base+plane*Vector3(-1.981,.62,.644)
 box(fascia,Vector3(3.861,.79,.073),"593a2f",WOOD,PI)
 for n in 36:
  box(fascia+plane*Vector3((n-17.5)*.106,.0,.039),Vector3(.084,.776,.056),"a67148" if n%3 else "b38157",WOOD,PI)
 strip(fascia+plane*Vector3(.0,.384,.065),Vector3(3.84,.024,.034),"ffe5bc",1.13,PI)
 for n in [-1.,1.]:box(fascia+plane*Vector3(n*1.912,.0,.049),Vector3(.04,.798,.059),BRASS,METAL,PI)
 for k in [-1.,1.]:
  var axis=Basis(Vector3.UP,PI+k*PI*.5)
  signs.mount(self,"right" if k>0 else "left",q+axis*Vector3(0.,3.07,.937),PI+k*PI*.5,1.11,1.573)
  box(q+plane*Vector3(.899*k,2.02,.618),Vector3(.047,3.99,.051),"71818b",METAL,PI)
 box(q+plane*Vector3(.0,3.081,.641),Vector3(1.717,1.735,.071),"1b293a",METAL,PI)
 signs.mount(self,code,q+plane*Vector3(.0,3.081,.686),PI,1.664,1.68)
 strip(q+plane*Vector3(.0,2.145,.661),Vector3(1.646,.028,.029),"56c2b3",.97,PI)
 for n in 3:
  var center=base+plane*Vector3([-1.264,2.389,4.436][n],1.224,5.023)
  signs.mount(self,"queue"+str(n),center,PI,.735,.426)
  box(center+Vector3.UP*.227,Vector3(.774,.028,.045),"82909b",METAL,PI)

func coach_sign(idx,place):
 var at=place+Vector3.UP*3.55
 box(at,Vector3(9.26,1.662,.233),"152130",METAL)
 box(at+Vector3.FORWARD*.118,Vector3(9.131,1.582,.067),"0a1523",PANEL)
 signs.mount(self,"coach"+str(idx),at+Vector3.FORWARD*.16,PI,9.04,1.54)
 box(at+Vector3.DOWN*.849,Vector3(9.276,.049,.261),"88929b",METAL)
 strip(at+Vector3(.0,-.884,.0),Vector3(8.84,.023,.092),"ffeac0",1.46)
 for side in [-1.,1.]:
  var rod0=at+Vector3(side*3.729,.809,.0)
  post(rod0+Vector3.UP*.222,.041,.449,SILVER)
  post(rod0+Vector3.UP*.424,.085,.081,CHARCOAL)
