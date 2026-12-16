extends "res://scripts/stationkit.gd"

# Geometry in the concourse frame. The player approaches the spine along -Z.
# ±X are the two boarding edges. Doors retain the stock's 4.8 m pitch.
const PITCH=4.8
const OFFSET=1.735
const EDGE=3.89+OFFSET
const DARK_RIM="393d43"
const PIER={
 "TST":"dfac03","YMT":"c5222f","ADM":"0089cc","JOR":"42ad79","KWT":"f2f1ec",
 "MOK":"c92b2f","CEN":"b52e2b","PRE":"837497","KOB":"b6bebd","CHH":"faf4e2",
 "WTS":"e3bc41","SSP":"60897f","DIH":"2f3238","KOT":"42ab83","KET":"51a679",
 "ETS":"85bdcc","HOM":"f49040","HOK":"cdcccd","KOW":"a0bbcb","AIR":"e7e8e4",
 "TSW":"c62632","KWH":"f8cb34","LAK":"dd7641","LCK":"dd8254","MEF":"327bb6",
 "CSW":"b39978","SYP":"916a56","WAC":"4ba782","CAB":"936344","SHW":"b38d4a",
 "NOP":"4385b3","HKU":"91ac92","SKM":"65b5ce","TKO":"9b9c93","FOH":"6f7daa"}
var metro_book
var station_profile
var deck_number=-1
var aloft=false
var studio_only=false
var bearing_signs=[]
var guide_faces=[]
var deck_index=-1
var strip_maps=[]
var print_cache={}
var island_colour=""
var dark_names=false
var flip_ends=false
var edge_lights=[]
var rail_deck=[]
var luminous=[]
var island_style=""
var selected_edge=-1
var platform_people=[]
var skylight_color="f5f3f0"
func rect_id(id:int,nx:int,ny:int,pad=.004):
 return Rect2((id%nx+pad)/nx,(floori(id/float(nx))+pad)/ny,(1.-pad*2.)/nx,(1.-pad*2.)/ny)
func printed_mesh(file:String,uv:Rect2,ink="",texture_lit=false):
 var key=[file,uv,ink,texture_lit]
 if print_cache.has(key):return print_cache[key]
 var q=QuadMesh.new()
 q.size=Vector2.ONE
 var mat=StandardMaterial3D.new()
 mat.uv1_scale=Vector3(uv.size.x,uv.size.y,1.)
 mat.uv1_offset=Vector3(uv.position.x,uv.position.y,0.)
 mat.albedo_texture=b.tex(file+".png")
 preload("res://scripts/display_finish.gd").printed(mat,mat.albedo_texture,.0 if texture_lit else .254)
 mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 if texture_lit:
  mat.roughness=.417
  mat.metallic_specular=.276
 if ink!="":
  mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
  mat.alpha_scissor_threshold=.368
  mat.albedo_color=Color(ink)
  mat.alpha_antialiasing_mode=BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
  mat.alpha_antialiasing_edge=.21
 q.material=mat
 print_cache[key]=q
 return q
func decal(p:Vector3,sz:Vector2,angle:float,resource=null,horizontal=false):
 var instance=MeshInstance3D.new()
 instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 instance.layers=2
 instance.mesh=resource
 var rot=Basis(Vector3.UP,angle)
 if horizontal:rot=rot*Basis(Vector3.RIGHT,-PI*.5)
 instance.transform=Transform3D(rot.scaled_local(Vector3(sz.x,sz.y,1.)),p)
 add_child(instance)
 return instance
func signface(line:int,terminal:String,num:String,sgn:int):
 var key="%d:%s:%s:%d"%[line,terminal,num,sgn]
 var art=metro_book.prints
 if not art.signs.has(key):
  var fallback="%d:%s:1:%d"%[line,terminal,sgn]
  if not art.signs.has(fallback):
   push_warning("Unknown direction "+key)
   return null
  key=fallback
 return printed_mesh("hk_head",rect_id(int(art.signs[key]),6,int(art.rows)))
