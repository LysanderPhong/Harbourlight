extends SceneTree
# Run with --headless --path <game> --script <absolute path to this script>
const District=preload("res://scripts/territory.gd")
var errors=0
var checks=0

func expect(ok:bool,label:String):
 checks+=1
 if ok:return
 errors+=1
 push_error(label)

func _initialize():
 var t=District.new()
 var fp=FileAccess.open("res://world/shadegrid.hkd",FileAccess.READ)
 var original=PackedByteArray()
 while fp.get_position()+8<=fp.get_length():
  var key=fp.get_32()
  var size=fp.get_32()
  if key==838:
   original=fp.get_buffer(size).decompress(589824,FileAccess.COMPRESSION_DEFLATE)
   break
  fp.seek(fp.get_position()+size)
 expect(original.size()==589824,"Missing 838 sector")
 if errors:
  quit(1)
  return
 expect(t.shade_image(837,original).get_data()==original,"Neighbour was modified")
 expect(t.estate_light==null,"Eager load")
 var start=Time.get_ticks_usec()
 var mapped=t.shade_image(838,original).get_data()
 var first=Time.get_ticks_usec()-start
 var cache=t.estate_light
 start=Time.get_ticks_usec()
 var again=t.shade_image(838,original).get_data()
 var next=Time.get_ticks_usec()-start
 expect(again==mapped and cache!=null and cache==t.estate_light,"Cache miss or unstable replay")
 expect(t.shade_image(838,mapped).get_data()==mapped,"Rebaked data modified")
 var diff=[0,0,0,0]
 var outside=0
 var area=0
 for j in 384:
  for i in 384:
   var p=(i+j*384)*4
   var changed=false
   for c in 4:
    if original[p+c]!=mapped[p+c]:
     diff[c]+=1
     changed=true
   if changed:
    area+=1
    if i<225 or i>285 or j<13 or j>90:outside+=1
 expect(diff==[920,30,2035,0],"Direction, contact or road mask changed")
 expect(area==2216 and outside==0,"Non-local changes")
 var digest=HashingContext.new()
 digest.start(HashingContext.HASH_SHA256)
 digest.update(mapped)
 expect(digest.finish().hex_encode()=="1e585a8f855ebb794bcb855fa667db64e09074be0a53146ce3c358885ab4e076","Different from offline rebake")
 print("Tile 838 ",area," texels, RGBA ",diff,", outside ",outside,", build/reuse incl. copy ",first," / ",next," us")
 print(checks," checks, ",errors," errors")
 quit(1 if errors else 0)
