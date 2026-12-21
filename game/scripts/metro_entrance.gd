extends "res://scripts/interior.gd"
# Street modules are fitted to per-exit footprints in the city database.
# The accessible threshold is deep inside the canopy, between both rails.
func place(street,net,id:int,p:Vector3,yaw:float,ext:Vector3,sb):
 rail_lettering=true
 var desc=net.doors[id]
 var info=net.stops[int(desc.mid)]


 b=street.bank
 finishes(b)
 transform=Transform3D(Basis(Vector3.UP,yaw).scaled_local(ext),p)
 surface.set_shader_parameter("deck",p.y)
 surface.set_shader_parameter("lights",Vector4(11.,8.,2.981,.5))
 surface.set_shader_parameter("bounce",Vector3(.47,.58,.69))
 match desc.design:
  "metal":nathan_road(street,sb,desc,info,p,ext)
  "marble":queensway(street,sb,desc,info,p,ext)
  "open":viaduct(street,sb,desc,info,p,ext)
  _:linkway(street,sb,desc,info,p,ext)
 if info.code=="TSY" and id==net.gate_id(int(desc.mid)):tsing_yi_arcade()
 if net.collars.has(str(id)) and not (info.code=="AIR" and desc.ref=="B"):
  flashing(net.collars[str(id)],street,sb,p,ext,desc.design)
 close_mesh()

func tsing_yi_arcade():
 # A recessed wayfinding wall between the two sides of the interchange.
 var yaw=PI+.077
 var basis0=Basis(Vector3.UP,yaw)
 var mid=Vector3(-2.94,.0,11.793)
 for i in range(-4,5):
  var at=mid+basis0*Vector3(i*1.625,1.938,.0)
  box(at,Vector3(1.606,4.729,.164),"384a4e",METAL,yaw)
  for j in range(7):
   box(at+basis0*Vector3(-.704+j*.228,.0,.117),Vector3(.106,4.719,.121),"946d46",WOOD,yaw)
 var sign0=mid+basis0*Vector3(-2.94,2.631,.277)
 box(sign0,Vector3(7.93,2.454,.202),"162728",PANEL,yaw)
 text3("青 衣",sign0+basis0*Vector3(.0,.315,.123),.669,"f5dfbc",yaw,4.847)
 text3("T S I N G     Y I",sign0+basis0*Vector3(.0,-.369,.123),.368,"ecdeb9",yaw,4.79)
 for side in [-1.,1.]:
  text3("←" if side<0 else "→",sign0+basis0*Vector3(3.138*side,.0,.123),.654,"ffe5a2",yaw,1.12)
  strip(sign0+basis0*Vector3(.0,1.162*side,.139),Vector3(7.986,.052,.058),"fed38d",1.162,yaw)
  box(mid+basis0*Vector3(7.392*side,2.1,.13),Vector3(.277,4.734,.737),"bfc3bc",METAL,yaw)
 box(mid+basis0*Vector3(.0,4.362,.378),Vector3(15.277,.246,1.243),"dcccc6",PANEL,yaw)
 strip(mid+basis0*Vector3(.0,4.199,.722),Vector3(15.,.069,.144),"ffdd9a",1.317,yaw)

func flashing(survey,street,sb,p,ext,style):
 # Returns are measured against the surrounding footprint at ten points,
 # allowing the back of a stair enclosure to meet a skewed building face.
 var w=survey[2]
 var height0=3.59 if style!="open" else 4.329
 var start=-2.403
 var count=survey[0].size()
 var width=w*2./count
 for j in count:
  var length=survey[0][j]+start+.116
  if length<.17:continue
  var pos=Vector3(-w+width*(j+.5),height0*.5-.13,start-length*.5)
  var size=Vector3(width+.008,height0+.291,length)
  box(pos,size,"8b9799",PANEL)
  box(pos+Vector3.UP*(height0*.5+.211),Vector3(width+.012,.144,length+.092),"344355",METAL)
  guard(street,sb,p,ext,pos,size)
 for j in 2:
  var span=survey[1][j]
  if span<=.0:continue
  var sx=1. if j==1 else -1.
  var base0=Vector3(sx*(w+span*.5),height0*.5-.09,-.819)
  var size0=Vector3(span+.356,height0+.291,4.231)
  box(base0,size0,"9ea6a4",PANEL)
  box(base0+Vector3.UP*(height0*.5+.193),Vector3(span+.397,.119,4.334),"384555",METAL)
  box(base0+Vector3(.0,-height0*.5+.32,2.141),Vector3(span+.35,.547,.073),"575c60",PANEL)
  guard(street,sb,p,ext,base0,size0)

func close_mesh():
 bake()
 for item in get_children():
  if item is GeometryInstance3D:
   item.visibility_range_end=219. if item is Label3D else 317.

const STEEL_TONE="676865"