func set_direction(line:int,terminal:int):
 rail_deck=metro_book.decks[station_profile.code][deck_index] if deck_index>=0 else metro_book.platform_pair(deck_number,line,terminal)
 selected_edge=-1
 for i in 2:
  var item=rail_deck[i]
  if int(item[0])==line and terminal in item[3] and selected_edge<0:
   selected_edge=i
 for j in bearing_signs:
  var v=rail_deck[j[1]]
  var code=v[4]
  j[0].mesh=signface(int(v[0]),code,str(v[2]),j[2])
 for k in guide_faces:
  var v=rail_deck[k[1]]
  var key="%d:%s:%s:%d"%[int(v[0]),v[4],str(int(v[2])),k[2]]
  var art=metro_book.prints
  k[0].mesh=printed_mesh("hk_guide_head",rect_id(int(art.signs[key]),8,int(art.grows)))
 for j in strip_maps:
  var v=rail_deck[j[1]]
  var service_id=int(v[0])
  var srv=metro_book.lines[service_id]
  var reverse=int(int(v[1])==int(srv.items.front()))
  if service_id==5:reverse=int(int(v[1])==int(metro_book.codes.NOP))
  var index=service_id*2+reverse
  if service_id==3:
   if terminal==int(metro_book.codes.LOW) or deck_number==int(metro_book.codes.LOW):index=20+reverse
   if terminal==int(metro_book.codes.RAC) or deck_number==int(metro_book.codes.RAC):index=24+reverse
  if service_id==5 and (terminal==int(metro_book.codes.LHP) or deck_number==int(metro_book.codes.LHP)):index=22+reverse
  if j[2]==0:j[0].mesh=printed_mesh("hk_striplines",rect_id(index,1,26,.002))
  elif j[2]==1:j[0].mesh=printed_mesh("hk_guide",rect_id(index,5,6))
  elif j[2]==2:j[0].mesh=printed_mesh("hk_sill",rect_id(3+service_id,1,13))
  elif j[2]==3:j[0].text=str(v[2])
func identity(p:Vector3,yaw:float,width:float,ink:String):
 var uv=rect_id(deck_number,9,12,.003)
 var wt=width*(.672 if station_profile.zh.length()<=2 else .901 if station_profile.zh.length()>=4 else .839)
 decal(p,Vector2(wt,wt*200./448.),yaw,printed_mesh("hk_pylon",uv,ink,true))
func head(at:Vector3,idx:int,detail=0,orientation=0,width=2.051):
 var height0=width*.235
 var desk=at
 box(desk,Vector3(width+.04,height0+.038,.152),DARK_RIM,METAL)
 for s in [-1.,1.]:
  var f=desk+Vector3(s*(width*.5+.017),.0,.0)
  box(f,Vector3(.036,height0+.067,.174),"a9a9a6",METAL)
  var attach=Vector3(s*width*.319,.0,.0)
  rod(desk+attach,desk+attach+Vector3.UP*maxf(.191,3.518-desk.y),.023,"535551")
  var edge=desk+Vector3(.0,s*(height0*.5+.009),.0)
  box(edge,Vector3(width,.025,.164),"d4d5d1",METAL)
  if s<0:strip(edge-Vector3.UP*.015,Vector3(width-.056,.012,.097),"fff1dd",1.216)
 for direction in [1,-1]:
  var face=decal(desk+Vector3(.0,.0,direction*.079),Vector2(width,height0),.0 if direction>0 else PI)
  if detail==0:
   var side=1 if idx==1 else -1
   bearing_signs.append([face,idx,direction*side])
   if not studio_only:e.station_panels+=1
  else:
   face.mesh=signface(detail,"","",orientation*direction)
