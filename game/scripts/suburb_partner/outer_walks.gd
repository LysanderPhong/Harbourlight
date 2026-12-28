extends RefCounted

# Local x/z use the default station gate frame. Door and walk positions
# are left unobstructed; every ground fitting resamples the street height.
var k
var yaw
var axis
const FOAM="e8efdc"
const NIGHT="152d37"
const GOLD="e3ac5b"
const GLOW="ffe7b1"

func build(kit,_g,code,place,heading):
 k=kit
 yaw=heading
 axis=Basis(Vector3.UP,yaw)
 # Anchors for these three stations retain the sub-metre exit position.
 assert(Vector2(place.x,place.z).distance_to(k.origin)<.1)
 match code:
  "LHP":coast()
  "TUM":arcade()
  "FAN":orchard()

func ground(x,z,a=.0):
 var p=axis*Vector3(x,0,z)
 k.at(p.x,p.z,yaw+a)

func bed(x,z,a,tree="plane1",size=.63):
 ground(x,z,a)
 k.garden(k.frame.origin.x,k.frame.origin.z,yaw+a,tree,size)

func bench(x,z,a):
 ground(x,z,a)
 k.seat(k.frame.origin.x,k.frame.origin.z,yaw+a)

# Narrow paired inlays leave the existing flagstone, kerbs and wet road visible.
func trail(points,color,w=2.6,pave=false):
 for i in range(1,points.size()):
  var a=Vector2(points[i-1][0],points[i-1][1])
  var b=Vector2(points[i][0],points[i][1])
  var mid=(a+b)*.5
  var d=a.distance_to(b)
  ground(mid.x,mid.y,atan2(b.x-a.x,b.y-a.y))
  if pave:k.strip(0,0,w,d,"ccbfa9",.004+(i%2)*.002,"tile")
  for s in [-1,1]:
   k.strip(w*.5*s,0,.11,d,color,.014+(i%2)*.003)
  for j in int(d/4.):
   for s in [-1,1]:k.strip((w*.5-.25)*s,j*4.-d*.5+1.,.34,.095,GOLD,.021)

# Exchange sign perpendicular to the route with a return face.
func guide(x,z,a,cn,en,color,back):
 ground(x,z,a)
 k.post(0,0,3.27,.072,NIGHT)
 k.box(0,1.17,0,.196,2.34,.195,color)
 k.box(0,2.57,0,2.53,.89,.19,color)
 k.box(0,2.99,0,2.59,.078,.221,GLOW,false,"lit")
 k.words(0,2.68,.11,cn,.239)
 k.words(0,2.36,.11,en,.121,GLOW)
 k.words(0,2.55,-.11,back,.202,FOAM,PI)
 k.strip(0,0,.48,.48,"615952",.009,"contact")

# Attach signs to surveyed shopfront normals. Their soffits are above
# pedestrian clearance and the glazing and handles below remain visible.
func fascia(x,z,a,w,title,en,color,pattern=0):
 ground(x,z,a)
 var h=5.24
 k.box(0,h,-.064,w,2.59,.818,color,false,"metal")
 k.box(0,h,.38,w-.17,2.28,.12,color)
 for side in [-1,1]:
  k.box(0,h+side*1.247,.36,w+.16,.069,.273,GOLD,false,"metal")
  k.box(0,h+side*.998,.452,w-.41,.026,.023,FOAM)
  for j in (8 if w>7. else 4):
   var dx=side*(w*.5-.42-j*.171)
   var ht=1.38+.53*cos(j*.63)
   if pattern==1:
    k.box(dx,h,.492,.081,ht,.103,GOLD,false,"wood")
   elif pattern==2:
    k.box(dx,h-.52+j*.15,.478,.135,.131,.073,[GOLD,"db7254",FOAM][j%3])
   else:
    k.box(dx,h+.14*sin(j*.64),.51,.088,ht,.14,["43afb6","b0dfda","3b8193"][j%3],false,"metal")
 k.words(0,h+.195,.472,title,.646 if w>7. else .52)
 k.words(0,h-.534,.473,en,.213,GLOW)
 k.box(0,4.05,.6,w+.18,.11,1.33,NIGHT,false,"metal")
 k.box(0,3.986,1.12,w-.33,.034,.08,GLOW,false,"lit")
 for side in [-1,1]:
  k.bar(Vector3(side*(w*.5-.3),4.65,.398),Vector3(side*(w*.5-.3),4.12,1.195),.027,GOLD)

