extends "res://scripts/hkia_t1/cabin.gd"
# Keep the L1 datum, pressure liner, aisle and camera of the contact cabin.
# Only the approach to L1 changes. Floor sampling follows the tread noses.
const START=4.
const TOP=15.5
const GOLDEN="ffbe2e"
const ENAMEL="ebf0ed"
const NAVY_BLUE="163753"

func level(q):
 var p=inverse*q
 var t=smooth_grade(p.z)
 var count=ceili(drop/.175)
 # Place the soles on the real tread; blend only across its nosing.
 var u=t*count
 var mid=floorf(u+.5)
 return transform.origin.y+drop*clampf((mid+smoothstep(-.19,.19,u-mid)-.5)/count,.0,1.)

func foot():
 return 8.35 if model in [4,5] else START

func smooth_grade(z):
 return clampf((z-foot())/(TOP-foot()),0.,1.)

func camera_fit(q,player):
 var p=inverse*player
 # The waiting lane is wider than the stairs. Only cross to the cabin
 # clamp at the top landing, never when sidestepping beside the coach.
 if p.z>15.6 and p.x>.77:return super.camera_fit(q,player)
 var eye=inverse*q
 # The coach door is at -7.02 in the L1 frame. Leave room for the lens.
 eye.z=clampf(eye.z,-6.78,17.77)
 var rail=.716 if model in [4,5] else .936
 if p.z<foot()-.26 and absf(p.x)>rail:eye.z=minf(eye.z,foot()-.32)
 var width=rail if maxf(eye.z,p.z)>foot()-.29 else 2.37
 eye.x=clampf(eye.x,-width,width)
 eye.y=maxf(eye.y,drop*smooth_grade(eye.z)+.48)
 if eye.z>14.5:eye.y=minf(eye.y,drop+2.25)
 return transform*eye

func build():
 if loading_step>0:return
 # Share the new cabin's palette, slope shader and light rig before building
 # the air-stair surround. This subclass does not run Cabin.build() itself.
 prepare_cabin_style()
 stair_frame()
 preload("res://scripts/hkia_t1/open_leaf.gd").new().build(self)
 cabin()

# Outside the terminal only the ladder is required. Share its exact tread
# and handrail geometry, without a second passenger deck or moving bodies.
func exterior(field,tf,kind,row):
 transform=tf
 transform.origin.y=0.
 model=kind
 flight=row
 drop=LEVEL[kind]-.31
 origin=Vector3(AXIS,drop,DEPTH)
 airborne=true
 finishes(field.bank)
 surface.set_shader_parameter("deck",field.position.y)
 stair_frame()
 preload("res://scripts/hkia_t1/open_leaf.gd").new().build(self)
 bake()
 camera_solids.clear()
 for child in get_children():
  if child is GeometryInstance3D:
   child.layers=2
   child.visibility_range_end=390.
   child.visibility_range_end_margin=35.

# Conservative port-side skin limits at the L1 jambs in the paired
# aircraft meshes, in the stair frame. Only the narrow sill spans the opening.
const LIMITS=[2.25,2.025,2.38,2.26,3.09,3.09,1.83,2.27,1.58]
func guard(sign0,half,offset):
 var latch=LIMITS[model]-(.54 if sign0<0. else .0)
 var start=-half if sign0>0. else minf(half,latch-.09)
 var width=latch-start
 var edge=Vector3((latch+start)*.5,drop+.53,17.+sign0*offset)
 block(edge,Vector3(width,1.06,.104),ENAMEL,PANEL)
 box(edge+Vector3.UP*.531,Vector3(width,.086,.118),GOLDEN,METAL)
 box(edge+Vector3.RIGHT*(width*.5-.034),Vector3(.073,1.08,.123),"26343a",FABRIC)

