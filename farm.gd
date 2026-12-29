class_name Farm extends Node3D
## The wheat field and the machines that work it: cutting, straw rows, grain tank, pipe, trailer.
const F := Rect2(-372, 40, 260, 240); const CELL := .5; const BU := .125 # bushels per square metre
const TANK := 300.0; const BOX := 500.0; const LB := 18.0 # kilograms per bushel
const CROPS := {wheat = {a = 1.0, bu = .125, hours = 36.0}, corn = {a = .66, bu = .20, hours = 48.0}, sunflower = {a = .33, bu = .085, hours = 42.0}}; const PLOT := 14880.0 # a quarter of the field, in square metres
const GEAR := {cultivator = ["cult", 2.75], drill = ["drill", 2.75], spreader = ["spread", 0.0]}; const REACH := 4.2; const LOAD := PLOT / 12.0; const BOOST := .15 # twelve loads of compost cover a plot, and a covered plot gives this much more
var shown := Vector4(-1, 0, 0, 0); var gear := ""; var parts := {}; var low := false; var sunk := 0.0; var seed_ := "wheat"; var stand := [0, 0, 0, 0]; var kind := "wheat"; var bkind := "wheat"; var soil: GPUParticles3D; var muck: GPUParticles3D; var told := 0.0; var worked := 0.0
var main: Node3D; var img: Image; var tex: ImageTexture; var dirty := false; var recent := 0.0; var up := 0.0; var fields: Array = []; var tank := 0.0; var box := 0.0; var down := false; var thresh := false; var out := false; var hdr: MeshInstance3D; var reel: Node3D; var pipe: Node3D; var lowered := 0.0; var swing := 0.0; var spinr := 0.0; var c: Vehicle; var tr: Vehicle; var heap: MeshInstance3D; var chaff: GPUParticles3D; var straw: GPUParticles3D; var pour: GPUParticles3D; var pouring := false; var cutting := 0.0; var tracks: Image; var ttex: ImageTexture; var tdirty := 0.0; var tipping := false; var left := 0
func _init(m: Node3D) -> void:
	main = m; img = Image.create(int(F.size.x / CELL), int(F.size.y / CELL), false, Image.FORMAT_RGBA8); img.fill(Color(1, 0, 0)); img.fill_rect(Rect2i(img.get_width() - 24, 0, 24, img.get_height()), Color(0, 0, 0)); recount(); tex = ImageTexture.create_from_image(img)
	tracks = Image.create(1024, 1024, false, Image.FORMAT_R8); ttex = ImageTexture.create_from_image(tracks)
	for g: ShaderMaterial in [main.M.ground] + main.M.close.map(func(q: Array) -> ShaderMaterial: return q[0]):
		g.set_shader_parameter("crop", tex); g.set_shader_parameter("tracks", ttex)
		if not main.web: g.set_shader_parameter("straw_a", main.t("straw.jpg")); g.set_shader_parameter("straw_n", main.t("straw_n.jpg"))
