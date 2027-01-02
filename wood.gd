class_name Wood extends Node3D
## Wood and building: loose things you carry and set down, trees to fell, a saw, and plank buildings on a snapping grid.
const SAW := Vector3(31, 0, 41)
const G := 3.0 # one grid cell
const H := 2.7 # one storey
const F0 := .32 # how far the first floor stands above the ground
const LONG := 1.7 # logs and planks: as long as fits flat in the pickup
const ITEM := {log = {m = 50.0, size = Vector3(.34, .34, LONG), name = "log"}, planks = {m = 20.0, size = Vector3(.44, .15, LONG), name = "planks"}, # o: how far the model's origin lies below the middle
	feed = {m = 23.0, size = Vector3(.40, .22, .66), name = "feed sack", mesh = "o-feedsack", o = 0.0}, milk = {m = 26.0, size = Vector3(.36, .67, .36), name = "can of milk", mesh = "o-milkcan", o = .335}, goatmilk = {m = 26.0, size = Vector3(.36, .67, .36), name = "can of goat milk", mesh = "o-milkcan", o = .335},
	eggs = {m = 3.0, size = Vector3(.40, .24, .30), name = "eggs", mesh = "basket", o = .12}, crate = {m = 14.0, size = Vector3(.5, .3, .36), name = "box of cheese", mesh = "crate", o = 0.0},
	bucket = {m = 4.0, size = Vector3(.32, .28, .32), name = "bucket", mesh = "o-bucket", o = .14}, veg = {m = 11.0, size = Vector3(.58, .40, .44), name = "crate of vegetables", mesh = "o-crate", o = .20},
	fuel = {m = 18.0, size = Vector3(.34, .46, .20), name = "fuel can"}}
const PIECE := {
	base = {name = "Foundation", n = 6}, wall = {name = "Wall", n = 5, edge = 1}, door = {name = "Doorway", n = 4, edge = 1}, window = {name = "Window wall", n = 4, edge = 1},
	floor = {name = "Upper floor", n = 6}, stairs = {name = "Stairs", n = 5}, roof = {name = "Roof slope", n = 6}, gable = {name = "Gable end", n = 3, edge = 1}, rail = {name = "Railing", n = 2, edge = 1}}
const TOOLS := ["Hands", "Axe", "Hammer", "Wrecking bar", "Paint brush"]
const HOUSE := {barn = [3, 24], house = [3, 18], coop = [3, 6], hoghut = [2, 6], shelter = [2, 9]} # what a brush can do: 2 all the wood, 3 only the boards that were painted before; and how much paint it takes
var R: Ranch; var main: Node3D; var props: Array = []; var falls: Array = []; var sites: Array = []; var tool := 0; var pick := "base"; var turn := 0
var spot := {}; var ghost: MeshInstance3D; var outline: Node3D; var pressed_for := 0.0; var placing := false; var place_ok := false; var place_at := Transform3D(); var blade: Node3D; var chips: GPUParticles3D; var meshes := {}; var red: StandardMaterial3D; var aqua: StandardMaterial3D; var head: Node3D; var swing := 0.0

func _init(r: Ranch) -> void: R = r; main = r.main
func _ready() -> void:
	main.M.timber = main.hard({map = "wood", size = 1 / 1.6, rough = .84, dirt = .08, moss = 0.0, fibre = .5, chip = 0.0}); main.M.endgrain = main.std(Color(.92, .90, .88), .9); main.M.endgrain.albedo_texture = main.t("rings.jpg")
	aqua = clear(Color(.30, .78, .74, .34)); red = clear(Color(.95, .16, .10, .42)); ghost = MeshInstance3D.new(); ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ghost.visible = false; add_child(ghost)
	bench(); chips = main.puff(self, Vector3.ZERO); chips.emitting = false
	head = Node3D.new(); part(head, boxes([[Vector3(.035, .72, .035), Vector3(0, .30, 0)]]), main.M.timber); part(head, boxes([[Vector3(.03, .11, .20), Vector3(0, .62, .07)]], Color(.46, .49, .53)), main.M.screw); head.visible = false; add_child(head)
func clear(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.emission_enabled = true; m.emission = Color(c.r, c.g, c.b); m.emission_energy_multiplier = .25; return m
func part(p: Node3D, g: Mesh, m: Material, at := Vector3.ZERO) -> MeshInstance3D: var q := MeshInstance3D.new(); q.mesh = g; q.material_override = m; q.position = at; p.add_child(q); return q
const SEAM: Array[float] = [2, 251, 495, 716, 939, 1147, 1358, 1587, 1808, 2047] # wood.jpg shows nine boards side by side, this is where one ends and the next begins
var fine := false # High and above: every board has its edges taken off
func boxes(parts: Array, tint := Color(.86, .60, .36), pick_ := 0) -> ArrayMesh: # [size, centre, basis] each; every board gets its own shade and its own piece of the picture, the grain along its length
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var g := RandomNumberGenerator.new(); g.seed = pick_ if pick_ else parts.size() * 31 + 7
	for q: Array in parts:
		var b: Basis = q[2] if q.size() > 2 else Basis(); var s: Vector3 = q[0] * .5; var at: Vector3 = q[1]; var sh := g.randf_range(.78, 1.10); var col := Color(tint.r * sh, tint.g * sh * g.randf_range(.97, 1.02), tint.b * sh * g.randf_range(.94, 1.04))
		var L := s.max_axis_index(); var thin := s.min_axis_index(); if thin == L: thin = (L + 1) % 3
		if s[L] > .4 and s[thin] < .026: var o_ := Vector3.ZERO; o_[thin] = g.randf_range(-.0025, .0025); at += b * o_ # no two boards lie quite level
		var k_ := g.randi() % 9; var mid := (SEAM[k_] + SEAM[k_ + 1]) / 4096.0 * 1.6; var room := (SEAM[k_ + 1] - SEAM[k_] - 22) / 2048.0 * 1.6; var from := g.randf() * 1.6; var fu := 1.0 if g.randf() < .5 else -1.0; var fv := 1.0 if g.randf() < .5 else -1.0; var wild := g.randf() * 1.6
		var cut := .005 if fine and s[L] > .3 and s[thin] > .012 and s[thin] < .09 else 0.0
		var face := func(p: Array, nn: Vector3, across: int, along: int) -> void:
			var k := v.size(); var wide := s[across] * 2.0; var z := minf(1.0, room / maxf(wide, .001)) if wide < .30 else 1.0
			for e: Vector3 in p: v.append(at + b * e); n.append(b * nn); c.append(col); uv.append(Vector2((mid if wide < .30 else wild) + e[across] * z * fu, from + e[along] * fv))
			ix.append_array([k, k + 2, k + 1, k, k + 3, k + 2] if (p[1] - p[0]).cross(p[2] - p[0]).dot(nn) > 0 else [k, k + 1, k + 2, k, k + 2, k + 3])
		for a in 3:
			var x := (a + 1) % 3; var y := (a + 2) % 3; var along := L if a != L else (y if s[x] >= s[y] else x); var across := x if along == y else y
			for d: float in [-1.0, 1.0]:
				var nn := Vector3.ZERO; nn[a] = d; var u := Vector3.ZERO; u[across] = s[across] - (cut if a != L else 0.0); var w := Vector3.ZERO; w[along] = s[along]; var o := nn * s[a]; face.call([o - u - w, o + u - w, o + u + w, o - u + w], nn, across, along)
		if cut > 0.0:
			var x := (L + 1) % 3; var y := (L + 2) % 3
			for dx: float in [-1.0, 1.0]: for dy: float in [-1.0, 1.0]:
				var p := Vector3.ZERO; p[x] = dx * s[x]; p[y] = dy * (s[y] - cut); var r := Vector3.ZERO; r[x] = dx * (s[x] - cut); r[y] = dy * s[y]; var w := Vector3.ZERO; w[L] = s[L]; var nn := Vector3.ZERO; nn[x] = dx; nn[y] = dy; face.call([p - w, r - w, r + w, p + w], nn.normalized(), x if s[x] > s[y] else y, L)
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_COLOR] = c; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new()
	if v.size(): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	return m
func plane(on: bool) -> void: # after a change of graphics level: with or without the edges
	if on == fine: return
	fine = on; for s: Dictionary in sites: for q: Dictionary in s.p.values(): dress(q)
func trim(s: Dictionary) -> void: # two boards over every outer corner where finished walls meet
	if not is_instance_valid(s.node): return
	var at := {}; var P := []
	for q: Dictionary in s.p.values():
		if not q.k in ["wall", "door", "window"] or q.n < PIECE[q.k].n: continue
		var x := pose(q.k, q.i, q.j, q.l, q.d)
		for e: float in [-1.5, 1.5]:
			var c: Vector3 = x * Vector3(e, 0, 0); var k := Vector3i((c * 2.0).round()); if not at.has(k): at[k] = []
			at[k].append([x.basis.z, x.basis.x * -signf(e), c])
	for k: Vector3i in at: for a: Array in at[k]: for b: Array in at[k]:
		if absf((a[0] as Vector3).dot(b[0])) > .1 or (a[1] as Vector3).dot(b[0]) > -.5 or (b[1] as Vector3).dot(a[0]) > -.5 or (a[0] as Vector3).cross(b[0]).y < 0: continue # each pair once, outer corners only
		for z: Array in [[a[0], b[0], .101], [b[0], a[0], .079]]: var n: Vector3 = z[0]; var t: Vector3 = z[1]; P.append([(n.abs() * .022 + t.abs() * .115 + Vector3(0, H - .004, 0)), a[2] + n * .090 + t * (z[2] - .0575) + Vector3(0, H * .5, 0)])
	if s.has("trim"): s.trim.queue_free(); s.erase("trim")
	if P: s.trim = part(s.node, boxes(P, Color(.66, .46, .28), 77), main.M.timber); s.trim.visibility_range_end = 220.0

