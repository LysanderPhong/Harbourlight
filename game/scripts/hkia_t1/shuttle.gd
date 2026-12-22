extends "res://scripts/stationkit.gd"
const SEA="00675e"
const BLUE="092952"
const SUN="ffcd3a"
var curb_service=""
var panels=[]
var displays=[]
func service(flight,gate,back):
 for display in displays:
  var kai=gate.begins_with("R")
  display.text=flight+"   /   "+(("啟德" if kai else "T1  L4") if back else gate if kai else "R"+gate)
func doors(open,apron_side=false):
 for panel0 in panels:
  var boarding_side=(panel0.position.z<0.)==apron_side
  panel0.position.x=panel0.get_meta("side")*(1.37 if open and boarding_side else .45)
func build():
 var at=Vector3.ZERO
 block(at-Vector3.UP*.112,Vector3(12.,.221,3.16),STEEL,METAL)
 box(at+Vector3.UP*2.72,Vector3(12.,.19,3.18),SHELL,PANEL)
 for s in [-1.,1.]:
  var side=at+Vector3.BACK*1.54*s
  for dx in [-3.45,3.45]:
   box(side+Vector3(dx,.29,.064*s),Vector3(5.09,.54,.069),SEA,PANEL)
   box(side+Vector3(dx,.62,.064*s),Vector3(5.09,.08,.072),SUN,PANEL)
  box(side+Vector3(0,2.55,.074*s),Vector3(12.,.22,.09),BLUE,PANEL)
  text3("HKG    /    APRON SHUTTLE" if curb_service=="" else "HKG    /    TERMINAL LINK",side+Vector3(3.45,.785,.081*s),.196,BLUE,0. if s>0 else PI,4.66)
  var dest=text3("HKG   /   T1",side+Vector3(0,2.54,.128*s),.165,SUN,0. if s>0 else PI,2.65)
  dest.shaded=false
  displays.append(dest)
  for dx in [-3.92,3.92]:
   var axle=side+Vector3(dx,.243,.0)
   rod(axle,axle+Vector3.BACK*.17*s,.4,BLACK,PANEL)
   rod(axle+Vector3.BACK*.17*s,axle+Vector3.BACK*.183*s,.224,SILVER)
  for dx in [-2.44,2.44]:
   box(side+Vector3(dx,1.27,.077*s),Vector3(.077,2.51,.059),BLACK,METAL)
  for dx in [-5.71,5.71]:
   strip(side+Vector3(dx,.34,.111*s),Vector3(.151,.17,.043),"ff9642",1.3)
  for half in [-1.,1.]:
   var centre=side+Vector3.RIGHT*half*3.45
   block(centre+Vector3.UP*.49,Vector3(5.1,.98,.106),SHELL,PANEL)
   block(centre+Vector3.UP*1.81,Vector3(5.1,1.66,.08),"7699ad",GLASS)
   var leaf=MeshInstance3D.new()
   leaf.layers=2
   leaf.mesh=BoxMesh.new()
   leaf.mesh.size=Vector3(.89,2.43,.054)
   var paint=StandardMaterial3D.new()
   paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   paint.albedo_color=Color("417a97a4")
   leaf.material_override=paint
   leaf.position=side+Vector3(half*.45,1.22,s*.15)
   leaf.set_meta("side",half)
   panels.append(leaf)
   add_child(leaf)
  for j in 8:
   post(side+Vector3((-.93 if j==3 else .93) if j in [3,4] else j*1.63-5.72,1.34,0.),.065,2.68,BLACK)
   if j in [1,2,5,6]:seats(side+Vector3(j*1.63-5.72,0,-s*.47),2,PI if s>0 else 0.,"176986")
  for dx in [-3.,-1.,1.,3.]:
   var pole=side+Vector3(dx,1.32,-s*.64)
   post(pole,.034,2.64,SUN)
   post(pole,.043,.36,SEA)
   rod(pole+Vector3(0,.78,0),pole+Vector3(0,.78,-.43*s),.026,SUN)
   for wire in [-.089,.089]:
    rod(pole+Vector3(0,.78,-s*.39),pole+Vector3(wire,.54,-s*.39),.015,SUN)
   rod(pole+Vector3(-.089,.54,-s*.39),pole+Vector3(.089,.54,-s*.39),.023,BLACK)
  strip(side+Vector3(0,2.579,-s*.69),Vector3(11.2,.038,.12),WARM)
  block(at+Vector3(s*5.92,.48,0),Vector3(.16,.96,3.1),STEEL,METAL)
  block(at+Vector3(s*5.92,1.75,0),Vector3(.1,1.57,3.1),"88b4bd",GLASS)
  post(at+Vector3(s*5.92,1.6,0),.035,2.06,BLACK)
  box(at+Vector3(s*5.92,2.42,0),Vector3(.19,.41,3.1),BLUE,PANEL)
  var lcd=text3("HKG   /   T1",Vector3(s*5.79,2.4,0),.202,SUN,-s*PI*.5,2.76)
  lcd.shaded=false
  displays.append(lcd)
 # Equipment pod, panel seams and glazing seals give the apron coach a
 # finished roof instead of a bare box silhouette.
 block(at+Vector3(-.35,2.884,0.),Vector3(6.75,.20,1.92),"d5dcdd",PANEL)
 for dx in [-2.34,.0,2.34]:
  box(at+Vector3(-.35+dx,2.997,0.),Vector3(1.88,.034,1.5),"68757b",METAL)
  for dz in [-.62,.62]:strip(at+Vector3(-.35+dx,3.019,dz),Vector3(1.46,.009,.05),"1c272c",.24)
 box(at+Vector3(4.74,2.87,0.),Vector3(.72,.12,1.52),SHELL,PANEL)
 for s in [-1.,1.]:
  box(at+Vector3(s*5.991,.374,0.),Vector3(.155,.31,3.135),"263238",METAL)
  box(at+Vector3(s*6.073,.49,0.),Vector3(.028,.055,1.12),SUN,PANEL)
  for dz in [-1.09,1.09]:
   if s>0.:strip(at+Vector3(s*6.068,.53,dz),Vector3(.018,.16,.34),"fff0c5",2.5)
   else:strip(at+Vector3(s*6.068,.55,dz),Vector3(.018,.145,.29),"ff4038",1.7)
  for dz in [-1.42,1.42]:
   post(at+Vector3(s*5.955,1.36,dz),.047,2.53,BLACK)
  box(at+Vector3(s*5.968,1.24,0.),Vector3(.036,.065,2.73),BLACK,METAL)
  # Continuous dark sill below the turquoise waist bands.
  box(at+Vector3(-.12,.158,s*1.602),Vector3(11.42,.18,.036),"1b3035",PANEL)
  box(at+Vector3(-2.15,1.13,s*1.592),Vector3(3.63,.075,.026),SHELL,PANEL)
  for dx in [-1.72,-.86,.86,1.72]:
   rod(at+Vector3(-2.15+dx,1.135,s*1.607),at+Vector3(-2.15+dx,1.135,s*1.625),.045,SILVER)
  # Roof-level grab rail and corner marker repeat along the whole flank.
  rod(at+Vector3(-5.68,2.67,s*1.63),at+Vector3(5.68,2.67,s*1.63),.036,SILVER)
  for dx in [-5.3,-2.65,2.65,5.3]:
   post(at+Vector3(dx,2.61,s*1.63),.042,.14,SILVER)
   strip(at+Vector3(dx,.92,s*1.612),Vector3(.12,.035,.018),"ffb45a",1.05)
 if curb_service!="":
  for display in displays:display.text=curb_service
  doors(false)
  return
 for i in 4:
  var sign0=-1. if i%2==0 else 1.
  var loc=Vector3([-4.09,-2.46,2.43,4.06][i],.51,sign0*1.07)
  var guest=e.add_passenger(["lei","ho","wan","chi"][i],loc,PI if sign0>0 else .0,true,false,self)
  guest.set_deck(0.,.51)
 lamp(at+Vector3.UP*2.41,WARM,1.34,7.)