func _ready() -> void:
	var ph: bool = main.phone; patch("wheat", 15.0 if ph else 26.0, 9000 if ph else 27000, "crops.png", 1.0, 2); patch("clump", 20.0 if ph else 34.0, 1500 if ph else 5000, "clump.png", 1.5, 2); shells()
	c = main.combine; hdr = main.inst("header"); hdr.position = Vector3(0, .55, 2.75); c.add_child(hdr); reel = Node3D.new(); reel.add_child(main.inst("reel2")); reel.position = Vector3(0, .82, 1.12); hdr.add_child(reel); pipe = main.inst("pipe"); pipe.position = Vector3(1.15, 3.55, .55); c.add_child(pipe)
	var hs := CollisionShape3D.new(); hs.shape = main.box(Vector3(7.2, .7, 1.3)); hs.position = Vector3(0, .95, 3.45); c.add_child(hs)
	chaff = bits(hdr, Vector3(0, .5, .9), Vector3(3.4, .1, .3), 60, .9, Color(.86, .70, .38, .8), .05, Vector3(0, 1, -.4), 1.6); straw = bits(c, Vector3(0, 1.5, -4.0), Vector3(.8, .1, .1), 110, .8, Color(.84, .68, .36, .95), .10, Vector3(0, -.2, -1), 2.2); pour = bits(pipe, Vector3(0, .35, -4.55), Vector3(.07, .02, .07), 160, .55, Color(.80, .58, .22, 1), .055, Vector3(0, -1, 0), 1.0)
	for k: String in GEAR: # one middle part and two wings, carried behind the tractor
		var n := Node3D.new(); n.position = Vector3(0, .5, -1.92); n.visible = false; main.tractor.add_child(n); n.add_child(main.inst(GEAR[k][0] + "m")); parts[k] = [n]
		if GEAR[k][1] == 0.0: n.position.y = 0.0; continue # the spreader rides on its own wheels and has no wings
		for s: int in [1, -1]: var w := Node3D.new(); w.position = Vector3(1.45 * s, .62, 0); var g: Node3D = main.inst(GEAR[k][0] + ("l" if s > 0 else "r")); g.position.y = -.62; w.add_child(g); n.add_child(w); parts[k].append(w)
	muck = bits(main.tractor, Vector3(0, .95, -4.9), Vector3(.9, .15, .1), 150, .85, Color(.15, .10, .06, 1), .075, Vector3(0, .5, -1), 4.2)
	soil = bits(main.tractor, Vector3(0, .15, -4.6), Vector3(4.0, .05, .3), 130, .9, Color(.30, .21, .14, .9), .055, Vector3(0, .7, -1), 1.7)
	tr = main.trailer; heap = MeshInstance3D.new(); heap.mesh = mound(); heap.material_override = main.M.grain; heap.visible = false; tr.add_child(heap)
func patch(sh: String, R: float, count: int, file: String, w: float, quads: int) -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var g := RandomNumberGenerator.new(); g.seed = 5
	for q in quads:
		var a := q * 1.4; var d := Vector3(cos(a), 0, sin(a)) * w * .5; var k := v.size(); v.append_array([-d, d, -d + Vector3.UP, d + Vector3.UP]); uv.append_array([Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 0)]); ix.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var mt: ShaderMaterial = main.sh(sh, {tex = main.t(file), heights = main.htex, crop = tex, R = R}); m.surface_set_material(0, mt)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = count
	for i in count: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(g.randf() * 2 * R, g.randf(), g.randf() * 2 * R)))
	mm.custom_aabb = AABB(Vector3(F.position.x, -20, F.position.y), Vector3(F.size.x, 40, F.size.y)); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); fields.append([mm, mt, count, R])
func shells() -> void:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var col := PackedColorArray(); var ix := PackedInt32Array(); var st := 4.0; var w := int(F.size.x / st) + 1; var h := int(F.size.y / st) + 1
	for l in ([.9, .5] if main.phone else [.9, .66, .42, .2]):
		var b := v.size()
		for j in h:
			for i in w: var x := F.position.x + i * st; var z := F.position.y + j * st; v.append(Vector3(x, main.height(x, z) + l * .98, z)); n.append(Vector3.UP); col.append(Color(1.0 if l > .8 else l, 0, 0))
		for j in h - 1:
			for i in w - 1: var a := b + j * w + i; ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = n; ar[Mesh.ARRAY_COLOR] = col; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var mt: ShaderMaterial = main.sh("shell", {tex = main.t("canopy.jpg"), crop = tex, R = fields[0][3]}); m.surface_set_material(0, mt); var mi := MeshInstance3D.new(); mi.mesh = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); fields.append([null, mt, 0, 0.0])
func mound() -> ArrayMesh: # grain settles into a gentle heap
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0); var y := func(i: int, j: int) -> Vector3: var x := i / 8.0 * 2 - 1; var z := j / 14.0 * 2 - 1; return Vector3(x * 1.0, .28 * (1 - x * x) * (.7 + .3 * cos(z * 7.0)) * (1 - z * z * .5), z * 2.44)
	for j in 14:
		for i in 8:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]: var p: Vector3 = y.call(i + q.x, j + q.y); s.set_uv(Vector2(p.x, p.z)); s.add_vertex(p)
	s.generate_normals(); return s.commit()
