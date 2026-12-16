extends "res://scripts/west_arch.gd"
const MERLOT="852d38"
const AUREATE="cba365"
const EVERGREEN="134d48"
const ALABASTER="f4e9d1"
const VIOLET="252439"
const CARAMEL="a5764f"
const SHOP_SIGN=[["香港免稅店","H O N G   K O N G    D U T Y   F R E E"],["海鷗餅家","S E A G U L L    B A K E R Y"],["海岸咖啡","C O A S T    C O F F E E"],["南風冰室","S O U T H W I N D    C A F É"],["維港手信","G I F T S    O F    H O N G   K O N G"],["友利便利店","Y A U   L E I    /    2 4 H"]]
const SWATCH=[
 ["aa293d","202128","dec69b","f5eddb","a5664a"],
 ["7c3425","244550","cb9a56","f5e6cc","834b30"],
 ["156659","213835","467d56","efe4c8","705139"],
 ["682c22","0c5557","b07f48","f4d59a","955039"],
 ["344f74","1f3437","c88853","ddddc9","87654c"],
 ["8a3427","1e5549","a8b968","e2e4d8","845749"]]
const CASE_COLORS=["d9985d","692729","1b3540","dbceab","eeece0","424038","8e5349","356d67","a78155","2c2324"]
var advertising={}
var tills=[]
var retail=[]
var waiting=[]
var guide_posts=[]
var ticket_counters=[]
var handoff=[]
var bridge_gates=[]

func poster(p:Vector3,yaw:float,w:float,h:float,key:int,words="",secondary="",face_crop=false):
 var a=Basis(Vector3.UP,yaw)
 box(p,Vector3(w+.133,h+.133,.168),CHARCOAL,METAL,yaw)
 var id=str(key)+("_crop" if face_crop else "_wide")
 if not advertising.has(id):
  var mat=StandardMaterial3D.new()
  mat.albedo_texture=b.tex("travel"+str(key)+".png")
  preload("res://scripts/display_finish.gd").printed(mat,mat.albedo_texture,.185)
  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mat.albedo_color=Color(.855,.855,.855)
  if face_crop:
   mat.uv1_scale=Vector3(.391,1.,1.)
   mat.uv1_offset=Vector3(.277,0.,0.)
  advertising[id]=mat
 var quad=QuadMesh.new()
 quad.size=Vector2(w,h)
 quad.material=advertising[id]
 var pane=MeshInstance3D.new()
 pane.mesh=quad
 pane.position=p+a.z*.093
 pane.rotation.y=yaw
 pane.layers=2
 pane.cast_shadow=0
 add_child(pane)
 if not words.is_empty():
  var y=-.346*h
  box(p+a*Vector3(.0,y,.099),Vector3(w,h*.312,.017),ENAMEL,BASIC,yaw,.794)
  text3(words,p+a*Vector3(.0,y+h*.067,.113),h*.133,PAPER,yaw,w*.924)
  text3(secondary,p+a*Vector3(.0,y-h*.074,.113),h*.063,"dcd3bd",yaw,w*.889)
  strip(p+a*Vector3(.0,-h*.501,.132),Vector3(w,.026,.02),AMBER,.984,yaw)

func flacon(p:Vector3,face:float,scale0:float,tone:String,idx:int):
 var a=Basis(Vector3.UP,face)
 var u=scale0*.814
 var label_id=posmod(idx+maxi(0,CASE_COLORS.find(tone))*3,12)
 if idx%3==0:
  post(p+Vector3.UP*.091*u,.066*u,.18*u,tone,BASIC)
  post(p+Vector3.UP*.178*u,.068*u,.026*u,BRASS)
  post(p+Vector3.UP*.218*u,.062*u,.072*u,CHARCOAL)
  adhesive(p+a*Vector3(.0,.09,.068)*u,face,.088*u,.112*u,label_id)
  post(p+Vector3.UP*.036*u,.0665*u,.012*u,BRASS)
  post(p+Vector3.UP*.219*u,.0623*u,.01*u,BRASS)
 else:
  box(p+a*Vector3(.0,.111,.0)*u,Vector3(.143,.221,.103)*u,tone,BASIC,face,.082)
  adhesive(p+a*Vector3(.0,.118,.055)*u,face,.114*u,.139*u,label_id)
  box(p+a*Vector3(.0,.011,.0)*u,Vector3(.144,.026,.105)*u,AUREATE,METAL,face)
  if idx%3==1:
   post(p+Vector3.UP*.241*u,.029*u,.051*u,BRASS)
   post(p+Vector3.UP*.286*u,.044*u,.061*u,BLACK)
  else:
   box(p+a*Vector3(.0,.191,.058)*u,Vector3(.11,.017,.009)*u,AUREATE,METAL,face)

