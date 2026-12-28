extends RefCounted
const A=-.274
const RED="942e25"
const JADE="226761"
const CREAM="ffedbd"
const INK="282d32"
const NAMES=["萬興鮮果","昌記五金","美芳茶餐廳","大同辦館","南記菜檔","新發鎖匙","永安藥行","福記雜貨","華昌電器","同樂冰室","金源糧油","順記花店"]
func build(b):
 transfer(b)
 b.path(Vector2(-9,0),Vector2(-14,-34),3.6,"bab5a7",RED)
 b.path(Vector2(-14,-48),Vector2(-20,-66),3.6,"cca982",RED)
 b.crosswalk(-13.81,-39.16,-.144,6.7,8,[Vector3(1.8868,1.8871,1.8874),Vector3(1.8884,1.8884,1.8885)])
 b.signboard(-9,-4,.67,"舊墟方向   ↑","KAU HUI    /    朗日路",RED,"元朗站    B   ↖")
 b.signboard(-17,-32,.06,"舊墟方向   ↑","過路處    CROSSING",RED,"元朗站   ↑")
 b.signboard(-12,-51,.1,"餅家    ↖","鮮果   /   茶餐廳",RED,"元朗站   ↗")
 b.garden(-16,-8,1.46,"plane0")
 b.garden(-17.9,-26,1.46,"plane1")
 b.garden(-4,-55,.1,"plane0")
 b.signboard(-3.6,-9,.65,"元朗  •  朗日路","YUEN LONG   /   B",JADE,"輕鐵  •  形點  ↖")
 b.seat(-16.5,-18,1.4)
 b.canopy(-6.5,-14,-PI*.5,4,JADE,3.28)
 b.at(-6.5,-14,-PI*.5)
 b.box(0,2.76,0,5.9,.72,.14,JADE)
 b.words(0,2.77,.09,"朗日路    LONG YAT ROAD",.34)
 # The visible low-rise row starts behind the crossing, not at the gate.
 b.path(Vector2(-7,-64),Vector2(-85,-86),4.6,"e5c9a6",RED)
 for j in 12:
  var p=Vector2(-18,-75.82)+Vector2(cos(A),-sin(A))*(-7.6-j*5.78)
  b.at(p.x,p.y,A)
  shop(b,j)
 b.at(-11.34,-73.96,A)
 shop(b,0)
 bakery(b)
 b.signboard(-7,-66,-.9,"元朗舊墟   ↗","KAU HUI   /   市集",RED,"元朗站   ↖")
 b.signboard(-58,-75,1.31,"鮮果   •   雜貨","街 市   /   MARKET",JADE,"元朗站   ↗")
 for j in 5:
  var x=-29-j*10.9
  var z=-65-j*3.1
  b.at(x,z,A+PI)
  stand(b,j)
 for j in 9:
  var x=-1.+j*3.4
  var z=-90.-j*12.
  b.garden(x+5,z,A,"plane1" if j%2 else "plane0",.7)
  if j%3==0:
   b.seat(x+3,z,A-PI*.5)
   b.signboard(x+1,z+5,A,"元朗站   ↓","YUEN LONG   /   B",JADE,"元朗舊墟   ↑")

 b.path(Vector2(24,-171),Vector2(11,-202),2.85,"b4aa93",JADE)
 b.path(Vector2(11,-202),Vector2(4,-218),2.85,"b4aa93",JADE)
 b.path(Vector2(4,-218),Vector2(-54,-240),2.85,"b4aa93",JADE)
 for j in 6:
  b.garden(-2.-j*10.,-217.-j*3.8,A,"plane0" if j%2 else "plane1",.76)
 b.signboard(17,-198,.38,"元朗舊墟  ↖","KAU HUI",JADE,"元朗站   ↑")
 b.signboard(-48,-242,1.24,"元朗站   ↓","YUEN LONG   /   B",JADE,"元朗站   ↑")

