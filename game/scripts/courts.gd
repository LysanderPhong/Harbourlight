extends "res://scripts/yuen_estate.gd"

# Batches live with the skyline; detailed paths and collision follow the
# street streaming grid. No per-window nodes or per-frame building work.
const PALETTE=[
 ["e7d4af","a45030","7b402d","d6baa0"], # clay tile and render
 ["eee9d9","976944","344a47","c5b9a4"], # limestone and teak
 ["d3c5ab","4b6253","333e40","9b947d"], # standing seam folded roof
 ["e1ddcb","89ada8","246064","c5b68e"], # deck access housing
 ["fff3da","568697","284b60","ccb99e"], # bays
 ["ad644b","d7935a","344546","824637"], # former workshops
 ["c2835c","9fcaad","25514f","885b48"], # green steel lofts
 ["e0d7c2","79918a","815538","c8af8c"]]
var paint
var gables=SurfaceTool.new()
var pitched=false
var ident=0
var style=0
var w=0.
var d0=0.

func build_site(map,site):
 city=map
 gables.begin(Mesh.PRIMITIVE_TRIANGLES)
 root=Node3D.new()
 root.name="Court_%02d"%site.id
 city.surface_root.add_child(root)
 for home in site.homes:
  ident=home.entry[5]%1000
  style=home.style
  paint=PALETTE[style]
  w=home.dim.x
  d0=home.dim.y
  tf=Transform3D(Basis(Vector3.UP,home.angle),Vector3(home.at.x,home.base,home.at.y))
  box(0.,-1.365,0.,2.*w,3.04,2.*d0,paint[3],1,0)
  if home.plan==0:house(home)
  else:block_of_flats(home)
  porch(home)
 if pitched:
  var wall=MeshInstance3D.new()
  wall.layers=2
  wall.mesh=gables.commit()
  var mat=StandardMaterial3D.new()
  mat.roughness=.84
  mat.vertex_color_use_as_albedo=true
  mat.cull_mode=BaseMaterial3D.CULL_DISABLED
  wall.material_override=mat
  wall.visibility_range_end=1020.
  root.add_child(wall)
 bake()
 for n in root.get_children():
  if n is MultiMeshInstance3D and n.visibility_range_end==0.:
   n.visibility_range_end=4200.
   n.visibility_range_end_margin=180.

# All glazing is set behind either jambs, projecting white sills or deep
# balcony reveals. Changing the side rotates the whole assembly, text too.
func side(frame0,i):
 var l=frame0*Transform3D(Basis(Vector3.UP,i*PI*.5),Vector3.ZERO)
 return l.translated_local(Vector3(0.,0.,d0 if i%2==0 else w))

func glass(x,y,z,b,h,salt):
 var r=fposmod(float(ident)*.372+salt*.618034,.995)
 box(x,y,z,b,h,.074,GLASS,3,1,r)
 box(x,y-.5*h,z+.057,b+.19,.116,.21,paint[3],1,1)
 box(x-b*.5,y,z+.056,.095,h+.06,.144,FRAME,2,2)
 box(x+b*.5,y,z+.056,.095,h+.06,.144,FRAME,2,2)
 box(x,y+h*.5,z+.056,b+.07,.093,.143,FRAME,2,2)

func porch(home):
 var save=tf
 tf=side(save,0)
 var beam=2.67 if home.plan==0 else 3.12
 var width=2.82 if home.plan==0 else 3.63
 box(.0,1.23,.079,width,2.54,.154,paint[2],2)
 box(.0,1.134,.166,2.45,2.28,.045,GLASS,3,1,.76)
 for s in [-1.,1.]:
  box(s*1.23,1.16,.21,.069,2.35,.08,SAND,2,2)
  box(s*.121,1.03,.277,.038,.791,.052,"d8ae76",2,2)
  box(s*width*.51,1.138,.183,.231,3.1,.355,paint[3],1)
  box(s*width*.51,1.68,.397,.105,.631,.071,GLOW,4,2)
 box(.0,1.16,.206,.077,2.34,.099,FRAME,2,2)
 box(.0,beam+.161,.89,width+1.36,.239,2.13,paint[2],2)
 box(.0,beam+.02,.86,width+1.11,.078,2.04,"aa7c4d",1)
 for j in [-1.,.0,1.]:box(j,beam-.035,1.57,.71,.026,.057,GLOW,4,2)
 box(.0,beam-.251,.228,width,.46,.067,FRAME,2)
 label(home.entry[4],Vector3(.0,beam-.251,.281),.213 if home.plan else .169)
 tf=save