func coast():
 var teal="1c5865"
 # The entrance is under an existing podium. Lay a contrasting stone
 # carpet to the public passage and mount the district mural on its wall.
 ground(0,10.77)
 k.strip(0,0,9.55,12.6,"aacdc5",.012,"tile")
 for side in [-1,1]:
  k.strip(side*1.75,0,.082,12.59,"d5aa56",.023)
  k.strip(side*1.91,0,.144,12.59,"3f9695",.024)
 ground(0,19.12,PI)
 k.box(0,6.07,.05,14.8,3.51,.31,teal)
 for i in 69:
  var dx=(i-34)*.209
  var dy=.66+.346*cos(i*.197)+.137*sin(i*.51)
  k.box(dx,4.41+dy*.5,.24,.199,dy,.065,"47979a")
  k.box(dx,4.399+dy*.23,.283,.196,dy*.46,.061,"8bcfc4")
  if absf(dx)>4.25:
   k.box(dx,6.08,.293,.041,3.09,.064,"7fb9b8",false,"metal")
 k.box(0,7.823,.18,14.9,.07,.27,GLOW,false,"lit")
 k.words(0,6.61,.251,"日 出 康 城",.847)
 k.words(0,5.784,.247,"L O H A S    P A R K    /    海 岸 步 道",.276,GLOW)
 k.light(0,4.62,1.39,6.,2.)
 # The mall spans the exit. Lead around the islands to the real beach
 # through the eastern slot in the podium rather than through a storefront.
 fascia(-6.6,39.25,PI+.139,13.6,"海 岸 書 廊","COASTAL    /    EDITIONS",teal)
 fascia(21.98,47.6,-1.724,13.9,"日 出 廊","S U N R I S E    A R C A D E","295060")
 fascia(-13.8,57.82,PI-.056,15.8,"潮 汐 工 房","TIDELINE   /   STUDIO","1b454a")
 trail([[3.5,25.2],[10,33.9],[31,34.35],[37.5,40.1],[37.9,60.6],[47.8,82.4],[53,98.2],[56.3,109.7],[64,115.8],[70,123.6]],"49c6bf",2.13)
 guide(8.25,30.9,PI,"←  海岸步道","Coastal Walk   ~215 m",teal,"康城站  →")
 guide(32.8,38.45,-1.58,"步道  →","Coastal Walk",teal,"←  康城站")
 # A wave of ribs, supported from twin rows of masts, marks the reading court.
 for j in 26:
  var dz=j*.71-8.875
  var y=4.18+.43*sin(j*.32)
  ground(12,48+dz)
  k.box(0,y,0,11.14,.19,.214,["ac7a47","bc9169","bf9667"][j%3],false,"wood")
  for s in [-1,1]:
   k.box(s*4.13,(y+3.48)*.5,0,.105,y-3.47,.109,teal)
   if j%3==1:k.box(s*2.65,y-.113,0,2.3,.049,.069,"dcf9e7",false,"lit")
 for s in [-1,1]:
  ground(12+s*4.13,48)
  k.box(0,3.44,0,.172,.194,18.18,teal,false,"metal")
  for dz in [-7.6,0,7.6]:
   k.post(0,dz,3.43,.111,teal)
   for t in [-1,1]:k.bar(Vector3(0,2.44,dz),Vector3(0,3.41,dz+t*1.62),.059,teal)
  for dz in [-3.88,3.88]:
   bed(12+s*4.13,48+dz,PI*.5,"",.4)
   bench(12+s*2.76,48+dz,-s*PI*.5)
 ground(12,48)
 k.strip(0,0,10.8,18.1,"98b4ae",.007,"tile")
 k.light(0,3.14,0,8.,2.7)
 for t in [-1,1]:
  k.box(0,3.19,t*8.68,4.76,.6,.14,teal)
  for s in [-1,1]:k.bar(Vector3(s*1.84,3.36,t*8.68),Vector3(s*1.84,4.17,t*8.68),.037,GOLD)
  k.words(0,3.19,t*8.76,"海 岸 悅 讀 廊   /   READING COURT",.221,FOAM,PI if t<0 else 0.)
 # Follow the inside curve of the mall, where the tighter corners
 # have no room for ground displays beside the two-way footpath.
 fascia(42.77,58.35,-1.434,8.78,"海 風 館","SEA BREEZE",teal)
 fascia(48.68,75.,-1.08,9.84,"光 影 坊","FILM LAB","815339",1)
 fascia(27.59,71.98,2.343,6.76,"茶 寮","LEAF",teal)
 fascia(34.3,83,2.078,8.3,"珊 瑚","CORAL","844639",2)
 fascia(57.56,96.7,-1.364,7.93,"望 海","LOOKOUT",teal)
 for row in [[32.3,59,1.54],[33,66.3,1.94],[40.3,81.9,1.92],[43.2,88.2,1.94],[47.2,97.62,1.67]]:
  bed(row[0],row[1],row[2],"")
  bench(row[0]+1.45,row[1]-.48,row[2])
 for row in [[37.9,45.3,.09],[37.9,53.2,.04],[40.1,64.7,.23],[47.2,80.4,.48]]:
  ground(row[0],row[1],row[2])
  # Vary beam span with the gap between the island shop walls.
  var extent=5.3 if row[1]<60 else 5.6
  var xshift=-5.8 if row[1]>60 else 0.
  k.box(xshift,5.68,0,(extent+absf(xshift))*2,.125,.164,teal,false,"metal")
  for d in 16:
   var x=(d-7.5)*.403
   var line=.41+.304*cos(d*.533)
   k.bar(Vector3(x,5.68,0),Vector3(x,5.68-line,0),.015,GOLD)
   k.box(x,5.34-line,0,.071,.698,.093,["8eeed3","ffdeb2","fff4d9"][d%3],false,"lit")
 # Open landing on existing terrain. The paired markers bend around the
 # podium; avoid planting inside the narrow gate between x=59 and x=68.
 for xy in [[36.6,55],[38.3,70],[46.3,87],[51.1,102],[66.6,121.5]]:
  ground(xy[0],xy[1])
  k.post(0,0,1.12,.104,teal)
  k.box(0,1.07,0,.193,.14,.193,"d2fff6",false,"lit")
 trail([[70,123.6],[94,126],[117,123],[140,118],[153,111]],"30868b",3.6,true)
 for r in [[79,127.8],[92,122.4],[106,128.6],[121,118.74],[138,122.3],[146,111.3]]:
  bed(r[0],r[1],.18,"palm",.85)
  bench(r[0]+3.1,r[1]-.45,1.13)
 guide(97,129.5,-1.51,"海邊  ↑","Seafront",teal,"↑  康城站")
 ground(154,110,1.36)
 for n in range(-4,5):
  k.post(n*1.76,0,1.15,.059,teal)
  if n<4:
   for h in [.42,.74,1.13]:
    k.bar(Vector3(n*1.76,h,0),Vector3((n+1)*1.76,h,0),.042 if h>1 else .019,teal)
 bench(151,108,1.47)
 bench(151,112,1.47)