const BEAD="c9c6bb"
const DARK_STEEL="696966"
const MICA="9b9991"
const MART="222c3b"
const JAM="864450"
const BLACKENED="171b20"
func stair_window(w:float,height0:float,rise:float,z:float,wall:String,band:String,pitch:float=.326,brightness=.36,x=.0):
 var c=MeshInstance3D.new()
 var q=QuadMesh.new()
 var m=ShaderMaterial.new()
 m.shader=preload("res://shaders/vestibule.gdshader")
 m.set_shader_parameter("band",Color(band))
 m.set_shader_parameter("tile",Color(wall))
 m.set_shader_parameter("pitch0",pitch)
 m.set_shader_parameter("half_width",w+.005)
 m.set_shader_parameter("lintel",height0)
 m.set_shader_parameter("dimmer",brightness)
 q.size=Vector2(w*2.,height0)
 c.mesh=q
 c.material_override=m
 c.cast_shadow=0
 c.position=Vector3(x,rise+height0*.5,z)
 add_child(c)
 return c

func landing(half:float,z:float,depth:float,count:int,rise:float,code="85827f"):
 var tread=depth/maxf(1.,count)
 var dy=rise/maxf(1.,count)
 box(Vector3(.0,-.252,-.032),Vector3(half*2.+.21,.514,4.625),"726d68",FLOOR)
 if count>0:
  for k in count:
   var a=z-k*tread
   var b0=dy*(1.+k)
   box(Vector3(.0,b0*.5,a-tread*.51),Vector3(half*2.,b0,tread+.01),code,MARBLE)
   box(Vector3(.0,b0-.012,a),Vector3(half*2.,.029,.034),"464542",METAL)
   for j in 3:box(Vector3(.0,b0+.002,a-.024-.021*j),Vector3(half*2.,.006,.012),CHARCOAL,PANEL)
   for s in [-1.,1.]:
    for j in 6:
     box(Vector3((half-.11-.026*j)*s,b0-.052,a+.009),Vector3(.013,.055,.012),"dbb435",PANEL)
 var depth0=2.835+z-depth
 box(Vector3(.0,rise-.091,z-depth-depth0*.5),Vector3(half*2.,.184,depth0),code,FLOOR)
 inlay(.0,.003,z+.268,half*1.68,.342,"d9ac39")
 if count>0:inlay(.0,rise,z-depth-.266,half*1.88,.296,"d1b049")
func guard(street,sb,p:Vector3,ext:Vector3,at:Vector3,sz:Vector3):
 street.add_box(sb,p+transform.basis*at,sz*ext,rotation.y)
func marker(a:Vector3,span:float,ht:float,info,desc,with_number=true,subtitle=""):
 box(a,Vector3(span+.053,ht+.047,.111),BLACKENED,METAL)
 strip(a+Vector3.BACK*.067,Vector3(span,ht,.041),MART,.396)
 var scale0=ht/.421
 var title=info.zh+"站"
 var other=info.en+" Station"
 if subtitle=="subway":
  title="尖東站/尖沙咀站"
  other="East Tsim Sha Tsui Station/Tsim Sha Tsui Station"
 var dx=-.127 if with_number else .0
 var iw=minf(span*(.611 if not with_number else .561),maxf(.758,title.length()*.158)*scale0+.213)
 if subtitle!="":
  iw=span*.518
  dx=-span*.109
 var at=a+Vector3(dx,.0,.099)
 roundel(at+Vector3(-iw*.5-.111*scale0,.0,.0),ht*.639)
 text3(title,at+Vector3(.0,.071*scale0,.014),.157*scale0,"ece8dd",.0,iw-.041)
 text3(other,at+Vector3(.0,-.077*scale0,.014),.082*scale0,"e9e8dc",.0,iw-.065)
 if with_number:
  var slot=a+Vector3(span*.5-.266*scale0,.0,.099)
  strip(slot,Vector3(.402,.418,.039)*scale0,BLACKENED,.496)
  strip(slot+Vector3.BACK*.026*scale0,Vector3(.297,.266,.024)*scale0,"466274",.695)
  text3(desc.ref,slot+Vector3(.0,.003,.042)*scale0,.196*scale0,"e1e7e7",.0,.234*scale0)
  if subtitle=="subway":
   var name0=at+Vector3(span*.355,.0,.0)
   box(name0+Vector3(-.317,.0,.0),Vector3(.009,ht*.66,.011),BEAD,BASIC)
   text3("隧道",name0+Vector3(.0,.072,.0),.146,WHITE)
   text3("Subway",name0+Vector3(.0,-.081,.0),.082,WHITE)
func can_light(at:Vector3,size0:float=.115):
 post(at,size0,.038,DARK_STEEL)
 post(at-Vector3.UP*.021,size0*.826,.011,"ffe7af",BASIC,2.212)
 post(at-Vector3.UP*.029,size0*.656,.012,"fff1d9",BASIC,3.236)
