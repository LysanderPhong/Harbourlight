extends MultiMeshInstance3D
# Cases move along two tangents and semicircular drums. Keep them in one draw.
const L=17.344
const R=.968
const C=2.*(L+PI*R)
var bags=[]
var elapsed=.0
var wake=.0
var deck_y=.0
var fronts=[5.93,14.193,29.31,37.66]


func build(terminal):
 var sizes=[]
 var palette=["456974","b9a385","4e4e58","823c31","315d5a","282d3a","b9bbbb","593849","243d55"]
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.use_custom_data=true
 var shell=terminal.comfort_mesh().duplicate()
 shell.surface_set_material(0,terminal.surface)
 mm.mesh=shell
 for j in fronts.size():
  for k in 13:
   var seed=k*7+j*5
   var wide=.57+.056*(seed%5)
   var thick=.239+.026*(seed%4)
   var deep=.447+.037*(seed%3)
   var paint=palette[seed%palette.size()]
   var origin=terminal.arr(125.,.795,fronts[j])
   var shape=[]
   var n=sizes.size()
   var sku=Basis(Vector3.UP,sin(seed*9.741)*.443)
   var add_piece=func(off,sz,tone,finish=0):
    shape.append(Transform3D(sku.scaled_local(sz),sku*off))
    sizes.append([terminal.tint(tone),Color(float(finish),.391,.0,.0)])
   var base=Vector3.UP*thick*.5
   add_piece.call(base,Vector3(wide,thick,deep),paint,7)
   add_piece.call(base,Vector3(wide+.009,.026,deep+.009),"131820")
   for signum in [-1.,1.]:
    for dx in [-1.,1.]:
     add_piece.call(Vector3(-wide*.5-.024,thick*(.51+dx*.31),deep*.384*signum),Vector3(.061,.051,.052),"1e252c")
    add_piece.call(Vector3(.0,thick*.51,deep*.5*signum),Vector3(.162,.043,.037),"151f26")
   for t in range(-2,3):
    add_piece.call(Vector3(.0,thick,deep*.131*t),Vector3(wide*.789,.022,.022),paint)
   if seed%3==1:add_piece.call(Vector3(wide*.272,thick*.5,.0),Vector3(.059,thick+.031,deep+.02),"dea044" if seed%2 else "d08268")
   add_piece.call(Vector3(wide*-.194,thick+.014,-deep*.137),Vector3(.163,.008,.058),"eceada")
   add_piece.call(Vector3(wide*-.227,thick+.021,-deep*.137),Vector3(.044,.006,.043),"353c41")
   bags.append([origin,k*C/13.+sin(seed*2.57)*.68+j*1.35,n,shape,j])
   deck_y=origin.y
 mm.instance_count=sizes.size()
 for i in sizes.size():
  mm.set_instance_color(i,sizes[i][0])
  mm.set_instance_custom_data(i,sizes[i][1])
 multimesh=mm
 layers=2
 physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
 custom_aabb=AABB(Vector3(113.,deck_y-.2,39.),Vector3(24.,1.5,38.))
 apply_motion()
func tick(dt:float,eye:Vector3):
 elapsed+=dt
 wake-=dt
 var nearby=absf(eye.x-125.)<47. and eye.y<deck_y+4.6
 if visible!=nearby:visible=nearby
 if not nearby or wake>0.:return
 wake=.0 if absf(eye.x-125.)<17. else .091
 apply_motion()
func apply_motion():
 for bag in bags:
  var track=fposmod(bag[1]+elapsed*(.376+.019*bag[4]),C)
  var side=1. if track<C*.5 else -1.
  var arc=fposmod(track,C*.5)
  var angle=maxf(.0,arc-L)/R
  var point=Vector3(minf(arc,L)-.5*L+R*sin(angle),.0,R*cos(angle))*side
  var basis0=Basis(Vector3.UP,angle+(PI if side<.0 else .0))
  var pose=Transform3D(basis0,bag[0]+point)
  for j in bag[3].size():multimesh.set_instance_transform(bag[2]+j,pose*bag[3][j])