func arcade():
 var red="873d29"
 corner(-1,"青 山 餅 家","CASTLE PEAK",red)
 # Follow the two real changes of frontage angle around the taxi lane.
 # Keep the diagonal traffic lane z=48+.17*x and every shop door clear.
 fascia(-7.56,25,1.403,14.2,"屯 門 街 市","TUEN MUN   /   MARKET",red,1)
 fascia(-9.28,35.1,1.403,5.65,"餅 家","BAKERY","714638",2)
 fascia(21.33,23.5,-1.725,21.6,"屯 門 站  廣 場","T U E N   M U N    ·    S T A T I O N   S Q U A R E","294f54",1)
 for row in [[-18.9,"青 山 冰 室","CASTLE PEAK",red],[-48.8,"麵 包 工 房","THE   LOAF","6c4939"],[-74,"新 墟 食 堂","SAN HUI","3e654f"],[-104,"小 巷 茶 記","TEA HOUSE","7c412e"]]:
  fascia(row[0],61.02+row[0]*.17,PI-.169,16.2,row[1],row[2],row[3],1)
 guide(-3.73,17.88,PI,"↑  青山小徑","Market Walk",red,"屯門站  ↑")
 guide(-5.7,38.4,PI,"小徑  →","Market Walk",red,"↑  屯門站")
 trail([[.15,5],[-2.72,23],[-5.77,41]],"cb8961",2.19)
 trail([[4,55.34],[-106,36.63]],"cb8961",2.18)
 ground(-3.21,47.34,-.168)
 k.crosswalk(k.frame.origin.x,k.frame.origin.z,yaw-.171,6.7,8,[Vector3(1.8755,1.8751,1.8769),Vector3(1.8616,1.8615,1.8628)])
 # Folded market hoods and pendant lanterns. The projecting edge stays
 # behind the moving traffic. Alternate stall widths break up the long wall.
 for start in [-10,-41,-72]:
  for i in 5:
   var x=start-i*5.13
   ground(x,61.04+.17*x,PI-.169)
   var tint=["af5134","bb6d35","215953"][(i+abs(start))%3]
   k.box(0,3.65,1.46,5.11,.116,3.89,tint)
   k.box(0,3.497,3.38,5.11,.271,.071,tint)
   for j in 6:
    k.box(-2.3+j*.854,3.717,1.64,.208,.018,3.48,"f5dbad")
    k.box(-2.3+j*.854,3.49,3.425,.208,.24,.023,"f5dbad")
   k.bar(Vector3(0,3.65,2.8),Vector3(0,3.19,2.8),.021,NIGHT)
   k.add("fruit",k.frame.translated_local(Vector3(0,3.052,2.8)).scaled_local(Vector3(.44,.52,.44)),"f09749",100)
   for h in [2.819,3.269]:k.box(0,h,2.8,.165,.064,.165,GOLD)
   k.box(0,3.58,1.44,3.57,.052,.11,GLOW,false,"lit")
   for s in [-1,1]:
    k.bar(Vector3(s*2.29,3.69,3.16),Vector3(s*2.29,4.68,-.12),.034,NIGHT)
 for x in [-14,-32,-53,-75,-97]:
  bed(x,58.71+.17*x,-.17,"",.38)
  bench(x+3.18,59.2+.17*x,PI-.17)
 for x in [-24,-59,-90]:
  ground(x,58.68+.17*x)
  k.light(0,3,0,6.8,1.5)
 for c in [[-4.18,22.6],[-6.38,35.2],[19.03,16.2],[16.31,34.2]]:
  bed(c[0],c[1],1.405,"palm",.75)
 # End of the awning before the next station door.
 guide(-110,39.97,1.43,"屯門站  ↑","Tuen Mun Station",red,"↑  街市")

