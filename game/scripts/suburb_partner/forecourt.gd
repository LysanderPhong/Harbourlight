extends RefCounted
# Station-frame measurements in metres. These façades are part of the
# streamed street kit. Do not duplicate the shell or give it another door.
const IVORY="ffefce"
const COPPER="cb8848"
const GREEN="164f49"
const NAVY="173448"
var k
var base:Transform3D

func build(kit,_g,id,place,heading):
 k=kit
 base=Transform3D(Basis(Vector3.UP,heading),place-kit.position)
 var saved=k.frame
 match id:
  "SUN":shore()
  "TAW":cycle_street()
  "TAP":flowers()
  "TKO":promenade()
 k.frame=saved

func place_at(x,z,turn=.0):
 var p=base*Vector3(x,0,z)
 k.at(p.x,p.z,base.basis.get_euler().y+turn)

# Use the original passage for the view under the eaves. The pavilion
# occupies the open apron beyond the pair of palm beds.
func shore():
 place_at(12.8,25.2,-PI*.5)
 for x in [-4.,0.,4.]:
  for z in [-1.85,1.85]:
   k.post(x,z,3.24,.115,GREEN)
   k.box(x,.22,z,.343,.5,.343,"ede3c8",false,"stone")
   for side in [-1,1]:
    k.bar(Vector3(x,2.18,z),Vector3(x+side*.87,3.06,z),.056,GREEN)
 for side in [-1,1]:
  k.box(0,3.092,side*1.85,10.4,.231,.17,"b47e4c",false,"wood")
  k.box(0,2.96,side*1.85,10.36,.038,.08,IVORY,false,"lit")
  for i in 10:
   # Narrow tapered roof planks fan out from the ridge.
   var z=side*(.5+i)*.273
   var y=3.82-absf(z)*.306+.033*z*z
   var tilt=side*(.305-.066*absf(z))
   k.add("coat",k.frame*Transform3D(Basis(Vector3.RIGHT,tilt).scaled_local(Vector3(10.78,.136,.296)),Vector3(0,y,z)),"207579" if i%2==0 else "288588")
 for j in 15:
  var x=(j-7)*.711
  for side in [-1,1]:
   k.bar(Vector3(x,3.72,0),Vector3(x,3.104,side*2.67),.064,"c28a58")
 k.box(0,3.92,0,10.9,.124,.212,GREEN)
 for sign0 in [-1,1]:
  var yaw=.0 if sign0>0 else PI
  k.box(0,2.878,sign0*1.981,3.94,.656,.108,GREEN)
  k.words(0,2.943,sign0*2.044,"欣 澳   ·   夕 照 亭",.294,IVORY,yaw)
  k.words(0,2.696,sign0*2.044,"SUNNY BAY    /    LOOKOUT",.121,"b6ecdc",yaw)
  for x in [-2.29,2.29]:
   k.box(x,.402,sign0*.77,2.68,.108,.53,"cb975f",false,"wood")
   for dx in [-1.,1.]:k.box(x+dx,.18,sign0*.77,.143,.4,.48,GREEN)
   k.block(k.frame.translated_local(Vector3(x,.213,sign0*.77)),Vector3(2.68,.46,.53))
 k.light(0,2.9,0,6.,1.22)
 for i in 2:
  place_at(7.,20.+i*10.,-.47)
  k.post(0,0,2.71,.056,GREEN)
  k.box(0,2.02,0,.71,1.362,.12,GREEN)
  k.words(0,2.294,-.068,"海 風",.23,IVORY,PI)
  k.words(0,2.273,.069,"欣 澳",.234,IVORY)
  k.words(0,1.813,.069,"夕 照 亭",.151,IVORY)
  for n in 3:
   for j in 12:
    var u=(j-6)*.05
    k.box(u,1.74+n*.084+.041*cos(u*16),-.067,.041,.038,.024,"60c5c7" if n<2 else IVORY,false,"lit")