func retail_shelf(p:Vector3,yaw:float,w:float,kind:int,idx:int,rows=4):
 var a=Basis(Vector3.UP,yaw)
 var s=SWATCH[kind]
 var top=.573+rows*.491
 block(p+a*Vector3(.0,.252,.0),Vector3(w,.504,.653),s[1],MARBLE,yaw)
 box(p+a*Vector3(.0,(top+.516)*.5,-.281),Vector3(w,top-.5,.059),s[3],PANEL,yaw,.357)
 for sg in [-1.,1.]:
  box(p+a*Vector3(sg*(w*.5-.036),top*.5,.0),Vector3(.069,top,.692),s[2],METAL,yaw)
  strip(p+a*Vector3(sg*(w*.5-.083),(top+.559)*.5,-.19),Vector3(.012,top-.614,.033),PAPER,1.765,yaw)
 for j in rows+1:
  var level=.536+j*.491
  var q=p+Vector3.UP*level
  box(q,Vector3(w,.066,.633),s[2] if j==rows else s[3],METAL if j==rows else BASIC,yaw)
  strip(q+a*Vector3(.0,-.044,.217),Vector3(w-.1,.021,.091),"ffe2b2",1.936,yaw)
  if j>=rows:continue
  var n=clampi(floori(w/.291),5,12)
  for t in n:
   var x=(t-(n-1.)*.5)*(w-.274)/n
   var at=q+a*Vector3(x,.034,.086)
   var k=posmod((t/3)*7+j*17+idx*3,10)
   var c=CASE_COLORS[k]
   if kind==0 and (j+idx)%2==1:
    flacon(at,yaw,1.112+.151*sin(j*3.784+k),c,t)
   elif kind in [1,2,3]:
    var dims=Vector3(.136,.117,.132)
    if j==1:
     part(2,at+Vector3.UP*.092,Vector3(.218,.155,.374),a,["c59661","d69043","ca8147"][t%3],FABRIC,.091)
    else:
     box(at+Vector3.UP*.133,Vector3(.194,.265,.147),["d69554","e0c68a","723925","ede1bb","1f5244"][k%5],PANEL,yaw)
     box(at+a*Vector3(.0,.146,.086),Vector3(.172,.094,.017),s[0],BASIC,yaw)
     box(at+a*Vector3(.0,.187,.091),Vector3(.127,.019,.011),PAPER,BASIC,yaw)
   else:
    box(at+Vector3.UP*.158,Vector3(.196,.315,.149),c,PANEL,yaw)
    adhesive(at+a*Vector3(.0,.164,.077),yaw,.176,.232,k if kind==0 else 12+((k+idx)%12))
   if t%3==0:box(q+a*Vector3(x,.0,.323),Vector3(.097,.046,.016),PAPER,BASIC,yaw)
 if rows>2:
  box(p+a*Vector3(.0,top+.194,.0),Vector3(w,.356,.667),s[1],BASIC,yaw,.449)
  var category=["A T E L I E R","C O L L E C T I O N","B E A U T Y","H E R I T A G E","T R A V E L","S E L E C T"] if kind==0 else ["港式手信","招牌之選","人氣推介","正宗原味","本地限定","新鮮製造"]
  text3(category[abs(idx)%6],p+a*Vector3(.0,top+.195,.347),.126,WHITE,yaw,w*.871)