func pillars(pos:Vector3,style:int):
 var large=island_style=="ADM"
 var solid_panels=large or aloft or station_profile.type in ["atrium","express","airport"]
 var is_tst=island_style=="TST"
 var tall=3.483
 var size_x=1.19 if not large else 1.413
 var size_z=1.154 if not large else 1.672
 var wt=island_colour
 if large and style%2==0:wt="e8e6df"
 var bottom=1.216 if not solid_panels else .146
 var surface_id=PANEL if solid_panels else TILE
 var varnish="191d23" if dark_names or wt=="e8e6df" else "f9f6e9"
 if is_tst:varnish="181613"
 box(pos+Vector3.UP*.074,Vector3(size_x+.02,.144,size_z+.02),"928a7d",METAL)
 if not solid_panels:
  box(pos+Vector3.UP*(bottom+.136)*.5,Vector3(size_x,bottom-.13,size_z),"383b3b" if is_tst else "464b4d",TILE)
 box(pos+Vector3.UP*(tall+bottom)*.5,Vector3(size_x,tall-bottom,size_z),wt,surface_id,.0,.058)
 if not studio_only:hull(pos+Vector3.UP*1.703,Vector3(size_x,3.406,size_z))
 if solid_panels:
  for val in [1.195,2.463,3.132]:
   box(pos+Vector3.UP*val,Vector3(size_x+.007,.013,size_z+.007),"646e6d",METAL)
  for sx in [-1.,1.]:
   for sz in [-1.,1.]:
    post(pos+Vector3(sx*(size_x*.5-.01),1.766,sz*(size_z*.5-.01)),.024,3.284,"a9b0b3")
 for s in [-1.,1.]:
  identity(pos+Vector3(s*(size_x*.5+.005),1.86,.0),PI*.5*s,size_z,varnish)
  if not studio_only:e.station_panels+=1
  if (style%2==0 and s==1.) or (style%2==1 and s<.0):
   identity(pos+Vector3(.0,1.86,s*(size_z*.5+.005)),.0 if s>0. else PI,size_x,varnish)
  else:
   var v=pos+Vector3(.0,1.583,s*(size_z*.5+.039))
   box(v,Vector3(.514,1.173,.067),"8b8d8e",METAL)
   var m=decal(v+Vector3(.0,.0,s*.036),Vector2(.478,1.133),.0 if s>0. else PI)
   var pick=0 if pos.x<-.7 else 1 if pos.x>.7 else style%2
   strip_maps.append([m,pick,1])
   guide_faces.append([decal(v+Vector3(.0,.501,s*.042),Vector2(.496,.134),.0 if s>0. else PI),pick,int(s*(1 if pick==1 else -1))])
   # Corner fasteners and the upper hanger.
   box(v+Vector3(.0,.59,.0),Vector3(.528,.026,.076),"caccc1",METAL)
func stage_id(style0):
 island_style=style0.code
 island_colour=PIER.get(island_style,style0.tile)
 dark_names=Color(island_colour).get_luminance()>.585
 if is_mosaic() and island_style in ["CEN","MOK","YMT","TSW","PRE"]:dark_names=false
 if island_style=="ADM":dark_names=false
