extends RefCounted
## Hand-built procedural geometry for the T1 airport electric buggy.
##
## The buggy is a four-seat, canopy-roofed utility vehicle in the HKG
## pearl / teal / gold livery. All measurements are metres at 1:1 scale:
## the origin sits on the ground at the centre of the car, forward = -Z,
## so a cart root only needs to be raised by the 2.5 cm tyre squash used
## by carts.gd (wheel bottom sits at y = -.025 in this model space).
##
## carts.gd instantiates this helper once and shares the four meshes
## between all bays. Wheels and the steering wheel are separate meshes so
## the active buggy can spin/steer them while parked buggies stay still.
##
## Geometry is accumulated in per-material SurfaceTools (one draw surface
## per paint/finish) and committed into ArrayMeshes. Rounded panels are
## generated as softly beveled rounded boxes so the body catches the warm
## terminal light instead of reading as raw boxes.

const WHEEL_R := .255
const WHEEL_Y := .23
const AXLE_F := -.94
const AXLE_R := .94
const TRACK := .64
const STEER_POS := Vector3(.205, 1.045, -.348)
const STEER_TILT := .52

var _tools := {}
var _mats := {}

# PrimitiveMesh helpers allocate render resources. Keep every step on the
# main thread and cache only the completed arrays, never a partial build.
static var template := {}

func _init(geometry_only := false) -> void:
	if geometry_only: return
	# Paint / livery ----------------------------------------------------
	_material("pearl", "e2e5dd", .02, .36, "", 0., 1., false, 0.)
	_material("teal", "0b6964", .06, .36, "", 0., 1., false, 0.)
	_material("teal_dk", "07413e", .05, .42, "", 0., 1., false, 0.)
	_material("gold", "e2aa3e", .40, .30, "", 0., 1., false, 0.)
	_material("ivory", "d3d6ce", .02, .52, "", 0., 1., false, 0.)
	_material("headliner", "dcdfd8", .0, .72)
	# Trim / working parts ------------------------------------------------
	_material("charcoal", "1a2125", .08, .52, "", 0., 1., false, .25)
	_material("gunmetal", "3d474c", .65, .34, "", 0., 1., false, .25)
	_material("steel", "9ba5a8", .88, .26)
	_material("rubber", "0d1012", .0, .88)
	_material("seat", "232a2e", .02, .52, "", 0., 1., false, .25)
	_material("seat_top", "333e44", .0, .56, "", 0., 1., false, .20)
	_material("reflector", "8e1b15", .25, .28)
	_material("mirror", "a3c7cf", .78, .06)
	# Lamps / screens -----------------------------------------------------
	_material("lamp", "fff3d8", .0, .18, "fff0cc", 2.1)
	_material("amber", "ff9a22", .0, .24, "ff9a22", 1.2)
	_material("tail", "d2271d", .0, .28, "d2271d", .8)
	_material("lcd", "62ead3", .0, .22, "62ead3", 1.3)
	# Glazing (kept in its own mesh so it never casts an opaque shadow) ----
	_material("glass", "a8d5da", .28, .06, "", 0., .30, true, .3)

func _material(key: String, hex: String, metallic: float, roughness: float, emission: String = "", energy: float = 0., alpha: float = 1., double_sided: bool = false, rim: float = 0.) -> void:
	var m := StandardMaterial3D.new()
	var c := Color(hex)
	m.albedo_color = Color(c.r, c.g, c.b, alpha)
	m.metallic = metallic
	m.metallic_specular = .52
	m.roughness = roughness
	if emission != "":
		m.emission_enabled = true
		m.emission = Color(emission)
		m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	if double_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if rim > 0.0:
		m.rim_enabled = true
		m.rim = rim
		m.rim_tint = .3
	_mats[key] = m

# ---------------------------------------------------------------------------
# Low-level mesh accumulation
# ---------------------------------------------------------------------------

func _start() -> void:
	_tools.clear()

func _tool(key: String) -> SurfaceTool:
	if not _tools.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[key] = st
	return _tools[key]

func _finish() -> Dictionary:
	var packet := {}
	for key in _tools:
		var st: SurfaceTool = _tools[key]
		packet[key] = st.commit_to_arrays()
	_tools.clear()
	return packet

