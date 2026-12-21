extends RefCounted
# Optional Vulkan ray tracing path. Geometry follows the facade, roof and foyer
# meshes in the world. The scatter stage uses a compact survey of the terrain.
# No CPU image reads in play. The host render graph owns all synchronization.
const SOURCE="res://world/reflectors.hkd"
const RGL="""#version 460
#extension GL_EXT_ray_tracing : require
"""
const MISS=RGL+"""
layout(location=0) rayPayloadInEXT vec2 result;
void main(){result=vec2(-1.,0.);}
"""
const CLOSEST=RGL+"""
layout(location=0) rayPayloadInEXT vec2 result;
hitAttributeEXT vec2 bc;
void main(){result=vec2(float(gl_PrimitiveID),gl_HitTEXT);}
"""
const GENERATOR=RGL+"""
layout(set=0,binding=0) uniform accelerationStructureEXT city;
layout(std430,set=0,binding=1) restrict readonly buffer Scene {uvec2 detail[];};
layout(set=0,binding=2,rgba16f) uniform restrict writeonly image2D bounced;
layout(set=0,binding=3,rgba16f) uniform restrict writeonly image2D surface;
layout(set=0,binding=4,std140) uniform View {
 vec4 origin;     // w = 0..1, darkness
 vec4 horizontal; // w = warmth
 vec4 vertical;   // w = rainfall
 vec4 forward;    // w = gold
 vec4 solar;      // w = solar intensity
} lens;
layout(location=0) rayPayloadEXT vec2 result;
float grain(vec2 p){
 vec3 v=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
vec3 normal_at(uint value){
 vec2 xz=unpackSnorm2x16(value);
 vec3 v=vec3(xz.x,1.-abs(xz.x)-abs(xz.y),xz.y);
 if(v.y<0.)v.xz=(1.-abs(v.zx))*mix(vec2(-1.),vec2(1.),greaterThanEqual(v.xz,vec2(0.)));
 return normalize(v);
}
float clear_path(vec3 p,vec3 L){
 result=vec2(0.);
 traceRayEXT(city,gl_RayFlagsOpaqueEXT|gl_RayFlagsTerminateOnFirstHitEXT|gl_RayFlagsSkipClosestHitShaderEXT,255,0,0,0,p,.045,L,3561.,0);
 return result.x<0.?1.:0.;
}
vec2 find_wall(vec3 o,vec3 d,float reach){
 result=vec2(-1.,.0);
 traceRayEXT(city,gl_RayFlagsOpaqueEXT,255,0,0,0,o,.041,d,reach,0);
 return result;
}
vec3 facing_normal(uint x,vec3 incoming){
 vec3 n=normal_at(x);
 return dot(n,incoming)<0.?n:-n;
}
vec3 radiance(vec3 place,vec3 incoming,vec3 n,uvec2 data,float reach){
 vec4 paint=unpackUnorm4x8(data.y);
 vec3 tint=pow(paint.rgb,vec3(2.2));
 uint type=data.y>>24;
 float night=lens.origin.w;
 float warm=lens.horizontal.w;
 float rain=lens.vertical.w;
 vec3 sun=lens.solar.xyz;
 float facing=max(0.,dot(n,sun));
 float direct=.0;
 if(facing>.014&&night<.93){
  direct=clear_path(place+n*.072,sun)*facing*lens.solar.w;
 }
 float facingSky=clamp(.481+.444*n.y+.38*smoothstep(1.,126.,place.y),.196,1.);
 vec3 daylight=mix(vec3(1.0,.933,.784),vec3(1.185,.798,.416),warm);
 vec3 sky=mix(vec3(.39,.492,.593),vec3(.025,.043,.071),night);
 vec3 ambient=sky*(.47+.51*facingSky);
 vec3 shade=tint*(ambient+daylight*direct*.518);
 if(type<42u&&abs(n.y)<.21){
  bool office=(type>=4u&&type<=7u)||type>=10u;
  float u=dot(place,vec3(n.z,.0,-n.x));
  float v=place.y;
  float seed=grain(ceil(paint.rg*138.)+floor(dot(n,place)*.2));
  vec2 xy=vec2(u/(office?1.704:2.57),v/(office?3.83:3.09))+seed;
  vec2 tile=floor(xy);
  vec2 frac=fract(xy);
  float lite=grain(vec2(floor(xy.x*.298),tile.y)+21.*seed);
  float m=grain(tile+seed*139.);
  float frame=smoothstep(.021,.079,min(frac.x,1.-frac.x))*smoothstep(.105,.242,frac.y)*(1.-smoothstep(.891,.973,frac.y));
  frame=mix(frame,.597,smoothstep(96.,544.,reach));
  vec3 ray=reflect(incoming,n);
  float above=smoothstep(-.157,.256,ray.y);
  float flare=pow(max(0.,dot(ray,sun)),142.);
  float room=smoothstep(.613,.794,lite)*(.19+.83*m)*(.044+night*1.527);
  vec3 inside=mix(vec3(1.,.54,.202),vec3(.75,.86,1.),smoothstep(.49,.818,m))*room;
  vec3 optic=sky*mix(.227,.899,above)*(.523+.588*seed)*(.841+.364*m);
  optic*=.21+.74*facingSky;
  optic+=daylight*direct*(.094+flare*1.46);
  float cover=office?.85:.54;
  shade*=.65+.35*m;
  shade=mix(shade,(optic+inside)*(.71+.53*tint),cover*frame);
  if(v<6.3)shade+=vec3(1.,.58,.25)*frame*(.018+.17*night);
 }else if(type==60u){
  shade+=vec3(.244,.134,.072)*(.37+.76*night);
 }else if(type==68u){
  shade*=.69+grain(floor(place.xz*.137))*.33;
 }
 vec3 veil=mix(sky*.743+daylight*(.061+.091*warm)*lens.solar.w,vec3(.52,.56,.62)*(.62+.38*lens.solar.w),lens.forward.w*.45);
 float optical=exp2(-reach*((.00038+.00016*(1.-lens.forward.w))+.00086*rain));
 return mix(veil,shade,optical);
}
void main(){
 ivec2 index=ivec2(gl_LaunchIDEXT.xy);
 vec2 uv=2.*(vec2(index)+.5)/vec2(gl_LaunchSizeEXT.xy)-1.;
 vec3 dir=normalize(lens.forward.xyz+lens.horizontal.xyz*uv.x-lens.vertical.xyz*uv.y);
 vec3 eye=lens.origin.xyz;
 vec2 hit=find_wall(eye,dir,5320.);
 vec4 energy=vec4(0.);
 vec4 insulator=vec4(0.);
 if(hit.x>=0.){
  uvec2 data=detail[uint(hit.x)];
  uint type=data.y>>24;
  if(type<42u||type==60u){
   vec3 n=facing_normal(data.x,dir);
   vec3 p=eye+dir*hit.y+n*.072;
   vec3 ray=reflect(dir,n);
   vec2 object=find_wall(p,ray,3460.);
   float daylight=1.;
   if(dot(n,lens.solar.xyz)>.008&&lens.origin.w<.93)daylight=clear_path(p,lens.solar.xyz);
   energy=vec4(.0,.0,.0,hit.y);
   insulator=vec4(n.xz,daylight,1.);
   if(object.x>=0.){
    uvec2 hitData=detail[uint(object.x)];
    vec3 wall=facing_normal(hitData.x,ray);
    vec3 at=p+ray*object.y;
    energy.rgb=radiance(at,ray,wall,hitData,object.y);
    insulator.w=.0;
   }else if(ray.y<-.035){
    float fog=smoothstep(.0,.497,-ray.y);
    vec3 road=mix(vec3(.11,.123,.139),vec3(.015,.019,.024),lens.origin.w);
    energy.rgb=road*(1.-.46*fog);
    insulator.w=.0;
   }
  }
 }
 imageStore(bounced,index,clamp(energy,vec4(0.),vec4(9.,9.,9.,5600.)));
 imageStore(surface,index,insulator);
}
"""
var device:RenderingDevice
var keep=[]
var pipeline=RID()
var table=RID()
var hit_range=-1
var scene=RID()
var generator=RID()
var materials=RID()
var returns=RID()
var normals=RID()
var layout=RID()
var size:Vector2i
var failure=""
var triangles=0
var calls=0
var building_ms=0
var frame_buffer=RID()
var unpacked_vertices=PackedByteArray()
var unpacked_props=PackedByteArray()
func hold(id:RID):
 if id.is_valid():keep.append(id)
 else:failure="allocation"
 return id