func placard(p:Vector3,side:float):
 box(p+Vector3(.0,.463,-.167),Vector3(.071,.442,.061),DARK_STEEL,METAL)
 box(p+Vector3(.0,.463,.167),Vector3(.071,.442,.061),DARK_STEEL,METAL)
 var n=PI*.5*side
 box(p,Vector3(.727,.624,.128),SILVER,METAL,n)
 for s in [-1.,1.]:
  var face=Basis(Vector3.UP,n).z*s
  strip(p+face*.072,Vector3(.695,.593,.019),"e6e0d3",.31,n)
  roundel(p+face*.111,.486,n+(.0 if s>0 else PI))
func nathan_road(street,sb,d,info,p:Vector3,ext:Vector3):
 var tst=info.code=="TST"
 var letter=d.ref
 var wide=1.251
 var roof=3.686
 var startz=2.216
 var rise=d.stair
 var bright=.115
 var tint0="c0bdb5" if letter=="E" else "bab7ad"
 var sign0=Vector3(.0,3.016,startz-.192)
 landing(wide,startz,.889,3,rise,"999993")
 # A broad cantilever with a gently rolled lip passes over the first step.
 var span=wide*2.+.631
 var front=4.74 if tst else 3.84
 var length=front+2.958
 var center=front-length*.5
 box(Vector3(.0,roof+.138,center),Vector3(span,.265,length),DARK_STEEL,METAL)
 for s in [-1.,1.]:
  box(Vector3((span*.5-.043)*s,roof+.129,center-.014),Vector3(.081,.24,length),tint0,METAL)
  rod(Vector3((span*.5-.02)*s,roof+.026,-2.911),Vector3((span*.5-.02)*s,roof+.026,front),.037,tint0)
  box(Vector3((span*.5-.014)*s,roof+.266,center-.013),Vector3(.033,.035,length+.071),SILVER,METAL)
 rod(Vector3(-span*.5,roof+.127,front-.008),Vector3(span*.5,roof+.127,front-.008),.127,tint0)
 for j in 7:
  var z0=front-length*(j+.5)/7.
  for i in 3:
   var x=(i-1)*span/3.
   box(Vector3(x,roof-.023,z0),Vector3(span/3.-.008,.036,length/7.-.012),BEAD,PANEL,.0,.084)
   if i!=1 and j in [0,1,3,5]:can_light(Vector3(x*.891,roof-.061,z0),.105)
 # The vertical sign hangs perpendicular to the pavement, inside the canopy.
 placard(Vector3(-wide-.167,2.989,front-.873),-1.)
 box(Vector3(.0,2.991,startz-.406),Vector3(wide*2.+.158,1.05,.536),tint0,METAL)
 marker(sign0,2.413,.392,info,d)
 box(sign0-Vector3.UP*.383+Vector3.BACK*.026,Vector3(2.426,.303,.166),"9d9d95",METAL)
 box(sign0-Vector3.UP*.393+Vector3.BACK*.116,Vector3(1.832,.167,.021),"868881",PANEL)
 for v in [-1.,1.]:
  box(sign0+Vector3(.0,-.385+v*.123,.129),Vector3(2.223,.019,.023),SILVER,METAL)
 box(Vector3(.0,2.513,.061),Vector3(2.673,.123,4.13),"52575a",METAL)
 for k in 3:
  var pt=Vector3(.0,2.44,1.685-.813*k)
  box(pt,Vector3((1.021 if k==0 else 1.683),.08,.192),DARK_STEEL,METAL)
  strip(pt-Vector3.UP*.042,Vector3((.898 if k==0 else 1.557),.022,.13),"f5ecd9",1.811)
 for s in [-1.,1.]:
  var x=(wide+.097)*s
  box(Vector3(x,1.618,-.432),Vector3(.229,3.988,5.018),"818384",PANEL)
  box(Vector3((wide+.216)*s,2.272,-.481),Vector3(.029,2.487,5.081),"999994",METAL)
  for j in 5:
   var at=Vector3((wide+.236)*s,1.711,1.599-1.002*j)
   box(at,Vector3(.04,3.588,.993),tint0,PANEL)
   box(at-Vector3.UP*1.43,Vector3(.053,.748,.997),"767570",MARBLE)
  box(Vector3(s*(wide-.016),1.455,-.469),Vector3(.071,2.184,4.775),"7e7662",TILE)
  var column=Vector3((wide+.109)*s,1.678,startz-.073)
  post(column,.142,3.699,tint0)
  post(column-Vector3.UP*1.58,.148,.229,"777571")
  for j in 24:
   post(Vector3(column.x,1.075+.073*j,column.z),.1435,.031,JAM,METAL,.009)
  guard(street,sb,p,ext,column+Vector3(.0,.0,-2.515),Vector3(.341,3.652,5.353))
  var end=Vector3((wide-.116)*s,1.309,1.289)
  rod(end,Vector3(end.x,1.309,-1.458),.034,SILVER)
  rod(end,Vector3(end.x,.984,startz-.096),.036,SILVER)
  rod(Vector3(end.x,.984,startz-.096),Vector3(end.x,.984,startz+.022),.042,"b13029",PANEL)
  for i in 3:
   rod(end+Vector3(.0,-.042,-i*.577),end+Vector3(s*.112,-.167,-i*.577),.023,SILVER)
  # A glazed information frame mounted to the inner wall.
  var ad=Vector3((wide-.068)*s,1.887,1.186)
  var theta=-PI*.5*s
  box(ad,Vector3(.828,.663,.046),SILVER,METAL,theta)
  strip(ad-Vector3(s*.026,0.,0.),Vector3(.783,.628,.019),"e3d9bd",.611,theta)
  strip(ad+Vector3(-s*.042,.242,.0),Vector3(.783,.145,.02),"323f4a",.877,theta)
  text3(info.zh+"站   "+letter,ad+Vector3(-s*.054,.239,.0),.083,WHITE,theta,.746)
  for z in 5:box(ad+Vector3(-s*.047,.088-.071*z,.026),Vector3(.578-.05*(z%2),.022,.013),"4b696c",BASIC,theta)
 box(Vector3(.0,1.535,-2.887),Vector3(wide*2.+.417,4.031,.199),tint0,PANEL)
 guard(street,sb,p,ext,Vector3(.0,1.433,-1.696),Vector3(2.564,3.211,2.522))
 stair_window(wide-.037,2.043,rise,.412,"826550","806238",.192,.141)
 if tst and letter=="B1":
  var story=Vector3(2.219,2.444,3.419)
  post(story+Vector3(.0,-1.221,.0),.044,2.68,"9fa5a2")
  var a=story
  box(a,Vector3(1.578,.526,.064),"5e635f",METAL)
  for side in [-1.,1.]:
   var face0=.0 if side>0. else PI
   var pt=a+Vector3(.0,.0,side*.042)
   strip(pt,Vector3(1.54,.493,.021),"e9e3d9",.391)
   text3("Cameron Road",pt+Vector3(.0,.107,.016*side),.154,BLACK,face0,1.476)
   text3("金 馬 倫 道",pt+Vector3(.0,-.098,.018*side),.154,BLACK,face0,1.442)
  for q in 3:
   var z0=-1.714+q*2.156
   for y0 in [.212,.953]:
    rod(Vector3(1.728,y0,z0),Vector3(1.728,y0,z0+2.138),.031,BEAD)
   for v in 14:post(Vector3(1.728,.581,z0+v*.154),.016,.773,BEAD)
   post(Vector3(1.728,.473,z0),.041,1.021,BEAD)
   guard(street,sb,p,ext,Vector3(1.728,.466,z0+1.069),Vector3(.079,.952,2.158))
 if tst and letter=="E":
  curb()
  var row=preload("res://scripts/nathan_road.gd").new()
  add_child(row)
  row.lineup(b,street,sb)
