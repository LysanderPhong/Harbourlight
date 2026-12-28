extends RefCounted

# Grid distances are measured to the nearest face, not the centre. A player
# standing at a junction needs all four adjoining blocks, even facing away.
const NEAR=72.
static func gap(cell:Vector2i,step:float,eye:Vector3)->float:
 var offset=((Vector2(cell)+Vector2(.5,.5))*step-Vector2(eye.x,eye.z)).abs()
 return maxf(offset.x,offset.y)-.5*step

# Only sort when entering a new cell. The core is omnidirectional; outside
# it stream the visible side first and retain the rear for a quick turn.
static func order(keys:Array,step:float,eye:Vector3,cam:Camera3D):
 var direction=Vector2.ZERO
 if is_instance_valid(cam):direction=Vector2(-cam.global_basis.z.x,-cam.global_basis.z.z).normalized()
 var scores={}
 for k in keys:
  var delta=(Vector2(k)+Vector2(.5,.5))*step-Vector2(eye.x,eye.z)
  var edge=gap(k,step,eye)
  scores[k]=edge if edge<=NEAR else edge+(.5-.5*delta.normalized().dot(direction))*step
 keys.sort_custom(func(a,b):return scores[a]<scores[b])