func roof_panel(base,centre,width,depth,slope,colour):
 var tr=Transform3D(Basis(Vector3.BACK,slope),centre)
 tf=base*tr
 box(.0,.0,.0,width,.21,depth,colour,6,0)
 box(.0,-.119,.0,width+.025,.077,depth+.01,paint[2],2)
 for j in 13:
  box(.0,.111,(j-6.)*(depth-.13)/12.,width,.068,.079,paint[2],2,2)
 tf=base

func gable(x0,x1,y0,y1):
 pitched=true
 for s in [-1.,1.]:
  var z=s*d0
  for pt in [Vector3(x0,6.,z),Vector3(x0,y0,z),Vector3(x1,6.,z),Vector3(x1,6.,z),Vector3(x0,y0,z),Vector3(x1,y1,z)]:
   gables.set_normal(tf.basis.z*s)
   gables.set_color(Color(paint[0]).srgb_to_linear())
   gables.add_vertex(tf*pt)
 # A vertical return closes the clerestory at the pitch change.
 if style==2 and x0<0.:
  box(x1,6.852,.0,.1,1.52,2.*d0,paint[2],5,0)

func house(home):
 var base=tf
 box(.0,3.032,.0,2.*w,6.013,2.*d0,paint[0],1 if style==2 else 0,0)
 if style==1:
  # Deep, offset loggia with an open timber brise-soleil.
  box(-.5,6.24,.37,18.68,.48,16.41,IVORY,1,0)
  box(-3.46,6.91,-1.14,7.5,.94,7.31,paint[1],1,0)
  box(-3.46,7.48,-1.14,7.94,.21,7.78,IVORY,1,0)
  box(.61,3.3,.0,17.86,.31,15.4,IVORY,1,0)
  for l in 11:box(2.55+.38*l,4.69,d0+.53,.122,2.85,.45,paint[1],1)
 elif style==0:
  # Gable faces terminate below the clay panels.
  for s in [-1.,1.]:
   roof_panel(base,Vector3(s*4.47,6.84,.0),9.27,15.82,-s*.217,paint[1])
  gable(-w,0.,6.01,7.81)
  gable(.0,w,7.81,6.01)
  box(.0,7.881,.0,.25,.178,16.04,paint[2],1)
  box(-5.52,5.42,1.83,.935,4.3,1.373,paint[3],1,0)
  box(-5.52,7.64,1.83,1.233,.155,1.646,paint[2],2)
 else:
  # Staggered monopitches with a narrow clerestory over the living room.
  roof_panel(base,Vector3(-3.37,6.76,.0),11.92,16.1,.142,paint[2])
  roof_panel(base,Vector3(5.72,6.39,.0),7.11,16.1,-.133,paint[1])
  gable(-w,2.47,6.07,7.58)
  gable(2.47,w,6.83,6.06)
 for i in 4:
  tf=side(base,i)
  var hw=w if i%2==0 else d0
  for s in [-1.,1.]:
   var x=s*hw*.568
   glass(x,1.49,.067,hw*.649,2.225,i+s*.229)
   glass(x,4.561,.069,hw*.791,2.07,i+s*.371+1.)
   box(s*(hw-.341),2.86,.109,.513,6.17,.29,paint[2 if style==1 else 3],1,1)
   if style==0:
    for a in [-1.,1.]:
     box(x+a*(hw*.3245+.278),1.51,.122,.43,2.24,.117,"416358",5)
    box(x,2.83,.459,hw*.726,.166,.955,paint[1],1)
   elif style==2:
    for j in 5:box(x,2.35+.137*j,.252,hw*.68,.057,.27,paint[1],2,2)
  if i==0:
   # Shade the garden-facing rooms with narrow projecting balconies.
   for s in [-1.,1.]:
    var span=4.37 if style==0 else 5.61
    var at=s*4.58
    box(at,3.31,.60,span+.37,.166,1.37,paint[2],1)
    for q in range(15):
     box(at+span*(q/14.-.5),3.81,1.19,.035,.901,.037,paint[2],2,2)
    for x in [-.5*span,.5*span]:
     box(at+x,3.81,.638,.048,.919,.05,FRAME,2)
     box(at+x,4.258,.648,.052,.067,1.14,paint[1],1)
    box(at,4.258,1.19,span+.126,.068,.083,paint[1],1)
    box(at,3.494,1.18,span,.058,.044,FRAME,2,2)
    for x in [-1.31,1.31]:
     box(at+x,3.572,.84,1.11,.346,.439,"a2704d",1,2)
     box(at+x,3.833,.84,1.19,.25,.485,LEAF,0,2)
   if style!=0:
    for x in [-1.98,1.98]:
     box(x,1.442,.48,.231,3.747,.423,paint[2],1)
    box(0.,4.46,.111,2.43,1.863,.262,paint[1],5)
  if i==2:
   box(0.,.079,1.45,15.89,.22,3.01,"a89781",1)
   for k in 8:box(-7.22+2.041*k,2.976,1.421,.121,.174,2.977,paint[2],1)
   for x in [-7.22,7.067]:box(x,1.56,2.722,.146,2.91,.149,paint[2],1)
   box(.0,2.971,2.72,14.9,.207,.174,paint[2],1)
 tf=base