func island_table(p:Vector3,yaw:float,w:float,kind:int,idx:int):
 var a=Basis(Vector3.UP,yaw)
 var s=SWATCH[kind]
 block(p+Vector3.UP*.398,Vector3(w,.79,1.061),s[1],MARBLE,yaw)
 box(p+Vector3.UP*.796,Vector3(w+.129,.09,1.213),s[3],MARBLE,yaw)
 box(p+Vector3.UP*1.006,Vector3(w-.414,.344,.329),s[2],METAL,yaw)
 for sg in [-1.,1.]:
  strip(p+a*Vector3(.0,.719,sg*.532),Vector3(w,.031,.024),PAPER,1.911,yaw)
  text3("香  水     /     F R A G R A N C E" if kind==0 else "今 日 出 爐    B A K E R Y",p+a*Vector3(.0,.448,sg*.538),.127,PAPER,yaw if sg>0. else yaw+PI,w*.861)
  for j in range(9):
   var at=p+a*Vector3((j-4.)*(w-.263)/9.,.846,sg*.376)
   if kind==0:flacon(at,yaw if sg>0. else yaw+PI,1.212,CASE_COLORS[(j+idx+int(sg))%10],j)
   else:
    box(at,Vector3(.211,.034,.237),ALABASTER,BASIC,yaw)
    part(2,at+Vector3.UP*.057,Vector3(.183,.101,.182),a,"e2a94b",FABRIC,.05)
    post(at+Vector3.UP*.103,.072,.012,"ecba68",BASIC)
   if sg>0. and j%2==0:
    var t=p+a*Vector3((j-4.)*(w-.665)/9.,1.186,.0)
    box(t+Vector3.UP*.184,Vector3(.219,.368,.178),CASE_COLORS[(j+idx)%10],PANEL,yaw)
    adhesive(t+a*Vector3(.0,.186,.093),yaw,.181,.227,(j+idx+2)%12)

