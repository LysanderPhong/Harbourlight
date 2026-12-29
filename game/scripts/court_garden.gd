extends "res://scripts/yuen_park.gd"

# Measured from the centre in metres. Keep the verge and the through
# street where they were; the garden paths meet the lip of the footway.
var form=0
var yaw=0.
var houses=[]
var furniture=[]

func local_point(x,z):
 return Vector2(x,z).rotated(-yaw)

func space(v,margin):
 for h in houses:
  var p=(v+origin-h.at).rotated(h.angle)
  if absf(p.x)<h.dim.x+margin and p.y<h.dim.y+margin and p.y> -h.dim.y-margin-(3. if h.plan==0 else .94):return false
 for q in furniture:
  if q.distance_squared_to(v)<(margin+1.)*(margin+1.):return false
 return not at_path(v,margin)

func gateway(site,reach):
 # Recessed marker and mail slots outside the pedestrian line.
 var colour=["89472d","2f6969","304248","625646"][form]
 var z=minf(site.radius-2.,reach-6.)
 for s in [-1.,1.]:
  var at=local_point(s*6.13,z)
  if not space(at,2.08):continue
  place(at,yaw)
  var h=1.54 if s<0. else 1.01
  box(0.,h*.5-.28,.0,3.63,h+.53,.56,"c0b6a3",true,"stone")
  box(0.,h,.0,3.81,.116,.68,colour,false,"metal")
  if s<0.:
   box(.0,.994,.316,3.36,.79,.109,colour,false,"stone")
   words(.0,.97,.386,site.title.split("  ")[1],.439)
   box(.0,1.41,.381,3.29,.028,.043,"ffdc98",false,"lit")
  else:
   for j in 7:
    box((j-3)*.466,.639,.329,.431,.511,.127,colour,false,"metal")
    box((j-3)*.466,.762,.407,.278,.047,.027,"182326")
  for j in 7:
   var p=origin+at+local_point((j-3)*.54,.677)
   stems.append(Vector4(p.x,p.y,.45+rand_shape(j),2))
  furniture.append(at)
  for delta in [-1.57,1.57]:furniture.append(at+local_point(delta,.0))

func rand_shape(i):
 return .063*cos(i*2.03+form)

func edging(outer):
 # Piecewise coping follows the grade. Leave wide breaks for side access.
 for i in outer.size():
  if i%9 in [3,4]:continue
  var a=outer[i]
  var b=outer[(i+1)%outer.size()]
  var at=(a+b)*.476
  if not space(at,2.2):continue
  var dir=(b-a).normalized()
  var span=(b-a).length()*.92
  for j in 3:
   var p=at+dir*(j-1)*span/3.
   if not space(p,.94):continue
   place(p,dir.angle_to(Vector2.RIGHT))
   var h=.356 if form in [0,3] else .566
   box(0.,h*.5-.231,0.,span/3.,h+.456,.504,"aba08b",true,"stone")
   box(0.,h,.0,span/3.+.031,.089,.634,"d1c3ab",false,"tile")
   var v=origin+p-p.normalized()*.674
   stems.append(Vector4(v.x,v.y,.82+rand_shape(i+j),2))
   stems.append(Vector4(v.x+dir.x*.8,v.y+dir.y*.8,.72+rand_shape(i-j),2))

# Keep the deterministic grade cuts, tree transforms and paving meshes
# with the site's skyline. Parked recipes have no nodes in the tree, no
# live physics bodies and no draw calls. Re-entry shares immutable meshes.
static func prepare(city0,site):
 var garden=new()
 garden.populate(city0,site)
 var scene=PackedScene.new()
 for child in garden.get_children():
  child.owner=garden
  for shape in child.get_children():shape.owner=garden
 var result=scene.pack(garden)
 if result==OK:
  site.garden=scene
  site.route=garden.route
  site.finishers=garden.finishers
 garden.free()

static func attach(sc,area,site):
 var garden
 if site.has("garden"):
  garden=site.garden.instantiate()
  garden.city=sc.city
  garden.bank=sc.bank
  garden.origin=site.centre
  garden.houses=site.homes
  garden.form=site.form
  garden.yaw=site.yaw
  garden.route=site.route
  garden.finishers=site.finishers
  garden.body=garden.get_child(0)
 else:
  garden=new()
  garden.populate(sc.city,site)
 area.add_child(garden)

