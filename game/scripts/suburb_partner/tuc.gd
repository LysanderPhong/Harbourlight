extends RefCounted
const SEA="146d79"
const SUN="ee822c"
const GOLD="d4a56b"
const DARK="28333d"
const F=.661
func build(b):
 var route=[Vector2(0,1),Vector2(-13,13),Vector2(-24,32),Vector2(-56,54),Vector2(-88,77),Vector2(-109,81),Vector2(-136,62),Vector2(-152,52)]
 for i in route.size()-1:
  if i==4:
   # Leave the diagonal service lane and both shoulders exposed.
   b.path(route[i],Vector2(-94.3,78.2),3.3,"decfb6",SUN)
   b.path(Vector2(-104.48,80.15),route[i+1],3.3,"decfb6",SUN)
  else:b.path(route[i],route[i+1],3.1 if i==1 else 3.3,"decfb6",SUN)
 lobby(b)
 buses(b)
 b.signboard(-8.7,6.2,2.33,"東薈城    ↗","CITYGATE   /   28 m",SEA,"東涌站   D   ↖")
 b.signboard(-10.5,17.4,2.46,"昂坪 360 方向   ↗","NGONG PING   •   山景印台",SUN,"東涌站   D   ↑")
 b.signboard(-51,47,2.28,"山景印台   ↑","A 出口  /  NGONG PING",SUN,"東薈城    ↑")
 b.signboard(-82,69,2.22,"山景印台  ↗","VISTA   /   80 m",SUN,"東涌站    A   ↖")
 b.signboard(-112,75,1.08,"昂坪 360 方向   ↑","山景印台    /    45 m",SUN,"巴士總站   ↗")
 b.signboard(-137,57,.99,"山景印台   ↑","TUNG CHUNG   /   16 m",SUN,"東涌站   ↗")
 b.signboard(4.7,5.1,-.78,"東涌站   D   ↗","TUNG CHUNG   /   富東街",SEA,"巴士總站   ↗")
 b.garden(-2.3,8.6,F,"",.8)
 b.garden(-17.6,12,F,"palm")
 b.garden(-20.6,17.8,F,"plane0")
 b.garden(-42,42,F,"palm")
 b.garden(-78,65,F,"")
 b.seat(-14,22,-1.2)
 b.seat(-46,43,F)
 for j in range(6):
  var x=-150-j*7.
  b.garden(x,43.-j*3.3,.72,["plane0","plane1","palm"][j%3],.78+j*.036)
 for j in 7:
  b.at(-161-j*4.8,50-j*3.85)
  b.prop("shrub",0,0,0,.92+.32*sin(j),j)
  if j%2==0:
   b.prop("plane1",0,0,-2.,.68,j)
   b.post(0,-2.,1.5,.13,"63513d")
 b.signboard(-195,16,.98,"東涌站   ↗","TUNG CHUNG   /   東薈城",SEA)
 b.signboard(-231,-11,.95,"達東路   ↗","TAT TUNG ROAD",SEA,"東涌站   ↑")
 b.path(Vector2(-141,50),Vector2(-182,13),2.85,"ccbea2",SUN)
 b.path(Vector2(-182,13),Vector2(-222,-9),2.85,"ccbea2",SUN)
 b.path(Vector2(-222,-9),Vector2(-260,-33),2.85,"ccbea2",SUN)
 b.garden(-248,-21.,-.57,"palm")
 b.signboard(-259,-29,1.04,"東涌站   ↓","TUNG CHUNG  /  東薈城",SEA,"東涌站   ↑")
 b.at(-152,51,1.12)
 b.mark("TUC",0,1.05)
 b.box(0,.33,0,1.54,1.2,.75,DARK,true)
 b.box(0,.96,0,1.64,.12,.85,GOLD,false,"wood")
 b.box(0,1.057,.12,.7,.056,.32,"efcb83")
 b.bar(Vector3(0,1.09,.1),Vector3(0,1.27,.1),.071,"a12723")
 b.box(0,1.89,-.21,1.54,1.8,.13,SEA)
 b.words(0,2.41,-.135,"東  涌",.32)
 b.words(0,2.01,-.135,"TUNG CHUNG",.16)
 b.words(0,1.58,-.135,"山景印台    01",.16,"ffce7a")
 b.light(0,2.,1.1,3.)
 for j in [-1,1]:
  b.seat(-152+j*2.,51-j*3.6,1.12)
  b.garden(-155+j*2.,50-j*3.6,1.12,"palm")