func is_mosaic():return station_profile.type in ["mosaic","hub"]
func edge_strip(s:float):
 var xx=EDGE*s
 var yaw=-PI*.5*s
 var pick=1 if s>.0 else 0
 var top0=1.573 if aloft else 2.456
 var len0=52.82
 var ox=xx-.106*s
 var panel_color="dbdcd7" if aloft else "c8c5bc"
 var facing="757f82" if aloft else "9ca09f"
 var steel0="89918e"
 if not studio_only:hull(Vector3(xx,1.34,.0),Vector3(.17,2.82,len0))
 box(Vector3(xx,-.217,.0),Vector3(.437,.414,len0),DARK_RIM,METAL)
 box(Vector3(xx,.026,.0),Vector3(.243,.041,len0),SILVER,METAL)
 # White transom and the continuous diffused light above the line maps.
 if not aloft:
  box(Vector3(xx,2.9,.0),Vector3(.228,.937,len0),panel_color,PANEL,.0,.26)
  box(Vector3(ox,2.459,.0),Vector3(.047,.098,len0),"6c6c6b",METAL)
  box(Vector3(ox,2.601,.0),Vector3(.037,.014,len0),"393b3c",METAL)
  for height in [2.621,3.102]:
   box(Vector3(ox,height,.0),Vector3(.036,.025,len0),"a19f99",METAL)
  box(Vector3(ox-s*.127,3.319,.0),Vector3(.303,.229,len0),CEILING,METAL)
  strip(Vector3(ox-s*.236,3.173,.0),Vector3(.148,.108,len0),"fff4e1",4.166)
  strip(Vector3(ox-s*.284,3.255,.0),Vector3(.062,.17,len0),"fff4e1",2.466)
  for j in range(-4,5):
   var v=decal(Vector3(ox-s*.022,2.859,j*5.864),Vector2(5.85,.433),yaw)
   strip_maps.append([v,pick,0])
   box(Vector3(ox,2.871,j*5.864+2.93),Vector3(.051,.5,.017),DARK_RIM,METAL)
 # The visually impaired guidance path is dark tactile paving set into the granite.
 box(Vector3(xx-1.573*s,.006,.0),Vector3(.409,.013,len0),"414b54",PANEL)
 box(Vector3(xx-1.86*s,.006,.0),Vector3(.135,.014,len0),"2a4760",PANEL)
 for u in range(6):
  box(Vector3(xx-s*(1.418+u*.061),.018,.0),Vector3(.023,.012,len0),"747674",METAL)
 for u in [-1.,1.]:
  box(Vector3(xx-s*(1.573+u*.199),.013,.0),Vector3(.018,.022,len0),BLACK,METAL)
 box(Vector3(xx-.216*s,.006,.0),Vector3(.149,.019,len0),"edb323" if aloft else "596068",PANEL)
 # Screen doors, sill labels and boarding marks on both sides of the island.
 for j in range(-5,6):
  var z=j*PITCH
  for sc in [-1.,1.]:
   var p=Vector3(xx,0.,z+sc*.824)
   box(p+Vector3.UP*top0*.5,Vector3(.174,top0,.104),steel0,METAL)
   box(p+Vector3(-s*.05,top0*.5,sc*.059),Vector3(.087,top0,.027),BLACK,METAL)
   box(p+Vector3(.0,.083,.0),Vector3(.196,.153,.143),SILVER,METAL)
   var q=Vector3(xx+s*.074,.0,z+sc*1.613)
   box(q+Vector3.UP*(top0*.5),Vector3(.033,top0-.046,1.467),"a1c7d7",GLASS)
   box(q+Vector3.UP*.179,Vector3(.158,.336,1.478),panel_color if aloft else steel0,METAL)
   if aloft:
    for y0 in range(5):box(q+Vector3(-s*.083,.096+y0*.048,.0),Vector3(.011,.019,1.46),facing,METAL)
   else:
    box(q+Vector3(-s*.079,.236,.0),Vector3(.016,.05,1.45),facing,METAL)
    box(q+Vector3(-s*.079,2.316,.0),Vector3(.034,.208,1.508),facing,METAL)
   box(q+Vector3(.0,top0-.048,.0),Vector3(.172,.089,1.508),SILVER,METAL)
   box(q+Vector3(-s*.032,top0-.118,sc*.73),Vector3(.151,2.*(top0*.5-.093),.055),facing,METAL)
   box(q+Vector3(-s*.113,top0-.267,sc*.28),Vector3(.042,.174,.696),panel_color,PANEL)
   var tile=decal(q+Vector3(-s*.138,top0-.267,sc*.28),Vector2(.693,.151),yaw)
   strip_maps.append([tile,pick,2])
   # Thin diagonal queue guides and contrasting in/out arrows.
   box(Vector3(xx-.841*s,.009,z+sc*.928),Vector3(1.102,.011,.044),"cc602c",PANEL)
   for f in [0,1]:
    var w=Vector3(xx-(.378+f*.113)*s,.018,z+sc*1.14)
    var dim=Vector3(.117,.005,.048)
    for dx in [-1.,1.]:
     box(w+Vector3(.0,.0,.035*dx),dim,"eceddf",BASIC,dx*s*.717)
  box(Vector3(xx-s*.473,.007,z),Vector3(.337,.015,2.832),"313537",PANEL)
  if not studio_only:
   decal(Vector3(xx-.234*s,.022,z),Vector2(1.566,.146),yaw,printed_mesh("hk_sill",rect_id(0,1,13)),true)
   for a in [-1.,1.]:
    for dz in [-1.,1.]:
     box(Vector3(xx-.477*s,.019,z+a*.334+dz*.052),Vector3(.16,.005,.054),"68be9f",BASIC,-dz*s*.754)
  if not aloft:
   for dz in [-1.112,1.112]:
    strip(Vector3(ox-.012*s,2.542,z+dz),Vector3(.016,.041,.163),"ffdca3",.879)
  if (j%2)==0 and not studio_only:
   var tx=str(4+floori((j+2.)/5.))+"-"+str(posmod(j+2,5)+1)
   var v=Vector3(ox-.036*s,1.429 if aloft else 2.523,z+1.136*s)
   box(v,Vector3(.022,.153,.343),"f1eae4" if aloft else "686c6b",PANEL)
   text3(tx,v+Vector3(-s*.015,.0,.0),.103,"243139" if aloft else "f5f5ef",yaw,.319)