func curb():
 for j in 10:
  var z=6.679-1.286*j
  var p=Vector3(2.061,.411,z)
  post(p,.063,.974,"26453d")
  post(p+Vector3.UP*.478,.059,.041,"3f534c")
  post(p-Vector3.UP*.389,.079,.069,DARK_STEEL)
 var pole=Vector3(2.126,1.443,3.219)
 post(pole,.029,3.151,"d6b944",PANEL)
 var t=pole+Vector3(.0,.964,.0)
 box(t,Vector3(.631,1.04,.063),SILVER,METAL)
 strip(t+Vector3.BACK*.037,Vector3(.612,1.01,.014),"ecece9",.38)
 var symbol=t+Vector3(.0,.31,.062)
 part(1,symbol,Vector3(.323,.022,.323),Basis(Vector3.RIGHT,PI*.5),"b42237",BASIC,.31)
 part(1,symbol+Vector3.BACK*.024,Vector3(.264,.021,.264),Basis(Vector3.RIGHT,PI*.5),"144588",BASIC,.36)
 for s in [-1.,1.]:
  beam(symbol+Vector3(-.115,.115*s,.045),symbol+Vector3(.115,-.115*s,.045),.029,.014,"ca2038",BASIC,.351)
 text3("上 午   7     am",t+Vector3(.0,.036,.062),.088,BLACK,.0,.551)
 text3("下 午   7     pm",t+Vector3(.0,-.085,.062),.088,BLACK,.0,.551)
 text3("公眾假期除外",t+Vector3(.0,-.262,.062),.061,BLACK,.0,.536)
 text3("Except general holidays",t+Vector3(.0,-.368,.062),.048,BLACK,.0,.577)