func shader(code:String,stage):
 # Keep the runtime independent of a GLSL compiler in an export template.
 # The source hash also invalidates stale binaries after an editor change.
 var module:RDShaderSPIRV
 var path="res://world/pipeline"+str(stage)+".hkd"
 if FileAccess.file_exists(path):
  var data=FileAccess.get_file_as_bytes(path)
  if data.size()>52 and data.slice(0,32)==code.sha256_buffer() and data.decode_u32(32)==0x07230203:
   module=RDShaderSPIRV.new()
   module.set_stage_bytecode(stage,data.slice(32))
 if module==null:
  var source=RDShaderSource.new()
  source.set_stage_source(stage,code)
  module=device.shader_compile_spirv_from_source(source,true)
  if module==null or not module.get_stage_compile_error(stage).is_empty():
   failure="compile"+str(stage)
   if module:push_warning(module.get_stage_compile_error(stage))
   return null
 var r=hold(device.shader_create_from_spirv(module,"Harbourlight_City"+str(stage)))
 if not r.is_valid():return null
 var sh=RDPipelineShader.new()
 sh.shader=r
 return sh
func uniform_slot(type,i:int,id:RID):
 var u=RDUniform.new()
 u.uniform_type=type
 u.binding=i
 u.add_id(id)
 return u