# ---- loose things: logs, planks, feed sacks, milk cans, egg baskets, boxes of cheese
func look(k: String, n: int) -> Mesh:
	if ITEM[k].has("mesh"): if ITEM[k].mesh.begins_with("o-"): main.skin(ITEM[k].mesh.substr(2))
	if ITEM[k].has("mesh"): return main.mesh(ITEM[k].mesh)
	var id := k + str(n)
	if meshes.has(id): return meshes[id]
	if k == "fuel": meshes[id] = boxes([[Vector3(.32, .33, .17), Vector3(0, -.06, 0)], [Vector3(.27, .05, .14), Vector3(0, .125, 0)], [Vector3(.17, .03, .035), Vector3(-.03, .205, 0)], [Vector3(.03, .07, .035), Vector3(-.10, .17, 0)], [Vector3(.03, .07, .035), Vector3(.04, .17, 0)], [Vector3(.24, .035, .18), Vector3(0, -.06, 0), Basis(Vector3.BACK, .75)], [Vector3(.24, .035, .18), Vector3(0, -.06, 0), Basis(Vector3.BACK, -.75)]], Color(.34, .018, .010))
	elif k == "log": var c := CylinderMesh.new(); c.top_radius = .155; c.bottom_radius = .175; c.height = LONG; c.radial_segments = 12; c.rings = 1; c.cap_top = false; c.cap_bottom = false; meshes[id] = c
	else: meshes[id] = boxes(range(n).map(func(i: int) -> Array: return [Vector3(.205, .042, LONG), Vector3(-.108 + (i % 2) * .216, -.052 + (i / 2) * .050, .015 * ((i * 7) % 3 - 1))]))
	return meshes[id]
func item(k: String, x: Transform3D, n := 6) -> RigidBody3D:
	var b := RigidBody3D.new(); var c := CollisionShape3D.new(); c.shape = main.box(ITEM[k].size); b.add_child(c); var m := part(b, look(k, n), null if ITEM[k].has("mesh") else (main.M.bark if k == "log" else (main.M.paint if k == "fuel" else main.M.timber)), Vector3(0, -ITEM[k].get("o", 0.0), 0))
	if k == "goatmilk": var c2 := CylinderMesh.new(); c2.top_radius = .182; c2.bottom_radius = .182; c2.height = .05; c2.radial_segments = 24; c2.cap_top = false; c2.cap_bottom = false; c2.rings = 0; part(m, c2, main.std(Color(.16, .30, .44), .6), Vector3(0, .30, 0)) # a blue band tells it from cow's milk
	if k == "log":
		m.rotation.x = PI / 2
		for d: float in [-1.0, 1.0]: var e := CylinderMesh.new(); e.top_radius = .172; e.bottom_radius = .172; e.height = .012; e.radial_segments = 12; e.rings = 0; part(m, e, main.M.endgrain, Vector3(0, d * (LONG / 2 - .002), 0)).scale = Vector3(1, 1, 1) * (1.0 if d < 0 else .90)
	b.mass = ITEM[k].m; b.angular_damp = 3.0 if k == "log" else 1.2; b.collision_mask = 3; b.linear_damp = .05; b.set_meta("kind", k); b.set_meta("n", n); b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; b.transform = x; var pm := PhysicsMaterial.new(); pm.friction = .85; b.physics_material_override = pm; add_child(b); props.append(b)
	if k == "fuel": part(m, boxes([[Vector3(.045, .10, .045), Vector3(.12, .175, 0), Basis(Vector3.BACK, -.35)]], Color(.08, .08, .08)), main.M.paint)
	if k in ["eggs", "fuel", "bucket"]: count(b, mini(n, Fuel.CAN) if k == "fuel" else n)
	return b
func count(b: RigidBody3D, n: int) -> void: # planks left in a bundle, eggs in a basket
	b.set_meta("n", n)
	if b.get_meta("kind") == "fuel": b.mass = 4.0 + n * 2.8 # an empty can is still a can
	elif b.get_meta("kind") == "bucket": # stays when empty; the water stands higher the fuller it is
		b.mass = 3.0 + n * 4.0; var w: MeshInstance3D = b.get_node_or_null("water"); if not w: w = R.white(b, .118, .004, Vector3.ZERO); w.name = "water"; w.material_override = main.std(Color(.10, .16, .17), .05, .3)
		w.visible = n > 0; w.position = Vector3(0, -.06 + n * .045, 0); w.scale = Vector3(1.0 + n * .04, 1, 1.0 + n * .04)
	elif n <= 0: gone(b)
	elif b.get_meta("kind") == "eggs": lay(b.get_child(1), n)
	else: (b.get_child(1) as MeshInstance3D).mesh = look("planks", n); b.mass = 4.0 + n * 2.7
func lay(bk: Node3D, n: int) -> void: # eggs in a basket; eighteen fill it to the rim
	var g := RandomNumberGenerator.new(); g.seed = 6
	for i in 18:
		if i >= bk.get_child_count(): var q := i % 9; var e: MeshInstance3D = main.inst("egg"); e.position = Vector3((q % 3 - 1) * .075 + (i / 9) * .03, .035 + (i / 9) * .045, (q / 3 - 1) * .058 + g.randf_range(-.006, .006)); e.rotation = Vector3(g.randf_range(-1.4, 1.4), g.randf() * 6.0, 0); e.visibility_range_end = 40.0; bk.add_child(e)
		(bk.get_child(i) as Node3D).visible = i < n
func gone(b: RigidBody3D) -> void:
	if b != R.held: rouse(b.global_position, 2.8)
	untie(b); props.erase(b); b.queue_free()
	if R.held == b: R.held = null
func reach() -> RigidBody3D: # the loose thing in front of you
	var p: Vector3 = main.hero.global_position; var f := Vector3(sin(main.face), 0, cos(main.face)); var best: RigidBody3D = null; var bd := 1.9
	for b: RigidBody3D in props:
		if b == R.held or bearer(b) and bearer(b).kind == "boxtruck": continue # not through its walls
		var o := b.global_transform.affine_inverse() * (p + Vector3(0, .7, 0) + f * .6); var s: Vector3 = ITEM[b.get_meta("kind")].size * .5; var d := o.distance_to(o.clamp(-s, s))
		if d < bd: bd = d; best = b
	return best
func label(b: RigidBody3D) -> String: var k: String = b.get_meta("kind"); var n: int = b.get_meta("n"); return "Pick up %d plank%s" % [n, "" if n == 1 else "s"] if k == "planks" else ("Pick up the basket, %d egg%s" % [n, "" if n == 1 else "s"] if k == "eggs" else "Pick up the fuel can, %d of 5 gallons" % n if k == "fuel" else "Pick up the %s" % ITEM[k].name)
# what there is of each, and where: "ranch", "town", or anywhere
func in_town(b: Node3D) -> bool: return Vector2(b.global_position.x - 180, b.global_position.z + 116).length() < 60
func lot(k: String, where := "") -> Array: return props.filter(func(b: RigidBody3D) -> bool: return b.get_meta("kind") == k and (where == "" or in_town(b) == (where == "town")))
func have(k: String, where := "") -> int: return lot(k, where).reduce(func(s: int, b: RigidBody3D) -> int: return s + (int(b.get_meta("n")) if k == "eggs" else 1), 0)
func spend(k: String, n: int, where := "") -> void:
	for b: RigidBody3D in lot(k, where):
		if n < 1: return
		var t := mini(n, b.get_meta("n") if k == "eggs" else 1); n -= t; count(b, int(b.get_meta("n")) - t if k == "eggs" else 0)
func holds(k: String) -> bool: return R.held and R.held.get_meta("kind", "") == k
func hand(k: String, n := 1) -> void: # straight into the arms, or at your feet when they are full
	var f: float = main.face; var b := item(k, Transform3D(Basis(Vector3.UP, f), main.hero.global_position + Vector3(sin(f) * .8, .8, cos(f) * .8)), n)
	if not R.held: R.lift(b)
func pile(k: String, n: int, at: Vector3) -> void: # rows of three, two deep, then a layer higher
	var s: Vector3 = ITEM[k].size
	for i in n:
		for j in 90:
			var p := Vector3(at.x + (j % 3) * (s.x + .06), 0, at.z + (j / 3 % 2) * (s.z + .06)); p.y = R.h(p.x, p.z) + s.y * .5 + .02 + (j / 6) * (s.y + .01)
			if props.all(func(b: RigidBody3D) -> bool: return b.global_position.distance_to(p) > s[s.min_axis_index()] * .85): item(k, Transform3D(Basis(), p)); break