func transfer(b):
 b.signboard(-11,3.4,1.95,"元朗站  B   ↗","輕鐵  /  形點   →",JADE,"舊墟方向   ↖")
 b.signboard(10,1,-1.48,"輕鐵   •   形點   ↑","LIGHT RAIL   /   YOHO",JADE,"元朗站   B   ↑")
 b.crosswalk(31.25,-4.93,.863,6.7,8,[Vector3.ONE*1.8887,Vector3.ONE*1.8887])
 b.signboard(46,5.48,-1.6,"輕鐵元朗站   ↑","LIGHT RAIL",RED,"B  出口    ↑")
 b.signboard(84,5.55,-1.55,"形點 II    ↑","YOHO MALL   /   E",JADE,"B 出口    ↑")
 b.at(158,6.98,PI)
 b.box(0,3.99,0,34,1.02,.32,"403832")
 b.words(0,3.98,.181,"形 點   II         Y O H O   M A L L      /      新 元 朗 中 心",.574)
 for i in 17:
  var x=(i-8)*2.
  b.box(x,4.95,0,.15,.83,.41,"cb965a",false,"metal")
  if abs(x)>3.:
   b.box(x,1.59,0,1.97,3.81,.13,"6499a0",true,"glass")
   b.box(x+.95,1.66,.19,.09,3.64,.1,"dcc397",false,"metal")
 b.canopy(158,4.99,PI,8,"b88953",3.45)
 b.at(141.91,4.94,-PI*.5)
 b.box(0,3.51,0,3.64,1.02,.2,JADE)
 b.words(0,3.71,.113,"形 點 II    /    新元朗中心",.246,CREAM)
 b.words(0,3.295,.113,"YOHO MALL   •   輕鐵轉乘    ↑",.165)
 b.box(0,4.02,0,3.66,.043,.22,"eeb461",false,"lit")
 b.signboard(139.2,4.2,-1.6,"輕鐵  元朗   ↑","LIGHT RAIL  /  轉乘",RED,"元朗站   E    ↑")
 b.signboard(173,3.7,-1.54,"新元朗中心   →","YOHO MALL   II",JADE,"輕鐵   ↗")
 b.at(135,5.15,PI)
 for i in 6:
  b.post(i*.93,0,1.1,.055)
  b.box(i*.93,1.,0,.137,.19,.137,"ffc348")
 b.box(2.33,.77,0,4.76,.07,.07,"abb9bf")
 b.box(2.33,.44,0,4.76,.07,.07,"abb9bf")
 b.signboard(210,-59.45,-1.47,"元朗站   G2    ↓","輕鐵   /   LIGHT RAIL",RED,"G2   元朗站   ↑")
 b.signboard(226,-59,-1.48,"朗日路   ↑","LONG YAT ROAD",JADE,"輕鐵   /   G2   ↑")
 b.canopy(216,-59,-.05,3,JADE)
 b.seat(215,-58.35,PI)

func stand(b,i):
 b.box(0,2.47,0,3.6,.12,1.85,"a42b30")
 for j in 6:b.box(j*.6-1.65,2.55,0,.29,.045,1.9,CREAM)
 for side in [-1,1]:
  b.post(side*1.56,-.68,2.47,.05)
  var tr=b.prop("fruitHK" if side<0 or i%2 else "cratesHK",side*.73,0,0)
  b.block(Transform3D(tr.basis,tr.origin+Vector3.UP*.5),Vector3(1.29,1.,.68))
 b.box(0,1.99,.6,1.13,.46,.057,CREAM)
 b.words(0,2.,.64,["時令鮮果","本地菜","甜橙","新鮮到埗","西瓜"][i],.192,RED)
 b.box(0,2.35,0,2.6,.05,.09,"ffe5ba",false,"lit")

func shop(b,i):
 var col=[JADE,RED,"71392a","21475b"][i%4]
 b.box(0,1.68,.57,5.67,3.99,1.14,"867b70",true,"stone")
 b.box(0,3.79,.9,5.71,.94,1.42,col)
 b.words(0,3.8,1.63,NAMES[i],.53,CREAM)
 for s in [-1,1]:
  b.box(0,3.8+s*.417,1.631,5.66,.027,.03,"f9ce83",false,"lit")
  b.box(s*2.68,1.54,1.26,.235,3.61,.3,"c9b69a",false,"stone")
  b.post(s*2.68,3.28,3.04,.063)
 for j in 14:
  b.box((j-6.5)*.404,3.07,2.45,.405,.119,2.69,col if j%2 else CREAM)
  b.box((j-6.5)*.404,2.94,3.76,.405,.27,.115,col if j%2 else CREAM)
 if i%3==1:
  for j in 27:b.box(0,.014+j*.109,1.19,5.11,.095,.07,"798581",false,"metal",0,82)
  b.box(0,1.45,1.263,1.26,.47,.07,RED)
  b.words(0,1.46,1.31,"休  息",.23)
 else:
  b.box(0,1.52,1.19,5.11,2.92,.081,"253638")
  for j in 3:
   b.box(0,.56+j*.68,1.42,5.14,.08,.46,"dfae72",false,"wood")
   for n in 15:b.box(-2.27+n*.32,.765+j*.68,1.32,.213,.33+.11*sin(n),.21,[CREAM,RED,"cf793f",JADE][(n+j+i)%4],false,"coat",0,69)
  for s in [-1,1]:
   var tr=b.prop("fruitHK" if (i+s)%2 else "cratesHK",s*1.57,0,2.14)
   b.block(Transform3D(tr.basis,tr.origin+Vector3.UP*.5),Vector3(1.34,1.,.76))
  b.box(0,2.77,1.8,4.6,.06,.086,"fff4d9",false,"lit")
 if i%2==0:
  b.box(2.,4.63,1.41,.19,2.46,.96,RED)
  for side in [-1,1]:
   for j in 4:b.words(2.+side*.108,5.39-j*.52,1.41,NAMES[i].substr(j,1),.43,CREAM,side*PI*.5,60)
  b.light(0,2.38,2.75,4.1,1.5)
 b.box(-1.5,4.92,.57,1.32,.78,.89,"e0d8be")
 for j in 9:b.box(-1.5,4.65+j*.067,1.026,1.14,.035,.055,INK,false,"metal",0,63)
 b.bar(Vector3(-2.18,4.89,.85),Vector3(-2.48,4.89,.85),.055,INK)
 b.bar(Vector3(-2.48,4.89,.85),Vector3(-2.48,.02,.85),.055,INK)