func block_of_flats(home):
 var base=tf
 var h=home.h
 var roof=style==5
 var depth=home.pitch
 box(.0,1.964,.0,w*2.,3.91,d0*2.,paint[3],1,0)
 box(.0,(h+3.88)*.5,.0,w*2.,h-3.88,d0*2.,paint[0],1 if home.plan==2 else 0,0)
 box(.0,h+.093,.0,w*2.+.75,.28,d0*2.+.67,IVORY,1,0)
 box(-w*.311,h+1.32,d0*.17,4.92,2.4,4.63,paint[2],1,0)
 box(-w*.311,h+2.63,d0*.17,5.46,.24,5.02,SAND,1)
 if not roof:
  for s in [-1.,1.]:
   box(.0,h+.52,s*(d0-.1),w*2.,.62,.19,IVORY)
   box(s*(w-.1),h+.52,.0,.19,.62,2.*d0,IVORY)
   box(w*.456,h+.831,s*d0*.51,1.82,1.26,2.32,STEEL,5)
   box(w*.456,h+1.497,s*d0*.51,1.85,.094,2.36,FRAME,2)
 if roof:
  for j in 4:
   var x=(j-1.5)*w*.5
   roof_panel(base,Vector3(x,h+1.07,.0),w*.539,2.*d0+.43,.321,FRAME)
   box(x+w*.216,h+.935,.0,.281,1.471,d0*2.,GLASS,3,1,.89)
 elif style==4:
  box(2.18,h+.741,.0,8.711,1.25,2.*d0,paint[1],1,0)
  box(2.18,h+1.46,.0,9.17,.26,2.*d0+1.,IVORY,1,0)
 for i in 4:
  tf=side(base,i)
  var hw=w if i%2==0 else d0
  for s in [-1.,1.]:
   glass(s*.596*hw,1.78,.079,hw*.579,2.45,s*1.337)
   box(s*(hw-.34),1.45,.152,.571,4.82,.391,paint[2],1)
  box(.0,3.84,.301,2.*hw+.84,.266,1.21,paint[2],1,0)
  var bays=(4 if i%2==0 else 3) if home.plan==2 else 3
  var span=(2.*hw-.97)/bays
  for k in range(home.floors-1):
   var y=3.932+depth*k
   var deck=style==3 and i==0
   var ribbon=style==4 or (style==7 and k%3==0)
   if deck or ribbon:
    var over=1.31 if deck else .64
    box(0.,y+.021,over*.47,hw*2.+.32,.185,over+.42,IVORY,0,0)
    box(0.,y+.603,over,hw*2.+.17,.916,.147,paint[1] if deck else paint[0],0)
    box(0.,y+1.103,over,hw*2.+.242,.096,.172,FRAME,2)
   for j in bays:
    var x=span*(j-.5*(bays-1))
    var z=.063
    var n=j*11+k*3+i*53
    if (style==7 and j==1) or (style==6 and j==0) or (style==4 and j==2):
     box(x,y+depth*.5,.346,span-.03,depth-.003,.73,paint[2 if style==6 else 1],1,0)
     z=.749
    glass(x,y+depth*.529,z,span*(.824 if home.plan==2 else .703),depth*(.714 if home.plan==2 else .553),n)
    if style==5:
     box(x,y+depth*.874,.214,span*.94,.18,.371,paint[3],1)
    if style==7 and j!=1 and k%3==1:
     for l in 4:box(x-.59+l*.194,y+1.65,.32,.062,2.56,.33,paint[2],1,2)
    if style==3 and not deck and j==1:
     box(x+1.,y+.417,.238,1.17,.621,.483,"bdbab1",5,2)
     box(x+1.,y+.075,.24,1.32,.096,.646,FRAME,2,2)
   if style==6 or roof:
    box(0.,y,.05,hw*2.,.206,.32,paint[2],2)
  for j in range(bays+1):
   var x=span*(j-.5*bays)
   if home.plan==2 or style==3:
    box(x,(h+3.9)*.5,.179,.369,h-3.9,.439,paint[3] if roof else paint[2],1,0)
   if style==3 and i==0:box(x,(h+3.9)*.5,1.27,.18,h-3.9,.18,paint[0],1)
  if style==3 or style==7:
   box(-hw+.68,(h+3.9)*.5,.33,1.36,h-3.88,.735,paint[1],0,0)
 tf=base