func pick_index(sign0):return int(sign0>0.)
func understructure():
 # Two rail beds. A long lens down the platform sees track beyond the door bank.
 for s in [-1.,1.]:
  var x=(OFFSET+5.991)*s
  box(Vector3(x,-1.461,.0),Vector3(4.442,.327,99.),"515050",BASIC)
  for d in [-.718,.718]:
   box(Vector3(x+d,-1.002,.0),Vector3(.133,.284,99.),STEEL,METAL)
   box(Vector3(x+d,-.885,.0),Vector3(.181,.075,99.),"b3b4ac",METAL)
  for j in range(-39,40):
   box(Vector3(x,-1.238,j*.789),Vector3(2.543,.222,.252),"66605c",BASIC)
  if not aloft:
   box(Vector3(x+2.414*s,1.361,.0),Vector3(.265,5.623,96.),"333436",PANEL)
   box(Vector3(x,3.688,.0),Vector3(4.568,.28,95.),"26272b")
   for j in range(-7,8):
    var p=Vector3(x+s*2.24,.973,4.*j)
    box(p,Vector3(.18,4.07,.231),"505053",METAL)
    if abs(j)>6:continue
    box(p+Vector3(.0,.437,1.922),Vector3(.211,1.941,3.053),DARK_RIM,METAL)
    if not studio_only and j%2==0:
     var surf=decal(p+Vector3(-s*.116,.452,1.922),Vector2(2.947,1.784),-s*PI*.5,printed_mesh("hk_pylon",rect_id(deck_number,9,12),"dfded9"))
     surf.scale.x*=.75
     surf.scale.y*=.54
    else:
     for c0 in range(2):
      var stamp=posmod(j*7+pick_index(s)+deck_number+c0,3)
      var uv=Rect2(.003+stamp*.188,.004,.182,.353)
      decal(p+Vector3(-s*.117,.435,1.18+c0*1.486),Vector2(1.459,1.769),-s*PI*.5,printed_mesh("railart",uv))
  else:
   box(Vector3(x+2.032*s,-.631,.0),Vector3(.244,1.654,113.),"abaeae",PANEL)
   for i in range(-4,5):
    var p=Vector3(x+2.144*s,2.627,i*8.)
    box(p,Vector3(.146,5.643,.133),"586167",METAL)
    box(p+Vector3(-1.264*s,1.503,.0),Vector3(2.791,.074,.082),STEEL,METAL)
    beam(p+Vector3(.0,1.846,.0),p+Vector3(-1.918*s,1.463,.0),.063,.063,STEEL)
   for k in range(2):box(Vector3(x,3.949+k*.139,.0),Vector3(.018,.013,92.),"202729",METAL)