func bits(p: Node3D, o: Vector3, e: Vector3, n: int, life: float, col: Color, size: float, dir: Vector3, sp: float) -> GPUParticles3D: # straw, chaff and grain
	var g := GPUParticles3D.new(); g.amount = n; g.lifetime = life; g.local_coords = false; g.position = o; g.emitting = false; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = e; m.direction = dir; m.spread = 24; m.initial_velocity_min = sp * .6; m.initial_velocity_max = sp * 1.4; m.gravity = Vector3(.3, -5.5, .2); m.angle_max = 360; m.angular_velocity_max = 300; m.scale_min = .6; m.scale_max = 1.5; m.color = col; g.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(size * .35, size * 1.5) if size > .06 else Vector2(size, size); var sm := StandardMaterial3D.new(); sm.vertex_color_use_as_albedo = true; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.roughness = 1.0; q.material = sm; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_aabb = AABB(Vector3(-8, -5, -8), Vector3(16, 10, 16)); p.add_child(g); return g
func px(x: float, z: float) -> Vector2i: return Vector2i(floori((x - F.position.x) / CELL), floori((z - F.position.y) / CELL))
func inside(q: Vector2i) -> bool: return q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height()
func standing(x: float, z: float) -> bool: var q := px(x, z); return inside(q) and img.get_pixelv(q).r > .5
func work(dt: float) -> void:
	lowered = move_toward(lowered, 1.0 if down else 0.0, dt * .8); swing = move_toward(swing, 1.0 if out else 0.0, dt * .55); var B := c.global_transform
	hdr.position.y = lerpf(.62, .02, lowered); hdr.rotation.x = lerpf(-.10, .0, lowered); pipe.rotation = Vector3(-.05 * swing, lerpf(0.0, PI * .53, smoothstep(0, 1, swing)), 0); spinr = lerpf(spinr, (2.2 + absf(c.speed) * .9) if thresh and c.driven else 0.0, dt * 2.0); reel.rotation.x += spinr * dt
	c.limit = lerpf(c.limit, .46 if thresh and lowered > .5 else 1.0, dt * 1.5); var n := 0; var more := 0.0; var S_: Dictionary = main.ranch.S
	if thresh and lowered > .85 and c.driven and c.speed > .15 and tank < TANK: # cut what the knife passes over
		for b: float in [3.95, 4.2]:
			for i in 30:
				var p := B * Vector3(-3.58 + i * .247, 0, b); var q := px(p.x, p.z)
				if not inside(q): continue
				var k := img.get_pixelv(q); var at := plot(p.x, p.z)
				if k.r > .5:
					if main.ranch.S.plots[at] < .85: continue
					var kk := sort(k.a)
					if kk != kind and tank > 0: tell("There is still %s in the tank. Empty it before cutting %s" % [kind, kk]); continue
					kind = kk; img.set_pixelv(q, Color(0, k.g, 0, k.a)); stand[at] -= 1; n += 1; more += BOOST * S_.rich[at]
				elif k.r > .1: img.set_pixelv(q, Color(0, k.g, 0, k.a)); dirty = true
	recent = .5 if n > 0 else maxf(0.0, recent - dt); cutting = move_toward(cutting, 1.0 if recent > 0 else 0.0, dt * (6.0 if recent > 0 else 1.2)) # a whole row of cells falls at once, so there are gaps between cuts
	if n: left -= n; tank = minf(TANK, tank + (n + more) * CELL * CELL * float(CROPS[kind].bu)); dirty = true; set_load(c, tank)
	if cutting > .3 and c.speed > .1:
		for i in 5: var p := B * Vector3(-.75 + i * .37, 0, -4.6); var q := px(p.x, p.z); if inside(q): var k := img.get_pixelv(q); img.set_pixelv(q, Color(k.r, minf(1.0, k.g + .22), 0, k.a)); dirty = true
	chaff.emitting = cutting > .4; straw.emitting = cutting > .25; tr = main.trailer; var spout := pipe.global_transform * Vector3(0, .3, -4.55); var lt := tr.global_transform.affine_inverse() * spout; pouring = out and swing > .97 and tank > 0.0 and box < BOX and (box < .5 or bkind == kind) and absf(lt.x) < 1.35 and absf(lt.z) < 2.7 and c.driven; pour.emitting = pouring
	if pouring: bkind = kind; var g := minf(minf(dt * 16.0, tank), BOX - box); tank -= g; box += g; set_load(c, tank); set_load(tr, box)
	heap.visible = box > 1.0; var f := box / BOX; heap.position.y = lerpf(1.06, 2.12, f); heap.scale = Vector3(lerpf(1.0, 1.16, f), lerpf(.4, 1.25, f), lerpf(1.0, 1.04, f))
	for v: Vehicle in main.fleet: press(v)
	till(dt)
	up -= dt; tdirty -= dt
	if up < 0 and dirty: up = .08; dirty = false; tex.update(img)
	if tdirty < 0: tdirty = .25; ttex.update(tracks)
