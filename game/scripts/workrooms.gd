extends "res://scripts/hospitality.gd"
# Supplemental fit-out shares the tenant's existing desks, staff and windows.
# Keep the entrance, central aisle and outer ends of each desk bank free.
func build():
 var suite=e.suites
 var address=suite.tag
 var layout=posmod(((address>>7)^address)+e.upper_number+2*["kingway","gazette","highmark"].find(suite.name_key),4)
 var ceiling=suite.size.y
 var newsroom=suite.name_key=="gazette"
 var title=suite.entry_name.get_slice(" · ",0).replace("写字楼大堂","")
 var side=-1. if newsroom or (address&2)!=0 else 1.
 if layout==0:return
 var palette0=["4d3330","803d28","2b4342","172734"]
 var shade=palette0[posmod((address>>2)+e.upper_number,4)]
 var z=3.43 if not newsroom else 3.11
 var level=str(e.upper_number)+"F"
 var over=ceiling-.55
 var label=level+"   /   "+title.left(13)
 for hand in [-1.,1.]:
  if newsroom and hand>0.:continue
  var mid=Vector3(hand*(4.98 if newsroom else 4.13),.0,z)
  var w=3.24 if newsroom else 3.79
  if layout==1:
   # Black-steel transom windows with a lower fluted timber kick panel.
   var frame="202826"
   block(mid+Vector3.UP*.43,Vector3(w,.86,.168),shade,WOOD)
   for j in 29:
    box(mid+Vector3(w*(j/29.-.482),.417,.093),Vector3(.032,.73,.03),"b18b60",WOOD)
   for j in 5:
    box(mid+Vector3(w*(j*.25-.5),over*.5,.0),Vector3(.052,over,.107),frame,METAL)
   for y in [.82,over-.32,over]:
    box(mid+Vector3.UP*y,Vector3(w+.05,.069,.116),frame,METAL)
   box(mid+Vector3.UP*((over+.85)*.5),Vector3(w,over-.85,.022),"abbdbd",GLASS)
   hull(mid+Vector3.UP*((over+.85)*.5),Vector3(w,over-.85,.09))
   for j in 6:box(mid+Vector3(.0,1.255+.043*j,.02),Vector3(w,.014,.011),"c8d4ce",PANEL)
   box(mid+Vector3(.0,over-.159,.0),Vector3(w,.284,.07),frame,METAL)
   text3(label,mid+Vector3(.0,over-.162,.043),.122,PAPER,.0,w*.85)
   strip(mid+Vector3(.0,.839,.082),Vector3(w,.021,.035),"ffd899",1.8)
  elif layout==2:
   block(mid+Vector3.UP*.298,Vector3(w,.596,.526),"877865",MARBLE)
   box(mid+Vector3.UP*.605,Vector3(w-.09,.032,.422),"342c21",BASIC)
   strip(mid+Vector3(.0,.093,.268),Vector3(w-.24,.036,.014),PAPER,1.68)
   for j in 128:
    var t=posmod(j*67+address,129)/129.
    var a=j*2.399
    var length=.35+.45*absf(sin(a*4.71))
    var pt=mid+Vector3(w*(t-.5)*.935,.59+.34*length,.106*cos(a))
    part(2,pt,Vector3(.133,length,.205),Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,.359+.36*sin(a)),["314b32","627445","58794b","2f4a3a"][j%4],FABRIC,.133)
   for j in 14:
    var q=mid+Vector3(w*(j/13.-.5),over,.0)
    box(q,Vector3(.102,.151,1.186),"89664b",WOOD)
    if j%4==0:strip(q-Vector3.UP*.084,Vector3(.073,.026,.92),PAPER,2.3)
   for s in [-1.,1.]:
    box(mid+Vector3(.0,over+.089,.411*s),Vector3(w+.132,.079,.074),BLACK,METAL)
    rod(mid+Vector3(w*.42*s,over,.0),mid+Vector3(w*.42*s,ceiling,.0),.018,BLACK)
  elif hand==side:
   # Section model of a waterfront redevelopment on a lit drafting table.
   block(mid+Vector3.UP*.394,Vector3(w-.41,.788,.74),shade,WOOD)
   box(mid+Vector3.UP*.812,Vector3(w,.075,.876),"eadfc6",MARBLE)
   box(mid+Vector3(.0,.861,.306),Vector3(w-.1,.019,.191),"4b8996",METAL)
   for j in 16:
    var x=w*(j/16.-.46875)
    var h=.153+.631*pow(absf(sin(j*1.784+address)),4.)
    var c=mid+Vector3(x,.856+h*.5,-.129)
    box(c,Vector3(.135,h,.217),"efe2c7",PANEL)
    for i in floori(h/.068):box(c+Vector3(.0,-h*.5+.044+i*.068,.111),Vector3(.117,.017,.008),"957959",WOOD)
    box(mid+Vector3(x,.921,.102),Vector3(.13,.144,.158),PAPER,PANEL)
   text3(label,mid+Vector3(.0,.48,.38),.121,PAPER,.0,w-.69)
   lamp(mid+Vector3.UP*2.21,"ffe5b7",1.312,3.74,false)
  else:
   salon(mid,0.,3,shade,BRASS)
   for s in [-1.,1.]:plant(mid+Vector3(s*1.704,.0,.0),1.019,"bcb8ac")