func lobby(b):
 b.at(-32,22.1,F)
 b.strip(0,3.14,14.,6.3,"f1dfce",.021,"tile")
 b.box(0,2.29,0,14.,4.96,.24,DARK,true)
 b.box(0,4.54,3.9,14.6,.25,8.22,SEA)
 b.box(0,4.34,3.6,14.45,.17,7.6,"f5e8d6",false,"stone")
 for j in 18:
  b.box(-6.8+j*.8,4.19,3.68,.082,.18,7.66,GOLD,false,"wood")
 for side in [-1,1]:
  b.box(side*6.9,2.1,3.2,.12,4.4,6.44,"77bace",true,"glass")
  b.box(side*4.35,2.08,6.25,5.08,4.34,.1,"86d9e0",true,"glass")
  b.box(side*4.35,1.02,6.25,5.08,.065,.13,GOLD,false,"metal")
  for j in 4:
   b.post(side*(1.82+j*1.68),6.25,4.4,.07,"b59874")
  for j in 3:b.post(side*6.9,.3+j*1.94,4.4,.09,"b59874")
  b.box(side*1.89,1.3,6.4,.052,.79,.06,GOLD,false,"metal")
  b.prop("pottedHK",side*5.94,0,4.9,1.05)
  b.light(side*3,3.2,3.9,6.1,3.6)
  for j in 4:
   b.box(side*(2.45+j*1.07),1.92,.22,.92,3.68,.18,"456464" if j%2 else "84603e",false,"wood")
   b.box(side*(2.45+j*1.07),3.82,.36,.86,.05,.12,"ffe4bc",false,"lit")
 b.box(0,3.82,6.5,14.4,.98,.38,DARK)
 b.words(0,3.81,6.714,"東 薈 城     C I T Y G A T E     O U T L E T S",.475)
 b.box(0,3.28,6.5,14.42,.066,.39,GOLD,false,"lit")
 b.words(0,2.88,.15,"東 薈 城",.54)
 b.words(0,2.17,.15,"CITYGATE   OUTLETS",.228,"ffcd81")
 b.box(0,.44,1.96,4.1,1.23,1.14,SEA,true)
 b.box(0,1.06,1.96,4.27,.105,1.25,"fff6db",false,"stone")
 b.words(0,.63,2.55,"禮賓處    CONCIERGE",.217)
 for j in range(4):
  b.box(.7+j*.24,1.135,2.1,.205,.05,.31,["d9763d","e9ca82","47989b","ece6ce"][j])
 b.box(-1.07,1.38,1.88,1.18,.57,.106,DARK)
 b.words(-1.07,1.37,1.94,"山景步行圖",.154)
 b.mark("info",0,3.32)
 b.light(0,2.9,1.7,5.,3.)

func buses(b):
 b.canopy(-35.9,45.25,F,4,SEA)
 b.at(-35.9,45.25,F)
 b.box(0,2.76,.5,6.,.67,.14,SEA)
 b.words(0,2.78,.59,"東涌站  ·  巴士總站      BUS TERMINUS",.238)
 b.words(0,2.78,.41,"巴士總站     S1    /    3M    /    11",.255,"fff5cc",PI)
 for i in 3:
  var x=-5.5+i*5.5
  b.post(x,.06,2.52,.049)
  b.box(x,2.14,.06,.85,.69,.11,"b2332e")
  b.words(x,2.14,.126,["S1","3M","11"][i],.34)
  b.words(x,2.14,-.006,["S1","3M","11"][i],.34,"ffe6bd",PI)
  for r in 2:
   var u=x+r*1.15
   b.box(u,.51,-.89,.05,1.,1.56,"a0acaf",true,"metal")
   b.bar(Vector3(u,1.03,-1.75),Vector3(u,1.03,.04),.044,"f2ca66")
 b.at(-54,72,F)
 b.strip(0,0,23,3.5,"c0c4be",.009,"stone")
 for side in [-1,1]:b.strip(0,1.67*side,23,.136,"fcc044",.018)
 b.canopy(-54,72,F,4,SEA)
 b.seat(-57,74.4,F)
 b.seat(-53.9,72.1,F)
 b.crosswalk(-79.45,85.42,.693,6.7,8,[Vector3(4.9135,4.9137,4.9137),Vector3(4.9097,4.9112,4.9124)])
 b.at(-80,79,F)
 b.strip(0,0,16,.21,"edbd39",.021)
 b.signboard(-74,72,F,"上落客區","PICK UP  /  DROP OFF",SEA,"東涌站   A   ↑")
 b.signboard(-22,39,2.31,"巴士總站    ↖","BUS TERMINUS",SEA,"東薈城   ↗")