var grab := 1.0; var from := Transform3D(); var firm := 0.0; var was := Vector3.ZERO; var easing: Array = [] # how far a thing has come up from where it lay; how firmly the hands are on it; things on their way down
const SIDE := {bucket = .07, fuel = -.02, eggs = .10} # carried in one hand beside the leg, and how far the hand is above the top
func spot_of(b: RigidBody3D) -> Vector3: # where its middle is while he holds it, seen from him
	var s := size_of(b); var k: String = b.get_meta("kind", ""); if SIDE.has(k): return Vector3(-.30, .85 - SIDE[k] - s.y * .5, .04)
	if s.y > .5: return Vector3(0, .84, .19 + minf(s.x, s.z) * .5) # a can, by its two handles
	return Vector3(0, minf(1.01 + s.y * .5, 1.24), .165 + minf(s.x, s.z) * .5)
func hips() -> Vector3: var m: Rig = main.man; return Vector3(m.sk.get_bone_pose_position(m.b.body).x, m.sk.get_bone_pose_position(m.b.body).y - 1.0 + main.walker.ups, 0) # what he carries goes up and down with him
func held_at(b: RigidBody3D) -> Transform3D: return Transform3D(Basis(Vector3.UP, main.face), main.hero.global_position) * Transform3D(Basis(Vector3.UP, across(b) if not SIDE.has(b.get_meta("kind", "")) else 0.0), spot_of(b) + hips())
func carry(b: RigidBody3D, dt := 1.0 / 60.0) -> void: # springs pull it to his chest
	if placing: b.global_transform = place_at; b.linear_velocity = Vector3.ZERO; b.angular_velocity = Vector3.ZERO; return
	grab = minf(1.0, grab + dt / .5); var T := held_at(b); var at := raised(T) if grab < 1.0 else T; var off := at.origin - b.global_position; var far := off.length()
	if grab < 1.0 or far > 2.0: b.global_transform = at; b.linear_velocity = main.hero.velocity; b.angular_velocity = Vector3.ZERO; b.collision_mask = 0; was = at.origin; return
	if far > .42: b.collision_mask = 0 # caught on something: it slips past rather than staying behind
	elif far < .12: b.collision_mask = 1
	var heavy := clampf(b.mass / 45.0, 0, 1); var hv := ((at.origin - was) / dt).limit_length(9.0); was = at.origin; b.linear_velocity = b.linear_velocity.lerp(hv + off * (lerpf(17.0, 12.0, heavy) + 130.0 * maxf(0.0, far - .05)), clampf(lerpf(.60, .42, heavy) + 4.0 * maxf(0.0, far - .05), 0, 1))
	var q := (at.basis.orthonormalized() * b.global_basis.orthonormalized().inverse()).get_rotation_quaternion(); if q.w < 0: q = -q
	var an := q.get_angle(); b.angular_velocity = b.angular_velocity.lerp(q.get_axis() * an * lerpf(16.0, 10.0, heavy) if an > .001 else Vector3.ZERO, .4)
func raised(T: Transform3D) -> Transform3D: # on its way up: it turns crosswise first and comes to him after, so long things miss his legs
	var a := from.orthonormalized(); var o := a.origin.lerp(T.origin, smoothstep(.22, .85, grab)); o.y = lerpf(a.origin.y, T.origin.y, smoothstep(.22, .9, grab))
	return Transform3D(Basis(a.basis.get_rotation_quaternion().slerp(T.basis.get_rotation_quaternion(), smoothstep(.10, .48, grab))), o)
func soon(b: RigidBody3D, dt: float) -> Transform3D:
	var t := b.global_transform; t.origin += b.linear_velocity * dt; var a := b.angular_velocity; if a.length() > .01: t.basis = Basis(a.normalized(), a.length() * dt) * t.basis
	return t # where Jolt will have moved it by the time the picture is drawn
func grips(b: RigidBody3D, dt: float) -> Dictionary: # where each palm lies on it, which way the fingers point and the palm faces
	var k: String = b.get_meta("kind", ""); var s := size_of(b); var c := spot_of(b); var wide := maxf(s.x, s.z) * .5; var deep := minf(s.x, s.z) * .5; var L: Array = []
	if SIDE.has(k): L = [[], [c + Vector3(0, s.y * .5 + SIDE[k], 0), Vector3(0, -1, 0), Vector3(1, 0, 0)]]
	elif s.y > .5: for h: float in [1.0, -1.0]: L.append([c + Vector3(h * s.x * .5, .17, -.02), Vector3(0, -.35, 1), Vector3(-h, 0, 0)])
	else: for h: float in [1.0, -1.0]: L.append([c + Vector3(h * minf(.27, wide - .06), -s.y * .5, -deep * .45), Vector3(-h * .30, 0, 1), Vector3(0, 1, 0)])
	var f := Transform3D(Basis(Vector3.UP, main.face), main.hero.global_position); var D := (soon(b, dt) if grab >= 1.0 and not placing else b.global_transform) * held_at(b).affine_inverse() * f * Transform3D(Basis(), hips())
	for h: Array in L: if h: h[0] = D * (h[0] as Vector3); h[1] = (D.basis * (h[1] as Vector3)).normalized(); h[2] = (D.basis * (h[2] as Vector3)).normalized()
	if dt > 0: firm = move_toward(firm, 0.0 if placing or not b.visible else 1.0, dt * 6.0)
	return {hands = L, w = firm * smoothstep(0.0, .35, grab), mass = b.mass * grab}
func stoop() -> float: # how deep he bends for what lies on the ground
	if grab >= 1.0 or not R.held: return 0.0
	return (1.0 - smoothstep(.30, 1.0, grab)) * smoothstep(0.0, .12, grab + .05) * clampf(1.05 - (from.origin.y - main.hero.global_position.y), 0, 1)
func settle(dt: float) -> void: # the picture of a thing he puts down glides there; the thing itself is already in place
	for e: Array in easing.duplicate():
		e[2] += dt / .28; if not is_instance_valid(e[0]) or e[2] >= 1.0:
			easing.erase(e); if is_instance_valid(e[0]): e[0].transform = e[3]
			continue
		var p: Node3D = e[0].get_parent(); e[0].global_transform = (e[1] as Transform3D).interpolate_with(p.global_transform * (e[3] as Transform3D), smoothstep(0.0, 1.0, e[2]))
func across(b: RigidBody3D) -> float: var s := size_of(b); return PI / 2 if s.z > s.x else 0.0 # long things lie across the arms
func size_of(b: RigidBody3D) -> Vector3: return (b.get_child(0) as CollisionShape3D).shape.size
func aim_place(b: RigidBody3D) -> void: # a spot in front, on the ground, on a stack or in the pickup's bed
	var y: float = main.cyaw; var o: Vector3 = main.hero.global_position + Vector3(sin(y), 0, cos(y)) * clampf(1.5 - main.pitch * 2.0, 1.1, 2.4); var sp := get_world_3d().direct_space_state; var ry := PhysicsRayQueryParameters3D.create(o + Vector3(0, 2.6, 0), o + Vector3(0, -2.5, 0), 0xffffffff, [main.hero.get_rid(), b.get_rid()]); var hit := sp.intersect_ray(ry)
	var s := size_of(b); var at: Vector3 = hit.position if hit else Vector3(o.x, R.h(o.x, o.z), o.z); var nrm: Vector3 = hit.normal if hit else Vector3.UP; 
	if at.y < R.h(o.x, o.z): at.y = R.h(o.x, o.z); nrm = Vector3.UP
	var bs := Basis(Vector3.UP, snappedf(y + turn * PI / 4 + across(b), PI / 12)); var ax := Vector3.UP.cross(nrm)
	if hit and (hit.collider == main.truck or bearer(hit.collider) == main.truck): # over the bed: square to it, and inside its walls
		var X: Transform3D = main.truck.global_transform; var w := s; var l := X.affine_inverse() * at; var ry_ := snappedf(y + turn * PI / 2 + across(b) - main.truck.global_rotation.y, PI / 2); var fl: AABB = FLOOR.truck; if s.x > fl.size.x or s.z > fl.size.x: ry_ = 0.0
		if absf(sin(ry_)) > .5: w = Vector3(s.z, s.y, s.x)
		l.x = clampf(l.x, fl.position.x + w.x / 2, fl.end.x - w.x / 2); l.z = clampf(l.z, fl.position.z + w.z / 2, fl.end.z - w.z / 2); ry.from = X * Vector3(l.x, 3.0, l.z); ry.to = X * Vector3(l.x, .3, l.z); hit = sp.intersect_ray(ry)
		if hit: at = hit.position; nrm = hit.normal; bs = X.basis.orthonormalized() * Basis(Vector3.UP, ry_); ax = Vector3.ZERO
	if nrm.y > .7 and ax.length() > .001: bs = Basis(ax.normalized(), Vector3.UP.angle_to(nrm)) * bs
	place_at = Transform3D(bs, at + nrm * (s.y * .5 + .012)); var q := PhysicsShapeQueryParameters3D.new(); q.shape = main.box(s * Vector3(.94, .80, .94)); q.transform = place_at.translated(nrm * .03); q.exclude = [main.hero.get_rid(), b.get_rid(), main.earth.get_rid()]; place_ok = nrm.y > .7 and sp.intersect_shape(q, 1).is_empty() and at.y - main.hero.global_position.y < 1.9
	(b.get_child(1) as GeometryInstance3D).material_overlay = aqua if place_ok else red