func unpack(bytes:PackedByteArray)->bool:
 if bytes.size()<16 or bytes.slice(0,4).get_string_from_ascii()!="BV02":
  failure="missing survey"
  return false
 triangles=bytes.decode_u32(4)
 var count=bytes.decode_u32(8)
 if triangles<3 or triangles>2500000 or bytes.size()!=16+count+bytes.decode_u32(12):
  failure="data size"
  return false
 unpacked_vertices=bytes.slice(16,16+count).decompress(triangles*36,FileAccess.COMPRESSION_DEFLATE)
 unpacked_props=bytes.slice(16+count).decompress(triangles*8,FileAccess.COMPRESSION_DEFLATE)
 if unpacked_vertices.size()!=triangles*36 or unpacked_props.size()!=triangles*8:
  unpacked_vertices=PackedByteArray()
  unpacked_props=PackedByteArray()
  failure="geometry"
  return false
 return true
func setup(rd:RenderingDevice,bytes:PackedByteArray=PackedByteArray())->bool:
 device=rd
 var tick=Time.get_ticks_msec()
 if not rd or not rd.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE):
  failure="unsupported"
  return false
 if unpacked_vertices.is_empty() or unpacked_props.is_empty():
  if not unpack(bytes):return false
 var rg=shader(GENERATOR,RenderingDevice.SHADER_STAGE_RAYGEN)
 var ms=shader(MISS,RenderingDevice.SHADER_STAGE_MISS)
 var ch=shader(CLOSEST,RenderingDevice.SHADER_STAGE_CLOSEST_HIT)
 if not rg or not ms or not ch:return false
 generator=rg.shader
 var group=RDHitGroup.new()
 group.closest_hit_shader=ch
 pipeline=hold(rd.raytracing_pipeline_create([rg],[ms],[group],1))
 if not pipeline.is_valid() or not rd.raytracing_pipeline_is_valid(pipeline):
  failure="pipeline"
  return false
 table=hold(rd.hit_sbt_create(pipeline,1))
 if not table.is_valid():return false
 hit_range=rd.hit_sbt_range_alloc(table,1)
 if hit_range<0:
  failure="table"
  return false
 rd.hit_sbt_range_update(table,hit_range,0,PackedInt32Array([0]))
 var vertices=unpacked_vertices
 var props=unpacked_props
 unpacked_vertices=PackedByteArray()
 unpacked_props=PackedByteArray()
 if vertices.size()!=triangles*36 or props.size()!=triangles*8:
  failure="geometry"
  return false
 frame_buffer=hold(rd.uniform_buffer_create(80))
 if not frame_buffer.is_valid():return false
 var flags=RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT|RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT
 var geom=hold(rd.vertex_buffer_create(vertices.size(),vertices,flags))
 materials=hold(rd.storage_buffer_create(props.size(),props))
 if not geom.is_valid() or not materials.is_valid():return false
 var g=RDAccelerationStructureGeometry.new()
 g.flags=RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
 g.vertex_buffer=geom
 g.vertex_stride=12
 g.vertex_format=RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
 g.vertex_count=triangles*3
 var bottom=hold(rd.blas_create([g],RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT))
 if not bottom.is_valid():return false
 rd.blas_build(bottom)
 scene=hold(rd.tlas_create(1,RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT))
 if not scene.is_valid():return false
 var instance=RDAccelerationStructureInstance.new()
 instance.transform=Transform3D.IDENTITY
 instance.mask=255
 instance.id=0
 instance.hit_sbt_range=hit_range
 instance.flags=RenderingDevice.ACCELERATION_STRUCTURE_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT
 instance.blas=bottom
 rd.tlas_build(scene,[instance])
 building_ms=Time.get_ticks_msec()-tick
 return true