func soffit():
 var height0=3.478
 for s in [-1.,1.]:
  var x=s*3.991
  box(Vector3(x,3.697,.0),Vector3(3.387,.263,53.124),"21252a",BASIC)
  for j in range(-11,12):
   box(Vector3(x,3.539,j*2.378),Vector3(3.491,.117,.087),"444747",BASIC)
   if aloft:
    for q in [-1.,1.]:box(Vector3(x+s*q*1.16,3.444,j*2.373),Vector3(1.023,.084,2.31),"dddeda",PANEL,.0,.149)
  for j in range(-37,38):
   var z=j*.707
   for k in range(6):
    var p=Vector3(x,3.478,z+(k-2.5)*.11783)
    if not aloft:box(p,Vector3(3.493,.154,.059),"bdbcb7",PANEL,.0,.071)
    elif k==3:box(p,Vector3(3.454,.119,.063),"c6cac8",METAL)
   if j<11 and s>.0:
    for k in range(6):box(Vector3(.0,3.478,z+(k-2.5)*.11783),Vector3(4.438,.154,.058),"bebdb7",PANEL,.0,.069)
  for j in range(-8,9):
   var p=Vector3(s*3.822,3.36,j*3.113)
   box(p,Vector3(.414,.089,2.876),"6b6b67",METAL)
   box(p-Vector3.UP*.042,Vector3(.316,.072,2.781),"f0ede4",PANEL,.0,.737)
   strip(p-Vector3.UP*.086,Vector3(.239,.017,2.747),"fff6e1",2.973)
   if j%2==0 and not studio_only:
    var l=lamp(p-Vector3.UP*.281,"fffaf0",1.749,6.816,false,.243)
    l.omni_attenuation=1.233
    edge_lights.append(l)
  box(Vector3(s*2.248,3.456,-8.966),Vector3(.081,.274,35.206),"272a2b")
 box(Vector3(.0,3.699,-9.25),Vector3(4.639,.219,34.986),"222426")
 for k in range(-6,2):
  var p=Vector3(.0,3.303,k*3.989+1.654)
  box(p,Vector3(2.178,.173,.542),"646461",METAL)
  strip(p-Vector3.UP*.093,Vector3(1.916,.037,.351),"fff4e5",2.852)
  if not studio_only:lamp(p-Vector3.UP*.218,"fff4de",1.321,5.511,false,.114)