func _tri(st: SurfaceTool, p0: Vector3, n0: Vector3, p1: Vector3, n1: Vector3, p2: Vector3, n2: Vector3) -> void:
	var fn := (p1 - p0).cross(p2 - p0)
	if fn.length_squared() < 1e-12:
		return
	if fn.dot(n0 + n1 + n2) < 0.0:
		var tp := p1
		var tn := n1
		p1 = p2
		n1 = n2
		p2 = tp
		n2 = tn
	st.set_normal(n0)
	st.add_vertex(p0)
	st.set_normal(n1)
	st.add_vertex(p1)
	st.set_normal(n2)
	st.add_vertex(p2)

## Append a primitive / ArrayMesh into the per-material tool as plain
## non-indexed triangles. SurfaceTool.append_from() can emit a partial index
## buffer when mixed with hand-written vertices, which silently drops the
## hand-written triangles (headlamps, grille, dash...). Expanding everything
## here keeps every surface plain and complete.
func _append(key: String, mesh: Mesh, xf: Transform3D = Transform3D.IDENTITY) -> void:
	var st := _tool(key)
	var arr: Array
	if mesh is ArrayMesh:
		arr = mesh.surface_get_arrays(0)
	else:
		arr = mesh.get_mesh_arrays()
	if arr.is_empty():
		return
	var verts: Array = arr[Mesh.ARRAY_VERTEX]
	var normals: Array = arr[Mesh.ARRAY_NORMAL]
	var idx = arr[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	if idx != null and idx.size() > 0:
		for i in range(0, idx.size(), 3):
			for k in 3:
				var vi: int = idx[i + k]
				st.set_normal((nb * normals[vi]).normalized())
				st.add_vertex(xf * verts[vi])
	else:
		for vi in verts.size():
			st.set_normal((nb * normals[vi]).normalized())
			st.add_vertex(xf * verts[vi])

## Plain box (fast, crisp; used for hidden or very small parts).
func box(key: String, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void:
	var m := BoxMesh.new()
	m.size = size
	_append(key, m, Transform3D(basis, center))

## Rounded box: every face is projected onto an inner box and pushed out by
## the bevel radius, then smooth-shaded. This is the workhorse for bodywork.
func rbox(key: String, center: Vector3, size: Vector3, radius: float = .03, basis: Basis = Basis.IDENTITY, res: int = 3) -> void:
	var st := _tool(key)
	var half := size * .5
	var r: float = minf(radius, minf(half.x, minf(half.y, half.z)) * .985)
	if r <= .0005:
		box(key, center, size, basis)
		return
	var inner := half - Vector3(r, r, r)
	res = clampi(res, 1, 6)
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for sgn in [-1.0, 1.0]:
			var pts := []
			var nrm := []
			for i in res + 1:
				var row_p := []
				var row_n := []
				var tu := float(i) / res * 2.0 - 1.0
				for j in res + 1:
					var tv := float(j) / res * 2.0 - 1.0
					var p := Vector3.ZERO
					p[axis] = sgn * half[axis]
					p[u] = tu * half[u]
					p[v] = tv * half[v]
					var q := Vector3(clampf(p.x, -inner.x, inner.x), clampf(p.y, -inner.y, inner.y), clampf(p.z, -inner.z, inner.z))
					var n := p - q
					var nl := n.length()
					if nl < .00001:
						n = Vector3.ZERO
						n[axis] = sgn
						nl = 1.0
					# Push the inner-box point out to the surface at distance r.
					row_p.append(q + n / nl * r)
					row_n.append(n / nl)
				pts.append(row_p)
				nrm.append(row_n)
			for i in res:
				for j in res:
					var p00: Vector3 = center + basis * pts[i][j]
					var p10: Vector3 = center + basis * pts[i + 1][j]
					var p11: Vector3 = center + basis * pts[i + 1][j + 1]
					var p01: Vector3 = center + basis * pts[i][j + 1]
					var n00: Vector3 = basis * nrm[i][j]
					var n10: Vector3 = basis * nrm[i + 1][j]
					var n11: Vector3 = basis * nrm[i + 1][j + 1]
					var n01: Vector3 = basis * nrm[i][j + 1]
					_tri(st, p00, n00, p10, n10, p11, n11)
					_tri(st, p00, n00, p11, n11, p01, n01)

## Cylinder / tapered rod between two points, capped.
func rod(key: String, a: Vector3, b: Vector3, r: float, sides: int = 10, r_end: float = -1.0) -> void:
	var d := b - a
	var l := d.length()
	if l < .0005:
		return
	var y := d / l
	var x := y.cross(Vector3.RIGHT)
	if x.length_squared() < .0001:
		x = y.cross(Vector3.BACK)
	x = x.normalized()
	var z := x.cross(y).normalized()
	var m := CylinderMesh.new()
	m.top_radius = r if r_end < 0.0 else r_end
	m.bottom_radius = r
	m.height = l
	m.radial_segments = maxi(6, sides)
	m.rings = 1
	_append(key, m, Transform3D(Basis(x, y, z), (a + b) * .5))

func sphere(key: String, center: Vector3, radius: float, scale: Vector3 = Vector3.ONE, segs: int = 16, rings: int = 8) -> void:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = segs
	m.rings = rings
	_append(key, m, Transform3D(Basis.from_scale(scale), center))

## Revolve an (x, radius) profile around the X axis (tyres, wheel covers).
func lathe_x(key: String, center: Vector3, profile: Array, segs: int = 24) -> void:
	var st := _tool(key)
	for j in profile.size() - 1:
		var a: Vector2 = profile[j]
		var b: Vector2 = profile[j + 1]
		var tangent := (b - a).normalized()
		# Outward normal of a profile that walks from the inner bead up the
		# sidewall and across the tread.
		var na := Vector2(-tangent.y, tangent.x)
		for i in segs:
			var a0 := TAU * float(i) / segs
			var a1 := TAU * float(i + 1) / segs
			var d0 := Vector3(0, cos(a0), sin(a0))
			var d1 := Vector3(0, cos(a1), sin(a1))
			var p0 := center + Vector3(a.x, 0, 0) + d0 * a.y
			var p1 := center + Vector3(a.x, 0, 0) + d1 * a.y
			var p2 := center + Vector3(b.x, 0, 0) + d1 * b.y
			var p3 := center + Vector3(b.x, 0, 0) + d0 * b.y
			var n0 := Vector3(na.x, na.y * cos(a0), na.y * sin(a0)).normalized()
			var n1 := Vector3(na.x, na.y * cos(a1), na.y * sin(a1)).normalized()
			var m0 := Vector3(na.x, na.y * cos(a0), na.y * sin(a0)).normalized()
			var m1 := Vector3(na.x, na.y * cos(a1), na.y * sin(a1)).normalized()
			_tri(st, p0, n0, p1, n1, p2, m1)
			_tri(st, p0, n0, p2, m1, p3, m0)

## Swept wheel-arch / mudguard: annular sector in the YZ plane around
## (cx, cy, cz) with an X width, from angle a0 to a1 (angle 0 = +Z,
## PI/2 = up). Gives a real rounded fender lip instead of a floating box.
func arc(key: String, cx: float, cy: float, cz: float, r_in: float, r_out: float, half_w: float, a0: float, a1: float, segs: int = 14) -> void:
	var st := _tool(key)
	var n := maxi(4, segs)
	var center := Vector3(cx, cy, cz)
	var left := Vector3(cx - half_w, cy, cz)
	var right := Vector3(cx + half_w, cy, cz)
	for i in n:
		var aa := lerpf(a0, a1, float(i) / n)
		var ab := lerpf(a0, a1, float(i + 1) / n)
		var da := Vector3(0, sin(aa), cos(aa))
		var db := Vector3(0, sin(ab), cos(ab))
		# outer tread of the mudguard (full X width, radial normals)
		_tri(st, left + da * r_out, da, right + da * r_out, da, right + db * r_out, db)
		_tri(st, left + da * r_out, da, right + db * r_out, db, left + db * r_out, db)
		# underside facing the tyre
		_tri(st, left + da * r_in, -da, right + da * r_in, -da, right + db * r_in, -db)
		_tri(st, left + da * r_in, -da, right + db * r_in, -db, left + db * r_in, -db)
		# side walls at x = -half_w and x = +half_w
		for s in [-1.0, 1.0]:
			var xf := Vector3(s, 0, 0)
			var xp := Vector3(cx + s * half_w, cy, cz)
			var q0 := xp + da * r_in
			var q1 := xp + db * r_in
			var q2 := xp + db * r_out
			var q3 := xp + da * r_out
			_tri(st, q0, xf, q1, xf, q2, xf)
			_tri(st, q0, xf, q2, xf, q3, xf)
	# end caps: close the arch where it meets the body / mudflap
	for e in [[a0, -1.0], [a1, 1.0]]:
		var a: float = e[0]
		var sgn: float = e[1]
		var d := Vector3(0, sin(a), cos(a))
		var nrm := Vector3(0, cos(a), -sin(a)) * sgn
		var q0 := left + d * r_in
		var q1 := right + d * r_in
		var q2 := right + d * r_out
		var q3 := left + d * r_out
		_tri(st, q0, nrm, q1, nrm, q2, nrm)
		_tri(st, q0, nrm, q2, nrm, q3, nrm)

# ---------------------------------------------------------------------------
# Wheel (tyre + alloy rim + gold centre cap), local axis = X
# ---------------------------------------------------------------------------

func _wheel_geo() -> void:
	var hw := .095
	var prof := [
		Vector2(-hw, .168), Vector2(-hw, .205), Vector2(-.093, .228),
		Vector2(-.084, .243), Vector2(-.066, .252), Vector2(-.038, .2555),
		Vector2(0.0, .2562),
		Vector2(.038, .2555), Vector2(.066, .252), Vector2(.084, .243),
		Vector2(.093, .228), Vector2(hw, .205), Vector2(hw, .168),
	]
	lathe_x("rubber", Vector3.ZERO, prof, 26)
	# subtle sidewall band so the tyre reads as a radial, not a black disc
	for s in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, -PI * .5)
		var tm := TorusMesh.new()
		tm.inner_radius = .214
		tm.outer_radius = .222
		tm.rings = 26
		tm.ring_segments = 6
		_append("charcoal", tm, Transform3D(b, Vector3(s * .0905, 0, 0)))
		# rim barrel face, recessed dark dish, 5 alloy spokes and hub
		rod("steel", Vector3(s * .070, 0, 0), Vector3(s * .093, 0, 0), .158, 24)
		rod("charcoal", Vector3(s * .089, 0, 0), Vector3(s * .100, 0, 0), .118, 22)
		for k in 5:
			var a := TAU * float(k) / 5.0 + .31
			var d := Vector3(0, cos(a), sin(a))
			rod("steel", Vector3(s * .094, 0, 0) + d * .022, Vector3(s * .101, 0, 0) + d * .150, .0225, 8, .0165)
		rod("steel", Vector3(s * .090, 0, 0), Vector3(s * .112, 0, 0), .054, 18)
		rod("gold", Vector3(s * .108, 0, 0), Vector3(s * .122, 0, 0), .028, 16)
		# five lug nuts around the hub
		for k in 5:
			var a := TAU * (float(k) + .5) / 5.0 + .31
			var d := Vector3(0, cos(a), sin(a))
			rod("gunmetal", Vector3(s * .100, 0, 0) + d * .068, Vector3(s * .107, 0, 0) + d * .068, .0105, 8)

# ---------------------------------------------------------------------------
# Steering wheel (axis = +Y in local space)
# ---------------------------------------------------------------------------

func _steer_geo() -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = .128
	tm.outer_radius = .166
	tm.rings = 30
	tm.ring_segments = 10
	_append("charcoal", tm)
	for a in [PI * .5, -PI * .5 + .66, -PI * .5 - .66]:
		var d := Vector3(cos(a), 0, sin(a))
		rbox("steel", d * .086, Vector3(.118, .022, .030), .009, Basis(Vector3.UP, -a), 2)
	rod("steel", Vector3(0, -.020, 0), Vector3(0, .022, 0), .052, 20)
	rod("gold", Vector3(0, .018, 0), Vector3(0, .033, 0), .029, 16)
	rbox("gold", Vector3(0, .006, -.148), Vector3(.020, .024, .038), .006, Basis.IDENTITY, 2)

# ---------------------------------------------------------------------------
# Windshield glass (separate, transparent, no shadow)
# ---------------------------------------------------------------------------

func _glass_geo() -> void:
	var st := _tool("glass")
	var cols := 10
	var rows := 3
	var pts := []
	var nrm := []
	var n := Vector3(0, .42, .91).normalized()
	for j in rows + 1:
		var t := float(j) / rows
		var row_p := []
		var row_n := []
		for i in cols + 1:
			var u := float(i) / cols * 2.0 - 1.0
			var bow := 1.0 - u * u
			var y := lerpf(1.024, 1.486, t)
			var z := lerpf(-.614, -.726, t) - .020 * bow
			row_p.append(Vector3(u * .646, y, z))
			row_n.append(n)
		pts.append(row_p)
		nrm.append(row_n)
	for j in rows:
		for i in cols:
			_tri(st, pts[j][i], nrm[j][i], pts[j + 1][i], nrm[j + 1][i], pts[j + 1][i + 1], nrm[j + 1][i + 1])
			_tri(st, pts[j][i], nrm[j][i], pts[j + 1][i + 1], nrm[j + 1][i + 1], pts[j][i + 1], nrm[j][i + 1])

# ---------------------------------------------------------------------------
# Body
# ---------------------------------------------------------------------------

func _chassis_geo() -> void:
	# Underbody battery tray and the narrow lower hull that runs between
	# the wheels so the track stays wider than the tub (proper buggy stance).
	rbox("charcoal", Vector3(0, .305, -.01), Vector3(.97, .075, 2.86), .03)
	rbox("teal_dk", Vector3(0, .46, -.01), Vector3(1.05, .29, 3.02), .06, Basis.IDENTITY, 3)
	# Running boards / side steps between the axles.
	for s in [-1.0, 1.0]:
		rbox("gunmetal", Vector3(s * .605, .445, 0), Vector3(.175, .06, 1.18), .025)
		rbox("rubber", Vector3(s * .612, .478, 0), Vector3(.13, .014, 1.06), .006)
		for k in 5:
			rbox("charcoal", Vector3(s * .612, .487, -.42 + k * .21), Vector3(.115, .008, .038), .003)
		rbox("gold", Vector3(s * .694, .452, 0), Vector3(.010, .022, 1.14), .004)
	# Axles, wishbones and trailing arms visible underneath.
	for az in [AXLE_F, AXLE_R]:
		rod("charcoal", Vector3(-.56, .232, az), Vector3(.56, .232, az), .036, 12)
		for s in [-1.0, 1.0]:
			rod("gunmetal", Vector3(s * .43, .30, az), Vector3(s * .615, .238, az), .034, 10)
			rod("gunmetal", Vector3(s * .43, .33, az + .30), Vector3(s * .60, .24, az), .024, 8)

func _bumpers_geo() -> void:
	# Front impact bar with steel top strip, amber markers and low fog lamps.
	rbox("charcoal", Vector3(0, .42, -1.50), Vector3(1.44, .20, .24), .09, Basis.IDENTITY, 4)
	rbox("steel", Vector3(0, .523, -1.50), Vector3(1.20, .022, .15), .010)
	for s in [-1.0, 1.0]:
		rbox("amber", Vector3(s * .55, .42, -1.625), Vector3(.11, .035, .012), .010)
		rod("gunmetal", Vector3(s * .44, .42, -1.610), Vector3(s * .44, .42, -1.630), .038, 16)
		rod("lamp", Vector3(s * .44, .42, -1.628), Vector3(s * .44, .42, -1.640), .027, 16)
	# Rear impact bar with reflectors.
	rbox("charcoal", Vector3(0, .42, 1.47), Vector3(1.44, .20, .22), .09, Basis.IDENTITY, 4)
	rbox("steel", Vector3(0, .523, 1.47), Vector3(1.20, .022, .14), .010)
	for s in [-1.0, 1.0]:
		rbox("reflector", Vector3(s * .55, .42, 1.584), Vector3(.11, .035, .012), .010)

func _cowl_geo() -> void:
	# Pearl hood over a teal nose, with a teal/gold centre stripe.
	rbox("pearl", Vector3(0, .805, -1.075), Vector3(1.29, .40, 1.04), .115, Basis.IDENTITY, 4)
	rbox("teal", Vector3(0, .555, -1.335), Vector3(1.31, .27, .48), .085, Basis.IDENTITY, 3)
	rbox("gold", Vector3(0, .647, -1.584), Vector3(1.235, .028, .018), .006)
	rbox("teal", Vector3(0, 1.007, -1.05), Vector3(.52, .011, .70), .005)
	for s in [-1.0, 1.0]:
		rbox("gold", Vector3(s * .278, 1.0075, -1.05), Vector3(.016, .009, .70), .004)
		rbox("teal", Vector3(s * .647, .80, -1.05), Vector3(.010, .088, .60), .004)
		rbox("gold", Vector3(s * .648, .735, -1.05), Vector3(.010, .014, .60), .004)
		# Headlamp pods (dark bezel, chrome ring, warm lens, amber indicator)
		# flanking the HKG crest plate.
		rbox("charcoal", Vector3(s * .44, .851, -1.588), Vector3(.275, .205, .05), .06, Basis.IDENTITY, 3)
		rbox("steel", Vector3(s * .44, .878, -1.612), Vector3(.212, .112, .02), .045, Basis.IDENTITY, 3)
		rbox("lamp", Vector3(s * .44, .878, -1.622), Vector3(.184, .086, .026), .035, Basis.IDENTITY, 3)
		rbox("amber", Vector3(s * .44, .792, -1.616), Vector3(.165, .022, .022), .008)
		# Slim side markers on the front fender shoulders.
		rbox("amber", Vector3(s * .762, .49, -1.20), Vector3(.014, .028, .09), .008)
	rbox("gold", Vector3(0, .775, -1.609), Vector3(.37, .128, .016), .016)
	rbox("teal_dk", Vector3(0, .775, -1.617), Vector3(.335, .096, .016), .014)
	# Grille and its three satin slats.
	rbox("charcoal", Vector3(0, .612, -1.579), Vector3(.58, .105, .016), .022)
	for k in 3:
		rbox("steel", Vector3(0, .578 + k * .034, -1.592), Vector3(.50, .012, .016), .005)
	# Scuttle panel, wiper arm and blade.
	rbox("charcoal", Vector3(0, .996, -.588), Vector3(1.25, .05, .10), .02)
	rod("charcoal", Vector3(.32, 1.012, -.634), Vector3(.075, 1.10, -.667), .008, 8)
	rod("rubber", Vector3(-.255, 1.108, -.672), Vector3(.325, 1.108, -.672), .009, 8)

func _fenders_geo() -> void:
	for s in [-1.0, 1.0]:
		for az in [AXLE_F, AXLE_R]:
			arc("charcoal", s * .645, WHEEL_Y, az, .286, .294, .112, -.18, PI + .18, 16)
			arc("teal", s * .645, WHEEL_Y, az, .292, .352, .118, -.18, PI + .18, 18)
			arc("pearl", s * .645, WHEEL_Y, az, .345, .357, .121, -.18, PI + .18, 18)
		rbox("rubber", Vector3(s * .645, .30, AXLE_F + .338), Vector3(.235, .25, .026), .012)
		rbox("rubber", Vector3(s * .645, .30, AXLE_R + .338), Vector3(.235, .25, .026), .012)

func _cabin_geo() -> void:
	# Rubber footwell mat with ribs.
	rbox("rubber", Vector3(0, .606, -.36), Vector3(1.00, .016, .44), .008)
	for k in 5:
		rbox("charcoal", Vector3(0, .616, -.52 + k * .085), Vector3(.90, .007, .026), .003)
	# Bench pod under both seat rows, gold coachline on each flank.
	rbox("teal", Vector3(0, .66, .525), Vector3(1.34, .16, 1.44), .045, Basis.IDENTITY, 3)
	rbox("teal_dk", Vector3(0, .585, .525), Vector3(1.32, .03, 1.42), .012)
	for s in [-1.0, 1.0]:
		rbox("gold", Vector3(s * .672, .70, .525), Vector3(.011, .022, 1.34), .004)
	rbox("charcoal", Vector3(0, .746, .525), Vector3(1.30, .018, 1.40), .006)
	# Two rows of two-place bench seating: separate cushions, contrast
	# inserts, teal front piping and rolled top bolsters.
	for row in 2:
		var zf: float = .105 if row == 0 else .915
		var zb: float = .405 if row == 0 else 1.215
		var lean: float = .14 if row == 0 else .11
		for sx in [-.325, .325]:
			rbox("seat", Vector3(sx, .812, zf), Vector3(.638, .118, .50), .05, Basis.IDENTITY, 4)
			rbox("seat_top", Vector3(sx, .871, zf), Vector3(.39, .018, .31), .018, Basis.IDENTITY, 3)
			rbox("teal", Vector3(sx, .798, zf - .252), Vector3(.60, .038, .022), .008)
			rbox("seat", Vector3(sx, 1.075, zb), Vector3(.638, .56, .115), .055, Basis(Vector3.RIGHT, lean), 4)
			rbox("seat_top", Vector3(sx, 1.10, zb - .062), Vector3(.385, .29, .018), .030, Basis(Vector3.RIGHT, lean), 3)
			rbox("seat", Vector3(sx, 1.338, zb + .028), Vector3(.63, .085, .15), .042, Basis(Vector3.RIGHT, lean), 3)
		# Centre armrest between the two seats.
		rbox("charcoal", Vector3(0, .86, zf - .03), Vector3(.07, .26, .34), .025)
		rbox("seat_top", Vector3(0, 1.006, zf - .05), Vector3(.125, .055, .46), .026, Basis.IDENTITY, 3)

func _dash_geo() -> void:
	rbox("charcoal", Vector3(0, .79, -.515), Vector3(1.22, .27, .17), .055, Basis.IDENTITY, 3)
	rbox("rubber", Vector3(0, .94, -.505), Vector3(1.19, .045, .20), .025, Basis.IDENTITY, 3)
	rbox("teal", Vector3(0, .786, -.426), Vector3(1.19, .11, .022), .014)
	rbox("gold", Vector3(0, .849, -.421), Vector3(1.15, .012, .012), .004)
	# Instrument binnacle and glowing cluster screen.
	rbox("charcoal", Vector3(.205, .955, -.405), Vector3(.42, .10, .13), .035, Basis.IDENTITY, 3)
	rbox("gold", Vector3(.205, .958, -.345), Vector3(.325, .075, .014), .010, Basis.IDENTITY, 3)
	rbox("lcd", Vector3(.205, .958, -.336), Vector3(.295, .052, .012), .008, Basis.IDENTITY, 3)
	for k in 3:
		rbox("amber" if k == 0 else ("teal" if k == 1 else "steel"), Vector3(.372 + k * .016, .958, -.334), Vector3(.010, .012, .010), .004)
	# Passenger-side vents and grab handle.
	for s in [-1.0, 1.0]:
		rbox("teal_dk", Vector3(s * .47, .79, -.425), Vector3(.17, .052, .014), .016)
	rod("steel", Vector3(-.50, .86, -.428), Vector3(-.50, .955, -.378), .011, 8)
	rod("steel", Vector3(-.35, .86, -.428), Vector3(-.35, .955, -.378), .011, 8)
	rod("steel", Vector3(-.50, .955, -.378), Vector3(-.35, .955, -.378), .014, 8)
	# Steering column, collar and indicator stalk.
	rod("charcoal", Vector3(.205, .87, -.455), Vector3(.205, 1.03, -.36), .036, 12)
	rod("steel", Vector3(.205, .998, -.379), Vector3(.205, 1.014, -.367), .043, 14)
	rod("charcoal", Vector3(.205, .91, -.405), Vector3(.335, .888, -.405), .009, 8)
	sphere("charcoal", Vector3(.335, .888, -.405), .018, Vector3.ONE, 10, 6)

func _tail_geo() -> void:
	# Tailgate with the HKG fleet plate recessed between vertical lamps.
	rbox("pearl", Vector3(0, .885, 1.415), Vector3(1.34, .59, .22), .075, Basis.IDENTITY, 4)
	rbox("teal", Vector3(0, .655, 1.522), Vector3(1.30, .125, .035), .032)
	rbox("gold", Vector3(0, .727, 1.531), Vector3(1.26, .016, .014), .005)
	rbox("gold", Vector3(0, .885, 1.533), Vector3(.99, .25, .016), .036)
	rbox("teal_dk", Vector3(0, .885, 1.544), Vector3(.95, .21, .016), .030)
	for s in [-1.0, 1.0]:
		rbox("charcoal", Vector3(s * .585, .895, 1.530), Vector3(.115, .235, .024), .035, Basis.IDENTITY, 3)
		rbox("tail", Vector3(s * .585, .932, 1.545), Vector3(.072, .10, .018), .020, Basis.IDENTITY, 3)
		rbox("amber", Vector3(s * .585, .858, 1.545), Vector3(.072, .042, .018), .014, Basis.IDENTITY, 3)

func _canopy_geo() -> void:
	# Roof slab, light headliner, teal edge rails with a gold pinstripe.
	rbox("pearl", Vector3(0, 2.125, .27), Vector3(1.50, .10, 2.22), .05, Basis.IDENTITY, 4)
	rbox("headliner", Vector3(0, 2.071, .27), Vector3(1.335, .024, 1.99), .012, Basis.IDENTITY, 3)
	rbox("ivory", Vector3(0, 2.181, .60), Vector3(.72, .018, .68), .025, Basis.IDENTITY, 3)
	rbox("teal", Vector3(0, 2.191, .60), Vector3(.46, .012, .42), .020, Basis.IDENTITY, 3)
	for s in [-1.0, 1.0]:
		rbox("teal", Vector3(s * .727, 2.105, .27), Vector3(.05, .098, 2.20), .026, Basis.IDENTITY, 3)
		rbox("gold", Vector3(s * .754, 2.105, .27), Vector3(.010, .020, 2.08), .004)
	rbox("teal", Vector3(0, 2.105, -.820), Vector3(1.44, .09, .05), .025, Basis.IDENTITY, 3)
	rbox("teal", Vector3(0, 2.105, 1.360), Vector3(1.44, .09, .05), .025, Basis.IDENTITY, 3)
	# Amber roof beacon bar (airside safety light).
	rbox("charcoal", Vector3(0, 2.195, -.40), Vector3(.52, .05, .15), .022)
	rbox("amber", Vector3(0, 2.239, -.40), Vector3(.36, .058, .105), .026, Basis.IDENTITY, 3)
	for s in [-1.0, 1.0]:
		rbox("lamp", Vector3(s * .195, 2.239, -.40), Vector3(.04, .052, .10), .012)
	# A-pillars (leaning back from the scuttle to the roof) and rear posts,
	# each with a gold clamp collar where it meets the bodywork.
	for s in [-1.0, 1.0]:
		rod("gunmetal", Vector3(s * .632, .955, -.63), Vector3(s * .678, 2.095, -.808), .026, 12)
		rod("gold", Vector3(s * .634, .957, -.638), Vector3(s * .641, .997, -.664), .032, 14)
		rod("gunmetal", Vector3(s * .678, .60, 1.300), Vector3(s * .678, 2.095, 1.345), .026, 12)
		rod("gold", Vector3(s * .678, .60, 1.300), Vector3(s * .678, .63, 1.313), .032, 14)
	# Windscreen header rail and rubber side seals.
	rod("charcoal", Vector3(-.668, 1.492, -.728), Vector3(.668, 1.492, -.728), .026, 14)
	rbox("charcoal", Vector3(0, 1.018, -.614), Vector3(1.315, .036, .06), .012)
	for s in [-1.0, 1.0]:
		rod("rubber", Vector3(s * .646, 1.025, -.617), Vector3(s * .646, 1.486, -.728), .011, 8)

func _mirror_geo() -> void:
	for s in [-1.0, 1.0]:
		rod("charcoal", Vector3(s * .650, 1.30, -.716), Vector3(s * .762, 1.305, -.738), .012, 8)
		rbox("charcoal", Vector3(s * .775, 1.315, -.735), Vector3(.085, .15, .05), .028, Basis.IDENTITY, 3)
		rbox("mirror", Vector3(s * .775, 1.315, -.708), Vector3(.066, .116, .012), .02, Basis.IDENTITY, 3)

# ---------------------------------------------------------------------------
# Public entry point
# ---------------------------------------------------------------------------

## Returns {"body", "wheels", "steer", "glass"} ArrayMeshes, all sharing the
## material palette above.
func build_all() -> Dictionary:
	if template.is_empty(): template = geometry()
	var meshes := {}
	for part in template:
		var mesh := ArrayMesh.new()
		for key in template[part]:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, template[part][key])
			mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[key])
		meshes[part] = mesh
	return meshes

var _packet := {}
func _seal(part: String):
	_packet[part] = _finish()

func _publish():
	template = _packet

func sections():
	return [
		_start, _wheel_geo, _seal.bind("wheels"),
		_start, _steer_geo, _seal.bind("steer"),
		_start, _glass_geo, _seal.bind("glass"),
		_start, _chassis_geo, _bumpers_geo, _cowl_geo, _fenders_geo,
		_cabin_geo, _dash_geo, _tail_geo, _canopy_geo, _mirror_geo,
		_seal.bind("body"), _publish
	]

func geometry() -> Dictionary:
	for work in sections(): work.call()
	return _packet

## Convenience for tests / audits: approximate triangle count of a mesh.
func triangle_count(mesh: ArrayMesh) -> int:
	var n := 0
	if mesh == null:
		return 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		if arr.size() > Mesh.ARRAY_INDEX and arr[Mesh.ARRAY_INDEX] != null:
			n += arr[Mesh.ARRAY_INDEX].size() / 3
		else:
			n += arr[Mesh.ARRAY_VERTEX].size() / 3
	return n