func set_down() -> void: # let go of it exactly where the ghost shows
	var b := R.held; var n: Node3D = b.get_child(1); easing.append([n, held_at(b) * n.transform, 0.0, n.transform]); main.walker.dip = maxf(main.walker.dip, .9); b.global_transform = place_at; R.drop(); b.linear_velocity = Vector3.ZERO; b.angular_velocity = Vector3.ZERO; R.snd("thud")
var stale := false
func hands(dt: float, act: Dictionary, pressed: bool) -> void: # tap to drop, hold to place
	var b := R.held
	if not b or not act.has("place"):
		if placing: unghost()
		pressed_for = 0.0; stale = pressed; return
	stale = stale and pressed
	if stale: return # still holding from the last job; let go first
	if pressed:
		pressed_for += dt
		if pressed_for > .22 and not act.has("tap"): placing = true; aim_place(b)
	elif pressed_for > 0:
		var was := placing; var ok := place_ok; unghost(); pressed_for = 0.0
		if not was and act.has("bed"): load_it()
		elif not was: R.drop()
		elif ok: set_down()
		else: R.say("No room there")
func unghost() -> void:
	placing = false
	if R.held: (R.held.get_child(1) as GeometryInstance3D).material_overlay = null

# ---- loads in the pickup and trailers: they rest loose, then hold still once settled; a tip or a crash shakes them free
const FLOOR := {truck = AABB(Vector3(-.79, .72, -2.53), Vector3(1.58, 1.0, 1.86)), boxtruck = AABB(Vector3(-1.05, 1.04, -3.50), Vector3(2.10, 1.85, 4.54))} # where goods stand, and how high they may be stacked
const BED := {truck = AABB(Vector3(-.95, .7, -2.6), Vector3(1.9, 1.7, 2.3)), boxtruck = AABB(Vector3(-1.12, .95, -3.7), Vector3(2.24, 2.2, 4.9)), stocktrailer = AABB(Vector3(-1.1, .5, -2.1), Vector3(2.2, 2.4, 4.2)), trailer = AABB(Vector3(-1.25, 1.0, -2.7), Vector3(2.5, 2.4, 5.4))}
func ride(dt: float) -> void:
	for b: RigidBody3D in props + main.bales:
		if not is_instance_valid(b) or b == R.held: continue
		if b.has_meta("on"):
			var v: Vehicle = b.get_meta("on")
			if v.global_basis.y.y < .80 or v.linear_velocity.distance_to(b.get_meta("lv", v.linear_velocity)) > 5.0 * dt * 60.0 / 10.0 + 2.2: var lv := v.linear_velocity; untie(b); b.linear_velocity = lv + Vector3(0, .8, 0)
			else: b.set_meta("lv", v.linear_velocity)
			continue
		if b.freeze or b.sleeping: continue
		var age: float = b.get_meta("age", 0.0) + dt; b.set_meta("age", age); var calm_ := b.linear_velocity.length() < (.12 if age < 5.0 else .4) and b.angular_velocity.length() < (.3 if age < 5.0 else 1.2); # a heap that only trembles counts as settled
		b.set_meta("still", b.get_meta("still", 0.0) + dt if calm_ else maxf(0.0, b.get_meta("still", 0.0) - dt * 2.0))
		if b.global_position.y < R.h(b.global_position.x, b.global_position.z) - .8: b.global_position.y = R.h(b.global_position.x, b.global_position.z) + .6; b.linear_velocity = Vector3.ZERO # it slipped under the ground
		if b.get_meta("still") > .8:
			if b.has_meta("kind") and not onbed(b): b.freeze = true; b.set_meta("doze", 1) # settled: it costs nothing until something disturbs it
			else: b.sleeping = true
			continue
		for v: Vehicle in main.fleet:
			if not BED.has(v.kind) or b.global_position.distance_squared_to(v.global_position) > 20 and not (v.kind == "boxtruck" and BED.boxtruck.has_point(v.to_local(b.global_position))): continue
			var calm: bool = BED[v.kind].has_point(v.to_local(b.global_position)) and b.linear_velocity.distance_to(v.linear_velocity) < .35 and v.linear_velocity.length() < 3.0; b.set_meta("calm", b.get_meta("calm", 0.0) + dt if calm else 0.0)
			if b.get_meta("calm") > .35: tie(b, v) # sooner than the half second after which a still body falls asleep
			break
	if Engine.get_physics_frames() % 6: return
	for v: Vehicle in main.fleet: if v.linear_velocity.length() > .25: rouse(v.global_position, 6.0)
func onbed(b: RigidBody3D) -> bool: return main.fleet.any(func(v: Vehicle) -> bool: return BED.has(v.kind) and BED[v.kind].has_point(v.to_local(b.global_position)))
func rouse(p: Vector3, r: float) -> void: # whatever lies settled near here may move again
	for b: RigidBody3D in props: if b.has_meta("doze") and b.global_position.distance_to(p) < r: b.remove_meta("doze"); b.set_meta("still", 0.0); b.set_meta("age", 0.0); b.freeze = false; b.sleeping = false
func tie(b: RigidBody3D, v: Vehicle) -> void: b.freeze = true; b.collision_layer = 2; b.collision_mask = 0; b.reparent(v); b.set_meta("on", v); b.set_meta("lv", v.linear_velocity); b.set_meta("calm", 0.0); v.cargo += b.mass; v.weigh()
func untie(b: RigidBody3D) -> void:
	if not b.has_meta("on"): return
	var v: Vehicle = b.get_meta("on"); var q := space_of(b, v); b.remove_meta("on"); b.reparent(self if b.has_meta("kind") else main); v.cargo = maxf(0, v.cargo - b.mass); v.weigh(); b.freeze = false; b.collision_layer = 1; b.collision_mask = 3; b.linear_velocity = v.linear_velocity; b.reset_physics_interpolation()
	for o: RigidBody3D in props + main.bales: if bearer(o) == v: var z := space_of(o, v); if z.get_center().y > q.get_center().y + .04 and Rect2(z.position.x, z.position.z, z.size.x, z.size.z).intersects(Rect2(q.position.x, q.position.z, q.size.x, q.size.z)): untie(o) # what stood on it drops

func bearer(b: Node) -> Vehicle: return b.get_meta("on") if b.has_meta("on") else null # what it rides on
func space_of(b: RigidBody3D, v: Vehicle) -> AABB: var s := size_of(b); return v.global_transform.affine_inverse() * b.global_transform * AABB(-s / 2, s)
func lorry(p: Variant = null) -> Vehicle: # the pickup or the box truck, whichever is nearer to you or to a place
	var best: Vehicle = main.truck; var o: Vector3 = main.focus() if p == null else p
	for v: Vehicle in main.fleet: if FLOOR.has(v.kind) and Vector2(v.global_position.x - o.x, v.global_position.z - o.z).length() < Vector2(best.global_position.x - o.x, best.global_position.z - o.z).length(): best = v
	return best
func on_truck(v: Vehicle = lorry()) -> Array: return (props + main.bales).filter(func(b: RigidBody3D) -> bool: return b != R.held and (bearer(b) == v or not b.has_meta("on") and b.global_position.distance_squared_to(v.global_position) < 26 and BED[v.kind].has_point(v.to_local(b.global_position))))
func taken(v: Vehicle = lorry()) -> Array: return on_truck(v).map(space_of.bind(v)) + (R.stalls() if v == main.truck else [])
func last_in(v: Vehicle) -> RigidBody3D: # the thing nearest the door, off the top of its stack
	var best: RigidBody3D = null; var s := 1e9
	for b: RigidBody3D in on_truck(v): var q := space_of(b, v); var t := q.position.z - q.end.y * .5; if t < s: s = t; best = b
	return best
func gap(s: Vector3, B: Array, kind := "truck") -> Variant: # the lowest free place in the bed, front first; null when full
	var best: Variant = null; var score := 1e9; var fl: AABB = FLOOR[kind]; var st := .1 if kind == "truck" else .21
	for yaw: float in [0.0, PI / 2]:
		var w := s if yaw == 0.0 else Vector3(s.z, s.y, s.x); if w.x > fl.size.x or w.z > fl.size.z: continue
		var nx := maxi(1, ceili((fl.size.x - w.x) / st)); var nz := maxi(1, ceili((fl.size.z - w.z) / st))
		for ix in nx + 1:
			for iz in nz + 1:
				var x := lerpf(fl.position.x + w.x / 2, fl.end.x - w.x / 2, ix / float(nx)); var z := lerpf(fl.end.z - w.z / 2, fl.position.z + w.z / 2, iz / float(nz)); var r := Rect2(x - w.x / 2 + .012, z - w.z / 2 + .012, w.x - .024, w.z - .024); var y := fl.position.y
				for b: AABB in B: if r.intersects(Rect2(b.position.x, b.position.z, b.size.x, b.size.z)): y = maxf(y, b.end.y)
				if y + w.y > fl.end.y or y * 10.0 - z + (x + .8) * .2 >= score: continue
				if y > fl.position.y + .03: # it has to rest on something
					var under := 0.0; for b: AABB in B: if absf(b.end.y - y) < .03: under += r.intersection(Rect2(b.position.x, b.position.z, b.size.x, b.size.z)).get_area()
					if under < r.get_area() * .6: continue
				score = y * 10.0 - z + (x + .8) * .2; best = Transform3D(Basis(Vector3.UP, yaw), Vector3(x, y + w.y / 2 + .004, z))
	return best
