extends RefCounted
const Sign=preload("res://scripts/dining_sign.gd")
var _signs=[null,null,null]
var orders=[0,0,0]
var _spots=[null,null,null]
var _mats={}
var _forms={}
const PASTRY=preload("res://shaders/patisserie.gdshader")
const CRUST={"b65b1e":0.,"b96525":1.,"a34d19":1.,"e89836":2.,"d58a37":1.}
var _shadows={}
func _contact(plate,r):
 if not _shadows.has(r):
  var gradient=Gradient.new()
  gradient.set_color(0,Color(.026,.014,.006,.59))
  gradient.set_color(1,Color(.026,.014,.006,.0))
  gradient.add_point(.63,Color(.026,.014,.006,.51))
  var tex=GradientTexture2D.new()
  tex.gradient=gradient
  tex.fill=GradientTexture2D.FILL_RADIAL
  tex.fill_from=Vector2(.5,.5)
  tex.fill_to=Vector2(1.,.5)
  var m=StandardMaterial3D.new()
  m.albedo_texture=tex
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  var plane=PlaneMesh.new()
  plane.size=Vector2.ONE*r*2.
  plane.material=m
  _shadows[r]=plane
 var shadow=MeshInstance3D.new()
 shadow.mesh=_shadows[r]
 shadow.position.y=.0014
 shadow.layers=2
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 plate.add_child(shadow)
var _ball=SphereMesh.new()
var _handle=TorusMesh.new()
const GOLD="e4b765"
const CHINA="fff4df"
const SILVER="d3dce1"
func _init():
 _ball.radial_segments=24
 _ball.rings=12
 _handle.rings=32
 _handle.ring_segments=12
func register(host,i:int,centre:Vector3,room_no:int=0):
 if i<0 or i>=3 or not is_instance_valid(host): return
 if is_instance_valid(_spots[i]): _spots[i].free()
 if is_instance_valid(_signs[i]):_signs[i].free()
 _signs[i]=Sign.make(host,centre,room_no if room_no>0 else 1201+i)
 _spots[i]=_at(host,centre.x,centre.y,centre.z)
 orders[i]=0
func near(i:int,p:Vector3)->bool:
 if i<0 or i>=3 or not is_instance_valid(_spots[i]): return false
 var d=p-_spots[i].position
 return not (d.x>0.0 and p.z< -10.1) and d.x*d.x+d.z*d.z<=1.4884
func hint(i:int)->String:
 return ["F 送港式早餐","F 换港式下午茶","F 撤走餐盘"][orders[i]] if i>=0 and i<3 else ""
func cycle(i:int)->String:
 if i<0 or i>=3 or not is_instance_valid(_spots[i]): return ""
 var root=_spots[i]
 for child in root.get_children(): child.free()
 orders[i]=(orders[i]+1)%3
 _signs[i].visible=orders[i]==0
 if orders[i]!=0: _serve(root,orders[i]==1)
 return ["餐盘已撤走，桌面已收拾干净。","港式早餐已送达，菠萝油、煎蛋和热奶茶。","港式下午茶已送达，西多士、蛋挞和冻柠茶。"][orders[i]]
func _at(parent,x,y,z):
 var n=Node3D.new()
 n.position=Vector3(x,y,z)
 parent.add_child(n)
 return n
func _put(p,mesh,c,x=0.0,y=0.0,z=0.0,w=1.0,h=1.0,d=1.0):
 if not _mats.has(c):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(c)
  m.metallic=0.78 if c in [GOLD,SILVER] else 0.0
  m.roughness=0.24 if c in [GOLD,SILVER,CHINA,"153d38","ca7520","ffb524","bb6530"] or c.length()==8 else 0.56
  if c.length()==8: m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  if CRUST.has(c):
   var pastry=ShaderMaterial.new()
   pastry.shader=PASTRY
   pastry.set_shader_parameter("crust",Color(c))
   pastry.set_shader_parameter("style",CRUST[c])
   _mats[c]=pastry
  else:_mats[c]=m
 var n=MeshInstance3D.new()
 n.mesh=mesh
 n.material_override=_mats[c]
 n.layers=2
 n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 n.position=Vector3(x,y,z)
 n.scale=Vector3(w,h,d)
 p.add_child(n)
 return n
func _turn(p,c,path,mode=0):
 var key=[path,mode]
 if _forms.has(key): return _put(p,_forms[key],c)
 var s=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(0,path.size(),2):
  for k in 96:
   var a=TAU*k/96.0
   var v=Vector3(cos(a),0,sin(a))
   var r=float(path[j])
   if mode==1: r/=pow(pow(v.x,8)+pow(v.z,8),0.125)
   if mode==2: r*=1.0+0.045*cos(24.0*a)
   if mode==3: r*=1.0+0.065*sin(5.0*a)+0.035*cos(9.0*a)
   s.add_vertex(v*r+Vector3.UP*path[j+1])
   if j==0: continue
   var b=(j>>1)*96+k
   var t=b+1 if k<95 else b-95
   for idx in [b-96,t-96,b,t-96,t,b]: s.add_index(idx)
 s.generate_normals()
 _forms[key]=s.commit()
 return _put(p,_forms[key],c)
func _rim(p,r,y,c=GOLD):
 _turn(p,c,[r-0.0015,y-0.001,r+0.0015,y-0.001,r+0.0015,y+0.001,r-0.0015,y+0.001,r-0.0015,y-0.001])