func blade(title,color,two_sides=true):
 for h in [3.04,4.07]:
  k.box(0,h,.86,.098,.099,1.93,NAVY,false,"metal")
 k.box(0,3.55,1.059,.235,1.28,1.538,IVORY,false,"lit")
 for side in [-1,1] if two_sides else [1]:
  k.box(side*.122,3.55,1.059,.018,1.168,1.448,color)
  k.words(side*.141,3.55,1.059,title,.424,IVORY,side*PI*.5)
 k.box(0,2.881,1.059,.29,.081,1.61,NAVY,false,"metal")

func cycle_street():
 # Measured shell face x=-4.744+0.0251*z. Brackets stay above 2.8 m.
 var trades=[
  ["單車","大圍單車修理","CYCLE WORKS","b24432"],
  ["涼茶","榕蔭涼茶舖","HERBAL TEA",GREEN],
  ["車衣","山徑運動","TRAIL SPORTS","205780"],
  ["雲吞","新記麵家","NOODLES","943726"],
  ["花店","花田園藝","FLOWERS","843b54"],
  ["茶座","河畔茶座","TEA ROOM","28595c"]]
 for i in trades.size():
  var t=trades[i]
  var z=27.4+9.69*i
  place_at(-4.744+.0251*z,z,PI*.5+.0251)
  k.frame=k.frame.translated_local(Vector3(0,0,.57))
  var color=t[3]
  k.box(0,3.348,-.163,8.65,.83,.958,color,false,"metal")
  k.box(0,3.78,.302,8.71,.063,.148,COPPER,false,"metal")
  k.box(0,2.904,.244,8.76,.078,.492,IVORY,false,"lit")
  k.words(0,3.474,.329,t[1],.418,IVORY)
  k.words(0,3.105,.329,t[2],.181,IVORY)
  var tf=k.frame
  k.frame=tf.translated_local(Vector3(3.59,0,0))
  blade(t[0],color)
  k.frame=tf
  for j in 23:
   var p=Vector3((j-11)*.354,2.716,.921)
   var cross=Basis(Vector3.RIGHT,.235)
   k.add("coat",tf*Transform3D(cross.scaled_local(Vector3(.355,.061,1.423)),p),color if j%3 else IVORY)
   k.box(p.x,2.481,1.607,.355,.146,.043,color if j%3 else IVORY)
  for side in [-1.,1.]:
   k.bar(Vector3(side*3.76,2.438,.0),Vector3(side*3.76,2.51,1.579),.036,NAVY)
   k.bar(Vector3(side*3.76,3.05,.33),Vector3(side*3.76,2.51,1.579),.025,NAVY)
  if i%2==0:k.light(0,2.29,.826,4.5,.74)
  if i==0:
   # Wall-mounted sample wheels, with the repair stand in the display.
   k.box(-1.515,1.565,-.204,1.99,1.068,.729,"243e40",true,"metal")
   k.box(-1.515,1.565,.159,2.01,1.068,.029,"cca562",false,"wood")
   for x in [-1.94,-1.09]:
    for j in 26:
     var v=j*TAU/26.
     var c=Vector3(x,1.57,.203)
     var p=c+.38*Vector3(cos(v),sin(v),0)
     k.bar(p,c+.38*Vector3(cos(v+.242),sin(v+.242),0),.034,"1e282d")
     if j%2==0:k.bar(c,p,.008,"b1c3c4")