func image_for(extent:Vector2i,readback:bool):
 var form=RDTextureFormat.new()
 form.width=extent.x
 form.height=extent.y
 form.texture_type=RenderingDevice.TEXTURE_TYPE_2D
 form.format=RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
 form.usage_bits=RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT|RenderingDevice.TEXTURE_USAGE_STORAGE_BIT|RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
 return device.texture_create(form,RDTextureView.new())
func remove_targets():
 if layout.is_valid():
  device.free_rid(layout)
  layout=RID()
 if returns.is_valid():
  device.free_rid(returns)
  returns=RID()
 if normals.is_valid():
  device.free_rid(normals)
  normals=RID()
func screen(extent:Vector2i,readback=false)->bool:
 if extent.x<1 or extent.y<1:
  failure="extent";return false
 remove_targets()
 size=extent
 returns=image_for(extent,readback)
 normals=image_for(extent,readback)
 if not returns.is_valid() or not normals.is_valid():
  failure="texture";return false
 var slots=[uniform_slot(RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE,0,scene),uniform_slot(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER,1,materials),uniform_slot(RenderingDevice.UNIFORM_TYPE_IMAGE,2,returns),uniform_slot(RenderingDevice.UNIFORM_TYPE_IMAGE,3,normals),uniform_slot(RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER,4,frame_buffer)]
 layout=device.uniform_set_create(slots,generator,0)
 if not layout.is_valid():
  failure="descriptor";return false
 return true
static func constants(tf:Transform3D,fov:float,aspect:float,solar:Vector3,energy:float,night:float,warmth:float,rain:float,gold:float):
 var w=tan(deg_to_rad(fov)*.5)
 var a=tf.origin
 var h=tf.basis.x*w*aspect
 var v=tf.basis.y*w
 var d=-tf.basis.z
 return PackedFloat32Array([a.x,a.y,a.z,night,h.x,h.y,h.z,warmth,v.x,v.y,v.z,rain,d.x,d.y,d.z,gold,solar.x,solar.y,solar.z,energy]).to_byte_array()
func trace(parameters:PackedByteArray):
 if not device or not layout.is_valid() or size.x<1 or size.y<1 or parameters.size()!=80:return
 device.buffer_update(frame_buffer,0,parameters.size(),parameters)
 var cmd=device.raytracing_list_begin()
 device.raytracing_list_bind_raytracing_pipeline(cmd,pipeline)
 device.raytracing_list_bind_uniform_set(cmd,layout,0)
 device.raytracing_list_trace_rays(cmd,0,table,size.x,size.y,1)
 device.raytracing_list_end()
 calls+=1
func release():
 if not device:return
 remove_targets()
 if hit_range>=0 and table.is_valid():device.hit_sbt_range_free(table,hit_range)
 hit_range=-1
 keep.reverse()
 for id in keep:device.free_rid(id)
 keep.clear()
 device=null