var fits := {}
func space(k: String, v: Vehicle = lorry()) -> int: # how many more of these fit; asked every frame, so the answer is kept until the load changes
	var B := taken(v); var id := hash([k, v.kind, B]); if fits.has(id): return fits[id]
	var s: Vector3 = ITEM[k].size; var n := 0
	while n < (12 if v == main.truck else 40):
		var x: Variant = gap(s, B, v.kind)
		if x == null: break
		B.append((x as Transform3D) * AABB(-s / 2, s)); n += 1
	if fits.size() > 60: fits.clear()
	fits[id] = n; return n
func stow(b: RigidBody3D, v: Vehicle = lorry()) -> bool: # aboard, in the first free place
	var x: Variant = gap(size_of(b), taken(v), v.kind); if x == null: return false
	b.global_transform = v.global_transform * (x as Transform3D); tie(b, v); b.reset_physics_interpolation(); return true
func load_it() -> void:
	var b := R.held; R.held = null; b.visible = true
	if stow(b): R.snd("thud")
	else: R.held = b; R.say("No room left in the %s" % ("bed" if lorry() == main.truck else "box"))
func sold(k := "planks") -> void: var v := lorry(R.STORE); var b := item(k, v.global_transform * Transform3D(Basis(), Vector3(0, 2.4, -1.6))); stow(b, v)
func at_bed() -> bool:
	var v := lorry(); if v.kind == "boxtruck": var q: Vector3 = v.to_local(main.hero.global_position); return absf(v.speed) < .5 and absf(q.x) < 1.5 and q.z < -3.4 and q.z > -5.6 and absf(q.y) < 1.5
	var o: Vector3 = main.truck.to_local(main.hero.global_position); return absf(main.truck.speed) < .5 and o.z < -.3 and o.distance_to(Vector3(clampf(o.x, -.95, .95), o.y, clampf(o.z, -2.62, -.6))) < 1.3 and absf(o.y) < 2.0

# ---- trees
func tree() -> Dictionary: # the trunk in front of you
	var p: Vector3 = main.hero.global_position; var best := {}; var bd := 2.1
	for w: Dictionary in main.woods:
		if w.has("cut") or not w.has("body"): continue
		var d = Vector2(w.x.origin.x - p.x, w.x.origin.z - p.z).length() - .28 * w.x.basis.get_scale().x
		if d < bd and R.ahead(w.x.origin) > .3: bd = d; best = w
	return best
func chop(w: Dictionary) -> void:
	w.hits = w.get("hits", 0) + 1; R.snd("thud"); burst(w.x.origin + Vector3(0, .9, 0) + (main.hero.global_position - w.x.origin).normalized() * .3); w.near.rotation.z = .006 * (1 if w.hits % 2 else -1)
	if w.hits >= 5: fell(w)
func burst(p: Vector3) -> void: chips.global_position = p; chips.amount_ratio = 1.0; chips.restart(); chips.emitting = true; get_tree().create_timer(.35).timeout.connect(func() -> void: chips.emitting = false)
func fell(w: Dictionary) -> void: # it leans away from you, gathers speed and comes down
	var d: Vector3 = w.x.origin - main.hero.global_position; d.y = 0; d = d.normalized(); falls.append({w = w, a = .02, v = .10, axis = Vector3.UP.cross(d), dir = d}); hide_tree(w); w.near.visible = true; stump(w); R.S.cut.append([w.n, w.i]); R.snd("crack")
func hide_tree(w: Dictionary) -> void:
	w.cut = 1; w.mm.set_instance_transform(w.mi, Transform3D(Basis().scaled(Vector3.ONE * .0001), Vector3(0, -200, 0))); w.near.visible = false; w.near.remove_from_group("near")
	if is_instance_valid(w.get("body")): w.body.queue_free()
func stump(w: Dictionary) -> void:
	var s: float = w.x.basis.get_scale().x; var c := CylinderMesh.new(); c.top_radius = .24 * s; c.bottom_radius = .32 * s; c.height = .42; c.radial_segments = 14; c.cap_top = false; var m := part(self, c, main.M.bark, w.x.origin + Vector3(0, .22, 0)); var e := CylinderMesh.new(); e.top_radius = .24 * s; e.bottom_radius = .24 * s; e.height = .01; part(m, e, main.M.endgrain, Vector3(0, .21, 0))
func topple(dt: float) -> void:
	for f: Dictionary in falls.duplicate():
		var w: Dictionary = f.w; f.v += 1.55 * sin(f.a + .03) * dt; f.a += f.v * dt; var land: float = PI / 2 - .10 - .0; w.near.transform = Transform3D(Basis(f.axis, minf(f.a, land)) * w.x.basis, w.x.origin + Vector3(0, .35, 0))
		if f.a < land: continue
		falls.erase(f); R.snd("thud"); var tall: float = w.near.mesh.get_aabb().size.y * w.x.basis.get_scale().y; var n := clampi(roundi(tall * .5 / 2.5), 2, 4)
		for i in n: var q: Vector3 = w.x.origin + f.dir * (1.7 + i * 2.5); burst(q); item("log", Transform3D(Basis(Vector3.UP, atan2(f.dir.x, f.dir.z)), Vector3(q.x, R.h(q.x, q.z) + .45, q.z))).linear_velocity = Vector3(0, -.5, 0)
		w.near.visible = false; R.say("%d logs. The saw is by the hay stack" % n)

# ---- the saw bench
func bench() -> void:
	var at := R.at3(SAW.x, SAW.z); var b := Node3D.new(); b.position = at; add_child(b); var P := [[Vector3(1.0, .07, 2.6), Vector3(0, .84, 0)]]
	for x: float in [-.42, .42]: for z: float in [-1.15, 0, 1.15]: P.append([Vector3(.09, .82, .09), Vector3(x, .41, z)])
	for z: float in [-1.15, 1.15]: P.append([Vector3(.9, .1, .05), Vector3(0, .30, z)])
	P.append([Vector3(.05, .09, 2.2), Vector3(-.24, .92, 0)]); part(b, boxes(P, Color(.62, .46, .31)), main.M.timber); part(b, boxes([[Vector3(.36, .40, .5), Vector3(.12, .50, 0)]], Color(.36, .10, .08)), main.M.paint); blade = Node3D.new(); blade.position = Vector3(.10, .84, 0); b.add_child(blade)
	var c := CylinderMesh.new(); c.top_radius = .27; c.bottom_radius = .27; c.height = .006; c.radial_segments = 28; part(blade, c, main.M.screw).rotation.z = PI / 2; main.fixed(main.box(Vector3(1.0, .9, 2.6)), Transform3D(Basis(), at + Vector3(0, .45, 0)))
func saw_log() -> void: var b := R.held; gone(b); item("planks", Transform3D(Basis(), R.at3(SAW.x, SAW.z) + Vector3(-1.15, .5, 0))); R.say("Six planks")

# ---- plank buildings. A site is one grid; pieces are keyed by kind, cell, storey and side
func level(l: int) -> float: return F0 + l * H
func shape(k: String) -> Array: # boards, in the order they go up
	var P := []; var t := .045
	match k:
		"base":
			for x: float in [-1.42, 0, 1.42]: for z: float in [-1.42, 1.42]: P.append([Vector3(.16, 1.5, .16), Vector3(x, -.80, z)])
			for z: float in [-1.42, 0, 1.42]: P.append([Vector3(2.98, .17, .07), Vector3(0, -.13, z)])
			for i in 14: P.append([Vector3(.208, t, 3.0), Vector3(-1.393 + i * .2143, -t * .5, 0)])
		"floor":
			for z: float in [-1.40, -.7, 0, .7, 1.40]: P.append([Vector3(2.98, .17, .06), Vector3(0, -.13, z)])
			for i in 14: P.append([Vector3(.208, t, 3.0), Vector3(-1.393 + i * .2143, -t * .5, 0)])
		"wall", "door", "window":
			for y: float in [.05, H - .05]: if k != "door" or y > 1: P.append([Vector3(3.0, .09, .10), Vector3(0, y, 0)])
			for x: float in [-1.45, 1.45] + ([-.62, .62] if k != "wall" else [0.0]): P.append([Vector3(.09, H, .10), Vector3(x, H * .5, 0)])
			if k == "window": for y: float in [.92, 2.06]: P.append([Vector3(1.24, .09, .12), Vector3(0, y, 0)])
			for i in 14:
				var x := -1.393 + i * .2143; var gap: bool = k != "wall" and absf(x) < .60
				if not gap: P.append([Vector3(.208, H, .03), Vector3(x, H * .5, .064)])
				elif k == "door": P.append([Vector3(.208, H - 2.12, .03), Vector3(x, H - (H - 2.12) * .5, .064)])
				else: P.append([Vector3(.208, .90, .03), Vector3(x, .45, .064)]); P.append([Vector3(.208, H - 2.10, .03), Vector3(x, H - (H - 2.10) * .5, .064)])
		"roof":
			var a := atan(.58); var b := Basis(Vector3.RIGHT, -a); var ln := G / cos(a); for x: float in [-1.40, 0, 1.40]: P.append([Vector3(.06, .14, ln), Vector3(x, .78, 0), b])
			for i in 9: P.append([Vector3(3.16, .03, .42), b * Vector3(0, .10 + (i % 2) * .004, -ln * .5 + .10 + i * (ln - .10) / 8.6) + Vector3(0, .87, 0), b * Basis(Vector3.RIGHT, .05)])
		"gable": for i in 14: var x := -1.393 + i * .2143; var hh := maxf(.05, (x + 1.5) * .58); P.append([Vector3(.208, hh, .03), Vector3(x, hh * .5, .064)])
		"stairs":
			for s: float in [-.55, .55]: P.append([Vector3(.05, .24, 4.0), Vector3(s, H * .5 - .12, 0), Basis(Vector3.RIGHT, -atan(H / G))])
			for i in 12: P.append([Vector3(1.1, .04, .27), Vector3(0, (i + 1) * H / 12.0 - .02, -1.375 + i * .25)])
		"rail":
			for x: float in [-1.44, 0, 1.44]: P.append([Vector3(.09, 1.0, .09), Vector3(x, .5, 0)])
			for y: float in [.45, .96]: P.append([Vector3(3.0, .10, .05), Vector3(0, y, .05)])
	return P