func recount() -> void:
	stand = [0, 0, 0, 0]; var d := img.get_data(); var w := img.get_width(); var h := img.get_height(); var i := 0 # four bytes a cell
	for y in h:
		var row := 2 if y >= h / 2 else 0
		for x in w:
			if d[i] > 127: stand[row + (1 if x >= 248 else 0)] += 1
			i += 4
	left = stand[0] + stand[1] + stand[2] + stand[3]
func done() -> float: return 1.0 - left / 238080.0
func sow() -> void:
	img.fill(Color(1, 0, 0)); img.fill_rect(Rect2i(img.get_width() - 24, 0, 24, img.get_height()), Color(0, 0, 0)); recount(); tex.update(img)
func plot(x: float, z: float) -> int: return (1 if x >= -248.0 else 0) + (2 if z >= 160.0 else 0)
func sort(a: float) -> String: return "wheat" if a > .83 else ("corn" if a > .5 else "sunflower")
func planted(i: int) -> String: return main.ranch.S.crops[i] if stand[i] > 600 else "" # what stands in a quarter, or "" when it is bare
func tell(t: String) -> void: if main.time - told > 4.0: told = main.time; main.hud.say(t)
func swap_gear() -> void: # the next tool you own, or none
	var own: Array = GEAR.keys().filter(func(k: String) -> bool: return main.ranch.S.own.has(k))
	if own.is_empty(): main.hud.say("No field tools yet. The store sells a cultivator, a seed drill and a spreader"); return
	if main.tractor.towing: main.hud.say("Drop the trailer first"); return
	var at := own.find(gear) + 1; gear = "" if at >= own.size() else own[at]; low = false; sunk = 0.0; main.hud.say({"": "Tool taken off", "cultivator": "Cultivator on. Lower it to work the soil", "drill": "Seed drill on. Pick a seed and lower it", "spreader": "Spreader on. %d loads of compost at hand" % int(main.ranch.S.inv.muck)}[gear])