func stair_frame():
 var nb=model in [4,5]
 var bottom=foot()
 var half=.91 if nb else 1.17
 var count=ceili(drop/.175)
 var run=(TOP-bottom)/count
 for i in count:
  var at=Vector3(0,drop*(i+.5)/count,bottom+run*(i+.5))
  box(at-Vector3.UP*.105,Vector3(2.*half+.08,.21,run+.01),"506477",METAL)
  if nb:
   for j in 3:box(at+Vector3(0,.0035,run*(.215*j-.218)),Vector3(1.714,.007,.014),"a6b3b7",METAL)
  strip(at+Vector3(0,.006,-run*.45),Vector3(2.*half-.02,.013,.04),GOLDEN,.72)
 # A bevel bridges the half-riser between the top tread and L1 landing.
 beam(Vector3(0,drop-drop*.5/count-.024,TOP-run*.56),Vector3(0,drop-.022,TOP+.045),2.*half,.052,ENAMEL,METAL)
 var a=Vector3(0,0,bottom)
 var b0=Vector3(0,drop,TOP)
 for sign0 in [-1.,1.]:
  var side=Vector3(sign0*half,0,0)
  var front=a+side
  var rear=b0+side
  beam(front+Vector3.UP*.13,rear+Vector3.UP*.13,.125,.67,ENAMEL,PANEL)
  beam(front+Vector3.UP*.23,rear+Vector3.UP*.23,.137,.132,NAVY_BLUE,PANEL)
  for y in [.67,1.08]:
   rod(front+Vector3.UP*y,rear+Vector3.UP*y,.044,GOLDEN)
  for i in 10:
   var at=front.lerp(rear,i/9.)
   post(at+Vector3.UP*.65,.038,.88,SILVER)
   if i%2==0:strip(at-Vector3.RIGHT*sign0*.071+Vector3.UP*.33,Vector3(.034,.063,.21),"fff3ca",1.6)
  if nb:
   hull(Vector3(sign0*.975,2.,(bottom+TOP)*.5),Vector3(.144,6.,TOP-bottom+.1))
   for z in [10.91,14.22]:
    var axle_nb=Vector3(sign0*.704,.303,z)
    rod(axle_nb,axle_nb+Vector3.RIGHT*sign0*.233,.303,BLACK,PANEL)
    rod(axle_nb,axle_nb+Vector3.RIGHT*sign0*.246,.144,SILVER)
    post(Vector3(sign0*1.042,.315,z),.06,.63,TRIM,METAL)
    post(Vector3(sign0*1.042,.055,z),.155,.11,GOLDEN)
   beam(Vector3(sign0*.65,.473,10.8),Vector3(sign0*.65,drop-.26,15.8),.102,.169,SILVER,METAL)
   beam(Vector3(sign0*.65,.473,14.54),Vector3(sign0*.65,1.58,12.34),.086,.127,NAVY_BLUE,METAL)
   var x=sign0*.772
   var pivot=Vector3(x,1.535,13.05)
   var foot0=Vector3(x,.608,14.918)
   var top0=Vector3(x,drop-.286,16.924)
   beam(foot0,top0,.14,.19,"708498",METAL)
   beam(Vector3(x,.54,11.01),top0,.116,.146,NAVY_BLUE,METAL)
   rod(foot0,pivot,.071,SILVER)
   rod(foot0,foot0.lerp(pivot,.61),.127,GOLDEN)
   for j in 2:
    var anchor=Vector3(x,.43,11.56+j*1.43)
    box(anchor,Vector3(.145,.406,1.24),"354550",METAL)
    for k in 7:box(anchor+Vector3(.08*sign0,0,.086*k-.29),Vector3(.018,.27,.039),"80909b",METAL)
   rod(pivot,pivot+Vector3.RIGHT*sign0*.122,.122,SILVER)
   guard(sign0,half,1.06)
   continue
  hull(Vector3(sign0*1.25,3.,9.67),Vector3(.15,8.,11.6))
  for z in [8.,13.75]:
   var axle=Vector3(sign0*.97,.425,z)
   rod(axle,axle+Vector3.RIGHT*sign0*.27,.425,BLACK,PANEL)
   rod(axle,axle+Vector3.RIGHT*sign0*.29,.224,SILVER)
   post(Vector3(sign0*1.37,.43,z),.092,.86,"8096a6")
   post(Vector3(sign0*1.37,.06,z),.226,.12,GOLDEN)
  for z in [7.,14.]:
   beam(Vector3(sign0*.86,.74,z),Vector3(sign0*.86,drop-.28,15.8),.136,.21,"8096a6")
  guard(sign0,half,1.28)
 var end=LIMITS[model]
 var span=2.66 if nb else 2.88
 box(Vector3((end-half)*.5,drop-.11,TOP+span*.5),Vector3(end+half,.22,span),"54677a",METAL)
 var lip=(3.25 if nb else 2.42)
 box(Vector3((end+lip)*.5,drop-.055,17.),Vector3(lip-end+.04,.11,1.34),ENAMEL,METAL)
 strip(Vector3(end-.042,drop+.006,17.),Vector3(.048,.012,1.34),GOLDEN,.84)
 if nb:
  for s in [-1.,1.]:
   var head=Vector3(2.708,drop-.22,17.+s*.79)
   beam(head,Vector3(.66,drop-1.045,16.39+s*.5),.126,.157,"657580",METAL)
   box(head+Vector3(-1.598,-.033,0),Vector3(3.71,.156,.124),NAVY_BLUE,METAL)
   for k in (7 if s>0. else 4):box(Vector3(1.796+.201*k,drop+.43,17.+s*1.115),Vector3(.074,.156,.022),NAVY_BLUE,METAL,.0)
  box(Vector3(-.78,drop+.971,17.61),Vector3(.211,.182,.436),NAVY_BLUE,PANEL)
  for k in 3:post(Vector3(-.78,drop+1.074,17.49+.109*k),.031,.034,["ba3232","34b28a",GOLDEN][k],PANEL)
  box(Vector3(0,.434,12.83),Vector3(1.49,.524,4.95),NAVY_BLUE,METAL)
  box(Vector3(0,.706,12.83),Vector3(1.57,.144,4.89),ENAMEL,PANEL)
  block(Vector3(-.91,drop+.526,16.8),Vector3(.11,1.052,2.62),ENAMEL,PANEL)
  box(Vector3(-.91,drop+1.052,16.8),Vector3(.125,.08,2.65),GOLDEN,METAL)
  panel(Vector3(.08,drop+.655,17.99),1.73,"←    "+flight[1],flight[3],PI,GOLDEN,.6,NAVY_BLUE)
  preload("res://scripts/hkia_t1/boarding_nb.gd").sill(self)
 else:
  box(Vector3(0,.62,11.05),Vector3(2.07,.54,7.37),NAVY_BLUE,METAL)
  box(Vector3(0,.967,11.16),Vector3(2.23,.29,7.03),ENAMEL,PANEL)
  block(Vector3(-1.17,drop+.55,16.9),Vector3(.13,1.1,2.86),ENAMEL,PANEL)
  box(Vector3(-1.17,drop+1.11,16.9),Vector3(.14,.082,2.91),GOLDEN,METAL)
  panel(Vector3(0,drop+.68,18.19),2.09,"←    "+flight[1],flight[3],PI,GOLDEN,.7,NAVY_BLUE)
 for s in [-1.,1.]:
  box(Vector3(1.18*s,.52,1.1),Vector3(.13,1.04,.15),NAVY_BLUE,METAL)
  strip(Vector3(1.18*s,1.05,1.1),Vector3(.145,.12,.16),GOLDEN)
  for z in ([-6.,-3.,0.,3.,6.,8.] if nb else [-6.,-3.,0.,3.]):
   post(Vector3(s*2.67,.54,z),.067,1.08,NAVY_BLUE,METAL)
  for y in [.5,1.]:
   rod(Vector3(s*2.67,y,-6.),Vector3(s*2.67,y,bottom-.2),.038,GOLDEN)
  hull(Vector3(s*2.67,1.,(bottom-7.28)*.5),Vector3(.17,3.,bottom+7.2))
 hull(Vector3(0,1.,-7.19),Vector3(5.4,3.,.1))
 for sign0 in [-1.,1.]:
  var edge=(2.62+half)*.5
  var at=Vector3(sign0*edge,1.,bottom-.1)
  hull(at,Vector3(2.62-half,3.,.11))
  if nb:
   box(at,Vector3(2.62-half,.086,.1),GOLDEN,METAL)
   post(at-Vector3.UP*.5,.05,1.,NAVY_BLUE,METAL)
