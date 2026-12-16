extends RefCounted
# Ground contact, avoidance and gait phases continue on the physical actors.
# Walkers outside the immediate foreground can reuse solved bone palettes for
# their own proportions. Interpolate in phase and pace, without re-solving IK.
const PEOPLE=["yan","ho","lin","wai","chi","cho","wan","kwan","yat","wing"]
const ORDER=["root","Spine","Chest","Head","ThighL","ShinL","FootL","ArmL","ElbowL","HandL","ThighR","ShinR","FootR","ArmR","ElbowR","HandR"]
const N=96
const S=17
const J=N*S
static var deck:PackedVector4Array
var binding=PackedInt32Array()
var base=-1
func bind(h):
 var key=PEOPLE.find(h.skin_id)
 if key<0:return
 if deck.is_empty():
  var raw=FileAccess.get_file_as_bytes("res://world/streetside.hkd")
  if raw.size()<4:return
  deck=raw.slice(4).decompress(raw.decode_u32(0),FileAccess.COMPRESSION_DEFLATE).to_vector4_array()
 assert(deck.size()==J*3*PEOPLE.size())
 for tag in ORDER:binding.append(h.bones[tag])
 base=key*3*J
func sample(h,delta:float,speed:float,slim:bool)->bool:
 if base<0 or speed<.69 or speed>1.87 or h.stumble>.0001 or h.steps.cycle<.92 or (h.cover and h.cover.visible):return false
 var t=h.steps
 if t.blend_position>2.22:return false
 var delta_yaw=angle_difference(h.prior_yaw,h.rotation.y)
 h.prior_yaw=h.rotation.y
 t.update(h,delta,speed,false,delta_yaw,false)
 h.cycle=t.cycle
 h.phase=t.phase*TAU
 h.quick=.0
 h.breath+=delta*1.65
 h.still=.0
 h.lean=lerpf(h.lean,clampf(delta_yaw/maxf(delta,.001)*.034,-.198,.198),1.-exp(-delta*8.33))
 var pose=fposmod(t.phase,1.)*N
 var a=int(pose)
 var x=pose-a
 var left=clampi(t.left,0,2)
 var mix_val:float=t.rate if left<2 else .0
 var i=base+left*J+a*S
 var j=base+left*J+((a+1)%N)*S
 var r:Skeleton3D=h.rig
 var p=deck[i].lerp(deck[j],x)
 if mix_val>.0:p=p.lerp(deck[i+J].lerp(deck[j+J],x),mix_val)
 r.set_bone_pose_position(binding[0],Vector3(p.x,p.y,p.z))
 var far=slim and mix_val>.0
 if far:
  if mix_val>.5:
   i+=J
   j+=J
  mix_val=.0
 var q:Vector4
 for k in 16:
  i+=1
  j+=1
  q=deck[i].lerp(deck[j],x)
  if mix_val>.0:
   q=q.lerp(deck[i+J].lerp(deck[j+J],x),mix_val)
  var rot=Quaternion(q.x,q.y,q.z,q.w).normalized()
  if k==3:
   var bias=sin(h.phase_offset*13.6+h.breath*.475)
   rot=Quaternion.from_euler(Vector3(.013*cos(h.breath),.094*bias,.0))*rot
  r.set_bone_pose_rotation(binding[k],rot)
 return true
