extends Node3D
# Peaceful compatibility shell: legacy firearm/range projectile systems have
# been removed in favour of unarmed melee (scripts/melee.gd).
# Preserves `record` and public method signatures for save compatibility.
var g
var rays=[]
var targets=[]
var flash:OmniLight3D=null
var cd:float=0.
var pulse:float=0.
var streak:int=0
var score:int=0
var fired:int=0
var hits:int=0
var practice:bool=false
var combo_t=0.
var record=0
var tm=0.
var victory=0.
var marker:float=0.
var cells=10.
var cooldown=false

func setup(game):
 g=game

func begin():
 clear()
 if g and g.has_method("notice"):
  g.notice("全港和平漫步  ·  鼠标左键可徒手挥拳",1.8)

func clear():
 targets.clear()
 rays.clear()
 practice=false
 victory=0.
 combo_t=0.
 pulse=0.
 marker=0.
 cd=0.
 cooldown=false
 cells=10.

func shoot():
 # Compatibility redirect to unarmed melee; no projectiles, rays, or gunshots.
 if g and g.get("melee")!=null:
  g.melee.trigger(1.0)

func tick(_dt):
 practice=false
 pulse=0.
 marker=0.
 cd=0.