func shop(p:Vector3,yaw:float,w:float,d:float,kind:int,unit:String,premium=false):
 var a=Basis(Vector3.UP,yaw)
 var style=SWATCH[kind]
 var head=SHOP_SIGN[kind]
 var h=4.644 if kind!=0 else 4.926
 var back=p-a.z*d
 var mid=p-a.z*d*.5
 block(back+Vector3.UP*h*.5,Vector3(w,h,.319),style[1],WOOD if kind>0 else MARBLE,yaw)
 box(mid-Vector3.UP*.0085,Vector3(w,.022,d),style[3],MARBLE if kind in [0,4,5] else WOOD,yaw)
 box(mid+Vector3.UP*h,Vector3(w+.216,.296,d+.814),style[1],METAL,yaw)
 box(mid+Vector3.UP*(h-.223),Vector3(w-.216,.164,d-.058),style[3],PANEL,yaw)
 for j in 4:
  var u=mid+a*Vector3(.0,h-.324,d*((j+.5)*.25-.5))
  strip(u,Vector3(w-.569,.037,.112),PAPER,2.216,yaw)
  for k in 6:
   var spot=u+a*Vector3((k-2.5)*w*.149,-.032,.548)
   post(spot,.131,.082,BLACK)
   post(spot-Vector3.UP*.046,.106,.026,PAPER,BASIC,2.61)
 for sg in [-1.,1.]:
  var end=sg*(w*.5-.067)
  block(mid+a*Vector3(end,h*.5,.0),Vector3(.242,h,d),style[4],WOOD,yaw)
  var col=p+a*Vector3(end-sg*.227,h*.5,.0)
  box(col,Vector3(.549,h,.709),style[1],METAL,yaw)
  for i in 4:
   box(col+a*Vector3((i-1.5)*.134,.0,.37),Vector3(.046,h,.098),style[2],METAL,yaw)
  strip(col+a*Vector3(.317*sg,.0,.384),Vector3(.051,h,.114),WARM,2.391,yaw)
  var win=w*.185
  var g0=p+a*Vector3(sg*(w*.5-win*.5-.553),1.654,.0)
  block(g0,Vector3(win,3.315,.077),"acbaba",GLASS,yaw)
  box(g0-Vector3.UP*1.491,Vector3(win,.31,.31),style[1],WOOD,yaw)
  var pair=p+a*Vector3(sg*(w*.5-win-.597),1.684,.0)
  box(pair,Vector3(.081,3.351,.143),style[2],METAL,yaw)
  # Backlit promotional towers, inset within the display windows.
  var pic=g0+a*Vector3(.0,.159,-.361)
  poster(pic,yaw,minf(1.712,win-.173),2.664,posmod(int(sg)+kind+1,4),"香港" if kind==0 else head[0],"HONG KONG" if kind==0 else "WEST KOWLOON",true)
  var x=sg*(w*.5-.681)
  if premium:
   var wall=mid+a*Vector3(x,.0,-1.107)
   retail_shelf(wall,yaw-sg*PI*.5,minf(3.,d*.27),kind,int(3+sg))
   lamp(wall+a*Vector3(-sg*1.07,3.141,.1),PAPER,2.89,5.213,false,.051)
  lamp(mid+a*Vector3(sg*w*.266,3.641,-.33),PAPER,4.066,8.131,premium and sg<.0,.036)
  lamp(p+a*Vector3(sg*w*.278,3.295,.74),PAPER,2.807,5.631,false,.033)
 var header=p+a*Vector3(.0,h-.678,.173)
 box(header,Vector3(w+.147,1.432,.716),style[1],METAL if kind!=1 else WOOD,yaw)
 for sg in [-1.,1.]:
  strip(header+a*Vector3(.0,.671*sg,.377),Vector3(w+.104,.052,.081),WARM,1.876,yaw)
  box(header+a*Vector3(sg*(w*.5+.049),.0,.171),Vector3(.139,1.562,.641),style[2],METAL,yaw)
 var red="c71439" if kind==0 else style[0]
 var sign0=header+a*Vector3(-minf(w*.303,4.301),.0,.41)
 part(1,sign0,Vector3(.931,.141,.931),a*Basis(Vector3.RIGHT,PI*.5),red,BASIC,.747)
 if kind!=0:text3(["","餅","茶","冰","港","24"][kind],sign0+a.z*.081,.488,WHITE,yaw,.741)
 for j in (5 if kind==0 else 0):
  var phi=j*1.257
  var bloom=sign0+a*Vector3(.196*sin(phi),.196*cos(phi),.086)
  part(2,bloom,Vector3(.136,.277,.018),a*Basis(Vector3.FORWARD,phi+.361),PAPER,BASIC,1.331)
 var full=head[0]+"   DUTY FREE" if kind==0 else head[0]
 text3(full,header+a*Vector3(.0,.149,.404),.55 if kind==0 else .576,WHITE,yaw,minf(w*.461,6.775))
 text3(head[1],header+a*Vector3(.0,-.339,.407),.186,"ffdea5",yaw,minf(w*.536,6.217))
 text3(unit,header+a*Vector3(w*.421,-.277,.409),.173,"e5d5c2",yaw,w*.147)
 var units=clampi(floori(w/2.8),3,6)
 var slot=(w-1.844)/units
 for j in units:
  var origin=back+a*Vector3((j-(units-1.)*.5)*slot,.0,.814)
  if j==units/2:
   poster(origin+a*Vector3(.0,1.826,.0),yaw,slot-.177,2.78,(j+kind)%4,"維多利亞港","VICTORIA HARBOUR",true)
  else:retail_shelf(origin,yaw,slot-.06,kind,j)
 var x0=-w*.238
 var till=p+a*Vector3(x0,.0,-d*.354)
 var span=minf(3.362,w*.322)
 block(till+Vector3.UP*.52,Vector3(span,1.039,.93),style[1],WOOD,yaw)
 box(till+Vector3.UP*1.064,Vector3(span+.093,.091,.986),style[3],MARBLE,yaw)
 strip(till+a*Vector3(.0,.925,.477),Vector3(span-.155,.033,.056),WARM,2.159,yaw)
 text3("收 銀 處     /     CASHIER",till+a*Vector3(.0,.518,.479),.131,WHITE,yaw,span-.152)
 monitor(till+a*Vector3(-.398,1.124,.131),yaw+PI)
 visitor(["yan","chi","ho","wan","wing","lei"][kind],till+Vector3.UP*.003-a.z*.978,yaw+.092,"host",kind+1)
 for j in 3:
  var loc=till+a*Vector3(.379+j*.194,1.116,.216)
  if kind in [1,2,3]:cups(loc,yaw,true)
  else:flacon(loc,yaw,.912,CASE_COLORS[j+kind],j)
 if w>12. and d>7.9:
  island_table(p+a*Vector3(.142*w,.0,-d*.404),yaw,3.069,kind,1)
  if premium:
   island_table(p+a*Vector3(-.073*w,.0,-d*.691),yaw,3.561,kind,4)
   visitor("lin",p+a*Vector3(w*.17,.003,-d*.416+1.261),yaw+PI+.116,"chat")
 if kind==0:
  for sg in [-1.,1.]:
   var q=p+a*Vector3(sg*(w*.313-.823),.0,-.932)
   for m in [-1.,1.]:
    post(q+a*Vector3(.0,.17,m*.154),.048,.336,STEEL)
    post(q+a*Vector3(.0,.782,m*.154),.026,1.177,BLADE)
   box(q+Vector3.UP*.827,Vector3(.043,1.046,.301),SILVER,GLASS,yaw)
   strip(q+Vector3.UP*1.399,Vector3(.066,.058,.364),JADE,1.249,yaw)
 if kind==0:
  boutique(p,a,w,d,yaw,clampi(retail.size(),0,2))
 elif kind in [2,3]:
  for sgn in [-1.,1.]:
   var pt=p+a*Vector3(sgn*w*.363,.0,-d*.764)
   table_low(pt,1.216,BEIGE)
   for dr in [-1.,1.]:salon(pt+a.z*dr*1.127,yaw+PI if dr>0. else yaw,1,style[0],style[2])
  var signpos=till+a*Vector3(.0,2.617,-.399)
  panel(signpos,3.822,"港 式 奶 茶    /    咖 啡","Milk Tea    •    House Blend",yaw,style[2],.723,style[1])
  for x in [-1.5,1.5]:rod(signpos+a.x*x,signpos+a.x*x+Vector3.UP*1.976,.016,STEEL)
 var shop_id=retail.size()
 tills.append([till,yaw,kind,unit])
 retail.append([p,yaw,w,d,kind,unit])
 return shop_id

