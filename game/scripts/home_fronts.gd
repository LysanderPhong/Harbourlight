extends RefCounted
# The owner is nearby_units. Geometry shares the existing 56 m display
# cells so there is no new per-frame sweep, scene tree or collision layer.
const BASE=800000000000
const MAT=preload("res://shaders/bay_profiles.gdshader")
const WASH=["e0cba8","d6dfd0","dfdfd1","ceb695","dbd8c8"]
const TRIMS=[["ad5b3f","578d85"],["397669","557a95"],["516c70","859791"],["955339","866747"],["526a73","a3774e"]]
const IRON="424d4e"
const SHADOW="293735"
const FRAME="bebdb2"
var survey=PackedByteArray()
var prototype
var paints={}
var rows=PackedFloat32Array()
var tf=Transform3D.IDENTITY
var capacity=0
var amount=0
# A unit can straddle address pages. Include the exact visible tag sequence
# as well as quality, so a partly loaded block cannot hide later additions.
# At most 192 x 524 x 64 bytes of instance data (~6.2 MB).
const KEPT=192
var recent={}
var order=[]

func load_data():
 recent.clear()
 order.clear()
 var data=FileAccess.get_file_as_bytes("res://scripts/home_fronts.hkd")
 if data.size()<9 or data.slice(0,4).get_string_from_ascii()!="HF23":return
 survey=data.slice(8).decompress(data.decode_u32(4),FileAccess.COMPRESSION_DEFLATE)
 prototype=BoxMesh.new()
 var mat=ShaderMaterial.new()
 mat.shader=MAT
 prototype.material=mat

# Matches neighbourhood() in home_fronts.gdshaderinc.
static func family(x,z,series):
 var district=4
 if x< -8600. and z< -13750.:district=0
 elif x< -17000. and z> -4080.:district=2
 elif x< -13700.:district=3
 elif z< -6970. and x<6800.:district=1
 var variant=series%8
 return (district+(1 if variant==0 else 3 if variant==5 else 2 if variant==3 else 0))%5

func section(x,y,z,w,h,d,paint,polish=.0):
 if amount>=capacity:return
 var p=tf*Vector3(x,y,z)
 var n=tf.basis.z
 var i=amount*16
 rows[i]=n.z*w
 rows[i+2]=n.x*d
 rows[i+3]=p.x
 rows[i+5]=h
 rows[i+7]=p.y
 rows[i+8]=-n.x*w
 rows[i+10]=n.z*d
 rows[i+11]=p.z
 if not paints.has(paint):paints[paint]=Color(paint).srgb_to_linear()
 var c:Color=paints[paint]
 rows[i+12]=c.r
 rows[i+13]=c.g
 rows[i+14]=c.b
 rows[i+15]=polish
 amount+=1

# Rain hoods attach above the existing arcade_infill fascia (3.059 m).
# Keep its 3.59 m clear span and 0.997 m maximum projection. Wall fittings
# sit beside the door, flush enough to leave the pavement cross-section.
func entrance(site,city,width,elevation,style,series,pigment,stone):
 var half=width*.5
 var w=minf(width-.224,4.823 if style in [0,3] else 4.377)
 var y=city.street_y(site[1],site[2])+.079-tf.origin.y
 if y+3.43>=elevation or width<4.25:return
 var pale="ded8c5"
 var brass="ad976f"
 var cap=pigment if style in [1,2,4] else IRON
 section(.0,y+3.177,.418,w,.136,.872,cap,.33)
 section(.0,y+3.088,.751,w-.124,.048,.211,"ebd29d",1.)
 section(.0,y+3.261,.437,w+.065,.041,.902,stone)
 if width>6.02:
  section(0.,y+3.442,.047,width-.136,.102,.126,pigment)
  section(0.,y+3.519,.068,width-.102,.058,.171,stone)
 for s in [-1.,1.]:
  if half<2.404:continue
  var x=2.019*s
  var pt=tf*Vector3(x,.0,.14)
  var street=city.street_y(pt.x,pt.z)-tf.origin.y
  if absf(street-y)>.72:continue
  var h=y+3.094-street
  # Shallow textured architrave, stone kickplate, warm wall lantern.
  section(x,street+h*.5,.046,.367,h+.142,.132,stone)
  section(x,street+.202,.062,.389,.473,.177,cap)
  section(x,y+2.113,.136,.164,.687,.059,cap,.533)
  section(x,y+2.113,.17,.114,.531,.031,"f5dbab",1.)
 if half<3.236:return
 var sign0=1. if series%2==0 else -1.
 var side=2.719*sign0
 var plate=tf*Vector3(side,0,.097)
 var local_ground=city.street_y(plate.x,plate.z)-tf.origin.y
 if absf(local_ground-y)<.619:
  # Brushed metal letterboxes on an inset panel, not street objects.
  section(side,y+1.293,.044,.972,.926,.117,IRON,.212)
  for j in 3:
   var up=y+1.036+j*.254
   section(side,up,.112,.861,.231,.039,brass if style in [0,3] else FRAME,.483)
   section(side,up+.056,.137,.601,.028,.015,SHADOW)
   section(side+.316,up-.047,.139,.091,.053,.016,pale)
 side=-side
 section(side,y+1.526,.033,.599,.786,.095,cap,.294)
 section(side,y+1.583,.089,.501,.512,.025,SHADOW,.337)
 for i in 4:section(side,y+1.748-i*.115,.109,.464,.027,.026,FRAME,.51)
 section(side+.162,y+1.231,.089,.082,.044,.024,"c8eadc",1.)