func populate(city0,site):
 name="Garden_"+str(site.id)
 city=city0
 bank=city0.library
 origin=site.centre
 position=Vector3(origin.x,0.,origin.y)
 font=preload("res://ui/strong.otf")
 body=StaticBody3D.new()
 body.collision_mask=0
 body.collision_layer=1
 add_child(body)
 form=site.form
 yaw=site.yaw
 houses=site.homes
 dice.seed=5814+site.id*73
 contour_trails=true
 var radius=site.radius
 var outer=[]
 for i in 36:
  var u=TAU*i/36.
  var v=Vector2(cos(u),sin(u))
  var r=radius*(.986+.029*sin(u*3.+site.id))
  if form==2:r*=minf(1.08,.81/maxf(absf(v.x),absf(v.y)))
  outer.append((v*r).rotated(-yaw))
 for i in 36:
  grade_polygon([Vector2.ZERO,outer[i],outer[(i+1)%36]],"sward",.018,Color(["b6dc83","adcd7b","c8d591","aac279"][form]))
 var reach=site.road
 var offset=[1.42,.0,.0,-1.65][form]
 var width=[1.44,2.15,1.94,1.26][form]
 trail([Vector2.ZERO,local_point(offset,10.),local_point(-offset,reach*.6),local_point(0.,reach-.45)],width,.042)
 for h in houses:
  var end=h.door-origin
  var f=Vector2.DOWN.rotated(-h.angle)
  var link=[Vector2.ZERO]
  if form in [0,3]:link.append(end*.47+end.orthogonal().normalized()*1.16)
  link.append(end+f*2.65)
  link.append(end+f*.081)
  trail(link,1.45 if h.plan else 1.11,.051)
 if form==2:
  var pad=[]
  for v in [Vector2(-5,-4),Vector2(5,-4),Vector2(5,4),Vector2(-5,4)]:pad.append(v.rotated(-yaw))
  grade_polygon(pad,"aggregate",.067,Color("efdbba"))
  route.append([Vector2.ZERO,Vector2.ZERO,4.21])
 else:widening(Vector2.ZERO,5.05 if form==1 else 3.8)
 gateway(site,reach)
 edging(outer)
 # Record the actual access curves for the local plan, independent of LOD.
 if site.paths.is_empty():
  for row in route:
   if row[0]==row[1]:continue
   if row[0]==Vector2.ZERO:site.paths.append(PackedVector2Array([site.centre]))
   site.paths[-1].append(site.centre+row[1])
 # Secondary seating courts along the entrance axis.
 for side0 in [-1.,1.]:
  for z in [8.,reach*.56,reach*.72]:
   var seat=local_point(side0*(width+3.82),z)
   if not space(seat,1.86):continue
   widening(seat,2.27)
   bench_at(seat,yaw-PI*.5*side0)
   furniture.append(seat)
   local_paths.clear()
  for z in range(8,int(reach)-2,9):
   var p=local_point(side0*(width+2.19),z+.3)
   if space(p,.45):
    lantern(p)
    furniture.append(p)
 # Avoid the buildings, the playable garden seats and all access paths.
 var canopy=[]
 for side0 in [-1.,1.]:
  for k in range(13,int(reach)-5,7):
   var v=local_point((width+6.82)*side0,k)
   if not space(v,2.):continue
   var p=origin+v
   canopy.append(v)
   stems.append(Vector4(p.x,p.y,1.18,form%2))
 for i in range(radius*3):
  var v=Vector2.RIGHT.rotated(dice.randf()*TAU)*sqrt(dice.randf())*(radius-1.)
  if not space(v,2.01):continue
  var clear=true
  for old in canopy:
   if old.distance_squared_to(v)<24.:
    clear=false
    break
  if not clear:continue
  canopy.append(v)
  var p=origin+v
  stems.append(Vector4(p.x,p.y,dice.randf_range(.63,1.27),int(form+site.id+i)%2))
  if canopy.size()>=radius+6:break
 for v in canopy:
  for j in 4:
   var p=v+Vector2.RIGHT.rotated(j*1.68)*dice.randf_range(1.,2.19)
   if space(p,.62):stems.append(Vector4(origin.x+p.x,origin.y+p.y,dice.randf_range(.43,.94),2))
 plant(city,self,stems)
 finish()
 rock.clear()