func bakery(b):
 b.at(-18,-75.82,A)
 b.strip(0,3.,8.,6.,CREAM,.023,"tile")
 b.box(0,2.,.25,8.6,4.7,.5,"d6b088",true,"wood")
 b.box(0,4.11,3.2,8.58,.29,6.68,"c7ae95",false,"stone")
 for s in [-1,1]:
  b.box(s*4.13,1.75,3,.22,4.55,6,JADE,true)
  b.box(s*2.78,1.76,6,2.69,4.,.12,"91b6a7",true,"glass")
  for j in 3:b.post(s*(1.42+j*1.35),6,4.,.065,"c38a47")
  b.box(s*2.79,1.14,6,2.77,.095,.164,"c59969",false,"metal")
  b.box(s*2.79,.29,6,2.77,.78,.19,JADE)
  b.light(s*1.88,2.97,3.52,5.4,2.1)
  b.box(s*2.61,2.98,6.32,.6,.75,.58,"d64529",false,"fruit")
  b.box(s*2.61,3.42,6.32,.24,.44,.23,"bf904e")
 b.box(0,3.91,6.22,8.74,1.14,.4,RED)
 b.words(0,3.93,6.443,"裕  記  餅  家",.7,CREAM)
 b.box(0,3.3,6.22,8.74,.093,.46,"ffce85",false,"lit")
 b.words(0,2.91,.53,"裕 記     •     每 日 鮮 製",.395,CREAM)
 b.box(0,.38,2.47,5.23,1.,1.1,JADE,true)
 b.box(0,.9,2.47,5.34,.11,1.22,"ffedb7")
 b.box(0,1.22,2.55,5.31,.54,1.06,"aad2ca",false,"glass")
 for j in range(4):
  var x=-1.94+1.29*j
  b.box(x,.992,2.58,1.24,.043,.88,"99643f",false,"wood")
  for r in 3:
   for i in 4:
    var v=Vector3(x-.45+i*.298,1.075,2.31+r*.264)
    b.add("disc",b.frame*Transform3D(Basis.IDENTITY.scaled(Vector3(.119,.103,.119)),v),["edbd75","da8a34","efad57","da8e58"][j],60)
    b.add("disc",b.frame*Transform3D(Basis.IDENTITY.scaled(Vector3(.074,.02,.074)),v+Vector3.UP*.061),"af5422",60)
  b.box(x,.78,3.102,1.08,.27,.033,CREAM)
  b.words(x,.78,3.131,["雞仔餅","老婆餅","杏仁餅","合桃酥"][j],.155,RED)
  b.box(x,3.75,2.31,.52,.23,.52,"ffd590",false,"lit")
 b.box(0,1.509,2.56,5.36,.064,1.08,"efd795",false,"metal")
 b.box(0,1.336,3.102,2.58,.29,.052,RED)
 b.words(0,1.326,3.14,"即 焗 出 爐    •    歡 迎 試 食",.159)
 for j in 3:
  b.box(0,.41+j*.67,.76,7.2,.067,.53,"8a5437",false,"wood")
  for i in 13:b.box((i-6)*.54,.64+j*.67,.73,.51,.37,.38,[RED,"d29c4d",CREAM][(j+i)%3])
 b.mark("YUL",0,3.98)