func orchard():
 var leaf="275c43"
 corner(1,"粉 嶺 果 欄","FANLING",leaf)
 # The stop shelters occupy the first 20 m. Keep clear of both boarding
 # areas and add festival pennants only after the second bus pole.
 fascia(4.31,32.,-1.564,14.94,"粉 嶺  農 墟","FANLING     /     GROWERS",leaf,2)
 fascia(-25.52,31.3,1.567,18.27,"北 區 辦 館","NORTH   DISTRICT   STORE","7c4731",1)
 fascia(-25.73,-24,1.567,20.4,"花 木 閣","GARDEN   COURT","335a38",2)
 for z in [25.6,39.4,53.2]:
  ground(-1.42,z)
  for s in [-1,1]:k.post(s*3.89,0,4.03,.058,leaf)
  for n in 17:
   var x=(n-8.5)*.456
   var y=3.43+.6*pow(x/3.89,2.)
   var h2=3.43+.6*pow((x+.456)/3.89,2.)
   k.bar(Vector3(x,y,0),Vector3(x+.456,h2,0),.011,NIGHT)
   var color=[leaf,"c7642a","e7b235","b24d35","83b47a"][n%5]
   k.box(x+.228,y-.134,0,.367,.298,.023,color)
   k.box(x+.228,y-.338,0,.367,.123,.023,color)
   k.box(x+.228,y-.266,0,.121,.105,.032,FOAM)
  k.box(0,3.,0,2.09,.529,.11,leaf)
  k.words(0,3.,-.071,"粉 嶺   •   農 墟",.245,FOAM,PI)
  k.words(0,3.,.071,"FANLING",.213)
 guide(-5.46,49,PI,"←  果園小徑","Orchard Walk",leaf,"↑  粉嶺站")
 trail([[-.35,24],[-1.46,48],[6.27,60.65],[6.27,77.8]],"d1a040",1.9)
 trail([[6.27,77.8],[14,98.75],[14,126],[17.27,142.7],[17.27,176]],"647444",3.52,true)
 # Bench-height trestles, timber fruit crates, canvas market shades.
 for j in 3:
  var z=89.7+8.74*j
  ground(19.22,z,-PI*.5)
  var tint=[leaf,"b24b2f","a16b2b"][j]
  for s in [-1,1]:
   k.post(s*2.64,-1.54,3.41,.072,NIGHT)
   k.post(s*2.64,1.33,2.89,.068,NIGHT)
   k.bar(Vector3(s*2.64,3.41,-1.54),Vector3(s*2.64,2.89,1.33),.055,NIGHT)
  for i in 4:
   k.box(0,3.425-i*.164,-1.61+i*.909,5.71,.18,.926,tint)
  k.box(0,2.795,1.63,5.72,.265,.088,tint)
  k.words(0,2.802,1.682,["本 地 農 產","時 令 瓜 果","新 界 乾 貨"][j],.196)
  k.box(0,.36,.47,4.75,.865,1.08,"977549",true,"wood")
  k.box(0,.827,.47,4.91,.08,1.21,"ccb67b",false,"wood")
  for i in 5:
   var x=(i-2)*.94
   for s in [-1,1]:
    k.box(x,.962,.47+s*.491,.91,.206,.035,"bf9053",false,"wood")
    k.box(x+s*.426,.957,.47,.038,.19,.964,"b4794a",false,"wood")
   for f in 12:
    var v=Vector3(x+(f%3-1)*.241,.975+.05*sin(i+f),.125+int(f/3)*.222)
    k.add("fruit",k.frame.translated_local(v).scaled_local(Vector3(.226,.264,.22)),["f7a32f","d47921","b5cd52","cf4628","859e36"][(j+i)%5],65)
  k.light(0,2.69,.23,4.65,1.4)
 for row in [[6,81],[8.6,93],[9.1,104],[8.4,114],[19,118],[20,128],[10,133],[22.3,143],[11.7,152],[22.3,161],[12.2,171]]:
  bed(row[0],row[1],PI*.5,"plane1",.65)
  bench(row[0],row[1]+3.1,-PI*.5 if row[0]>14 else PI*.5)
 orchard_court()
 guide(21,134.,PI,"↑  林蔭徑","Garden Walk",leaf,"↑  粉嶺站")

