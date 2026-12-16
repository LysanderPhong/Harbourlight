extends RefCounted
# A non-graphic balance response in the same skeleton as locomotion.
# Pelvis, spine, arms and legs are driven independently through the fall,
# side roll, seated weight shift, low crouch and return to standing.
var active=false
var elapsed=.0
var rise_at=1.4
var force=.0
var spin=.0
var side=1.
var guard=.0
var low=.0
var contact=false
var started=0
var recovered=0

func reset():
 active=false
 elapsed=.0
 guard=.0
 low=.0
 contact=false

func lose(h,direction:Vector3,speed:float):
 if active or guard>.0 or h.sitting or speed<3.22:return false
 var dir=h.basis.inverse()*direction.slide(Vector3.UP).normalized()
 force=clampf((speed-3.)/9.,.073,1.)
 # Feet remain below the legs as the upper body rolls away from contact.
 var angle=atan2(-dir.x,-dir.z)
 spin=angle
 side=1. if dir.x>.0 else -1.
 active=true
 started+=1
 elapsed=.0
 rise_at=1.03+force*.84
 h.stumble=.0
 h.steps.reset()
 h.walk_dir=Vector3.BACK
 h.aim_amt=.0
 h.kick=.0
 if h.cover:h.cover.visible=false
 return true

func joint(h,key:String,v:Vector3,weight:float):
 var i=h.bones[key]
 var start=h.rig.get_bone_pose_rotation(i)
 var to=h.initial[key]*Quaternion.from_euler(v)
 h.rig.set_bone_pose_rotation(i,start.slerp(to,weight))

func tick(h,dt:float):
 guard=maxf(.0,guard-dt)
 if not active:return
 elapsed+=dt
 var t=elapsed
 var tr=t-rise_at
 var tip=smoothstep(.037,.524-.117*force,t)
 var drop=smoothstep(.094,.528-.119*force,t)
 var seat=smoothstep(.0,.59,tr)
 var roll=smoothstep(.0,.407,tr)
 var tuck=smoothstep(.39,.92,tr)
 var stand=smoothstep(.91,1.584,tr)
 var push=smoothstep(.14,.982,tr)
 var rise=sin(PI*smoothstep(.05,1.18,tr))
 var weight=smoothstep(.0,.137,t)*(1.-smoothstep(1.297,1.624,tr))
 var swing=sin(PI*smoothstep(.0,.578,t))
 var rebound=sin(PI*smoothstep(.514-.115*force,.765-.104*force,t))
 var curl=sin(PI*smoothstep(.129,.988,t))
 var ground=drop*(1.-stand)
 low=ground
 contact=drop>.8 and seat<.97
 var angle=(-1.512-.133*(1.-seat)*(1.-curl))*tip*(1.-seat)+.264*tuck*(1.-stand)+.117*rebound
 var yaw=spin*smoothstep(.0,.523,t)*(1.-smoothstep(.69,1.516,tr))
 var rest=Vector3(h.base.x,.164*h.steps.leg_scale,h.base.z)
 var hip=rest+Vector3(.038*side*rise,.048*rebound+.064*seat+.223*tuck,.0)
 hip=h.base.lerp(hip,ground)
 hip.y+=.011*force*swing
 var hip_q=Quaternion(Vector3.UP,yaw)*Quaternion(Vector3.RIGHT,angle)*Quaternion(Vector3.BACK,side*(.065*ground+.328*rise+.11*swing))
 var root=h.bones.root
 h.rig.set_bone_pose_position(root,h.rig.get_bone_pose_position(root).lerp(hip,weight))
 h.rig.set_bone_pose_rotation(root,h.rig.get_bone_pose_rotation(root).slerp(hip_q,weight))
 joint(h,"Spine",Vector3(.13*ground+.213*rise,.08*side*roll,.08*side*curl),weight)
 joint(h,"Chest",Vector3(.122*ground+.16*rise,.23*side*rise,-.062*side),weight)
 joint(h,"Head",Vector3(.196*swing-.111*ground-.298*rise,.187*side*ground,-.11*side*curl),weight)
 for s in [-1.,1.]:
  var suffix="L" if s>0 else "R"
  var front=1. if s==side else .0
  var knee=(.39+.329*front)*ground+(.531+.27*front)*curl
  knee=lerpf(knee,1.246+.771*front,seat)
  knee=lerpf(knee,2.137-.316*front,tuck)*(1.-stand)
  var leg=-.509*knee-.04*ground+.249*ground*(1.-curl)*(1.-seat)-1.253*seat*(1.-tuck)-.31*tuck*(1.-stand)
  joint(h,"Thigh"+suffix,Vector3(leg,-.062*s*ground,s*(.123*ground+.053*rise)),weight)
  joint(h,"Shin"+suffix,Vector3(knee,.0,.0),weight)
  joint(h,"Foot"+suffix,Vector3(-.061*knee-.123*ground,.115*s*ground,.0),weight)
  var reach=-.36*swing-.18*ground+.556*ground*(1.-seat)*(1.-curl)+(.42 if front>.5 else -.82)*rise
  var open=.447*ground+.603*swing+.183*front
  joint(h,"Arm"+suffix,Vector3(reach,-.19*s*ground,s*open),weight)
  joint(h,"Elbow"+suffix,Vector3(-.223-.323*curl-.604*rise,.112*s,.0),weight)
  joint(h,"Hand"+suffix,Vector3(-.14,.03,.07*s),weight)
 # Avoid ground penetration throughout the contact and recovery poses.
 # The hips and the head provide stable support; elbows/knees can flex.
 var correction=.0
 for k in ["Head","Chest","ShinL","ShinR","FootL","FootR","HandL","HandR"]:
  var bone=h.rig.get_bone_global_pose(h.bones[k])
  var floor_y=.112 if k=="Head" else (.121 if k=="Chest" else (.07 if k.begins_with("Foot") else .058))
  correction=maxf(correction,floor_y-bone.origin.y)
 if correction>.0:h.rig.set_bone_pose_position(root,h.rig.get_bone_pose_position(root)+Vector3.UP*correction*weight)
 if tr>=1.624:
  active=false
  recovered+=1
  guard=.87
  low=.0
  h.last_shelter=-9.
  h.steps.reset()