func _plate(p,x,z,r):
 var n=_at(p,x,0.026,z)
 _turn(n,CHINA,[0,-0.012,r*0.48,-0.012,r*0.55,-0.008,r*0.76,-0.006,r*0.96,0.006,r,0.013,r,0.016,r*0.97,0.017,r*0.87,0.012,r*0.69,0.001,r*0.62,0,0,0])
 _rim(n,r-0.005,0.017)
 return n
func _serve(p,breakfast):
 _turn(p,"153d38",[0,0,0.318,0,0.338,0.004,0.349,0.013,0.352,0.028,0.349,0.033,0.341,0.033,0.335,0.024,0.328,0.016,0.314,0.014,0,0.014])
 _rim(p,0.346,0.033)
 _rim(p,0.315,0.0145)
 var main=_plate(p,-0.115,0.008,0.185)
 var side=_plate(p,0.157,0.103,0.095)
 var cup=_plate(p,0.134,-0.143,0.098)
 _contact(main,.127)
 _contact(side,.065)
 _contact(cup,.057)
 main.rotation.y=0.32
 for z in [0.219,0.262]:
  _put(p,_ball,SILVER,-0.103,0.021,z,0.134,0.012,0.019)
  _put(p,_ball,SILVER,-0.025,0.022,z,0.119,0.008,0.009)
 _turn(_at(p,0.055,0.022,0.219),SILVER,[0,-0.007,0.012,-0.005,0.019,0.003,0.019,0.005,0.016,0.003,0.009,-0.003,0,-0.004]).scale.x=1.55
 _put(p,_ball,SILVER,0.031,0.022,0.262,0.037,0.007,0.032)
 for k in 4: _put(p,_ball,SILVER,0.061,0.023,0.250+k*0.008,0.052,0.005,0.0045)
 if breakfast: _morning(main,side,cup)
 else: _tea(main,side,cup)
func _butter(p,y,z,r):
 _turn(_at(p,0,y,z),"ffe797",[0,0,r-0.003,0,r,0.003,r,0.013,r-0.003,0.016,0,0.016],1)
func _morning(main,side,cup):
 _turn(main,"b96525",[0,0,0.073,0,0.093,0.008,0.101,0.023,0.097,0.032,0.089,0.036,0,0.036])
 _butter(main,0.036,0.055,0.056)
 _turn(main,"b65b1e",[0,0.052,0.094,0.052,0.103,0.059,0.095,0.082,0.073,0.103,0.039,0.118,0,0.123])
 _turn(side,"fff0cd",[0,0,0.057,0,0.071,0.005,0.072,0.009,0.064,0.012,0.042,0.014,0,0.013],3)
 _put(side,_ball,"ffb524",-0.009,0.016,0.005,0.062,0.039,0.061)
 for k in 6: _put(side,_ball,"744326",0.046*cos(k*2.3),0.014,0.043*sin(k*2.3),0.003,0.0015,0.002)
 _turn(cup,CHINA,[0,0,0.036,0,0.041,0.005,0.044,0.018,0.057,0.068,0.061,0.104,0.059,0.107,0.055,0.106,0.052,0.071,0.038,0.015,0,0.012])
 _rim(cup,0.059,0.107)
 _put(cup,_handle,CHINA,0.064,0.055,0,0.034,0.025,0.041).rotation.x=PI*0.5
 _turn(cup,"bb6530",[0,0.089,0.054,0.089,0.055,0.096,0,0.096])
 _rim(cup,0.052,0.096,"edbd81")
func _tea(main,side,cup):
 _turn(main,"a34d19",[0,0,0.083,0,0.092,0.009,0.094,0.027,0.091,0.032,0.094,0.037,0.093,0.058,0.087,0.065,0,0.065],1)
 _turn(main,"e89836",[0,0.064,0.086,0.064,0.089,0.067,0.083,0.071,0,0.071],1)
 _turn(main,"ca7520",[0,0.071,0.065,0.071,0.077,0.073,0.068,0.075,0,0.075],3)
 _put(main,_ball,"ca7520",0.021,0.056,0.091,0.021,0.036,0.009)
 _butter(main,0.075,0.003,0.027)
 _turn(side,"d58a37",[0,0,0.041,0,0.047,0.006,0.061,0.035,0.062,0.043,0.056,0.046,0.049,0.042,0.042,0.021,0,0.017],2)
 _turn(side,"ffb524",[0,0.022,0.045,0.022,0.052,0.039,0.047,0.043,0.029,0.046,0,0.045])
 _turn(cup,"d9f5ff45",[0,0,0.032,0,0.035,0.006,0.044,0.153,0.041,0.153,0.032,0.009,0,0.009])
 _rim(cup,0.043,0.153,"e2f7ffb0")
 _turn(cup,"a94e17",[0,0.009,0.031,0.009,0.040,0.128,0,0.128])
 for j in 3:
  var ice=_at(cup,0.022*cos(j*2.1),0.121,0.022*sin(j*2.1))
  _turn(ice,"d7eff89a",[0,0,0.009,0,0.012,0.003,0.012,0.019,0.009,0.023,0,0.023],1).rotation.y=j*0.8
 var lemon=_at(cup,-0.011,0.143,0)
 lemon.rotation.z=0.19
 _turn(lemon,"f5c524",[0,0,0.028,0,0.029,0.005,0.027,0.008,0,0.008])
 _turn(lemon,"fff09c",[0,0.008,0.024,0.008,0.024,0.009,0,0.009])
 var straw=_at(cup,0.019,0.113,0.013)
 straw.rotation.z=-0.16
 _turn(straw,"f4e8ce",[0.003,0,0.003,0.105,0.002,0.105,0.002,0])