func solid(k: String) -> Array: # simple shapes to stand on and bump into
	match k:
		"base": return [[Vector3(3, .5, 3), Vector3(0, -.25, 0)]]
		"floor": return [[Vector3(3, .2, 3), Vector3(0, -.1, 0)]]
		"wall": return [[Vector3(3, H, .16), Vector3(0, H * .5, .02)]]
		"window": return [[Vector3(3, 1.0, .16), Vector3(0, .5, .02)], [Vector3(.9, H, .16), Vector3(-1.05, H * .5, .02)], [Vector3(.9, H, .16), Vector3(1.05, H * .5, .02)], [Vector3(3, .6, .16), Vector3(0, H - .3, .02)]]
		"door": return [[Vector3(.9, H, .16), Vector3(-1.05, H * .5, .02)], [Vector3(.9, H, .16), Vector3(1.05, H * .5, .02)], [Vector3(3, .55, .16), Vector3(0, H - .28, .02)]]
		"roof": return [[Vector3(3.1, .14, G / cos(atan(.58))), Vector3(0, .90, 0), Basis(Vector3.RIGHT, -atan(.58))]]
		"stairs": return [[Vector3(1.1, .16, 4.05), Vector3(0, H * .5 - .06, 0), Basis(Vector3.RIGHT, -atan(H / G))]]
		"rail": return [[Vector3(3, 1.0, .12), Vector3(0, .5, .03)]]
	return []
func pose(k: String, i: int, j: int, l: int, d: int) -> Transform3D: # d: side of the cell for walls, facing for the rest
	if PIECE[k].has("edge"): var e: int = d % 2; return Transform3D(Basis(Vector3.UP, (PI / 2 if e == 0 else 0.0) + (PI if d > 1 else 0.0)), Vector3((i + (.5 if e == 0 else 0.0)) * G, level(l), (j + (0.0 if e == 0 else .5)) * G))
	return Transform3D(Basis(Vector3.UP, d * PI / 2), Vector3(i * G, level(l), j * G))
func key(k: String, i: int, j: int, l: int, d: int) -> String: var e = PIECE[k].has("edge"); return "%s:%d:%d:%d:%d" % ["e" if e else ("f" if k in ["base", "floor"] else k), i, j, l, d % 2 if e else 0]
func has_floor(s: Dictionary, i: int, j: int, l: int) -> bool: return s.p.has("f:%d:%d:%d:0" % [i, j, l])
func stands(s: Dictionary, k: String, i: int, j: int, l: int, d: int) -> bool: # is there something under it
	if k == "base": return l == 0
	if k == "gable": return s.p.has(key("wall", i, j, l - 1, d))
	if PIECE[k].has("edge"): return has_floor(s, i, j, l) or (has_floor(s, i + 1, j, l) if d % 2 == 0 else has_floor(s, i, j + 1, l))
	if k == "stairs": return has_floor(s, i, j, l) and not has_floor(s, i, j, l + 1)
	if l < 1: return false
	for q: Array in [[i, j, 0], [i - 1, j, 0], [i, j, 1], [i, j - 1, 1]]: if s.p.has(key("wall", q[0], q[1], l - 1, q[2])): return true
	if k == "floor": for q: Array in [[i + 1, j], [i - 1, j], [i, j + 1], [i, j - 1]]: if has_floor(s, q[0], q[1], l): return true
	if k == "roof": for q: Array in [[i + 1, j], [i - 1, j], [i, j + 1], [i, j - 1]]: if s.p.has("roof:%d:%d:%d:0" % [q[0], q[1], l]) and s.p["roof:%d:%d:%d:0" % [q[0], q[1], l]].k == "roof": return true
	return false
func site(x: Transform3D) -> Dictionary: var n := Node3D.new(); n.transform = x; add_child(n); var s := {node = n, p = {}}; sites.append(s); return s
func put(s: Dictionary, k: String, i: int, j: int, l: int, d: int, n := 0) -> Dictionary:
	var g := Node3D.new(); g.transform = pose(k, i, j, l, d); s.node.add_child(g); var q := {k = k, i = i, j = j, l = l, d = d, n = n, node = g, wood = part(g, null, main.M.timber), air = part(g, null, aqua), s = s}; q.air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.wood.visibility_range_end = 220.0; s.p[key(k, i, j, l, d)] = q; dress(q); return q
func dress(q: Dictionary) -> void: # solid boards for the planks used so far, a pale outline for the rest
	var P := shape(q.k); var m: int = PIECE[q.k].n; var c = P.size() * q.n / m; var kind := posmod(q.i * 3 + q.j * 5 + q.l * 7 + q.d, 4); var id := "%s/%d/%d/%s" % [q.k, c, kind, fine]; var seed_ := hash(q.k) % 9973 * 4 + kind + 1
	if not meshes.has(id): var hue := Color(.40, .31, .25) if q.k == "roof" else Color(.80, .55, .33); meshes[id] = [boxes(P.slice(0, c), hue, seed_), boxes(P.slice(c))]
	if q.n >= m or q.s.has("trim"): trim.call_deferred(q.s)
	q.wood.mesh = meshes[id][0]; q.air.mesh = meshes[id][1]; q.air.visible = q.n < m
	if q.n >= m and not q.has("body"):
		var b := StaticBody3D.new(); for z: Array in solid(q.k): var cs := CollisionShape3D.new(); cs.shape = main.box(z[0]); cs.transform = Transform3D(z[2] if z.size() > 2 else Basis(), z[1]); b.add_child(cs)
		q.node.add_child(b); q.body = b; if q.k == "door": hang(q)
func hang(q: Dictionary) -> void: # a plank door on its hinges
	var l := AnimatableBody3D.new(); l.sync_to_physics = false; l.position = Vector3(-.575, 0, .02); var P := []; for i in 5: P.append([Vector3(.222, 2.06, .035), Vector3(.117 + i * .23, 1.05, 0)])
	for y: float in [.45, 1.65]: P.append([Vector3(1.10, .12, .03), Vector3(.575, y, .03)])
	P.append([Vector3(.09, .05, .06), Vector3(1.06, 1.05, -.05)]); part(l, boxes(P, Color(.62, .40, .25)), main.M.timber); var cs := CollisionShape3D.new(); cs.shape = main.box(Vector3(1.15, 2.06, .06)); cs.position = Vector3(.575, 1.05, 0); l.add_child(cs); q.node.add_child(l); q.leaf = l
func swing_(q: Dictionary) -> void: q.open = not q.get("open", false); var tw := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_SINE); tw.tween_property(q.leaf, "rotation:y", 1.75 if q.open else 0.0, .45); R.snd("thud")

# ---- the ranch's own buildings, bought as hardware and drawings: they stand as a frame until the planks are nailed on
const FRAME := {fence = 2, bunk = 6, shelter = 24, coop = 12, hoghut = 18}
var works: Array = []
func work(a: Array) -> void: # a: kind, x, z, turn, planks used
	var n := Node3D.new(); n.transform = Transform3D(Basis(Vector3.UP, a[3]), R.at3(a[1], a[2])); add_child(n); var g: MeshInstance3D = main.inst(a[0]); g.material_override = aqua; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(g)
	var w := {a = a, node = n, wood = part(n, null, main.M.timber), bb = main.mesh(a[0]).get_aabb()}; works.append(w); studs(w)
func studs(w: Dictionary) -> void: # uprights around the edge first, then rails between them
	var n: int = FRAME[w.a[0]]; var bb: AABB = w.bb; var hh := minf(bb.size.y * .92, 2.6); var up := int(n * .6) if n > 2 else 0; var P := []; var c := bb.get_center(); var X := bb.size.x * .5 - .1; var Z := bb.size.z * .5 - .1
	for i in int(w.a[4]):
		if i < up:
			var t := fposmod((i + .5) / up * 4.0, 4.0); var s := int(t); var f := (t - s) * 2.0 - 1.0; P.append([Vector3(.09, hh, .09), Vector3(c.x, hh * .5, c.z) + [Vector3(X * f, 0, Z), Vector3(X, 0, -Z * f), Vector3(-X * f, 0, -Z), Vector3(-X, 0, Z * f)][s]])
		else: var j := i - up; var s := j % 4; var y := hh * (1.0 - .32 * (j / 4)) - .06; P.append([Vector3(X * 2, .12, .05), Vector3(c.x, y if n > 2 else .5 + .5 * j, c.z + (0.0 if n == 2 else (Z if s == 0 else -Z)))] if s % 2 == 0 or n == 2 else [Vector3(.05, .12, Z * 2), Vector3(c.x + (X if s == 1 else -X), y, c.z)])
	w.wood.mesh = boxes(P, Color(.80, .55, .33))