func island_core(id:int):
 metro_book=e.metro
 station_profile=metro_book.stops[id]
 deck_number=id
 aloft=station_profile.type in ["open","elevated","airport","resort"]
 stage_id(station_profile)
 # The granite slab is cut around the down escalator at an elevated station.
 if station_profile.type in ["elevated","airport"]:
  box(Vector3(.0,-.143,-9.15),Vector3(EDGE*2.,.286,34.88),"a8a8a2",FLOOR)
  for s in [-1.,1.]:box(Vector3(s*(EDGE+2.311)*.5,-.143,17.41),Vector3(EDGE-2.311,.286,18.24),"a8a8a2",FLOOR)
 else:
  box(Vector3(.0,-.143,.0),Vector3(EDGE*2.,.286,53.2),"a8a8a2",FLOOR)
 for s in [-1.,1.]:
  edge_strip(s)
  box(Vector3(.0,1.751,s*26.68),Vector3(EDGE*2.,3.5,.229),"636965" if not aloft else "bcbdbe",PANEL)
  if not studio_only:hull(Vector3(.0,1.717,s*26.644),Vector3(EDGE*2.,3.673,.273))
  # Paired technical doors recessed at the tunnel ends.
  for j in [-1.,1.]:
   var v=Vector3(j*3.454,1.199,s*26.514)
   box(v,Vector3(1.453,2.4,.094),"374449",METAL)
   box(v-Vector3(.0,.0,s*.045),Vector3(1.344,2.275,.091),"b4b4a9",METAL)
   box(v-Vector3(.0,.0,s*.097),Vector3(.015,2.277,.042),DARK_RIM)
   box(v+Vector3(.0,.492,-s*.099),Vector3(1.015,.686,.077),CHARCOAL)
   strip(v+Vector3(.0,1.453,-s*.266),Vector3(1.63,.1,.224),"fff7f0",1.413)
 understructure()
 soffit()
 for k in [-1.,1.]:
  var side=int(k>0)
  head(Vector3(k*1.199,2.758,6.746),side)
  head(Vector3(k*1.199,2.758,-7.042),side)
  head(Vector3(k*1.199,2.758,-21.766),side)
  head(Vector3(k*2.907,2.734,7.493),side,-1,int(-k),1.106)
  head(Vector3(k*2.887,2.713,-14.24),side,-2,int(-k),1.413)
  head(Vector3(k*2.922,2.789,17.885),side,-1,int(-k),1.134)
  if not studio_only:
   var bench=Vector3(k*.438,.0,-16.638)
   seats(bench,4,k*PI*.5,"9d9f9e",false)
   var person0=person("ho" if k>0. else "lin",bench+Vector3(k*.016,.0,k*.341),k*PI*.5,true,"article")
 # A pair frames the approach. Faces with a route map alternate with name tiles.
 for s in [-1.,1.]:pillars(Vector3(2.161*s,.0,4.141),int(s<.0))
 for j in range(3):pillars(Vector3(.0,.0,-4.147-j*7.861),j+2)
 var modern=aloft or not is_mosaic() and island_style!="TST"
 var stone0="dfdfdc" if modern else "3a3d3f"
 var accent0=1 if dark_names else 0
 var finish_type=PANEL if modern else TILE
 var width=2.379
 # Stair surround and station lettering are structural, not free-floating nameboards.
 for s in [-1.,1.]:
  var x0=2.411*s
  box(Vector3(x0,1.779,17.357),Vector3(.146,3.568,18.03),stone0,finish_type)
  if not studio_only:hull(Vector3(x0,2.01,17.389),Vector3(.122,4.534,17.732))
  for y in [.083,3.37]:
   box(Vector3(x0+s*.08,y,17.36),Vector3(.071,.161,18.036),"929590",METAL)
  if modern:
   for i in 14:box(Vector3(x0+s*.077,1.73,8.439+i*1.371),Vector3(.026,3.21,.014),"727a7a",METAL)
  for z in [10.597,20.116]:
   identity(Vector3(x0+s*.083,1.826,z),s*PI*.5,1.434 if aloft else 1.881,"171714" if modern else "fcfaf2")
  var w=Vector3(x0+s*.203,1.633,15.126)
  box(w,Vector3(.214,1.676,2.719),"5c6260",METAL)
  var map=decal(w+Vector3(.111*s,.0,.0),Vector2(.611,1.543),s*PI*.5)
  strip_maps.append([map,int(s>0.),1])
  guide_faces.append([decal(w+Vector3(.119*s,.686,.0),Vector2(.611,.164),s*PI*.5),int(s>0.),-int(s)])
  for j in [-1.,1.]:
   var v=w+Vector3(.119*s,.0,j*.824)
   box(v,Vector3(.022,1.527,.955),"d3d6d4",PANEL,.0,.282)
   strip(v+Vector3(s*.021,.565,.0),Vector3(.019,.332,.927),"264a68",.947)
   for i in 8:
    box(v+Vector3(s*.021,.21-.123*i,.0),Vector3(.018,.029,.779),"576474",PANEL)
 if studio_only:
  box(Vector3(.0,1.735,11.379),Vector3(4.604,3.454,6.123),stone0,finish_type)
  identity(Vector3(.0,1.82,8.291),PI,1.71,"121519" if modern else "faf9e8")
 if aloft:outlook()
