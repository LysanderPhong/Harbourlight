extends RefCounted
# The parent simulator uses a nose datum. Push and taxi are planned at
# the main axle. Finish the push at rest, facing along the taxi lane.
const K=preload("res://scripts/hkia_t1/kai_tak.gd")
const RADIUS=39.
const START=150.
var duration=0.
var axle
var run
var sign0=1.

func plan(index,lever):
 var contact=index<10
 var s=K.stand(index) if contact else K.remote_stand(index-10)
 var w=-358. if contact else -207.
 var lane=-248. if contact else -84.
 sign0=1. if contact or s<10. else -1.
 axle=Vector2(s,w+lever)
 run=lane-axle.y-RADIUS
 duration=(run+PI*.5*RADIUS)/2.75
 var a=s-sign0*RADIUS
 var route=[K.at(a,0.,lane),K.at(a+sign0*25.,0.,lane)]
 if contact:
  for q in [[485.,lane],[678.,lane],[740.,-238.],[778.,-175.],[756.,-113.],[696.,-84.],[543.,-84.]]:
   route.append(K.at(q[0],0.,q[1]))
 if sign0<0. or contact:
  if contact or s>100.:route.append(K.at(98.,0.,-84.))
  for j in range(9):
   var t=j*PI/8.
   route.append(K.at(42.-42.*sin(t),0.,-42.-42.*cos(t)))
 else:
  # Western bays can join 13 directly, behind its threshold.
  route.append_array([K.at(8.,0.,-84.),K.at(44.,0.,-64.),K.at(65.,0.,-22.),K.at(90.,0.,0.)])
 route.append(K.at(START-lever))
 return route

static func bake(points,c):
 c.clear_points()
 c.bake_interval=1.
 for i in points.size():
  var a=points[maxi(i-1,0)]
  var b=points[i]
  var d=points[mini(i+1,points.size()-1)]
  var tan=(d-a).normalized()
  var limit=minf(42.,minf(b.distance_to(a),b.distance_to(d))*.41)
  c.add_point(b,-tan*minf(limit,b.distance_to(a)*.31),tan*minf(limit,b.distance_to(d)*.31))

func push(clock):
 var alpha=clampf(clock/duration,0.,1.)
 var d=smoothstep(0.,1.,alpha)*(run+RADIUS*PI*.5)
 var angle=maxf(.0,d-run)/RADIUS
 var s=axle.x-sign0*RADIUS*(1.-cos(angle))
 var w=axle.y+minf(run,d)+RADIUS*sin(angle)
 return [K.at(s,.0,w),K.D*sign0*sin(angle)-K.R*cos(angle),-sign0/RADIUS if d>run else .0]

func route_to_hkg(route,height,grade):
 var range0=START+3636.
 var pts=[K.at(range0,height),K.at(range0+884.,height+884.*grade),
  Vector3(7890.,468.,1440.),Vector3(9910.,775.,4600.),Vector3(6480.,978.,7140.),
  Vector3(2150.,1140.,5330.),Vector3(1510.,822.,1910.),Vector3(-800.,553.,236.),
  Vector3(-4900.,650.,215.),Vector3(-10300.,913.,-1350.),Vector3(-16020.,1050.,-4800.)]
 pts.append_array(route.slice(14))
 return pts
