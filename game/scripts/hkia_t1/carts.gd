extends Node3D
## T1 terminal airport electric buggy fleet.
##
## 26 parked four-seat buggies live in bays beside gates. The player enters
## one with F (terminal.use -> toggle) and then main.walking -> drive()
## feeds the same axis Vector2 as on-foot movement (W/S = throttle/brake,
## A/D = steer). Public surface kept for terminal.gd / main.gd / tests:
##   fleet, active, speed, parked, driver, install(t), nearby(), toggle(),
##   reset(), drive(dt, axis), recover(dt), free_at(car, tf)
##
## Vehicle: compact 4-seat airport buggy, front = -Z. Dimensions come from
## cart_model.gd; the collision box below is matched to the visible body
## (bumper to bumper, fender to fender) so the buggy cannot squeeze through
## geometry it visibly cannot fit through.
##
## Driving model: progressive electronic throttle, motor braking on lift,
## service brake first then a short pause before reverse engages (no instant
## sign flips), speed-sensitive steering lock via a kinematic bicycle model,
## sub-step collision creep, and cosmetic body pitch / roll / spring bob that
## only moves the visual "Body" child, never the camera anchor or the wheels.

const CartModel = preload("res://scripts/hkia_t1/cart_model.gd")
const SHADOW_SHADER = preload("res://shaders/cart_shadow.gdshader")

# Collision box matched to the visible silhouette (mirrors excluded).
const BODY_SIZE = Vector3(1.62, 2.0, 3.20)
const BODY_CENTER = Vector3(0.0, 1.0, -0.02)

# Wheel / steering geometry, shared with cart_model.gd.
const WHEEL_R = 0.255
const WHEEL_LAYOUT = [
	Vector3(-0.64, 0.23, -0.94), Vector3(0.64, 0.23, -0.94),
	Vector3(-0.64, 0.23, 0.94), Vector3(0.64, 0.23, 0.94),
]
const FLOOR_SAMPLES = [
	Vector3(0.0, 0.0, 0.0), Vector3(0.64, 0.0, -0.94), Vector3(-0.64, 0.0, -0.94),
	Vector3(0.64, 0.0, 0.94), Vector3(-0.64, 0.0, 0.94),
	Vector3(0.0, 0.0, -1.46), Vector3(0.0, 0.0, 1.44),
]
const STEER_POS = Vector3(0.205, 1.045, -0.348)
const STEER_TILT = 0.52
const STEER_RATIO = 8.0
# Driver rig origin in the right-hand front seat (HKG drives on the left).
const DRIVER_SEAT = Vector3(0.16, 0.266, 0.04)

# Longitudinal tuning (m/s, m/s^2). Modest walking-area speeds.
const MAX_FWD = 5.6              # ~20 km/h top speed
const MAX_REV = 1.9              # ~6.8 km/h reverse
const ENGINE = 3.05              # peak traction at standstill
const REVERSE_ENGINE = 1.65
const BRAKE = 4.4                # service brake
const COAST_ROLL = 0.85          # motor braking / rolling when pedals released
const COAST_DRAG = 0.07          # quadratic drag
const SHIFT_HOLD = 0.16          # settle pause between brake and opposite drive
# Steering: kinematic bicycle (wheelbase 1.88 m), lock tightens with speed.
const WHEELBASE = 1.88
const STEER_LOW = 0.50
const STEER_HIGH = 0.16
const STEER_RATE = 4.2
const STEER_RETURN = 5.6
# Road feel.
const SEAM = 2.44                # floor-joint cadence along the travel path

# Places the player can step out to, in car-local metres. Side first (the
# natural move), then rear quarter, then directly fore/aft. All keep the
# 0.304 m player capsule outside the 1.62 x 3.20 m collision box so the
# buggy cannot trap the player when its collider comes back on reset().
const EXIT_OFFSETS = [
	Vector3(1.56, 0.0, 0.0), Vector3(-1.56, 0.0, 0.0),
	Vector3(1.56, 0.0, 1.55), Vector3(-1.56, 0.0, 1.55),
	Vector3(1.56, 0.0, -1.55), Vector3(-1.56, 0.0, -1.55),
	Vector3(0.0, 0.0, 2.05), Vector3(0.0, 0.0, -2.05),
	Vector3(1.35, 0.0, 2.0), Vector3(-1.35, 0.0, 2.0),
	Vector3(1.35, 0.0, -2.0), Vector3(-1.35, 0.0, -2.0),
]

var hall
var fleet = {}
var active = ""
var speed = 0.0
var body_shape = BoxShape3D.new()
var return_timer = 0.0
var driver
var parked = {}