func linkway(street,sb,d,info,p:Vector3,ext:Vector3):
 var twin=info.code=="ETS" and d.ref=="L3"
 var rise=d.stair
 var wide=1.972
 var roof=3.564
 var front=3.441
 var gate=Vector3(.0,2.747,1.044)
 landing(wide,2.264,.773,3,rise,"91918a")
 box(Vector3(.0,roof+.013,.227),Vector3(4.654,.286,6.392),BEAD,METAL)
 for j in 7:
  var z=front-.472-j*.913
  box(Vector3(.0,roof-.135,z),Vector3(4.481,.083,.895),"d5d3ca",PANEL,.0,.139)
  for a in [-1.,1.]:
   if j%2==0:can_light(Vector3(a*1.487,roof-.2,z),.086)
 box(Vector3(.0,roof-.015,front),Vector3(4.622,.332,.183),"e2e2dd",METAL)
 for side in [-1.,1.]:
  box(Vector3(.0,roof+side*.139,front+.138),Vector3(4.729,.044,.173),"848582",METAL)
 box(Vector3(.0,roof+.221,front-.128),Vector3(4.569,.143,.13),DARK_STEEL,METAL)
 box(Vector3(.0,2.849,.992),Vector3(4.348,1.051,.279),"585e64",METAL)
 marker(gate+Vector3(.0,.132,.074),3.719,.437,info,d,true,"subway" if twin else "")
 var stamp=gate+Vector3(.0,-.241,.118)
 box(stamp,Vector3(3.832,.237,.038),"121918",PANEL)
 strip(stamp+Vector3.BACK*.031,Vector3(1.136,.185,.024),"eaf3ff",1.157)
 text3("Welcome to the MTR",stamp+Vector3.BACK*.047,.078,"56729a",.0,1.067)
 for side in [-1.,1.]:
  var x=side*2.129
  var basepoint=Vector3(x,.448,-.408)
  box(basepoint,Vector3(.294,1.414,5.465),BEAD,MARBLE)
  box(basepoint+Vector3.UP*.736,Vector3(.331,.107,5.486),"dcddd6",MARBLE)
  box(basepoint+Vector3.UP*.181,Vector3(.317,.076,5.446),SILVER,METAL)
  for j in 5:
   var at=Vector3(x,2.226,.967-j*.927)
   box(at,Vector3(.193,2.265,.141),SILVER,METAL)
   if j<4:
    box(at+Vector3(.0,.0,-.478),Vector3(.05,2.26,.847),"537585",GLASS)
    for v in range(1,4):
     box(at+Vector3(.0,.52*(v-2),-.467),Vector3(.122,.066,.871),STEEL_TONE,METAL)
  box(Vector3(x,2.219,1.006),Vector3(.328,2.42,.268),BEAD,METAL)
  box(Vector3((wide-.070)*side,1.35,-1.23),Vector3(.041,.469,3.992),SILVER,METAL)
  var a=Vector3(side*1.832,.937,2.244)
  var z0=Vector3(side*1.832,1.329,1.391)
  rod(a,z0,.037,SILVER)
  rod(z0,z0-Vector3.BACK*1.151,.037,SILVER)
  rod(Vector3(.0,.0,2.278),Vector3(.0,1.021,2.278),.032,SILVER)
  guard(street,sb,p,ext,Vector3(x,1.397,-.388),Vector3(.321,2.817,5.442))
  box(Vector3(2.236*side,2.029,-1.04),Vector3(.063,2.514,4.105),"88959b",GLASS)
 rod(Vector3(.0,1.021,2.278),Vector3(.0,1.364,1.439),.035,SILVER)
 box(Vector3(.0,1.55,-3.079),Vector3(4.314,3.819,.124),"787c7e",PANEL)
 for i in 4:box(Vector3(.0,1.611+i*.45,-2.956),Vector3(4.111,.059,.064),DARK_STEEL,METAL)
 var join=info.type in ["open","resort"]
 stair_window(wide,2.248,rise,.284,"a5a59c","565b62",-.189 if join else .316,.206)
 var s0=1. if int(info.id)%2==1 else -1.
 if twin:s0=1.
 for x in [.159*s0,1.761*s0]:
  var at=Vector3(x,rise+.451,.653)
  box(at,Vector3(.16,.897,.823),SILVER,METAL)
  rod(at+Vector3(.0,.369,.259),at+Vector3(.0,.422,-.463),.077,BLACK)
  strip(at+Vector3(.0,.192,.421),Vector3(.096,.17,.027),"5cc9a8" if x<.0 else "e1533c",1.123)
 for i in 12:
  box(Vector3(.946*s0,rise+.019,.38+.052*i),Vector3(1.42,.017,.042),"545453",METAL)
 guard(street,sb,p,ext,Vector3(.0,1.433,-1.696),Vector3(4.191,3.211,2.522))
 if not twin:placard(Vector3(-2.029,2.914,2.177),-1.)