func trading():
 # Real public store levels, with shortened shopfront distances.
 shop(Vector3(-38.863,B3,-22.317),PI*.5,19.17,13.362,0,"DF1",true)
 shop(Vector3(-38.863,B3,-43.297),PI*.5,18.108,13.362,0,"DF2",true)
 shop(Vector3(40.807,B2,-36.344),-PI*.5,18.347,11.564,0,"DF3",true)
 shop(Vector3(39.069,B3,-19.7),-PI*.5,15.81,13.104,1,"B3   /   01",false)
 shop(Vector3(39.069,B3,-38.991),-PI*.5,17.632,13.104,2,"B3   /   02",false)
 shop(Vector3(39.242,B1,30.742),-PI*.5,17.762,13.241,3,"B1   /   05",false)
 shop(Vector3(-39.242,B1,30.742),PI*.5,17.762,13.241,4,"B1   /   12",false)
 shop(Vector3(-32.118,G,70.953),PI*.5,17.286,18.413,2,"G   /   06",false)
 shop(Vector3(32.118,G,70.953),-PI*.5,17.286,18.413,5,"G   /   08",false)
 for sign0 in [-1.,1.]:
  for k in range(2):
   var a=Vector3(sign0*15.214,G,65.2+k*9.633)
   grove(a,5.267,GLINT,int(k==1),true)
   seats(a+Vector3(-sign0*3.632,.0,.0),4,-sign0*PI*.5,"456676")
   visitor("chi" if k==1 else "yan",a+Vector3(-sign0*3.693,.0,.312),-sign0*PI*.5,"article",0,true)
   suitcase(a+Vector3(-sign0*4.557,.0,-.364),sign0*.572,k+1)
  for z in [-30.76,-48.33]:
   var pos=Vector3(sign0*23.38,B3,z)
   grove(pos,4.786,GLINT,1,true)
  for j in 2:
   var p=Vector3(sign0*23.421,B1,27.322+8.944*j)
   seats(p,5,sign0*PI*.5,"345a64")
   visitor("yat" if sign0>0. else "wai",p+Vector3(.079*sign0,.0,.626),sign0*PI*.5,"news",j,true)
   suitcase(p+Vector3(.611*sign0,.0,.059),sign0*.481,j+2)
  for z in [-27.1,-33.284]:
   seats(Vector3(sign0*11.543,B3,z),6,PI*.5*sign0,"426072")
   seats(Vector3(sign0*10.597,B3,z),6,-PI*.5*sign0,"426072")
   visitor("wan" if z> -28. else "ming",Vector3(sign0*11.656,B3,z+.318),PI*.5*sign0,"article",2,true)
   suitcase(Vector3(sign0*12.366,B3,z-.181),PI*.419,5)
 for j in 2:
  for i in [-1.,1.]:
   var spot=Vector3(i*32.25,B3,-26.34)
   var phi=i*.836+PI*.5*j
   var p=spot+Vector3(2.6*sin(phi),.0,2.6*cos(phi))
   visitor(["ho","lin","wan","yat"][(j+int(i)+1)%4],p,PI+phi,"chat")
   suitcase(p+Vector3(i*.564,.0,.058),i*.295,j+1)

 wrap_stock()

func near_checkout(p:Vector3):
 var best=2.36
 var selected=-1
 for k in tills.size():
  var row=tills[k]
  var dist=p.distance_to(row[0]+Basis(Vector3.UP,row[1]).z)
  if dist<best:
   best=dist
   selected=k
 return selected

func order_at(k:int):
 var item=tills[k]
 var kind=int(item[2])
 var gift=["香水礼盒","蛋挞","热咖啡","冻奶茶","维港明信片","柠檬茶"][kind]
 e.wek_gifts+=1
 g.notice(item[3]+"     /     已领取"+gift+"    ·    本次旅行第 "+str(e.wek_gifts)+" 件",2.872)
 g.sound.cue("chime",-4.)