func near_work(r := 1.9) -> Dictionary:
	var best := {}; var bd := r
	for w: Dictionary in works: var o: Vector3 = w.node.global_transform.affine_inverse() * main.hero.global_position; var lo: Vector3 = w.bb.position; var hi: Vector3 = w.bb.end; var d := Vector2(o.x - clampf(o.x, lo.x, hi.x), o.z - clampf(o.z, lo.z, hi.z)).length(); if d < bd: bd = d; best = w; best.inside = d < .32
	return best
func nail_work(w: Dictionary) -> void:
	w.a[4] = int(w.a[4]) + 1; if R.held: count(R.held, R.held.get_meta("n") - 1)
	R.snd("thud"); studs(w); if w.a[4] < FRAME[w.a[0]]: return
	var a: Array = w.a; works.erase(w); w.node.queue_free(); R.S.frames.erase(a); R.S.built.append([a[0], a[1], a[2], a[3]]); R.construct(a[0], a[1], a[2], a[3]); burst(R.at3(a[1], a[2]) + Vector3(0, 1, 0)); R.snd("chime"); R.say(R.BUILD.filter(func(b: Array) -> bool: return b[0] == a[0])[0][1] + " finished"); R.save_game()
func scrap(w: Dictionary) -> void: # changed your mind: planks and money back
	works.erase(w); w.node.queue_free(); R.S.frames.erase(w.a); var n: int = w.a[4]; var i := 0
	while n > 0: item("planks", Transform3D(Basis(), main.hero.global_position + Vector3(sin(main.face), .6 + i * .2, cos(main.face)) * 1.1), mini(6, n)); n -= 6; i += 1
	R.pay(R.BUILD.filter(func(b: Array) -> bool: return b[0] == w.a[0])[0][2])
func aim_piece() -> void: # where the chosen piece would go
	var p: Vector3 = main.hero.global_position; var f := Vector3(sin(main.cyaw), 0, cos(main.cyaw)); var t := p + f * (3.2 if pick == "base" else 2.0); spot = {}; var bd := G * 1.6
	for s: Dictionary in sites:
		var o: Vector3 = s.node.to_local(t); var here: Vector3 = s.node.to_local(p); var l := maxi(0, roundi((here.y - F0) / H)); var up: bool = main.pitch > .22
		if pick in ["floor", "roof", "gable"]: l += 1
		elif up and pick != "stairs": l += 1
		if pick == "base": l = 0
		for i in range(roundi(o.x / G) - 1, roundi(o.x / G) + 2):
			for j in range(roundi(o.z / G) - 1, roundi(o.z / G) + 2):
				for d in (2 if PIECE[pick].has("edge") else 1):
					var dd := d + (turn % 2) * 2 if PIECE[pick].has("edge") else turn % 4; var x := pose(pick, i, j, l, dd); var q := Vector2(x.origin.x - o.x, x.origin.z - o.z).length()
					if q >= bd or s.p.has(key(pick, i, j, l, dd)) or not stands(s, pick, i, j, l, dd): continue
					if pick == "base" and not (has_floor(s, i + 1, j, 0) or has_floor(s, i - 1, j, 0) or has_floor(s, i, j + 1, 0) or has_floor(s, i, j - 1, 0)): continue
					bd = q; spot = {s = s, i = i, j = j, l = l, d = dd, x = s.node.global_transform * x}
	if spot.is_empty() and pick == "base":
		var y: float = snappedf(main.cyaw, PI / 12) + (turn % 6) * PI / 12; var c := Vector3(snappedf(t.x + f.x, .25), 0, snappedf(t.z + f.z, .25)); var top := -1e9
		for e: Array in [[0, 0], [1, 1], [1, -1], [-1, 1], [-1, -1]]: var w := c + Basis(Vector3.UP, y) * Vector3(e[0] * 1.5, 0, e[1] * 1.5); top = maxf(top, R.h(w.x, w.z))
		c.y = top - .12; spot = {fresh = Transform3D(Basis(Vector3.UP, y), c), i = 0, j = 0, l = 0, d = 0, x = Transform3D(Basis(Vector3.UP, y), c) * pose("base", 0, 0, 0, 0)}
	if spot: spot.ok = clear_of(spot.x)
	ghost.visible = not spot.is_empty()
	if spot: ghost.mesh = whole(pick); ghost.global_transform = spot.x; ghost.material_override = aqua if spot.ok else red
func whole(k: String) -> Mesh:
	if not meshes.has(k): meshes[k] = boxes(shape(k))
	return meshes[k]
func clear_of(x: Transform3D) -> bool:
	if pick != "base": return true
	var o := x.origin; if Farm.F.has_point(Vector2(o.x, o.z)): return false
	for e: Array in [[1, 1], [1, -1], [-1, 1], [-1, -1]]:
		var w := x * Vector3(e[0] * 1.5, 0, e[1] * 1.5); var g := R.h(w.x, w.z)
		if g > w.y or g < w.y - 1.5: return false
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = main.box(Vector3(2.7, 1.4, 2.7)); q.transform = x.translated(Vector3(0, .95, 0)); q.exclude = [main.hero.get_rid()]; return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
func lay_out() -> void: # mark a piece out; planks make it real
	if spot.is_empty() or not spot.ok: R.say("It has to stand on something, with nothing in the way"); return
	put(spot.s if spot.has("s") else site(spot.fresh), pick, spot.i, spot.j, spot.l, spot.d); R.snd("chime")
func near_piece(want: Callable, r := 2.1) -> Dictionary:
	var p: Vector3 = main.hero.global_position + Vector3(sin(main.face), 0, cos(main.face)) * 1.1 + Vector3(0, 1.2 + clampf(main.pitch, -.3, .6) * 2.5, 0); var best := {}; var bd := r
	for s: Dictionary in sites:
		if s.node.global_position.distance_to(p) > 60: continue
		for q: Dictionary in s.p.values():
			if not want.call(q): continue
			var wide: bool = not PIECE[q.k].has("edge"); var o: Vector3 = q.node.global_transform.affine_inverse() * p; var lo := Vector3(-1.5, 0 if q.k != "base" else -.3, -1.5 if wide else -.1); var hi := Vector3(1.5, {"base": .6, "floor": .2, "roof": 1.7, "gable": 1.6, "rail": 1.0}.get(q.k, H), 1.5 if wide else .1); var d := o.distance_to(o.clamp(lo, hi))
			if d < bd: bd = d; best = q
	return best
func nail(q: Dictionary) -> void:
	q.n += 1; dress(q); count(R.held, R.held.get_meta("n") - 1); R.snd("thud")
	if q.n >= PIECE[q.k].n: R.snd("chime"); R.say(PIECE[q.k].name + " finished")
func loose(q: Dictionary) -> bool: # may it come down, or does something stand on it
	var s: Dictionary = q.s; var id := key(q.k, q.i, q.j, q.l, q.d); s.p.erase(id); var ok := true
	for o: Dictionary in s.p.values(): if o.k != "base" and not stands(s, o.k, o.i, o.j, o.l, o.d) and not (o.k == "stairs"): ok = false; break
	s.p[id] = q; return ok
func wreck(q: Dictionary) -> void:
	if not loose(q): R.say("Take down what stands on it first"); return
	q.s.p.erase(key(q.k, q.i, q.j, q.l, q.d)); var at: Vector3 = q.node.global_position; q.node.queue_free(); burst(at + Vector3(0, 1, 0)); R.snd("crack")
	if q.n > 0: item("planks", Transform3D(q.node.global_basis.orthonormalized(), main.hero.global_position + Vector3(sin(main.face), .8, cos(main.face)) * 1.0), q.n)
	if q.s.p.is_empty(): q.s.node.queue_free(); sites.erase(q.s)
	else: trim(q.s)