func queensway(street,sb,d,info,p:Vector3,ext:Vector3):
 var col="998e84"
 var deep="3b332b"
 var polished="342826"
 var y0=3.307
 var wall=2.185
 var half=1.236
 landing(half,wall,.715,3,d.stair,"9c968c")
 # The commercial stair rises on the left, rail access on the right.
 var center=-1.517
 box(Vector3(center,3.631,1.806),Vector3(6.426,1.677,.832),col,PANEL)
 box(Vector3(center,2.792,-.134),Vector3(6.431,.224,4.536),MICA,METAL)
 for side in [1.,-1.]:
  var x=1.481 if side>0 else -4.513
  box(Vector3(x,1.497,-.273),Vector3(.484,3.582,5.037),col,PANEL)
  guard(street,sb,p,ext,Vector3(x,1.483,-.273),Vector3(.481,3.542,5.109))
  var i=0
  if side<.0:i=1
 for i in [-1.,1.]:
  box(Vector3(i*(half+.016),1.474,-.106),Vector3(.083,2.719,4.358),"64a9ce",TILE)
  box(Vector3(i*1.215,.936,-.081),Vector3(.087,1.369,4.394),"dedfd9",TILE)
  box(Vector3(i*1.268,1.267,2.132),Vector3(.141,2.799,.128),"b8bbb2",METAL)
  var j=Vector3(i*1.118,.94,2.103)
  rod(j,j+Vector3(.0,.352,-.686),.034,SILVER)
  rod(j+Vector3(.0,.352,-.686),j+Vector3(.0,.352,-1.742),.032,SILVER)
  box(Vector3(-3.028+i*1.287,1.474,-.327),Vector3(.153,2.723,4.714),"c9a887",TILE)
  var t=Vector3(-3.028+i*1.137,.955,2.111)
  rod(t,t+Vector3(.0,2.456,-4.718),.033,SILVER)
 box(Vector3(center,1.298,-.142),Vector3(.424,2.911,4.762),col,PANEL)
 for j in 16:
  var a=Vector3(-3.01,j*.151+.011,wall-.142-j*.296)
  box(a,Vector3(2.483,.264,.309),"bcac9b",MARBLE)
  box(a+Vector3(.0,.132,.126),Vector3(2.481,.013,.038),DARK_STEEL,METAL)
 # The plaza stair itself ends at a separate upper circulation level.
 guard(street,sb,p,ext,Vector3(center,1.468,-.217),Vector3(.49,3.721,4.932))
 guard(street,sb,p,ext,Vector3(-3.013,1.453,-.441),Vector3(2.49,3.241,4.19))
 guard(street,sb,p,ext,Vector3(.0,1.451,-1.461),Vector3(2.583,3.27,3.119))
 stair_window(half-.047,2.342,d.stair,.296,"6298bc","b4c2c9",.434,.405)
 box(Vector3(center,1.737,-2.857),Vector3(6.427,4.412,.184),deep,METAL)
 for j in 5:
  var a=Vector3(.0,2.658,1.422-.537*j)
  box(a,Vector3(2.487,.097,.518),"899194",PANEL)
  if j%2==1:strip(a+Vector3(.0,-.048,.0),Vector3(1.969,.048,.139),WHITE,2.122)
 for i in range(-3,6):
  var x=-1.526+i*1.203
  box(Vector3(x,4.863,-.237),Vector3(1.193,2.952,4.771),"887970",PANEL)
  for j in 3:
   var a=Vector3(x,4.139+j*.811,2.228)
   box(a,Vector3(1.198,.809,.147),"bcae9c",METAL)
  if i< -2 or i>2:
   var u=Vector3(x,1.354,1.729)
   box(u,Vector3(1.217,3.208,.844),"978d83",PANEL)
   box(u+Vector3(.0,.0,.458),Vector3(1.116,2.412,.127),"303636",METAL)
   for v in 6:box(u+Vector3(.0,.0,.537)+Vector3.UP*(v*.41-1.021),Vector3(1.122,.348,.019),"695e54",PANEL)
 for k in 6:
  var z=2.019+k*1.041
  box(Vector3(center,5.551,z),Vector3(13.72,.536,1.066),"474140",PANEL)
  for i in 10:box(Vector3(center,5.247,z+.105*i-.472),Vector3(13.66,.121,.031),"3d3939",METAL)
 for i in 113:box(Vector3(center+(.121*i-6.789),5.242,4.461),Vector3(.023,.112,6.314),deep,METAL)
 for i in 6:
  for z in [3.247,6.253]:can_light(Vector3(-6.271+i*1.927,5.148,z),.129)
 var a0=Vector3(center,3.148,2.578)
 box(a0,Vector3(6.436,.928,.921),polished,METAL)
 for i in 4:box(a0+Vector3(-2.402+i*1.602,.0,.461),Vector3(1.596,.873,.041),"3a2925",METAL)
 for s in [-1.,1.]:
  box(a0+Vector3(.0,s*.472,.453),Vector3(6.443,.033,.066),"e3cba5",METAL)
  for i in [-1.,1.]:can_light(a0+Vector3(s*1.493+i*.863,-.481,.173),.077)
 var x1=a0+Vector3(-1.491,.122,.507)
 text3("金 鐘 廊",x1,.385,"fff5fa",.0,2.466)
 text3("QUEENSWAY  PLAZA",x1-Vector3.UP*.362,.196,"fcf4e7",.0,2.621)
 var x2=a0+Vector3(1.512,.097,.52)
 text3("金 鐘 站",x2,.382,"e5c67b",.0,2.445)
 text3("Admiralty Station",x2-Vector3.UP*.339,.183,"e6cb81",.0,2.387)

 marker(Vector3(3.242,2.798,2.314),2.974,.478,info,d)
 box(Vector3(center,-.088,4.269),Vector3(10.268,.183,4.068),"bb906a",BRICK)
 inlay(.0,.012,3.679,.363,2.773,"d4cbab")
 box(Vector3(center,7.511,1.551),Vector3(13.726,3.706,11.267),"8b817c",PANEL)
 for k in 11:
  var x=center+(k-5)*1.246
  var pt=Vector3(x,7.159,7.223)
  box(pt,Vector3(1.211,2.669,.22),"33434d",METAL)
  box(pt+Vector3(.0,.0,.132),Vector3(1.139,2.479,.05),"879490",GLASS)
  for j in [-1.,1.]:
   box(pt+Vector3(.0,j*1.289,.191),Vector3(1.223,.092,.086),BEAD,METAL)