func relief(site,city,quality):
 var offset=(int(site[0])-BASE)*6
 if offset<0 or offset+6>survey.size():return
 var width=survey.decode_u16(offset)*.01
 if width<4.2 or width>90.:return
 var elevation=survey.decode_u16(offset+2)*.01
 var series=survey.decode_u16(offset+4)
 var style=family(site[1],site[2],series)
 var peak=city.accessible[site[0]][2]
 var datum=peak-elevation
 tf=Transform3D(Basis(Vector3.UP,site[3]),Vector3(site[1],datum,site[2]))
 # The lower limit accounts for both returns of a sloping plot. Never
 # let a projecting bay touch a portal, a sign or the pavement below.
 var clear=5.84
 for sign0 in [-1.,.0,1.]:
  var p=tf*Vector3(sign0*(width*.5-.31),0,.58)
  clear=maxf(clear,city.street_y(p.x,p.z)-datum+5.84)
 var pigment=TRIMS[style][series%2]
 var stone=WASH[style]
 if amount<=capacity-34:entrance(site,city,width,elevation,style,series,pigment,stone)
 if elevation-clear<.343:return
 var span=width-.283
 var pitch=2.38+.75*float(series%1000)*.001
 var levels=mini([3,5,8][quality],floori((elevation-4.14)/3.09))
 # A quiet cap above the last storey. Only a short overhang, with an
 # inlaid drip moulding and a return into the original surface.
 section(.0,elevation-.176,.118,span,.189,.265,stone)
 section(.0,elevation-.242,.255,span,.043,.04,pigment)
 if levels<1:return
 var columns=floori(width/pitch)
 var base=maxf(clear,7.225)
 var top=minf(elevation-.286,4.14+(levels+1)*3.09)
 if top>base+.556 and style in [1,3,4]:
  var stride=5 if style!=3 else 3
  for i in range(1,columns,stride):
   var x=width*.5-pitch*i
   section(x,(base+top)*.5,.127,.305,top-base,.282,pigment)
   section(x+.072,(base+top)*.5,.288,.052,top-base,.063,FRAME,.38)
   if style==1:section(x-.407,(base+top)*.5,.153,.093,top-base,.329,stone)
 # Each address owns one measured wall. Its UV runs opposite local +X.
 # Select complete bays only, with an even spread on broader frontages.
 for i in levels:
  var slab=4.14+3.09*i
  if slab+2.463<clear:continue
  if amount>=capacity-14:return
  if style in [0,2] and slab+2.683<elevation-.351:
   section(0,slab+2.574,.106,span,.142,.246,stone)
  var step0=maxi(2,ceili(columns/3.))
  var first=posmod(series+i/2,mini(step0,maxi(columns,1)))
  for j in range(first,columns,step0):
   if amount>=capacity-10:return
   var x=width*.5-(j+.5)*pitch
   if style==1 or style==3:
    section(x,slab+2.43,.136,pitch*.731,.119,.297,stone)
   if slab+.192<clear:continue
   if style==2 or style==0 and (j+i)%2==0 or style==4 and j%3==0:
    var extent=pitch*(.754 if style==2 else .674)
    var sill=slab+.587
    section(x,sill,.19,extent,.142,.421,stone)
    section(x,sill+.512,.374,extent,.046,.049,IRON,.53)
    for sign0 in [-1.,1.]:
     section(x+sign0*(extent*.5-.034),sill+.277,.191,.059,.531,.402,pigment)
    if style==2:
     section(x,sill+.282,.367,extent-.139,.416,.023,"62868b",.817)
    else:
     for k in 5:section(x+(k-2)*extent*.171,sill+.268,.376,.028,.468,.027,IRON,.43)
   elif (j+i+series)%3==0 or style==3:
    # Shallow off-white split-system condenser with a slatted return.
    var y=slab+.307
    section(x,y,.122,.809,.454,.277,FRAME)
    section(x-.061,y,.264,.584,.311,.016,SHADOW,.174)
    for k in 4:section(x-.061,y+(k-1.5)*.063,.281,.589,.023,.026,FRAME,.36)
    section(x+.307,y,.282,.077,.321,.031,IRON,.434)
   else:
    section(x,slab+.584,.072,pitch*.721,.073,.171,stone)

func decorate(holder,sites,quality,city):
 if sites.is_empty() or survey.is_empty():return
 var key=[quality]
 for site in sites:key.append(site[0])
 if not recent.has(key):
  if order.size()>=KEPT:recent.erase(order.pop_front())
  order.append(key)
  recent[key]=relief_batch(sites,quality,city)
 var batch=recent[key]
 if batch==null:return
 var facade=MultiMeshInstance3D.new()
 facade.name="WindowBays"
 facade.layers=2
 facade.multimesh=batch
 facade.visibility_range_end=[121.,171.,223.][quality]
 facade.visibility_range_end_margin=9.
 facade.set_instance_shader_parameter("bay_range",[48.,89.,134.][quality])
 holder.add_child(facade)

func relief_batch(sites,quality,city):
 amount=0
 capacity=mini([146,312,524][quality],sites.size()*[46,78,128][quality])
 rows.resize(capacity*16)
 for site in sites:
  if amount>=capacity-14:break
  relief(site,city,quality)
 if amount==0:return null
 rows.resize(amount*16)
 var batch=MultiMesh.new()
 batch.mesh=prototype
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.instance_count=amount
 batch.buffer=rows
 return batch