# ---- what the hands can do now, asked by the ranch before its own chores
func action() -> Dictionary:
	var b := R.held; mark({})
	if b and b.has_meta("kind"):
		if b.get_meta("kind") == "log" and R.near(SAW, 2.9): return R.a("Hold to saw the log", saw_log, 2.6)
		if b.get_meta("kind") == "fuel": var u := R.fuel.can(b); if u: return u
		var q := near_piece(func(o: Dictionary) -> bool: return o.n < PIECE[o.k].n) if b.get_meta("kind") == "planks" else {}
		var w_ := near_work() if b.get_meta("kind") == "planks" else {}
		if w_ and w_.inside and w_.a[0] in ["coop", "hoghut", "bunk"]: return R.a("Step outside the frame to nail", R.none)
		if w_: return R.a("Hold to nail planks, %d of %d" % [w_.a[4], FRAME[w_.a[0]]], nail_work.bind(w_), .45).merged({again = 1})
		if q: return R.a("Hold to nail planks, %s %d of %d" % [PIECE[q.k].name.to_lower(), q.n, PIECE[q.k].n], nail.bind(q), .45).merged({again = 1})
	if b and at_bed() and lorry().kind == "boxtruck": return R.a("Load it in the box truck", R.none).merged({place = 1, bed = 1, tap = 1})
	if b: return R.a("Load it on the pickup. Hold to place", R.none).merged({place = 1, bed = 1}) if at_bed() else R.a("Drop. Hold to place", R.none).merged({place = 1})
	var w := tree() if tool == 1 else {}
	if w: return R.a("Hold to chop", chop.bind(w), .62).merged({again = 1})
	if tool == 2 and spot: return R.a("Mark out: %s, %d planks" % [PIECE[pick].name.to_lower(), PIECE[pick].n], lay_out)
	if tool == 4: var p := brushwork(); if p: return p
	var t := near_piece(func(_o: Dictionary) -> bool: return true) if tool == 3 else {}
	if t: mark(t); return R.a("Hold to take down the %s" % PIECE[t.k].name.to_lower(), wreck.bind(t), 1.1)
	if tool == 3: var w2 := near_work(); if w2: return R.a("Hold to take down the frame", scrap.bind(w2), 1.1)
	if tool == 0: var dr := near_piece(func(o: Dictionary) -> bool: return o.has("leaf"), .8); if dr: return R.a("Close the door" if dr.get("open", false) else "Open the door", swing_.bind(dr))
	if tool == 0 and at_bed() and lorry().kind == "boxtruck": var g := last_in(lorry()); if g: return R.a(label(g).replace("Pick up", "Take out") if g.has_meta("kind") else "Take out a bale", take.bind(g)).merged({node = g.get_child(1)})
	var r := reach()
	if r: return R.a(label(r), take.bind(r)).merged({node = r.get_child(1)})
	return {}
func take(b: RigidBody3D) -> void: untie(b); rouse(b.global_position, 2.8); R.lift(b)
var marked := {}
func mark(q: Dictionary) -> void:
	if marked and is_instance_valid(marked.get("node")): marked.wood.material_overlay = null
	marked = q
	if q: q.wood.material_overlay = red
func choose(i: int) -> void: tool = 0 if tool == i else i; R.rifle = false; R.say({2: "Hammer. Mouse wheel picks a piece, Q turns it", 4: "Paint brush. Mouse wheel picks a colour"}.get(tool, TOOLS[tool]))
func next(d: int) -> void:
	if tool == 4: hue = posmod(hue + d, Dealer.COATS.size() + 1); R.say(hue_name()); return
	var k := PIECE.keys(); pick = k[posmod(k.find(pick) + d, k.size())]; R.say("%s, %d planks" % [PIECE[pick].name, PIECE[pick].n])
func step(dt: float, act: Dictionary, pressed: bool) -> void:
	if main.mode != "walk" or R.rifle: tool = 0
	if tool == 2 and not R.held: aim_piece()
	else: ghost.visible = false; spot = {}
	hands(dt, act, pressed); settle(dt); topple(dt); ride(dt); var working: bool = R.hold > 0 and "chop" in R.holding; var sawing: bool = R.hold > 0 and "saw" in R.holding; blade.rotation.x += dt * (60.0 if sawing else 0.0)
	if sawing and R.held: R.held.global_transform = Transform3D(Basis(), R.at3(SAW.x, SAW.z) + Vector3(.1, 1.06, 1.5 - R.hold * 3.0)); if not chips.emitting: burst(R.at3(SAW.x, SAW.z) + Vector3(.1, 1.0, 0))
	if Engine.get_physics_frames() % 40 == 0 and (R.S.coat or tinted): recoat()
	head.visible = tool in [1, 3] and main.mode == "walk"; swing = R.hold if working else 0.0
	if head.visible: var sk: Skeleton3D = main.man.sk; var arm: Transform3D = sk.global_transform * sk.get_bone_global_pose(main.man.b.flR); head.global_transform = Transform3D(arm.basis.orthonormalized() * Basis(Vector3.RIGHT, PI * .5), arm * Vector3(0, -.31, .03)) # in the right hand

# ---- paint. Colour 0 is bare wood, or the coat a building came with
var hue := 2; var tinted := false
func hue_name() -> String: return ("%s, paint for %d" % [Dealer.COATS[hue - 1][0], R.S.cans]) if hue else "Scrape back to bare"
func home_id(m: Node3D) -> String: return "%d:%d" % [roundi(m.position.x), roundi(m.position.z)]
func brushwork() -> Dictionary:
	var q := near_piece(func(o: Dictionary) -> bool: return o.n >= PIECE[o.k].n); var nm := ""; var need := 1; var now := 0; var act := Callable()
	if q: nm = PIECE[q.k].name.to_lower(); now = q.get("hue", 0); act = paint_piece.bind(q)
	else:
		var p: Vector3 = main.hero.global_position; var bd := 2.2
		for h: Array in main.homes:
			var o: Vector3 = h[1].to_local(p); var bb: AABB = h[1].mesh.get_aabb(); var d := Vector2(o.x - clampf(o.x, bb.position.x, bb.end.x), o.z - clampf(o.z, bb.position.z, bb.end.z)).length(); if d < bd: bd = d; nm = {"barn": "barn", "house": "house", "coop": "hen house", "hoghut": "hog hut", "shelter": "shelter"}[h[0]]; need = HOUSE[h[0]][1]; now = int(R.S.coat.get(home_id(h[1]), 0)); act = paint_home.bind(h)
	if nm == "" or now == hue: return {}
	if hue == 0: return R.a("Hold to scrape the %s" % nm, act, .8 if need == 1 else 2.4)
	if R.S.cans < need: return R.a("The %s takes %d more paint. The store sells it" % [nm, need - R.S.cans], R.none)
	return R.a("Hold to paint the %s %s" % [nm, (Dealer.COATS[hue - 1][0] as String).to_lower()], act, .8 if need == 1 else 2.4)
func paint_piece(q: Dictionary) -> void:
	q.hue = hue; tinted = true; if hue: R.S.cans -= 1
	recoat(); R.snd("pour")
func paint_home(h: Array) -> void:
	if hue: R.S.cans -= int(HOUSE[h[0]][1]); R.S.coat[home_id(h[1])] = hue
	else: R.S.coat.erase(home_id(h[1])); h[1].set_instance_shader_parameter("coat", Vector4.ZERO)
	recoat(); R.snd("pour")
func recoat() -> void: # colours set in the frame a thing appears can land on another one, so this runs again now and then
	for h: Array in main.homes: var i := int(R.S.coat.get(home_id(h[1]), 0)); if i: tint_(h[1], i, HOUSE[h[0]][0])
	for s: Dictionary in sites: for q: Dictionary in s.p.values(): if q.has("hue"): tint_(q.wood, q.hue, 2); if q.has("leaf"): tint_(q.leaf.get_child(0), q.hue, 2)
func tint_(m: GeometryInstance3D, i: int, w: int) -> void: var c: Color = Dealer.COATS[maxi(i, 1) - 1][1]; m.set_instance_shader_parameter("coat", Vector4(c.r, c.g, c.b, float(w) if i else 0.0))

# ---- saving
func pack() -> Dictionary: return {props = props.filter(func(b: RigidBody3D) -> bool: return is_instance_valid(b)).map(func(b: RigidBody3D) -> Array: var x := b.global_transform; var q := x.basis.get_rotation_quaternion(); return [b.get_meta("kind"), b.get_meta("n"), x.origin.x, x.origin.y + .03, x.origin.z, q.x, q.y, q.z, q.w]), sites = sites.map(func(s: Dictionary) -> Array: var o: Vector3 = s.node.position; return [o.x, o.y, o.z, s.node.rotation.y, s.p.values().map(func(q: Dictionary) -> Array: return [q.k, q.i, q.j, q.l, q.d, q.n, q.get("hue", 0)])])}
func unpack(o: Dictionary) -> void:
	for a: Array in o.get("props", []): item(a[0], Transform3D(Basis(Quaternion(a[5], a[6], a[7], a[8]).normalized()), Vector3(a[2], a[3], a[4])), int(a[1]))
	for a: Array in o.get("sites", []):
		var s := site(Transform3D(Basis(Vector3.UP, a[3]), Vector3(a[0], a[1], a[2])))
		for q: Array in a[4]: var o_ := put(s, q[0], int(q[1]), int(q[2]), int(q[3]), int(q[4]), int(q[5])); if q.size() > 6 and int(q[6]): o_.hue = int(q[6]); tinted = true
	for a: Array in R.S.frames: work(a)
	for c: Array in R.S.cut: var w: Dictionary = main.woods[int(c[1])]; hide_tree(w); stump(w)
func starter() -> void: # a few boards and logs to begin with
	var p := R.at3(SAW.x, SAW.z)
	for i in 6: item("planks", Transform3D(Basis(Vector3.UP, .03 * (i % 3 - 1)), p + Vector3(-2.3 - (i % 2) * .52, .12 + (i / 2) * .17, 0)))
	for i in 3: item("log", Transform3D(Basis(Vector3.UP, .04 * i), p + Vector3(1.7 + (i % 2) * .4, .25 + (i / 2) * .36, .1)))