func through_window(scene,id:int):
 e=scene
 g=e.g
 b=e.b
 studio_only=true
 finishes(b)
 deck(.0)
 position.z=OFFSET
 rotation.y=-PI*.5
 island_core(id)
 var ln=metro_book.service if metro_book.on_line(id,metro_book.service) else int(station_profile.lines.front())
 set_direction(ln,metro_book.toward())
 bake()
func outlook():
 var view="view_"+station_profile.code.to_lower()
 if not studio_only and FileAccess.file_exists("res://models/"+view+".hkm"):
  var district=b.instance(view,self,Vector3.ZERO,.0,Vector3.ONE,2)
  district.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  b.instance("trackguard",self,Vector3.ZERO,.0,Vector3.ONE,2)
  var f=FileAccess.open("res://world/trees_"+station_profile.code.to_lower()+".hkd",FileAccess.READ)
  if f:
   while f.get_position()+20<=f.get_length():
    var tree=f.get_buffer(16).get_string_from_ascii().strip_edges()
    var amount=f.get_32()
    var grove=MultiMesh.new()
    grove.transform_format=MultiMesh.TRANSFORM_3D
    grove.mesh=b.model(tree)
    grove.instance_count=amount
    grove.buffer=f.get_buffer(amount*48).to_float32_array()
    var garden=MultiMeshInstance3D.new()
    garden.multimesh=grove
    garden.layers=2
    if tree.ends_with("d"):garden.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(garden)
   f.close()
  return
 for s in [-1.,1.]:
  var bg=MeshInstance3D.new()
  var q=QuadMesh.new()
  q.size=Vector2(210.,110.)
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://shaders/clerestory.gdshader")
  mat.set_shader_parameter("width",119.)
  mat.set_shader_parameter("height0",83.)
  mat.set_shader_parameter("seed0",deck_number*1.+s)
  mat.set_shader_parameter("evening",g.air.night)
  mat.set_shader_parameter("sunset",b.tex("evening.jpg"))
  q.material=mat
  bg.mesh=q
  bg.position=Vector3(s*57.,11.355,.0)
  bg.rotation.y=-s*PI*.5
  bg.cast_shadow=0
  add_child(bg)
  luminous.append(mat)
  for j in range(-4,5):
   var tone0=["cebea9","9ab3bd","9babb2","deded8","aaa089"][posmod(j+deck_number,5)]
   var depth=18.566+posmod(j*4+deck_number,7)*2.7
   var levels=8+posmod(j*7+deck_number,16)
   # Leave alternating gaps between the blocks opposite open platforms.
   var gap=(s>.0 and (j==-1 or j==1 or j==3)) or (s<.0 and j==-2)
   var p=Vector3(s*(depth+(12. if gap else .0)),-3.4-(levels*2.1-3.2 if gap else .0),float(j)*14.9)
   var useful=.39*(1.-g.air.night*.814)
   box(p+Vector3.UP*(levels*.971-7.),Vector3(7.,levels*2.1+14.,13.721),tone0,PANEL,.0,useful)
   for k in range(-2,min(15,levels)):
    var frame=p+Vector3(-s*3.52,k*2.311,.0)
    box(frame,Vector3(.062,1.813,12.482),"597281" if k%3!=0 else "455b6b",METAL,.0,useful*.61)
    for u in range(-3,4):
     box(frame+Vector3(-s*.096,.0,u*1.761),Vector3(.178,2.152,.298),tone0,PANEL,.0,useful)
     if (j*29+k*17+u*7)%4==0:
      box(frame+Vector3(-s*.26,-.412,.537),Vector3(.638,.592,.74),"d4d5d2",METAL,.0,useful)
    box(frame+Vector3(-s*.179,-.846,.0),Vector3(.468,.119,13.46),tone0,PANEL,.0,useful)
   if island_style=="KWT" and j==0:
    box(p+Vector3(-s*4.2,4.,.0),Vector3(.787,6.062,12.119),"dddada",PANEL,.0,useful)
    text3("apm",p+Vector3(-s*4.647,4.,.0),4.39,"53bbcf",-s*PI*.5,10.6)