var products=[]
func adhesive(at:Vector3,angle:float,w:float,h:float,index:int):
 var face=Basis(Vector3.UP,angle)
 products.append([Transform3D(face.scaled_local(Vector3(w,h,1.)),at),posmod(index,24)])

func wrap_stock():
 if products.is_empty():return
 var printed=ShaderMaterial.new()
 printed.shader=preload("res://shaders/productprint.gdshader")
 printed.set_shader_parameter("packaging",b.tex("souvenirs.png"))
 var mesh=QuadMesh.new()
 mesh.size=Vector2.ONE
 mesh.material=printed
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_custom_data=true
 mm.mesh=mesh
 mm.instance_count=products.size()
 for i in products.size():
  mm.set_instance_transform(i,products[i][0])
  mm.set_instance_custom_data(i,Color(products[i][1],0.,0.,0.))
 var inst=MultiMeshInstance3D.new()
 inst.multimesh=mm
 inst.cast_shadow=0
 inst.layers=2
 add_child(inst)
 products.clear()

func boutique(p:Vector3,a:Basis,w:float,d:float,yaw:float,section:int):
 var fill=["233a3e","2b2330","7c453c"][section]
 var stone=["ece1ce","d8d4c8","d6beb3"][section]
 for s in [-1.,1.]:
  var rear=p+a*Vector3(w*.412*s,.0,-d*.73)
  var column=rear+a.z*1.114
  post(column+Vector3.UP*.529,.716,1.046,fill,MARBLE)
  post(column+Vector3.UP*1.054,.779,.083,AUREATE)
  post(column+Vector3.UP*1.122,.756,.062,stone,MARBLE)
  post(column+Vector3.UP*1.179,.379,.037,AMBER,BASIC,1.11)
  hull(column+Vector3.UP*.571,Vector3(1.36,1.17,1.36))
  for j in 7:
   var angle=TAU*j/7.
   var offset=Vector3(.456*sin(angle),1.159,.453*cos(angle))
   flacon(column+offset,angle,1.286,CASE_COLORS[(j+section)%10],j+section)
  post(column+Vector3.UP*1.327,.277,.241,AUREATE)
  flacon(column+Vector3.UP*1.449,yaw,1.832,CASE_COLORS[section+6],1)
  for j in 3:
   var pos=column+Vector3.UP*(3.226+j*.254)
   var rad=.812+j*.248
   for i in 18:
    var alpha=i*TAU/18.
    var beta=(i+1)*TAU/18.
    var t=pos+Vector3(rad*sin(alpha),.0,rad*cos(alpha))
    var h=pos+Vector3(rad*sin(beta),.0,rad*cos(beta))
    beam(t,h,.099,.146,AUREATE)
    beam(t-Vector3.UP*.072,h-Vector3.UP*.072,.081,.028,PAPER,BASIC,1.992)
    if j==2 and i%6==0:rod(t,t+Vector3.UP*.971,.012,AUREATE)
  lamp(column+Vector3.UP*2.972,"ffeaca",1.927,3.546,false,.047)
 for j in 3:
  var phi=TAU*j/3.
  var spot=p+a*Vector3(.14*w+1.031*sin(phi),2.541,-.39*d+.431*cos(phi))
  rod(spot,Vector3(spot.x,p.y+4.626,spot.z),.014,AUREATE)
  post(spot+Vector3.UP*.051,.144,.277,AUREATE)
  part(2,spot-Vector3.UP*.086,Vector3(.218,.26,.218),a,WARM,BASIC,1.842)
 # The front-left checkout counter and the end caps have dedicated downlights.
 for q in [Vector3(.142*w,.0,-d*.404),Vector3(-.073*w,.0,-d*.691),Vector3(-.238*w,.0,-d*.354)]:
  var c=p+a*q
  for j in [-1.,1.]:
   var lamp0=lamp(c+a*Vector3(j*.813,2.693,.962),"fff0d2",1.171,3.711,false,.057)
   lamp0.omni_attenuation=1.018
  box(c+a*Vector3(.0,.197,.601),Vector3(2.821,.021,.034),AUREATE,METAL,yaw)
  for s in [-1.,1.]:box(c+a*Vector3(s*1.18,.422,.548),Vector3(.018,.629,.03),AUREATE,METAL,yaw)