func next_seed() -> void: var k: Array = CROPS.keys(); seed_ = k[(k.find(seed_) + 1) % 3]; main.hud.say("%s: seed for %d%% of a plot" % [seed_.capitalize(), roundi(main.ranch.S.seeds[seed_] / PLOT * 100)])
func till(dt: float) -> void: # the tool behind the tractor works a strip 8.4 m wide
	var T: Vehicle = main.tractor; sunk = move_toward(sunk, 1.0 if low and gear != "" else 0.0, dt * .55); worked = maxf(0.0, worked - dt); T.limit = lerpf(T.limit, .55 if low and gear != "" else 1.0, dt * 1.5)
	for k: String in parts:
		var P: Array = parts[k]; P[0].visible = k == gear; if P.size() < 3: continue
		P[0].position.y = lerpf(.62, .0, smoothstep(.45, 1.0, sunk)); var up_ := (1.0 - smoothstep(0.0, .75, sunk)) * 1.48; P[1].rotation.z = up_; P[2].rotation.z = -up_
	soil.emitting = worked > 0 and T.speed > .6 and gear != "spreader"; muck.emitting = worked > 0 and T.speed > .3 and gear == "spreader"
	if sunk < .95 or not T.driven or T.speed < .3: return
	var S: Dictionary = main.ranch.S; var B := T.global_transform; var hit := 0; var A: float = CROPS[seed_].a
	for z: float in ([-6.6, -6.95] if gear == "spreader" else [-3.5, -3.85]):
		for i in 34:
			var x := -REACH + i * .2545; if gear == "drill" and S.seeds[seed_] <= 0: break
			var p := B * Vector3(x, 0, z); var q := px(p.x, p.z); if not inside(q) or q.x >= 496: continue
			var k := img.get_pixelv(q); var at := plot(p.x, p.z)
			if gear == "cultivator":
				if k.r > .5:
					if stand[at] > 7100 and S.plots[at] > .12: tell("Crop is standing here. Cut it first"); continue
					stand[at] -= 1; left -= 1
				if k.b < .3 or k.b > .7: S.rich[at] = maxf(0.0, S.rich[at] - CELL * CELL / PLOT) # the last crop used it up
				if k.b < .3 or k.b > .7 or k.r > 0: img.set_pixelv(q, Color(0, 0, .5, k.a)); hit += 1
			elif gear == "spreader":
				if k.b < .3: tell("Work this ground with the cultivator first. Compost goes on open soil"); continue
				if k.b > .55: continue
				if S.load <= 0:
					if S.inv.muck < 1: tell("Out of compost. Shovel the pens, or buy some at the store"); continue
					S.inv.muck -= 1; S.load += LOAD
				S.load -= CELL * CELL; S.rich[at] = minf(1.0, S.rich[at] + CELL * CELL / PLOT); img.set_pixelv(q, Color(k.r, k.g, .6, k.a)); hit += 1
			elif k.b < .3: tell("Work this ground with the cultivator first")
			elif k.b < .7:
				if stand[at] > 600 and S.plots[at] > .15: tell("This plot is already growing"); continue
				if stand[at] > 600 and S.crops[at] != seed_: tell("There is %s in this plot" % S.crops[at]); continue
				if stand[at] <= 600 and S.crops[at] != seed_ or stand[at] < 40: S.crops[at] = seed_; S.plots[at] = 0.0
				img.set_pixelv(q, Color(1, 0, 1, A)); stand[at] += 1; left += 1; hit += 1; S.seeds[seed_] = maxf(0.0, S.seeds[seed_] - CELL * CELL)
	if gear == "drill" and S.seeds[seed_] <= 0: tell("Out of %s seed. The store sells it by the plot" % seed_)
	if hit: worked = .4; dirty = true
func set_load(v: Vehicle, bu: float) -> void: v.cargo = bu * LB; v.weigh()
func press(v: Vehicle) -> void: # tyres mark the ground and flatten standing wheat
	if v.linear_velocity.length() < .4: return
	for i in v.wheels.size():
		var w: Array = v.s.wheels[i]; if w[2] < .2 or v.load_on[i] <= 0: continue
		var p := v.global_transform * Vector3(w[0], 0, w[1]); var q := px(p.x, p.z)
		if inside(q) and img.get_pixelv(q).r > .5: 
			var k := img.get_pixelv(q); var at := plot(p.x, p.z); if main.ranch.S.plots[at] > .2: img.set_pixelv(q, Color(.35, 0, k.b, k.a)); stand[at] -= 1; left -= 1; dirty = true
		var t := Vector2i(int(p.x + 512), int(p.z + 512)); if t.x > 0 and t.y > 0 and t.x < 1023 and t.y < 1023 and main.soil(p.x, p.z) > .25: tracks.set_pixelv(t, Color(minf(1.0, tracks.get_pixelv(t).r + .02 + v.slip * .1), 0, 0))
func eye(e: Vector3, f: Vector3) -> void:
	for g: Array in fields: g[1].set_shader_parameter("eye", e + f * (g[3] * .45))
	if main.ranch: var P: Array = main.ranch.S.plots; var v := Vector4(P[0], P[1], P[2], P[3]); if v != shown: shown = v; for g: ShaderMaterial in fields.map(func(q: Array) -> ShaderMaterial: return q[1]) + [main.M.ground] + main.M.close.map(func(q: Array) -> ShaderMaterial: return q[0]): g.set_shader_parameter("plots", v)
	fields[-1][1].set_shader_parameter("eye", e + f * (fields[0][3] * .45))