# The local facades fold back at both exits; fit the projecting blade
# between the bus pole and the soffit, away from the pedestrian queue.
func corner(side,cn,en,tint):
 var x=side*6.75
 ground(x,12.56,PI)
 k.box(0,3.48,.21,2.45,.81,.51,tint)
 k.words(0,3.48,.484,cn,.3)
 ground(side*6.18,4.48,-side*1.195)
 k.box(0,3.435,.69,7.24,.139,1.87,tint)
 k.box(0,3.274,1.625,7.228,.259,.068,tint)
 k.box(0,3.13,1.626,7.236,.046,.086,GLOW,false,"lit")
 for i in 12:
  k.box(i*.602-3.29,3.279,1.664,.173,.242,.028,"dfb667")
  k.box(i*.602-3.29,3.359,.72,.083,.057,1.55,"a75e34",false,"wood")
  if i%3==0:
   k.bar(Vector3(i*.602-3.29,3.376,1.29),Vector3(i*.602-3.29,2.93,1.29),.014,NIGHT)
   k.add("fruit",k.frame.translated_local(Vector3(i*.602-3.29,2.939,1.29)).scaled_local(Vector3(.275,.395,.275)),"ffc15c",80)
 ground(side*3.73,6.16,PI)
 k.box(0,3.55,0,2.47,.129,.139,NIGHT)
 k.box(-side*2.04,3.55,0,2.754,.129,.139,NIGHT)
 k.box(0,3.003,0,2.284,.926,.163,tint)
 for sign0 in [-1,1]:
  k.box(0,3.+sign0*.432,0,2.29,.046,.187,GOLD)
  k.bar(Vector3(sign0*.78,3.46,0),Vector3(sign0*.78,3.55,0),.032,GOLD)
  var a=.0 if sign0>0 else PI
  k.words(0,3.12,sign0*.094,cn,.286,FOAM,a)
  k.words(0,2.797,sign0*.094,en,.126,GLOW,a)