func flowers():
 # Two independently sloped sides of the station forecourt.
 for side in [-1,1]:
  var slope=.218 if side<0 else .435
  var turn=PI*.5+atan(slope) if side<0 else -PI*.5+atan(slope)
  var z=11.42 if side<0 else 12.1
  place_at((-12.86 if side<0 else 6.60)+slope*z,z,turn)
  k.box(0,2.57,.042,10.45,3.72,.226,GREEN,false,"metal")
  # Ceramic garden mural with brass dividers and hand-set blossom disks.
  for i in 49:
   var u=i/48.
   var x=(u-.5)*10.216
   var top=1.4+.71*sin(u*8.)+.47*cos(3.2*u)
   k.box(x,2.56,.171,.197,3.56,.058,["36675c","396d60","417368"][i%3])
   k.box(x,.762+top*.5,.218,.19,top,.041,"74a081")
   if i%8==0:k.box(x,2.56,.257,.021,3.58,.031,COPPER,false,"metal")
  for j in 9:
   var x=(j-4)*1.102
   var h=1.54+.264*sin(j*6.9)
   if absf(x)<2.5:h-=.32
   k.bar(Vector3(x-.13,.73,.298),Vector3(x,h,.298),.026,"abcb85")
   for i in 5:
    var p=Vector3(x,h,.3)+Vector3(cos(i*TAU/5.),sin(i*TAU/5.),0)*.147
    k.bar(p,p+Vector3.BACK*.026,.118,IVORY if j%2 else "ffbeb2")
   k.bar(Vector3(x,h,.323),Vector3(x,h,.36),.071,"ffc557")
  k.box(0,2.82,.28,5.966,1.398,.124,GREEN)
  k.words(0,3.025,.351,"大 埔 墟    花 舍",.538,IVORY)
  k.words(0,2.469,.351,"TAI PO MARKET     /     FLOWERS",.216,"fcbe91")
  k.box(0,4.43,.202,10.77,.136,.727,COPPER,false,"metal")
  k.box(0,4.343,.431,10.62,.034,.06,IVORY,false,"lit")
  for j in 5:
   var a=k.frame
   var offset=a*Vector3((j-2)*1.921,0,.572)
   k.at(offset.x,offset.z,turn)
   k.box(0,.243,0,1.87,.752,.751,"bc6951",true,"stone")
   k.box(0,.599,0,1.94,.117,.787,"d9a081",false,"stone")
   k.box(0,.66,0,1.81,.044,.689,"392f23")
   for n in 12:
    var stem=Vector3((n%6-2.5)*.28,.648,.142*(1 if n>5 else -1))
    var flower=stem+Vector3(.09*cos(n),.21+.109*sin(n*5.08+j),.028)
    k.bar(stem,flower,.044,"367450")
    k.add("fruit",k.frame*Transform3D(Basis.IDENTITY.scaled(Vector3(.219,.141,.205)),flower),["f68276","ffd181","f5dbbc"][j%3])
   k.frame=a
  k.light(0,3.77,1.35,5.,1.43,"ffecd6")

func promenade():
 # Existing shop corner faces the sheltered cross passage.
 place_at(0,12.84,PI)
 k.box(0,3.219,.431,7.97,.922,.973,NAVY)
 k.box(0,3.725,.483,8.06,.113,1.031,"329eaa",false,"metal")
 k.words(0,3.35,.933,"將 軍 澳    ·    海 岸 廊",.416)
 k.words(0,2.982,.933,"TSEUNG KWAN O      /      COAST GALLERY",.167,"a3dfda")
 for i in 32:
  var t=i/31.
  var drop=.27+.318*(1.+cos(t*TAU*2.))
  var shade=["428d9a","79c3cf","417786","abd6c8"][i%4]
  k.box((t-.5)*7.84,3.808+drop*.5,.814,.214,drop,.259,shade,false,"metal")
  k.box((t-.5)*7.84,3.81+drop,.815,.23,.065,.276,IVORY,false,"lit")
 for j in 11:
  var x=(j-5)*.716
  k.box(x,2.68,1.023,.073,.17,2.178,"487d85",false,"metal")
  k.box(x,2.724,1.05,.704,.067,2.05,"77adba",false,"glass")
  k.bar(Vector3(x,3.64,.993),Vector3(x,2.767,2.036),.023,"cdb893")
 k.box(0,2.633,2.064,7.43,.058,.091,IVORY,false,"lit")
 k.light(0,2.43,1.31,5.8,1.12,"e4fff8")