# --- per-drive dynamics state (one active vehicle at a time) -------------
var throttle = 0.0
var brake_pedal = 0.0
var steer = 0.0
var block_dir = 0.0
var shift_block = false
var shift_hold = 0.0
var body_pitch = 0.0
var body_roll = 0.0
var bob = 0.0
var bob_vel = 0.0
var bump_cd = 0.0
var travel = 0.0
var wheel_spin = 0.0

# --- shared resources / per-cart rig map ---------------------------------
var _meshes = {}
var _shadow_mat
var _shadow_mesh
var _rig = {}

# ---------------------------------------------------------------------------
# Build
# ---------------------------------------------------------------------------

func install(t):
	hall = t
	t.add_child(self)
	body_shape.size = BODY_SIZE
	if _meshes.is_empty():
		var model = CartModel.new()
		_meshes = model.build_all()
		_shadow_mat = ShaderMaterial.new()
		_shadow_mat.shader = SHADOW_SHADER
		_shadow_mesh = PlaneMesh.new()
		_shadow_mesh.size = Vector2(2.08, 3.62)
		_shadow_mesh.material = _shadow_mat
	var codes = t.gate_at.keys()
	codes.sort_custom(func(a, b): return int(a) < int(b))
	# Keep bays every four gates so a cart is still easy to find without parking
	# a row of near-identical vehicles against every single gate.
	for ci in range(0, codes.size(), 4):
		var code = codes[ci]
		if code in ["13", "14"]: code = codes[ci + 2]
		var id = int(code)
		var pos = t.gate_at[code]
		var n = Vector2(0, -signf(pos.y))
		if id <= 12: n = Vector2.RIGHT if id <= 6 else Vector2.LEFT
		elif id >= 201 and id <= 230: n = Vector2.RIGHT if id <= 215 else Vector2.LEFT
		elif id in range(40, 72) and pos.x > 754.: n = n.rotated(-n.y * atan(.24))
		var gap = 7.7
		if id >= 511: gap = 10.
		elif id >= 13 and id <= 21: gap = 5.9
		elif id <= 12 or id >= 201: gap = 6.
		var bay = pos + n * gap
		var angle = atan2(-n.y, n.x)
		if id >= 511:
			bay.x += 3.65 if id != 525 else -3.65
			if id == 525: bay.y += 3.6
			angle = 0.
		elif id >= 13 and id <= 21:
			bay.x += 1.85
			bay.y -= 1.6 if id % 2 == 0 else .0
			angle = .26 if id % 2 else -.26
		else:
			bay += Vector2(-n.y, n.x) * (-4.12 if id == 23 else 4.12)
		var car = StaticBody3D.new()
		car.name = "Cart" + str(code)
		car.collision_layer = 1
		car.collision_mask = 0
		car.position = t.p(bay.x, .025, bay.y)
		car.rotation.y = angle
		add_child(car)
		_decorate(car, code)
		fleet[code] = car
		parked[code] = car.transform

func _decorate(car, code):
	# Visual rig: the Body child carries pitch/roll/heave so the camera (which
	# main.gd anchors to the cart root) never sways with the suspension.
	var body = Node3D.new()
	body.name = "Body"
	car.add_child(body)
	var hull = _mesh_node("Bodywork", _meshes["body"], 106.)
	body.add_child(hull)
	var glass = _mesh_node("Glass", _meshes["glass"], 106.)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(glass)
	var sw = _mesh_node("SteeringWheel", _meshes["steer"], 106.)
	sw.position = STEER_POS
	sw.basis = Basis(Vector3.RIGHT, STEER_TILT)
	body.add_child(sw)
	# Wheels are children of the static body, not of the leaning Body child,
	# so they stay flat on the floor while the shell rolls and pitches.
	var wheels = []
	for i in WHEEL_LAYOUT.size():
		var w = _mesh_node(["WheelFL", "WheelFR", "WheelRL", "WheelRR"][i], _meshes["wheels"], 106.)
		w.position = WHEEL_LAYOUT[i]
		car.add_child(w)
		wheels.append(w)
	# Soft contact shadow under the buggy.
	var shadow = MeshInstance3D.new()
	shadow.name = "Shadow"
	shadow.mesh = _shadow_mesh
	shadow.layers = 2
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.visibility_range_end = 70.
	shadow.position = Vector3(0.0, -0.017, -0.02)
	car.add_child(shadow)
	# Fleet badge on the tailgate plate (HKG + gate code) and the small nose
	# crest. Both are Label3D nodes so they stay crisp and can be toggled.
	var badge = Label3D.new()
	badge.name = "Badge"
	badge.text = "HKG   •   " + code
	badge.font_size = 46
	badge.pixel_size = .00192
	badge.position = Vector3(0.0, .885, 1.562)
	badge.modulate = Color("f7f4e6")
	badge.outline_modulate = Color("042e2d")
	badge.outline_size = 8
	badge.layers = 2
	badge.visibility_range_end = 29.
	car.add_child(badge)
	var crest = Label3D.new()
	crest.name = "Crest"
	crest.text = "HKG"
	crest.font_size = 58
	crest.pixel_size = .00155
	crest.position = Vector3(0.0, .775, -1.636)
	crest.rotation.y = PI
	crest.modulate = Color("ffd98d")
	crest.outline_modulate = Color("042e2d")
	crest.outline_size = 8
	crest.layers = 2
	crest.visibility_range_end = 32.
	car.add_child(crest)
	var shape = CollisionShape3D.new()
	shape.shape = body_shape
	shape.position = BODY_CENTER
	car.add_child(shape)
	_rig[code] = {"body": body, "glass": glass, "steer": sw, "wheels": wheels}

