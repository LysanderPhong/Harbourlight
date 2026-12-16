extends RefCounted
# The centre follows the lens, with 20 cm cells under the ferry and progressively
# larger triangles all the way to the horizon. Wave coordinates stay in world space.
static func surface(material:ShaderMaterial) -> ArrayMesh:
 const HALF=148
 const SIDE=HALF*2+1
 var vert=PackedVector3Array()
 var indices=PackedInt32Array()
 var axis=PackedFloat32Array()
 axis.resize(SIDE)
 vert.resize(SIDE*SIDE)
 indices.resize((SIDE-1)*(SIDE-1)*6)
 for i in SIDE:
  var u=float(i-HALF)/HALF
  axis[i]=u*27.+u*u*u*184.+pow(u,9.)*1740.+pow(u,33.)*13840.
 var t=0
 for j in SIDE:
  for i in SIDE:
   var v=i+j*SIDE
   vert[v]=Vector3(axis[i],0.,axis[j])
   if i>=SIDE-1 or j>=SIDE-1:continue
   indices[t]=v
   indices[t+1]=v+1
   indices[t+2]=v+SIDE
   indices[t+3]=v+SIDE
   indices[t+4]=v+1
   indices[t+5]=v+SIDE+1
   t+=6
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vert
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,material)
 return mesh
# 84 phase samples of the four-component short-fetch spectrum. Mip levels
# are generated from derivatives in linear space to conserve mean slope.
static func spectrum(material:ShaderMaterial) -> bool:
 var raw=FileAccess.get_file_as_bytes("res://world/short_fetch.hkd")
 if raw.size()<16 or raw.decode_u32(0)!=160 or raw.decode_u32(4)!=160 or raw.decode_u32(8)!=84:return false
 var size=160*160*4
 if raw.decode_u32(12)!=84*size:return false
 var image_data=raw.slice(16).decompress(84*size,FileAccess.COMPRESSION_DEFLATE)
 if image_data.size()!=84*size:return false
 var volume=Texture2DArray.new()
 var maps:Array[Image]=[]
 for i in 84:
  var field=Image.create_from_data(160,160,false,Image.FORMAT_RGBA8,image_data.slice(i*size,(i+1)*size))
  if field.generate_mipmaps()!=OK:return false
  maps.append(field)
 var valid=volume.create_from_images(maps)==OK
 if valid:material.set_shader_parameter("spectrum",volume)
 return valid