func viaduct(street,sb,d,info,p:Vector3,ext:Vector3):
 var kwt=info.code=="KWT" and d.ref=="A1"
 var airport=info.type=="airport"
 var span=12.88 if kwt else 4.218
 var side=span*.5
 var recess=6.822 if kwt else 2.755
 var front=2.186
 var lintel=3.278
 var skin="73859f" if not airport else "b1b5ba"
 var stone="b5b6b1"
 var space=front+recess
 var zc=(front-recess)*.5
 var main_panel=Vector3(.0,lintel+.233,front-.074)
 box(Vector3(.0,-.147,zc),Vector3(span,.307,space),"c9c4bb",FLOOR)
 box(Vector3(.0,lintel+.771,zc),Vector3(span+.87,1.662,space+.161),skin,PANEL)
 for i in (8 if kwt else 3):
  var w=span/float(8 if kwt else 3)
  var x=-side+(i+.5)*w
  box(Vector3(x,lintel+1.18,front+.037),Vector3(w-.018,1.201,.151),skin,METAL)
  box(Vector3(x,lintel-.095,zc),Vector3(w-.021,.127,space),BEAD,METAL)
  for j in 5:
   var at=Vector3(x,lintel-.166,front-.524-j*(space-.82)/4.)
   if j%2==0:can_light(at,.092)
   elif i%2==0:strip(at,Vector3(w*.778,.049,.126),PAPER,1.747)
  if i%2==0:
   box(Vector3(x,.031,zc),Vector3(.124,.039,space),"454848",MARBLE)
 box(main_panel,Vector3(span+.45,.483,.517),"243d59",METAL)
 var at=main_panel+Vector3(.0,.0,.258)
 strip(at,Vector3(span+.42,.411,.031),"194266",.342)
 text3(info.zh+"站",at+Vector3(-.353,.0,.032),.232,WHITE,.0,1.296)
 text3(info.en+" Station",at+Vector3(.886,-.029,.032),.114,WHITE,.0,1.263)
 roundel(at+Vector3(-1.164,.0,.041),.307)
 var back="d1cdc7" if kwt else info.tile
 var through=info.code=="AIR" and d.ref=="B"
 if not through:box(Vector3(.0,1.586,-recess),Vector3(span,3.679,.149),back,TILE)
 # A double row of finish bands leads to a recessed, open concourse.
 for z in [front-.311,front+.097]:
  box(Vector3(.0,.035,z),Vector3(span,.061,.134),"474747",MARBLE)
 for s in [-1.,1.]:
  var x=s*(side+.113)
  box(Vector3(x,1.532,zc),Vector3(.342,3.767,space),stone,METAL)
  box(Vector3(x,1.532,front-.173),Vector3(.557,3.661,.722),BEAD,METAL)
  for h in [.202,1.221,2.457]:
   box(Vector3(x, h,front-.173),Vector3(.567,.014,.733),DARK_STEEL,METAL)
  guard(street,sb,p,ext,Vector3(x,1.473,zc),Vector3(.547,3.629,space))
  strip(Vector3(s*(side-.089),1.973,zc),Vector3(.037,.027,space),WHITE,1.323)
  if kwt:
   for j in 3:
    var t=Vector3(s*(side-.38),1.687,-.446-2.021*j)
    box(t,Vector3(.191,2.873,1.972),SILVER,METAL)
    strip(t-Vector3(s*.111,.0,.0),Vector3(.032,2.659,1.855),"d4dbd6",.817)
    box(t-Vector3(s*.147,.0,.0),Vector3(.024,2.638,1.861),"85a8a7",GLASS)
   var pier=Vector3(s*3.914,1.517,-2.313)
   box(pier,Vector3(.57,3.544,.579),BEAD,METAL)
   strip(pier+Vector3(.0,.377,.312),Vector3(.481,.762,.064),"152635",.468)
   text3("A",pier+Vector3(.0,.382,.354),.298,WHITE)
   box(pier-Vector3.UP*1.384,Vector3(.585,.489,.601),DARK_STEEL,METAL)
 var plac=Vector3(.0,2.598,-.823)
 if through:
  panel(plac,3.48,"↑   T2   /   機場快綫","Terminal 2    /    Airport Express",.0,"74ad92",.463,MART)
  panel(plac-Vector3.BACK*.14,3.48,"↑   T1   /   機場快綫","Terminal 1    /    Airport Express",PI,"74ad92",.463,MART)
 else:panel(plac,2.996,"↑   客務中心　　月台","Customer Service     Platforms",.0,"74ad92",.463,MART)
 for s in [-1.,1.]:rod(plac+Vector3(s*1.197,.2,.0),plac+Vector3(s*1.197,.527,.0),.018,SILVER)
 if kwt:
  for k in [-1,1]:
   var q=Vector3(k*3.02,2.383,-5.389)
   var tone="0c735c" if k<0 else "28464b"
   box(q-Vector3.UP*.729,Vector3(4.377,3.229,1.873),"e8e3cf",METAL)
   strip(q+Vector3.BACK*.946,Vector3(4.239,.633,.046),tone,.632)
   text3("售票機    Tickets" if k<0 else "便利店     STORE",q+Vector3.BACK*.977,.276,WHITE)
   for j in 4:
    var unit=q+Vector3((j-1.5)*.985,-1.176,1.067)
    box(unit,Vector3(.922,2.051,.627),"7f9295",METAL)
    strip(unit+Vector3(.0,.418,.328),Vector3(.72,.783,.047),"74ccbf" if j%2 else "79b1d2",.74)
    strip(unit+Vector3(.0,-.204,.329),Vector3(.461,.108,.062),"ebd782",.621)
  for u in [-1.,1.]:
   for k in range(-5,6):
    var at0=Vector3(k*3.276,5.443,4.019)
    if u<0.:box(at0+Vector3(.0,.123,-4.197),Vector3(3.309,.489,14.613),"363738",PANEL)
    box(at0+Vector3(.0,-.194,.0),Vector3(.236,.373,6.034),"666867",METAL)
    box(at0+Vector3(.0,-.365,.0),Vector3(.436,.061,6.061),"828687",METAL)
    if k%2==0 and u>0.:
     var fan=at0+Vector3(.773,-.654,.0)
     box(fan,Vector3(.994,.716,1.419),MICA,METAL)
     for j in 12:box(fan+Vector3(.0,-.28+j*.051,.731),Vector3(.941,.041,.082),DARK_STEEL,METAL)
     for x in [-.407,.407]:rod(fan+Vector3(x,.0,.0),fan+Vector3(x,1.021,.0),.028,SILVER)
   var u0=Vector3(.0,4.841,4.77+u*.44)
   rod(u0+Vector3.LEFT*17.65,u0+Vector3.RIGHT*17.65,.126,"b0ac97")
   for j in 12:rod(u0+Vector3(-16.264+j*3.,.0,.0),u0+Vector3(-16.144+j*3.,.0,.0),.158,"767368")
  for j in range(-8,9):
   var pt=Vector3(j*2.121,7.737,5.976)
   box(pt,Vector3(2.13,4.228,1.452),"aaa9a8",PANEL)
   box(pt+Vector3(.0,.387,.672),Vector3(2.029,2.315,.239),"314754",METAL)
   box(pt+Vector3(.0,.387,.852),Vector3(1.956,2.16,.073),"829ca0",GLASS)
   box(pt+Vector3(.0,2.022,-4.257),Vector3(2.134,.329,11.849),"d3cec3",PANEL)
   box(pt+Vector3(.0,-1.382,.734),Vector3(2.143,.224,.074),"46747d",METAL)
   if abs(j) in [4,7]:box(pt+Vector3(.0,-5.117,-5.672),Vector3(1.043,6.521,1.049),stone,MARBLE)
 elif through:return
 else:
  stair_window(side-.071,2.795,.027,-2.575,info.tile,"9f9c83",-.285,.414)
 guard(street,sb,p,ext,Vector3(.0,1.444,-1.778),Vector3(span-.013,3.37,1.518))