func _mesh_node(node_name, mesh, range_end):
	var m = MeshInstance3D.new()
	m.name = node_name
	m.mesh = mesh
	m.layers = 2
	m.visibility_range_end = range_end
	return m

# ---------------------------------------------------------------------------
# Queries / helpers
# ---------------------------------------------------------------------------

func nearby():
	if active != "": return active
	if hall.apm.active: return ""
	var best = 2.62
	var found = ""
	for code in fleet:
		var d = fleet[code].position.distance_to(hall.local())
		if d < best and absf(hall.local().y - fleet[code].position.y) < .55:
			best = d
			found = code
	return found

## True when the collision box at `tf` does not touch world geometry, people
## or other buggies. `tf` is in carts-local space (same space as car.transform).
func free_at(car, tf):
	var q = PhysicsShapeQueryParameters3D.new()
	q.shape = body_shape
	q.transform = global_transform * tf * Transform3D(Basis.IDENTITY, BODY_CENTER)
	q.collision_mask = hall.g.player.collision_mask
	q.exclude = [car.get_rid(), hall.g.player.get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _floor_ok(tf):
	for p in FLOOR_SAMPLES:
		var y = hall.height_at(tf * p)
		if not is_finite(y) or absf(y - hall.h) > .13:
			return false
	return true

func _step_ok(car, tf):
	return _floor_ok(tf) and free_at(car, tf)

func _show_badges(car, on):
	for nm in ["Badge", "Crest"]:
		var n = car.get_node_or_null(nm)
		if n: n.visible = on

func _exit_floor_ok(dst, floor0):
	for d in [Vector3(.27, 0.0, .27), Vector3(-.27, 0.0, .27), Vector3(.27, 0.0, -.27), Vector3(-.27, 0.0, -.27)]:
		var y = hall.height_at(dst + d)
		if not is_finite(y) or absf(y - floor0) > .09:
			return false
	return absf(floor0 - dst.y) <= .22

func _reset_dynamics():
	speed = 0.0
	throttle = 0.0
	brake_pedal = 0.0
	steer = 0.0
	block_dir = 0.0
	shift_block = false
	shift_hold = 0.0
	body_pitch = 0.0
	body_roll = 0.0
	bob = 0.0
	bob_vel = 0.0
	bump_cd = 0.0
	travel = 0.0
	wheel_spin = 0.0

func _rest_pose(code):
	var r = _rig.get(code)
	if r == null: return
	r["body"].position = Vector3.ZERO
	r["body"].rotation = Vector3.ZERO
	for w in r["wheels"]:
		w.rotation = Vector3.ZERO
	r["steer"].transform = Transform3D(Basis(Vector3.RIGHT, STEER_TILT), STEER_POS)

# ---------------------------------------------------------------------------
# Enter / leave
# ---------------------------------------------------------------------------

func toggle():
	if active != "":
		var car = fleet[active]
		var player = hall.g.player
		var pf = player.global_transform
		for off in EXIT_OFFSETS:
			var dst = car.position + car.basis * off
			var tf = pf
			tf.origin = to_global(dst)
			var floor0 = hall.height_at(dst)
			if not is_finite(floor0) or absf(floor0 - dst.y) > .22: continue
			if not _exit_floor_ok(dst, floor0): continue
			if player.test_move(pf, car.basis * off): continue
			if player.test_move(tf, Vector3.UP * .02): continue
			player.global_transform = tf
			player.reset_physics_interpolation()
			reset()
			return true
		hall.g.notice("侧面空间不足，请移至开阔处")
		return true
	var key = nearby()
	if key == "": return false
	var car = fleet[key]
	active = key
	_show_badges(car, false)
	car.collision_layer = 0
	hall.g.player.global_position = car.global_position
	hall.g.yaw = car.rotation.y
	hall.g.motion = Vector3.ZERO
	hall.g.camera_reset = true
	if not driver: driver = hall.e.add_passenger("lei", Vector3.ZERO, PI, true, false, car)
	elif driver.get_parent() != car: driver.reparent(car, false)
	driver.position = DRIVER_SEAT
	driver.visible = true
	_reset_dynamics()
	_rest_pose(active)
	hall.g.notice("机场电瓶车    W/S 加减速    A/D 转向    F 下车")
	return true

func reset():
	var was = active != ""
	if was:
		var car = fleet[active]
		car.collision_layer = 1
		_show_badges(car, true)
		_rest_pose(active)
		if driver: driver.visible = false
		active = ""
	_reset_dynamics()
	if was:
		hall.g.motion = Vector3.ZERO
		hall.g.avatar.visible = not hall.g.first

# ---------------------------------------------------------------------------
# Driving
# ---------------------------------------------------------------------------

func _impact(impact_speed):
	if bump_cd > 0.0: return
	bump_cd = .38
	bob_vel -= clampf(.07 + .11 * impact_speed, .09, .42)
	body_pitch -= clampf(.006 + .007 * impact_speed, .008, .036)
	var g = hall.g
	if impact_speed > .35 and g.sound:
		g.sound.cue("bonk", -14.0, clampf(.82 + .05 * impact_speed, .82, 1.05))
	if impact_speed > 1.2:
		g.notice("电瓶车   ·   前方受阻，已驻车", 1.1)

func _pose(car, delta, heave):
	var r = _rig.get(active)
	if r == null: return
	var body = r["body"]
	body.position = Vector3(0.0, heave, 0.0)
	body.rotation = Vector3(body_pitch, 0.0, body_roll)
	var wheels = r["wheels"]
	for i in wheels.size():
		wheels[i].rotation = Vector3(wheel_spin, delta if i < 2 else 0.0, 0.0)
	r["steer"].transform = Transform3D(Basis(Vector3.RIGHT, STEER_TILT) * Basis(Vector3.UP, delta * STEER_RATIO), STEER_POS)

func drive(dt, axis):
	if active == "": return
	var car = fleet[active]
	var g = hall.g
	g.jump_buffer = 0.0
	g.fall = 0.0
	g.motion = Vector3.ZERO
	dt = clampf(dt, 0.0, .05)
	if dt <= 0.0: return
	bump_cd = maxf(0.0, bump_cd - dt)

	var thr = clampf(-axis.y, 0.0, 1.0)
	var brk = clampf(axis.y, 0.0, 1.0)
	var steer_in = clampf(axis.x, -1.0, 1.0)
	var req = 1.0 if thr > .05 else (-1.0 if brk > .05 else 0.0)
	# Progressive pedal application / release so torque never steps.
	throttle = move_toward(throttle, thr, dt * (3.4 if thr > throttle else 6.0))
	brake_pedal = move_toward(brake_pedal, brk, dt * (5.5 if brk > brake_pedal else 8.0))

	var old_speed = speed
	var pre_speed = speed
	var old_tf = car.transform

	# ---- longitudinal -----------------------------------------------------
	if req == 0.0:
		shift_block = false
		shift_hold = 0.0
		speed = move_toward(speed, 0.0, (COAST_ROLL + COAST_DRAG * speed * speed) * dt)
	else:
		if not shift_block and absf(speed) > .06 and signf(speed) != signf(req):
			shift_block = true
			shift_hold = 0.0
		if shift_block:
			# Brake to a stop first; only then does the opposite drive engage.
			speed = move_toward(speed, 0.0, (BRAKE * .78 + BRAKE * .22 * maxf(thr, brk)) * dt)
			if absf(speed) < .03:
				speed = 0.0
				shift_hold += dt
				if shift_hold >= SHIFT_HOLD:
					shift_block = false
					shift_hold = 0.0
		if not shift_block:
			if req > 0.0:
				var kf = clampf(speed / MAX_FWD, 0.0, 1.0)
				speed = minf(MAX_FWD, speed + ENGINE * throttle * (1.0 - pow(kf, 1.55)) * dt)
			else:
				var kr = clampf(-speed / MAX_REV, 0.0, 1.0)
				speed = maxf(-MAX_REV, speed - REVERSE_ENGINE * brake_pedal * (1.0 - pow(kr, 1.35)) * dt)

	# ---- steering (kinematic bicycle, lock tightens with speed) ----------
	var sp = absf(speed)
	var speed_k = clampf(sp / MAX_FWD, 0.0, 1.0)
	var lock = lerpf(STEER_LOW, STEER_HIGH, smoothstep(0.0, 1.0, speed_k))
	steer = move_toward(steer, steer_in, dt * (STEER_RETURN if absf(steer_in) < absf(steer) else STEER_RATE))
	var delta = -steer * lock
	var yaw_rate = 0.0
	if sp > .015:
		yaw_rate = speed * tan(delta) / WHEELBASE
		# light scrub when winding on lock at speed
		speed -= signf(speed) * sp * absf(steer) * speed_k * .07 * dt
	var turn = yaw_rate * dt

	# ---- collision-aware integration --------------------------------------
	var was_blocked = block_dir
	if shift_block:
		block_dir = 0.0
		was_blocked = 0.0
	if was_blocked != 0.0 and req == was_blocked:
		# Still pushing into the same obstacle: hold still without re-bumping.
		speed = 0.0
		turn = 0.0
	else:
		block_dir = 0.0
		var cand = old_tf
		cand.basis = old_tf.basis.rotated(Vector3.UP, turn)
		cand.origin = old_tf.origin - cand.basis.z * speed * dt
		if _step_ok(car, cand):
			car.transform = cand
		else:
			# 1) slide along the obstacle without adding more yaw
			var straight = old_tf
			straight.origin = old_tf.origin - old_tf.basis.z * speed * dt
			if absf(turn) > .0003 and _step_ok(car, straight):
				car.transform = straight
				turn = 0.0
				speed = move_toward(speed, 0.0, 3.0 * dt)
			else:
				# 2) creep up to contact (short bisection) and stop smoothly
				var lo = 0.0
				var hi = 1.0
				for i in 7:
					var mid = (lo + hi) * .5
					var c = old_tf
					c.basis = old_tf.basis.rotated(Vector3.UP, turn * mid)
					c.origin = old_tf.origin - c.basis.z * speed * dt * mid
					if _step_ok(car, c): lo = mid
					else: hi = mid
				if lo > .04:
					var c = old_tf
					c.basis = old_tf.basis.rotated(Vector3.UP, turn * lo)
					c.origin = old_tf.origin - c.basis.z * speed * dt * lo
					car.transform = c
					turn *= lo
				block_dir = signf(pre_speed) if absf(pre_speed) > .01 else signf(req)
				speed = 0.0
				_impact(absf(pre_speed))
				yaw_rate = 0.0

	# ---- road feel: pitch under load, roll in corners, spring bob --------
	var new_speed = speed
	var accel = clampf((new_speed - old_speed) / dt, -7.5, 4.5)
	var pitch_target = clampf(accel * .0078, -.042, .034)
	var roll_target = clampf(-new_speed * yaw_rate * .018, -.055, .055) - steer * speed_k * .006
	body_pitch = lerpf(body_pitch, pitch_target, 1.0 - exp(-dt * 7.5))
	body_roll = lerpf(body_roll, roll_target, 1.0 - exp(-dt * 6.2))
	bob_vel += (-bob * 64.0 - bob_vel * 9.6) * dt
	bob += bob_vel * dt

	var tf_now = car.transform
	var travel_step = (tf_now.origin - old_tf.origin).dot(-tf_now.basis.z)
	travel += travel_step
	wheel_spin = wrapf(wheel_spin + travel_step / WHEEL_R, 0.0, TAU)
	var seam = 0.0
	if speed_k > .02:
		seam = (sin(travel * TAU / SEAM) * .0042 + sin(travel * TAU / (SEAM * .31)) * .0011) * speed_k
	_pose(car, delta, bob + seam)

	# ---- keep the on-foot player and camera anchor following the buggy ----
	g.yaw += turn
	g.player.global_position = car.global_position
	g.avatar.visible = false

func recover(dt):
	return_timer -= dt
	if return_timer > 0.0: return
	return_timer = 1.0
	for key in fleet:
		if key == active: continue
		var car = fleet[key]
		if car.position.distance_squared_to(parked[key].origin) < .04: continue
		if hall.local().distance_to(car.position) > 110. and hall.local().distance_to(parked[key].origin) > 110. and free_at(car, parked[key]):
			car.transform = parked[key]