func orchard_court():
 # A chess shelter stands to the side of the final approach. Each post
 # samples the mild incline. A low drum carries the table and stone stools.
 ground(24,176,-PI*.5)
 k.strip(0,0,11,10.8,"d0c99f",.008,"tile")
 for s in [-1,1]:
  k.strip(s*5.21,0,.17,10.8,"954831",.021)
  k.strip(0,s*4.99,10.25,.139,"466745",.021)
  for t in [-1,1]:
   k.post(s*3.74,t*3.29,3.44,.147,"773e2a")
   k.box(s*3.74,2.94,t*3.29,.463,.31,.517,"627248")
   k.bar(Vector3(s*3.74,2.33,t*3.29),Vector3(s*2.81,3.18,t*3.29),.087,"773e2a")
   k.bar(Vector3(s*3.74,2.33,t*3.29),Vector3(s*3.74,3.18,t*2.28),.087,"773e2a")
  k.box(0,3.18,s*3.29,8.92,.28,.184,"934834",false,"wood")
  k.box(s*3.74,3.16,0,.199,.28,8.04,"934834",false,"wood")
  k.box(0,2.865,s*3.29,2.91,.529,.184,"28423c")
  k.words(0,2.863,s*3.397,"粉  嶺   •   棋  亭",.29,GLOW,0. if s>0 else PI)
 for i in 14:
  k.box(0,3.365+i*.095,0,9.61-i*.464,.118,8.51-i*.533,"354c46" if i%2==0 else "48655c")
 k.box(0,4.726,0,3.91,.173,.56,"6f764a")
 for x in [-1.76,1.76]:
  k.bar(Vector3(x,-.18,0),Vector3(x,.731,0),.273,"76736a","disc")
  k.box(x,.755,0,1.2,.13,1.2,"daba80",false,"wood")
  k.block(k.frame.translated_local(Vector3(x,.312,0)),Vector3(1.2,1.026,1.2))
  for i in 9:k.box(x+(i-4)*.108,.823,0,.008,.004,.972,"533824")
  for i in 10:k.box(x,.824,(i-4.5)*.108,.872,.004,.009,"533824")
  for i in 18:
   var p=Vector3(x+(i%9-4)*.108,.825,(-1 if i<9 else 1)*(.486-.108*((i*7)%4)))
   k.bar(p,p+Vector3.UP*.036,.046,"8d3523" if i<9 else NIGHT,"disc",45)
  for side in [-1,1]:
   k.bar(Vector3(x,-.2,side*1.02),Vector3(x,.429,side*1.02),.259,"938673","disc")
   k.block(k.frame.translated_local(Vector3(x,.12,side*1.02)),Vector3(.48,.62,.48))
  k.light(x,2.95,0,4.7,1.8)
 for v in [[23,169,0.],[26,183.,.23],[30,176.,1.54]]:
  bed(v[0],v[1],v[2],"plane0",.71)
