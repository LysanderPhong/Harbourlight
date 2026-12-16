extends "res://scripts/west_market.gd"
# The shop bays stop on either side of the existing building portal.
# The return path to the stair remains as wide as the paved sidewalk.
const COSMETIC="da323e"
const LANTERN="e8be72"
var street_host
var blocks_host
func lineup(bank,street,sb):
 street_host=street
 blocks_host=sb
 finishes(bank)
 var deck_y=global_position.y
 surface.set_shader_parameter("deck",deck_y)
 surface.set_shader_parameter("lights",Vector4(4.126,3.,3.531,.383))
 surface.set_shader_parameter("bounce",Vector3(.53,.514,.47))
 for item in [
  ["鐘 錶 珠 寶","WATCHES  &  JEWELLERY","282326","f5dfaa",-4.609,-10.664,4.341,1],
  ["美 容 藥 粧","COSMETICS  &  BEAUTY","ddf3ef","cd1535",-4.589,1.414,5.237,0],
  ["藥 房","DISPENSARY","d63131","f7eacb",-4.522,6.467,4.618,2],
  ["彌 敦 道","NATHAN ROAD","252c39","f3dec5",-4.768,-16.289,6.871,1]
 ]:
  retail_front(item)
 var v=Vector3(-4.489,4.197,-5.689)
 for k in [-1.,1.]:
  box(v+Vector3(-.16,.0,k*3.371),Vector3(.557,1.88,.117),"867b75",METAL)
 box(v,Vector3(.624,.546,6.774),"1a1d23",METAL)
 text3("良 士 大 廈",v+Vector3.RIGHT*.327,.215,"f8d58f",PI*.5,6.24)
 for i in 5:
  var q=Vector3(-4.386,5.233,-16.976+i*5.296)
  box(q,Vector3(.116,1.133,5.243),"766252" if i%2==0 else "685e57",PANEL)
  for j in 8:box(q+Vector3(.074,.134*(j-3.5),.0),Vector3(.087,.046,5.212),"a5927b",METAL)
  box(q+Vector3(.185,-.811,.0),Vector3(.836,.102,5.286),"c7b095",METAL)
 for side in [-1.,1.]:
  var cross0=Vector3(-3.806,3.204,2.971+side*.089)
  if side<.0:
   box(cross0,Vector3(.734,.74,.316),"9e9c88",METAL)
  for d in [-1.,1.]:
   box(cross0+Vector3(.0,.0,side*.119),Vector3(.581 if d>0 else .202,.581 if d<0 else .202,.044),"0f9970",BASIC,.0,1.277)
 wrap_stock()
 bake()
 for part0 in get_children():
  if part0 is GeometryInstance3D:part0.visibility_range_end=116. if part0 is Label3D else 178.
func hull(p:Vector3,sz:Vector3,yaw=.0):
 street_host.add_box(blocks_host,global_transform*p,sz,global_rotation.y+yaw)
func retail_front(item):
 var y=PI*.5
 var w=item[6]
 var k=item[7]
 var a=Vector3(item[4],.0,item[5])
 var tone=item[2]
 var light=item[3]
 var v=Basis(Vector3.UP,y)
 var z=1 if k==0 else 0
 var top=a+Vector3.UP*3.418
 box(top,Vector3(w,1.017,.877),tone,PANEL,y,.338)
 box(top+Vector3.RIGHT*.455,Vector3(w-.039,.901,.034),tone,BASIC,y,.851)
 text3(item[0],top+Vector3(.48,.146,.0),.457,light,y,w-.261)
 text3(item[1],top+Vector3(.484,-.276,.0),.151,light,y,w-.131)
 for s in [-1.,1.]:
  var edge=top+Vector3(.454,s*.471,.0)
  strip(edge,Vector3(w,.026,.051),LANTERN,1.631,y)
  box(a+v*Vector3(s*(w*.5-.083),1.441,.124),Vector3(.167,2.978,1.098),"e3ac66" if k==1 else "b6aaa0",METAL,y)
 for j in 2:
  var centre=a+v*Vector3((j-.5)*(w-.182)*.5,.0,.054)
  if k==1:
   box(centre+Vector3(.0,1.464,.0),Vector3(w*.5-.167,2.911,.586),"16171c",PANEL,y)
   for row in 3:
    var at=centre+Vector3(.287,.581+.78*row,.0)
    strip(at,Vector3(w*.5-.262,.021,.171),LANTERN,1.602,y)
    for u in 6:
     var pt=at+v*Vector3((u-2.5)*(w*.5-.25)/6.,.29,.145)
     box(pt,Vector3(.092,.486,.044),"945540" if u%2==1 else "b9ad8e",METAL,y)
     part(1,pt+Vector3(.042,.0,.0),Vector3(.201,.068,.201),Basis(Vector3.FORWARD,PI*.5),"c49455",METAL,.07)
     part(1,pt+Vector3(.077,.0,.0),Vector3(.179,.022,.179),Basis(Vector3.FORWARD,PI*.5),"e9e8d6" if (row+u)%3==1 else "263340",PANEL,.191)
     var hd=pt+Vector3(.095,.0,.0)
     rod(hd,hd+Vector3(.0,.06,.013),.007,"dcaf73")
     rod(hd,hd+Vector3(.0,.017,-.063),.007,"dcaf73")
   hull(centre+Vector3.UP*1.44,Vector3(w*.5-.17,2.958,.74),y)
  else:
   retail_shelf(centre,y,w*.5-.132,0 if k==0 or j==1 else 4,j+z,4)
  box(centre+Vector3(.547,1.448,.0),Vector3(w*.5-.168,2.8,.018),"8d9396",GLASS,y)
 box(a+Vector3(.222,2.916,.0),Vector3(w,.09,1.591),SILVER,METAL,y)
 for j in 8:
  var pt=a+v*Vector3((j-3.5)*(w-.44)/8.,2.869,.89)
  post(pt,.076,.037,CHARCOAL)
  post(pt-Vector3.UP*.024,.067,.021,PAPER,BASIC,2.283)
 box(a+Vector3(.341,.183,.0),Vector3(w-.161,.439,.646),tone,MARBLE,y)
