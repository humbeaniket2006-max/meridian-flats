extends Node3D
## Meridian Flats test scene. The land, buildings and models come from the web game; everything is placed from data/layout.json.
var pocket := OS.has_feature("mobile"); var phone := pocket; var tier := 0; var M := {}; var meshes := {}; var hts: PackedFloat32Array; var maskimg: Image; var htex: ImageTexture; var L := {}
var env: Environment; var sun: DirectionalLight3D; var cam: Camera3D; var hud: Control; var front: Front; var grass: Array = []; var truck: Vehicle; var tractor: Vehicle; var combine: Vehicle; var trailer: Vehicle; var fleet: Array = []; var veh: Vehicle; var farm: Farm; var ranch: Ranch; var bales: Array = []; var woods: Array = []; var stocktrailer: Vehicle; var view_ := 0; var cruise := 0.0; var lamps := false; var lampn: Array = []; var horse: Rig; var hero: CharacterBody3D; var man: Rig; var time := 0.0
var mode := "walk"; var yaw := PI * 0.5; var pitch := -0.12; var cyaw := yaw; var vel := Vector3.ZERO; var hyaw := 0.0; var hv := 0.0; var face := PI * 0.5; var snap := true; var stick := Vector2.ZERO; var run := false; var duck := false; var walker: Walker; var gas := 0.0; var wheel := 0.0; var idle := 9.0; var camd := 4.0
const STALL := Vector3(2.1, 0, 46.2); const ROW := 513; var args := {}; var planks: Array = []; var ready_ := false
func keep(k: String, v: Variant) -> void:
	if args.has("shot") or args.has("test"): return
	var cf := ConfigFile.new(); cf.load("user://set.cfg"); cf.set_value("g", k, v); cf.save("user://set.cfg")
func crops() -> void:
	farm = Farm.new(self); add_child(farm); arrows_()
func life() -> void:
	ranch = Ranch.new(self); add_child(ranch)
func soil(x: float, z: float) -> float: return maxf(dirt(x, z), .9 if Farm.F.has_point(Vector2(x, z)) else 0.0)
func t(n: String) -> Texture: return load("res://tex/" + n)
var lite := false; var web := RenderingServer.get_current_rendering_method() == "gl_compatibility" # the browser version: WebGL, no Ctrl keys, no reopening
func first_start() -> bool: # built-in Intel or AMD graphics get the fast renderer; Apple and separate cards keep the full one
	var cf := ConfigFile.new(); cf.load("user://set.cfg"); if web or OS.has_feature("mobile") or cf.has_section_key("g", "renderer"): return false
	var gpu: GDScript = load("res://gpu.gd"); var weak: bool = gpu.weak(); keep("renderer", "fast" if weak else "full"); keep("tier", 0 if weak or OS.get_memory_info().physical < 6000000000 else (2 if gpu.strong() else 1)); return weak and not lite and renderer("fast")
func renderer(k: String) -> bool: # the choice is read when the program starts, so the game reopens itself
	keep("renderer", k); var o := FileAccess.open("user://override.cfg", FileAccess.WRITE); if not o: return false
	o.store_string("[rendering]\n\nrenderer/rendering_method=\"%s\"\n" % ("mobile" if k == "fast" else "forward_plus")); o.close(); if ranch and ranch.started: ranch.save_game()
	OS.set_restart_on_exit(true, OS.get_cmdline_args()); get_tree().quit(); return true
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("="); args[q[0]] = q[1] if q.size() > 1 else "1"
	if args.has("phone"): phone = true
	lite = RenderingServer.get_current_rendering_method() != "forward_plus"; if lite: phone = true # "phone" now means the light content set: real phones, and PCs with built-in Intel graphics
	if not args.has("test") and not args.has("shot") and first_start(): return
	if args.has("shot") or args.has("test"): RenderingServer.render_loop_enabled = false
	tier = 0 if phone else 1
	if web: Engine.max_physics_steps_per_frame = 4 # a slow computer runs the ranch a little slower instead of falling further behind
	var cf := ConfigFile.new()
	if cf.load("user://set.cfg") == OK and not args.has("shot"): tier = cf.get_value("g", "tier", tier); auto = cf.get_value("g", "auto", true); lean = cf.get_value("g", "lean", false)
	hts = FileAccess.get_file_as_bytes("res://data/heights.bin").to_float32_array(); maskimg = t("dirtmask.png").get_image()
	if maskimg.is_compressed(): maskimg.decompress()
	L = JSON.parse_string(FileAccess.get_file_as_string("res://data/layout.json")); if args.has("tier"): tier = int(args.tier)
	if args.has("lean") and not cf.get_value("g", "chosen", false): tier = 0; lean = true # the page saw weak graphics, and the player has not chosen a level himself
	var tk := [Time.get_ticks_msec()]
	for f: Callable in [mats, sky, land, build, plants, actors, crops, life, mirrors]: f.call(); tk.append(Time.get_ticks_msec())
	if args.has("test"): print("load ms ", tk)
	hud = load("res://hud.gd").new(); hud.main = self; front = Front.new(self, hud); hud.touching = OS.has_feature("mobile") or args.has("phone"); var cl := CanvasLayer.new(); cl.add_child(hud); add_child(cl); apply(); ready_ = true; ranch.lit = -9.0
	if Ranch.again: Ranch.again = false; ranch.style(Ranch.open_ > 0); begin()
	elif (args.has("test") or args.has("shot")) and not "0" in args.get("shot", ""): ranch.started = true
	if args.has("shot") or args.has("test"): add_child((load("res://test.gd") as GDScript).new())
	else: await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; print("first picture after %.0f s, " % (Time.get_ticks_msec() / 1000.0), RenderingServer.get_current_rendering_method())
# ---- land
func hq(i: int, j: int) -> float: return hts[clampi(j, 0, ROW - 1) * ROW + clampi(i, 0, ROW - 1)]
func height(x: float, z: float) -> float:
	var u := clampf(x / 2.0 + 256.0, 0, 511.99); var v := clampf(z / 2.0 + 256.0, 0, 511.99); var i := int(u); var j := int(v); var a := u - i; var b := v - j
	return hq(i, j) + a * (hq(i + 1, j) - hq(i, j)) + b * (hq(i, j + 1) - hq(i, j)) if a + b < 1.0 else hq(i + 1, j + 1) + (1 - a) * (hq(i, j + 1) - hq(i + 1, j + 1)) + (1 - b) * (hq(i + 1, j) - hq(i + 1, j + 1))
func dirt(x: float, z: float) -> float: return maskimg.get_pixel(clampi(int(x + 512), 0, 1023), clampi(int(z + 512), 0, 1023)).r
func std(col: Color, rough: float, metal := 0.0) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.albedo_color = col; m.roughness = rough; m.metallic = metal; m.metallic_specular = 0.4; return m
func sh(n: String, p: Dictionary) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/" + n + ".gdshader"); p.keys().map(func(k: String) -> void: m.set_shader_parameter(k, p[k])); return m
func hard(o: Dictionary) -> ShaderMaterial: # one shader for every solid surface; see shaders/worn.gdshader
	var n: String = o.get("map", ""); o.erase("map")
	if n != "": o.merge({tex = t(n + ".jpg"), nrm = t(n + "_n.jpg"), rgh = t(n + "_r.jpg"), bump = 1.3, rk = .9})
	return sh("worn", o)
func mats() -> void:
	M.wood = hard({map = "wood", size = 1 / 1.6, rough = .80, dirt = .55, moss = .45, fibre = 1.0, chip = 1.0}); M.siding = hard({map = "siding", brush = 1.0, size = 1 / 1.5, rough = .62, dirt = .5}); M.roof = hard({map = "roof", size = 1 / 2.4, rough = .80, dirt = .3, moss = .8}); M.corr = hard({map = "corr", size = 1 / 1.2, rough = .42, metal = .55, dirt = .7}); M.hay = hard({map = "hay", size = 1 / 1.1, rough = .95, dirt = .0}); M.rust = hard({map = "rust", size = 1 / 2.6, rough = .60, metal = .35, dirt = .6}); M.rock = hard({map = "boulder", size = 1 / 2.2, rough = .88, dirt = .15, moss = .9})
	M.steel = hard({rough = .27, metal = .85, dirt = .06, still = 0.0}); M.metal = hard({rough = .42, metal = .6, dirt = .4, still = 0.0}); M.paint = hard({rough = .48, dirt = .35, still = 0.0}); M.plaster = hard({rough = .92, dirt = .5}); M.brick = hard({rough = .92, dirt = .6}); M.cloth = hard({rough = .93, dirt = .1}); M.car = hard({rough = .36, metal = .05, shine = .7, dirt = .30, dust = .75, still = 0.0, rim = .15, rust = 1.0}); M.chrome = hard({rough = .16, metal = 1.0, dirt = .25, dust = .35, still = 0.0, rust = .1}); M.gel = hard({rough = .10, shine = 1.0, dirt = .1, dust = .3, still = 0.0}); M.tyre = hard({rough = .9, dirt = .75, still = 0.0})
	M.glass = std(Color(.55, .62, .64, .42), .04, .5); M.glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; M.glass.cull_mode = BaseMaterial3D.CULL_DISABLED; M.glass.rim_enabled = true; M.glass.rim = .6; M.window = sh("window", {}); M.pane = std(Color(.42, .42, .38), .0, .7); M.pane.emission_enabled = true; M.pane.emission = Color(.80, .84, .80); M.lamp = sh("lamp", {}); M.screw = std(Color.WHITE, .4, .5); M.screw.cull_mode = BaseMaterial3D.CULL_DISABLED; M.grain = StandardMaterial3D.new(); M.grain.albedo_texture = t("straw.jpg"); M.grain.albedo_color = Color(1.0, .80, .48); M.grain.uv1_scale = Vector3(5, 5, 5); M.grain.roughness = 1.0; M.water = StandardMaterial3D.new(); M.water.albedo_color = Color(.10, .17, .19); M.water.roughness = .05; M.water.metallic_specular = .7; M.ghost = StandardMaterial3D.new(); M.ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; M.ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; M.ghost.albedo_color = Color(.4, .9, .5, .5)
	M.bark = hard({map = "bark", rough = .92, dirt = .0, moss = .9, vc = 0.0}); M.bark.set_shader_parameter("bump", 1.6); var cut := 62.0 if phone else 130.0; M.barkf = M.bark.duplicate(); M.barkf.set_shader_parameter("cut", cut)
	M.leaf = sh("leaf", {tex = t("leaf.png"), nrm = t("leaf_n.png"), tint = Color(.78, .81, .70)}); M.needle = sh("leaf", {tex = t("needle.png"), nrm = t("needle_n.png"), tint = Color(.80, .87, .84), back = .45, sway = .5}); M.twig = sh("leaf", {tex = t("twig.png"), nrm = t("twig_n.png"), tint = Color(.86, .84, .72), back = .50, sway = .7, edge = .40}); for k: String in ["leaf", "needle"]: M[k + "f"] = M[k].duplicate(); M[k + "f"].set_shader_parameter("cut", cut)
	M.range = sh("range", {tex = t("range.jpg"), nrm = t("range_n.jpg")}); M.hide = sh("coat", {hair = t("hair.png"), tint = Color(.88, .86, .83)})
	M.wool = sh("coat", {hair = t("hair.png"), tint = Color(.66, .64, .60), len = 9.0, deep = .0009, streak = .30, rim = .34, shine = .10}); M.feather = sh("coat", {hair = t("hair.png"), tint = Color(.80, .78, .75), len = 7.0, deep = .0005, streak = .12, rim = .14, rough = .62, shine = .22}); M.bristle = sh("coat", {hair = t("hair.png"), tint = Color(.80, .77, .74), len = 3.4, deep = .0012, streak = .45, rim = .16, rough = .66, shine = .22}); M.nap = sh("coat", {hair = t("hair.png"), tint = Color(.74, .72, .69), len = 3.6, deep = .0018, streak = .7, rim = .18, shine = .14})
	for k: String in ["pig0", "pig1", "sheep0", "goat0", "goat1", "hen0", "hen1", "rooster0", "buck0", "doe0", "coyote0", "bear0", "wolf0", "moose0", "calf0", "calf1", "calf2", "calf3", "piglet0", "piglet1", "chick0", "lamb0", "kid0", "kid1", "foal0", "bull0", "bull1", "boar0", "boar1", "ram0", "billy0", "cat0", "fox0", "turkey0"].filter(func(q: String) -> bool: return ResourceLoader.exists("res://tex/" + q + ".jpg")): var o: Array = {"pig": [3.0, .0010, .005, .66, .22], "she": [7.0, .0012, .008, .95, .08], "hen": [7.0, .0004, .007, .62, .22], "chi": [7.0, .0004, .004, .80, .10], "roo": [7.0, .0004, .007, .55, .30]}.get(k.left(3), [3.2, .0024, .006, .88, .12]); M[k] = sh("coat", {hair = t("hair.png"), tex = t(k + ".jpg"), mapped = true, tint = Color(.90, .88, .86), len = o[0], deep = o[1], relief = o[2], rough = o[3], rim = .16, shine = o[4]})
	for k: String in ["cow0", "cow1", "cow2", "cow3", "hand0", "hand1", "keeper0", "neighbour0", "june0", "ruth0", "cook0", "auctioneer0", "hired0", "horse0"]: var man_ := not k.left(3) in ["cow", "hor"]; M[k] = sh("cloth" if k.begins_with("hand") else "coat", {hair = t("hair.png"), tex = t(k + ".jpg"), mapped = true, tint = Color(.84, .82, .80) if k != "horse0" else Color(1.05, 1.03, 1.0), len = 9.0 if man_ else 2.4, deep = .0006 if man_ else .0032, relief = .010 if man_ else .006, rough = .88 if man_ else (.62 if k == "horse0" else .90), rim = .16, shine = .26 if man_ or k == "horse0" else .12})
func mesh(n: String) -> Mesh:
	if not meshes.has(n):
		var s: Node = load("res://models/" + n + ".glb").instantiate(); var g: Mesh = s.find_children("*", "MeshInstance3D", true, false)[0].mesh if not s is MeshInstance3D else s.mesh
		for i in g.get_surface_count(): g.surface_set_material(i, M.get(g.surface_get_material(i).resource_name + ("f" if n in ["oakf", "elmf", "cottonf", "firf", "fir2f"] else ""), M.paint))
		meshes[n] = g; s.free()
	return meshes[n]
const TRIM := ["house", "barn", "coop", "shelter", "hoghut", "store"] # buildings with a second model of corner boards, gutters and tools; see src/trim.py
func inst(n: String) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh(n)
	if n in TRIM: var q := MeshInstance3D.new(); q.mesh = mesh("trim-" + n); q.visibility_range_end = 90.0 if phone else 160.0; m.add_child(q)
	return m
func sky() -> void:
	var s := Sky.new(); s.sky_material = sh("sky", {pano = t("sky.hdr"), dusk = t("dusk.hdr"), gain = 0.92}); s.radiance_size = Sky.RADIANCE_SIZE_128 if phone else Sky.RADIANCE_SIZE_256; s.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env = Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = s; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 1.0; env.ambient_light_energy = 0.75; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if not phone else Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.0; env.tonemap_white = 8.0; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = 0.00042; env.fog_light_color = Color(.70, .78, .88); env.fog_light_energy = .85; env.fog_sun_scatter = .12; env.fog_aerial_perspective = .45; env.fog_sky_affect = 0.0
	env.glow_enabled = true; env.glow_intensity = .35; env.glow_bloom = .02; env.glow_hdr_threshold = 1.1; env.adjustment_enabled = true; env.adjustment_contrast = 1.10; env.adjustment_saturation = .84; var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, .28, .72, 1.0]); gr.colors = PackedColorArray([Color(.0, .004, .010), Color(.262, .284, .280), Color(.735, .722, .700), Color(1, .992, .97)]); var g1 := GradientTexture1D.new(); g1.gradient = gr; env.adjustment_color_correction = g1
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.light_color = Color(1.0, .91, .76); sun.light_energy = 1.9; sun.light_angular_distance = .5; sun.shadow_enabled = args.get("shadows", "0" if OS.has_feature("web") else "1") != "0"; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.2; sun.directional_shadow_blend_splits = true; add_child(sun); sun.look_at_from_position(Vector3(-.55, .62, .56), Vector3.ZERO)
func chunk(x0: float, z0: float, st: float, sz := 64.0) -> ArrayMesh:
	var n := int(sz / st) + 1; var v := PackedVector3Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array()
	for j in n:
		for i in n:
			var x := x0 + i * st; var z := z0 + j * st; v.append(Vector3(x, height(x, z), z)); nn.append(Vector3(height(x - 2, z) - height(x + 2, z), 4, height(x, z - 2) - height(x, z + 2)).normalized())
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i; ix.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	for e in 4: # skirt hides the seam between detail levels
		var b := v.size()
		for i in n:
			var k: int = [i, (n - 1) * n + i, i * n, i * n + n - 1][e]; v.append(v[k]); nn.append(nn[k]); v.append(v[k] - Vector3(0, 1.2, 0)); nn.append(nn[k])
		for i in n - 1:
			var a := b + i * 2; ix.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3] if e == 1 or e == 2 else [a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
const HOME := Vector4(-135, -140, 372, 0)
func land_data() -> Resource: # two seconds of work on a PC and more on a phone, so it is baked: godot --headless --path . -- bake
	var f := "res://data/land.res"
	if ResourceLoader.exists(f) and not args.has("bake"): return load(f)
	var o := Resource.new(); var c := []; var h1 := PackedFloat32Array(); h1.resize(1025 * 1025)
	for j in 1025:
		for i in 1025: h1[j * 1025 + i] = height(i - 512.0, j - 512.0)
	for k in 512: c.append(chunk((k / 2 % 16) * 64.0 - 512.0, (k / 32) * 64.0 - 512.0, 8.0 if k % 2 else 2.0))
	o.set_meta("c", c); o.set_meta("h", h1)
	if args.has("bake"): print("bake ", ResourceSaver.save(o, f, ResourceSaver.FLAG_COMPRESS)); get_tree().quit()
	return o
func land() -> void:
	M.ground = sh("terrain", {all_a = t("web/ground.webp"), all_n = t("web/ground_n.webp"), relief = t("relief.png"), mask = t("dirtmask.png"), ruts = t("ruts.png"), home = HOME} if web else {grass_a = t("grass.jpg"), grass_n = t("grass_n.jpg"), moss_a = t("moss.png"), moss_n = t("moss_n.png"), dirt_a = t("dirt.jpg"), dirt_n = t("dirt_n.jpg"), mud_a = t("mud.jpg"), mud_n = t("mud_n.jpg"), relief = t("relief.png"), mask = t("dirtmask.png"), ruts = t("ruts.png"), home = HOME})
	var bk := land_data(); var cs: Array = bk.get_meta("c")
	for j in 16: for i in 16:
		for l in 2:
			var m := MeshInstance3D.new(); m.mesh = cs[(j * 16 + i) * 2 + l]; m.material_override = M.ground; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 190.0 if l == 0 else 0.0; m.visibility_range_begin = 190.0 if l else 0.0; add_child(m)
	var hs := HeightMapShape3D.new(); hs.map_width = 1025; hs.map_depth = 1025; hs.map_data = bk.get_meta("h"); earth = fixed(hs, Transform3D()); var img := Image.create_from_data(ROW, ROW, false, Image.FORMAT_RF, hts.to_byte_array()); img.convert(Image.FORMAT_RH); htex = ImageTexture.create_from_image(img)
	M.ground.set_shader_parameter("heights", htex); var rings := [[4.6, 184], [9.0, 128]] if phone else [[5.5, 220], [16.0, 256]] # fine ground close by, coarser further out; each ring drops out of the way of the one inside it
	M.ground.set_shader_parameter("sink", rings[1][0]); M.close = []
	for k in 2:
		var R: float = rings[k][0]; var n: int = rings[k][1]; var st := 2 * R / n; var pv := PackedVector3Array(); var pi := PackedInt32Array()
		for j in n + 1: for i in n + 1: pv.append(Vector3(i * st - R, 0, j * st - R))
		for j in n: for i in n: var a := j * (n + 1) + i; pi.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
		var pa := []; pa.resize(Mesh.ARRAY_MAX); pa[Mesh.ARRAY_VERTEX] = pv; pa[Mesh.ARRAY_INDEX] = pi; var pm := ArrayMesh.new(); pm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, pa); var g: ShaderMaterial = M.ground.duplicate(); g.set_shader_parameter("patch", R); g.set_shader_parameter("cell", st); g.set_shader_parameter("fade", float(k)); g.set_shader_parameter("sink", rings[0][0] if k else 0.0)
		var pn := MeshInstance3D.new(); pn.mesh = pm; pn.material_override = g; pn.layers = 2; pn.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 100, 1200)); pn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(pn); M.close.append([g, pn])
	var r := inst("range"); r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(r)
	var lip := SurfaceTool.new(); lip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 256: # ground runs down under the foothills
		var P := func(j: int, k: float) -> Vector3:
			var q := (j - (i / 64) * 64) / 32.0 - 1.0; var a: Vector2 = [Vector2(q, -1), Vector2(1, q), Vector2(-q, 1), Vector2(-1, -q)][i / 64] * 512.0
			return Vector3(a.x * k, height(a.x, a.y) if k == 1.0 else -8.0, a.y * k)
		for q: Vector3 in [P.call(i, 1.0), P.call(i + 1, 1.0), P.call(i, 1.25), P.call(i + 1, 1.0), P.call(i + 1, 1.25), P.call(i, 1.25)]: lip.set_normal(Vector3.UP); lip.add_vertex(q)
	var lm := MeshInstance3D.new(); lm.mesh = lip.commit(); lm.material_override = M.ground; lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(lm)
	var wt := SurfaceTool.new(); wt.begin(Mesh.PRIMITIVE_TRIANGLES); var cx := func(z: float) -> float: return 338 + sin(z * .0062) * 70 + sin(z * .017 + 2) * 22
	for i in 64:
		var z0 := i * 16.0 - 512.0; var z1 := z0 + 16.0; var a: float = cx.call(z0); var b: float = cx.call(z1)
		for q: Vector3 in [Vector3(a - 13, -4.15, z0), Vector3(a + 13, -4.15, z0), Vector3(b - 13, -4.15, z1), Vector3(a + 13, -4.15, z0), Vector3(b + 13, -4.15, z1), Vector3(b - 13, -4.15, z1)]: wt.set_normal(Vector3.UP); wt.add_vertex(q)
	var wm := MeshInstance3D.new(); wm.mesh = wt.commit(); M.creek = sh("water", {heights = htex}); wm.material_override = M.creek; wm.layers = 2; add_child(wm)
func fixed(s: Shape3D, x: Transform3D) -> StaticBody3D: var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); b.transform = x; add_child(b); return b
func box(v: Vector3) -> BoxShape3D: var s := BoxShape3D.new(); s.size = v; return s
func rbody(n: String, s: Shape3D, off: Vector3, x: Transform3D, m: float, frozen := false) -> RigidBody3D:
	var b := RigidBody3D.new(); var c := CollisionShape3D.new(); c.shape = s; c.position = off; b.add_child(c); b.add_child(inst(n)); b.mass = m; b.freeze = frozen; b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; b.transform = x; b.angular_damp = .8; add_child(b); return b
const VERSION := "0.8.4"
func bale(p: Vector3) -> void: var b := rbody("bale", box(Vector3(.95, .42, .5)), Vector3.ZERO, Transform3D(Basis(), p), 22); bales.append(b)
var homes: Array = []; var rooms: Array = []; var spinning: Node3D; var earth: StaticBody3D
func crowd(g: Mesh, xs: Array, end := 0.0, shadow := true) -> MultiMesh: # many copies, one draw call
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = g; mm.instance_count = xs.size(); for i in xs.size(): mm.set_instance_transform(i, xs[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_end = end; if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); return mm
func shafts(x: Transform3D) -> void: # one bundle of light for each barn window; see shaders/shaft.gdshader
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for z: float in [-6.0, -2.0, 2.0, 6.0]:
			var P := []; for k: float in [-.5, -.17, .17, .5]: P.append([Vector3(s * 5.8, 1.96, z + k), Vector3(s * 5.8, 2.84, z + k)])
			for k: float in [2.0, 2.4, 2.8]: P.append([Vector3(s * 5.8, k, z - .58), Vector3(s * 5.8, k, z + .58)])
			for q: Array in P: for v: Array in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_uv(Vector2(v[0], v[1])); st.set_normal(Vector3(s, 0, 0)); st.add_vertex(q[v[0]])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = M.shaft; m.transform = x; m.custom_aabb = AABB(Vector3(-9, -1, -12), Vector3(18, 6, 24)); m.visibility_range_end = 60.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
func barn_inside(x: Transform3D) -> void: # drawn only when near; the stall dividers and the low walls are solid
	var m := inst("barnin"); m.transform = x; m.visibility_range_end = 75.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	for s: float in [-1.0, 1.0]:
		for z: float in [-6.0, -2.0, 2.0, 6.0]: fixed(box(Vector3(2.7, 1.5, .08)), x * Transform3D(Basis(), Vector3(s * 4.5, .75, z)))
	for w: Array in [[3.0, 0.0, 15.0], [-3.0, -2.7, 9.6], [-3.0, 5.6, 3.8]]: fixed(box(Vector3(.1, 1.2, w[2])), x * Transform3D(Basis(), Vector3(w[0], .6, w[1])))
	for z: float in [-5.0, 0.0, 5.0]: bulb(x * Vector3(0, 3.70, z), 1.5, 8.5)
func bulb(p: Vector3, e: float, r: float) -> void: # a bare bulb and the light it gives, both gone from far away
	var l := OmniLight3D.new(); l.position = p - Vector3(0, .15, 0); l.omni_range = r; l.omni_attenuation = 1.1; l.light_energy = e; l.light_color = Color(1, .84, .60); l.distance_fade_enabled = true; l.distance_fade_begin = 45.0; l.distance_fade_length = 15.0; l.light_volumetric_fog_energy = .2; add_child(l)
	var b := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = .05; sp.height = .11; sp.radial_segments = 10; sp.rings = 5; b.mesh = sp; var m := StandardMaterial3D.new(); m.emission_enabled = true; m.emission = Color(1, .86, .62); m.emission_energy_multiplier = 5.0; b.material_override = m; b.position = p; b.visibility_range_end = 75.0; add_child(b)
const THING := {well = [.9, .0], stove = [.35, .1], fridge = [.3, .0], sink = [.45, .0], table = [.55, .0], chair = [.55, .0], bed = [.9, .0], sofa = [.5, .0], woodstove = [.55, .3], dresser = [.5, .0], lamp = [.5, .2], hive = [.6, .0], extractor = [.28, .7], grinder = [.28, .7], cooler = [.5, .0], campfire = [.95, .0], scarecrow = [.95, .0], barrow = [.5, .3], hopper = [.4, .6], canopy = [.95, .0], sedan = [.28, .15], wagon = [.28, .15], farmtruck = [.36, .1], quad = [.45, .0], stool = [.30, .25], coffeemachine = [.35, .3], till = [.55, .1], piecase = [.30, .1], griddle = [.40, .2], dinerfridge = [.30, .0], dinertable = [.35, .0], dinerchair = [.35, .1], booth = [.40, .0], jukebox = [.35, .0], mug = [.25, .0], burger = [.70, .0], breakfast = [.60, .0], pie = [.75, .0], cakestand = [.20, .0], shake = [.25, .0], napkins = [.50, .1], sauces = [.35, .0], flowers = [.50, .0], pendant = [.30, .0], sinkunit = [.35, .3], crate = [.85, .0], hatstand = [.80, .0], chalkboard = [.80, .0], feedsack = [.85, .0], milkcan = [.42, .55], eggbasket = [.60, .0], bucket = [.45, .5], pot = [.28, .6], sausages = [.45, .0], steak = [.40, .0], honeyjar = [.18, .0], beeframe = [.55, .0], jump = [.45, .0], milker = [.30, .6], tent = [.90, .0], wateringcan = [.45, .5]} # painted objects: how rough, how metallic
func skin(n: String) -> String: # the picture for a painted object, made the first time it is needed; gives back its model name
	var k := "o-" + n
	if not M.has(k):
		if n.begins_with("veg"): var v := ShaderMaterial.new(); v.shader = load("res://shaders/veg.gdshader"); v.set_shader_parameter("tex", t("veg.png")); M["veg"] = v; M[k] = v
		elif THING.has(n): M[k] = hard({tex = t(k + ".jpg"), rough = THING[n][0], metal = THING[n][1], dirt = .12, still = 0.0, shine = .5 if n in ["sedan", "wagon", "farmtruck"] else 0.0, tint = Vector3(.82, .81, .78)})
	return k
func thing(n: String, x: Transform3D) -> MeshInstance3D: # one of the painted objects, set down in the world
	var k := skin(n)
	var o := inst(k); o.transform = x; o.visibility_range_end = 260.0 if n in ["sedan", "wagon", "farmtruck", "well"] else (110.0 if o.mesh.get_aabb().size.y > .6 else 40.0); add_child(o); return o
func build() -> void:
	for q: Array in L.set:
		var x := Transform3D(Basis(Vector3.UP, q[3]).scaled(Vector3.ONE * q[4]), Vector3(q[1], height(q[1], q[2]) - .02 if q.size() < 7 else q[6], q[2])); var o := thing(q[0], x); if q.size() == 7: rooms.append([o, Vector3(9, 9, 9)]) # an eighth word means it stands outside
		if q[5].size(): fixed(box(Vector3(q[5][0], q[5][1], q[5][2]) * 2.0), Transform3D(Basis(Vector3.UP, q[3]), x.origin + Vector3(0, q[5][1], 0)))
	for q: Array in L.put:
		var x := Transform3D(Basis(Vector3.UP, q[4]), Vector3(q[1], q[2], q[3])); var m := inst(q[0]); m.transform = x; add_child(m); if q[0] in Wood.HOUSE: homes.append([q[0], m])
		if q[0] == "light": lampm.append(m)
		for b: Array in q[5]: fixed(box(Vector3(b[3], b[4], b[5]) * 2.0), x * Transform3D(Basis(Vector3.RIGHT, b[6] if b.size() > 6 else 0.0), Vector3(b[0], b[1], b[2]))) # a seventh number tilts it into a ramp
		if q[0] == "barn": M.shaft = sh("shaft", {}); barn_inside(x); shafts(x)
		if q[0] == "store": for v: Vector3 in [Vector3(-3.6, 2.75, -2.6), Vector3(3.4, 2.75, 0), Vector3(-1.2, 2.75, 3.6)]: bulb(x * v, 2.2, 7.5)
		if q[0] == "cafe": for v: Vector3 in [Vector3(-2.4, 2.56, -.75), Vector3(-.4, 2.56, -.75), Vector3(1.6, 2.56, -.75), Vector3(-2.6, 2.56, 2.55), Vector3(3.2, 2.56, 1.7)]: bulb(x * v, .95, 5.0)
		if q[0] == "house": rooms.append([m, Vector3(3.92, 4.67, 3.23)]); for v: Vector3 in [Vector3(-2, 3.02, 1.75), Vector3(1.55, 3.02, 1.7), Vector3(1.7, 3.02, -2.6), Vector3(-2.2, 3.02, -2.8)]: bulb(x * v, 1.0, 5.0)
		if q[0] == "cafe": bulb(x * Vector3(-1.2, 3.0, 5.0), 1.1, 5.5); lampm.append(m); rooms.append([m, Vector3(4.42, 3.42, 3.2)])
		if q[0] == "store": rooms.append([m, Vector3(7.95, 5.95, 4.3)])
		if q[0] == "windpump":
			var hd := Node3D.new(); hd.position = Vector3(q[1], q[2] + 11.1, q[3]); hd.rotation.y = 2.4; add_child(hd); spinning = inst("rotor"); spinning.position.z = .35; hd.add_child(spinning); hd.add_child(inst("vane"))
	var fc := {} # panels are solid and break loose when the pickup hits them hard; until then each block of land draws its panels in one go
	for a: Array in L.inst.fence:
		var x := Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[4], a[5], a[6]), Vector3(a[8], a[9], a[10]), Vector3(a[12], a[13], a[14])).orthonormalized(); var b := rbody("fence", box(Vector3(4.0, 1.35, .14)), Vector3(0, .72, 0), x, 60, true); b.add_to_group("fence"); b.get_child(1).visible = false; var k := Vector2i(floori(a[12] / 96.0), floori(a[14] / 96.0)); if not fc.has(k): fc[k] = []
		fc[k].append(b)
	for k: Vector2i in fc:
		var mm := crowd(mesh("fence"), fc[k].map(func(b: RigidBody3D) -> Transform3D: return b.transform)); for i in fc[k].size(): fc[k][i].set_meta("mm", [mm, i])
	for a: Array in L.inst.pole: var m := inst("pole"); m.position = Vector3(a[0], a[1], a[2]); m.rotation.y = a[3]; add_child(m); var c := CylinderShape3D.new(); c.radius = .16; c.height = 9; fixed(c, Transform3D(Basis(), m.position + Vector3(0, 4.5, 0)))
	for a: Array in L.inst.round: rbody("round", box(Vector3(1.2, 1.35, 1.35)), Vector3.ZERO, Transform3D(Basis(Vector3.UP, a[3]), Vector3(a[0], height(a[0], a[2]) + .8, a[2])), 260).sleeping = true
	var bx := box(Vector3(.95, .42, .5))
	for k in 3:
		for i in 4 - k:
			for j in 2: bales.append(rbody("bale", bx, Vector3.ZERO, Transform3D(Basis(Vector3.UP, 0.02 * (i - 1)), Vector3(20.5 + (i + k * .5) * .98, height(21, 30) + .22 + k * .425, 34.5 + j * .52)), 22))
	for i in 3: rbody("barrel", box(Vector3(.52, .9, .52)), Vector3(0, .45, 0), Transform3D(Basis(), Vector3(16.5 + i * .75, height(17, 36) + .01, 37.5 + (i % 2) * .5)), 18).sleeping = true
	var gp := Vector3(-8.2, height(-8, 40), 41.0); var post := fixed(box(Vector3(.16, 1.6, .16)), Transform3D(Basis(), gp + Vector3(0, .8, 0))); var pm := MeshInstance3D.new(); var pb := BoxMesh.new(); pb.size = Vector3(.16, 1.6, .16); pm.mesh = pb; pm.material_override = M.wood; post.add_child(pm)
	var gate := rbody("gate", box(Vector3(3.4, 1.2, .1)), Vector3(0, .75, 0), Transform3D(Basis(), gp + Vector3(-1.95, 0, 0)), 45); gate.angular_damp = 1.2; var hj := HingeJoint3D.new(); hj.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), gp + Vector3(-.12, .7, 0)); add_child(hj); hj.node_a = hj.get_path_to(post); hj.node_b = hj.get_path_to(gate)
const TWIGS := {fir = "firn", fir2 = "fir2n", pine = "pinen"} # the same trees built from single twigs, for the ones you stand beside; how near is set by twigs()
var hi := {mats = [], nodes = [], pairs = []}
func twigs(d: float) -> void:
	for q: Array in hi.mats: q[0].set_shader_parameter(q[1], d)
	for n: GeometryInstance3D in hi.nodes: n.visible = d > 0; n.visibility_range_end = d + 26.0
	for q: Array in hi.pairs: q[0].visibility_range_begin = d; q[1].visible = d > 0; q[1].visibility_range_end = d
const CARD := {fir = [0, 3, 18.0, .52], pine = [3, 3, 18.5, .52], fir2 = [6, 2, 9.5, .66]} # first picture, how many, height, width for that height
func tree_card(n: String) -> Mesh: # a flat photograph of a tree, for the distance
	if not meshes.has("card_" + n):
		var q: Array = CARD[n]; var w: float = q[2] * q[3] * .5; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Array in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]: st.set_color(Color(q[0] / 8.0, 0, 0)); st.set_uv(Vector2(v[0] * .5 + .5, 1 - v[1])); st.set_uv2(Vector2(q[1], q[2])); st.set_normal(Vector3.UP); st.add_vertex(Vector3(w * v[0], q[2] * v[1], 0))
		st.set_material(M.pines); meshes["card_" + n] = st.commit(); meshes["card_" + n].custom_aabb = AABB(Vector3(-w, 0, -w), Vector3(w * 2, q[2], w * 2))
	return meshes["card_" + n]
func forest() -> void: # the wild edge of the map: real trees close by, photographs beyond, solid trunks where you can walk
	var f := FileAccess.get_file_as_bytes("res://data/forest.bin").to_float32_array(); var cells := {}; var reach: float = M.pines.get_shader_parameter("cut"); var full := {}
	for n: String in CARD:
		var g: ArrayMesh = mesh(n).duplicate(); full[n] = g
		for i in g.get_surface_count(): var m: ShaderMaterial = g.surface_get_material(i).duplicate(); m.set_shader_parameter("only", reach); g.surface_set_material(i, m); hi.mats.append([m, "cut"])
	var cl := {}; var fine := {}
	for n: String in TWIGS:
		var g: ArrayMesh = mesh(TWIGS[n]).duplicate(); fine[n] = g
		for i in g.get_surface_count(): var m: ShaderMaterial = g.surface_get_material(i).duplicate(); g.surface_set_material(i, m); hi.mats.append([m, "only"])
	for i in range(0, f.size(), 6):
		var out := maxf(absf(f[i]), absf(f[i + 2])) > 505; var z := 340.0 if out else 96.0; var k := [["fir", "fir2", "pine"][int(f[i + 4])], floori(f[i] / z), floori(f[i + 2] / z), out]; if not cells.has(k): cells[k] = []
		cells[k].append(Transform3D(Basis(Vector3.UP, f[i + 5]).scaled(Vector3.ONE * f[i + 3]), Vector3(f[i], f[i + 1], f[i + 2])))
		if not out and not pocket: var kc := [k[0], floori(f[i] / 32.0), floori(f[i + 2] / 32.0)]; if not cl.has(kc): cl[kc] = []
		if not out and not pocket: cl[[k[0], floori(f[i] / 32.0), floori(f[i + 2] / 32.0)]].append(cells[k][-1])
	for k: Array in cl: crowd(fine[k[0]], cl[k]); hi.nodes.append(get_child(-1))
	var cards := cells
	if web: # a browser pays for every separate patch, so the far trees come in a few large ones: about 40 instead of 450
		cards = {}
		for k: Array in cells: var big := 3.0 if k[3] else 5.0; var kb := [k[0], floori(k[1] / big), floori(k[2] / big), k[3]]; if not cards.has(kb): cards[kb] = []
		for k: Array in cells: var big := 3.0 if k[3] else 5.0; cards[[k[0], floori(k[1] / big), floori(k[2] / big), k[3]]].append_array(cells[k])
	for k: Array in cards: crowd(tree_card(k[0]), cards[k], 0.0, false)
	for k: Array in cells:
		if k[3]: continue
		crowd(full[k[0]], cells[k], reach + 46.0, tier > 0 or not phone); var b := StaticBody3D.new(); add_child(b); var c := CylinderShape3D.new(); c.radius = .24; c.height = 5; for x: Transform3D in cells[k]: var o := b.create_shape_owner(b); b.shape_owner_add_shape(o, c); b.shape_owner_set_transform(o, Transform3D(Basis(), x.origin + Vector3(0, 2.4, 0)))
func plants() -> void:
	M.blade = M.hay; M.pines = sh("pines", {tex = t("pines.png"), nrm = t("pines_n.png"), cut = 48.0 if phone else 95.0}); forest()
	for n: String in ["oak", "cotton", "elm", "fir", "fir2"]:
		var far := {}
		for a: Array in L.inst[n]:
			var x := Transform3D(Basis(Vector3.UP, a[3]).scaled(Vector3.ONE * a[4]), Vector3(a[0], height(a[0], a[2]) - .05, a[2])); var kind := "pine" if n == "fir" and woods.size() % 3 == 0 else n; var m := inst(kind); m.transform = x; m.visibility_range_end = M.pines.get_shader_parameter("cut") if CARD.has(n) else (62.0 if phone else 130.0); m.lod_bias = 4.0; add_child(m); m.add_to_group("near"); if TWIGS.has(kind) and not pocket: var tw := inst(TWIGS[kind]); m.add_child(tw); hi.pairs.append([m, tw])
			var c := CylinderShape3D.new(); c.radius = .28 * a[4]; c.height = 5
			var k := [floori(a[0] / 160.0), floori(a[2] / 160.0), kind]; if not far.has(k): far[k] = []
			var w := {n = n, i = woods.size(), x = x, near = m, k = k, mi = far[k].size()}; woods.append(w); far[k].append(x)
			if absf(a[0]) < 260 and absf(a[2]) < 300: w.body = fixed(c, Transform3D(Basis(), x.origin + Vector3(0, 2.4, 0)))
		for k: Array in far: var mm := crowd(tree_card(k[2]) if CARD.has(n) else mesh(n + "f"), far[k], 0.0, false); for w: Dictionary in woods: if w.n == n and w.k == k: w.mm = mm
	for n: String in ["rock1", "rock2", "bush"]:
		var cells := {}
		for a: Array in L.inst[n]:
			var k := Vector2i(int(floor(a[0] / 128.0)), int(floor(a[2] / 128.0)))
			if not cells.has(k): cells[k] = []
			cells[k].append(Transform3D(Basis(Vector3.UP, a[3]).scaled(Vector3.ONE * a[4]), Vector3(a[0], a[1], a[2])))
		for k: Vector2i in cells:
			crowd(mesh(n), cells[k], 320.0)
	if phone: field(12.0, 7500, 0.0, .78, .50, 2); field(46.0, 12000, 11.0, 1.50, .54, 2); field(8.0, 2600, 0.0, 1.0, .56, 0)
	else: field(20.0, 26000, 0.0, .80, .50, 3); field(95.0, 72000, 19.0, 1.50, .56, 2); field(12.0, 7000, 0.0, 1.0, .58, 0)
	pebbles(); flowers(24.0 if phone else 48.0, 1500 if phone else 6500)
func tuft() -> ArrayMesh: # fourteen single blades, each curved and tapering to a point, for the grass at your feet
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var nn := PackedVector3Array(); var ix := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 21
	for b in 14:
		var a := r.randf() * TAU; var o := Vector3(cos(a), 0, sin(a)) * sqrt(r.randf()) * .26; var h := r.randf_range(.55, 1.0); var f := r.randf() * TAU; var d := Vector3(cos(f), 0, sin(f)); var s := Vector3(-d.z, 0, d.x) * r.randf_range(.0045, .0085); var lean := r.randf_range(.10, .42); var k := v.size(); var u: float = [.5195, .5715, .9665][b % 3]
		for j in 4:
			var q := j / 3.0; var c := o + d * lean * q * q * h + Vector3.UP * h * (q - .18 * lean * q * q); var w := s * (1.0 - q * q * .92); v.append_array([c - w, c + w]); uv.append_array([Vector2(u - .002, .86 - q * .6), Vector2(u + .002, .86 - q * .6)]); nn.append_array([(Vector3.UP + d * .3 - s * 60.0).normalized(), (Vector3.UP + d * .3 + s * 60.0).normalized()])
			if j < 3: var e := k + j * 2; ix.append_array([e, e + 1, e + 2, e + 1, e + 3, e + 2])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_NORMAL] = nn; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); return m
func field(R: float, count: int, inner: float, wide: float, tall: float, planes: int) -> void: # turf: crossed cards cut out of one long strip of photographed grass; with no planes, the scanned blades themselves
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 7
	for q in planes:
		var a := q * PI / planes + .2; var d := Vector3(cos(a), 0, sin(a)) * wide * .5; var o := Vector3(-sin(a), 0, cos(a)); var k := v.size(); v.append_array([-d - o * .03, d - o * .03, -d + Vector3.UP + o * .10, d + Vector3.UP + o * .10]); uv.append_array([Vector2(q * .37, .99), Vector2(q * .37 + .23, .99), Vector2(q * .37, .02), Vector2(q * .37 + .23, .02)]); ix.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new()
	if planes: m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	var pads := []; pads.resize(8); pads.fill(Vector4(9999, 0, 0, 0)); pads[0] = Vector4(0, 46, 4.4, 3.2); pads[1] = Vector4(-34, -14, 5, 6); pads[2] = Vector4(62, 72, 1.6, 1.6)
	if planes == 0: m = tuft()
	var g := sh("grass", {tex = t("turf.png" if planes else "blades.png"), real = 0.0 if planes else m.get_aabb().end.y, heights = htex, mask = t("dirtmask.png"), ruts = t("ruts.png"), home = HOME, R = R, inner = inner, tall = tall, pads = pads}); m.surface_set_material(0, g); var xs := []
	for i in count: xs.append(Transform3D(Basis(), Vector3(r.randf() * 2 * R, r.randf(), r.randf() * 2 * R)))
	var mm := crowd(m, xs, 0.0, false); mm.custom_aabb = AABB(Vector3(-600, -40, -600), Vector3(1200, 80, 1200)); get_child(-1).layers = 2; grass.append([mm, g, count, planes == 0])
func pebbles() -> void:
	var b := SphereMesh.new(); b.radius = 1.0; b.height = 2.0; b.radial_segments = 6; b.rings = 3; var g := sh("pebble", {heights = htex, mask = t("dirtmask.png"), tex = t("boulder.jpg"), R = 13.0}); b.material = g; var r := RandomNumberGenerator.new(); r.seed = 11; var xs := []; var n := 1800 if phone else 4200
	for i in n: xs.append(Transform3D(Basis(), Vector3(r.randf() * 26.0, 0, r.randf() * 26.0)))
	var mm := crowd(b, xs, 0.0, false); mm.custom_aabb = AABB(Vector3(-600, -40, -600), Vector3(1200, 80, 1200)); get_child(-1).layers = 2; grass.append([mm, g, n, false])
func flowers(R: float, count: int) -> void: # alpha-cut cards: tall grass, daisies, weeds, and reeds in the creek
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 3
	for q in 2:
		var a := q * PI * .55; var d := Vector3(cos(a), 0, sin(a)) * .62; var k := v.size(); v.append_array([-d, d, -d + Vector3.UP, d + Vector3.UP]); uv.append_array([Vector2(0, .985), Vector2(1, .985), Vector2(0, .01), Vector2(1, .01)]); ix.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = v; ar[Mesh.ARRAY_TEX_UV] = uv; ar[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); var g := sh("plants", {tex = t("plants.png"), heights = htex, mask = t("dirtmask.png"), ruts = t("ruts.png"), home = HOME, R = R, pads = grass[0][1].get_shader_parameter("pads")}); m.surface_set_material(0, g); var xs := []
	for i in count: xs.append(Transform3D(Basis(), Vector3(r.randf() * 2 * R, r.randf(), r.randf() * 2 * R)))
	var mm := crowd(m, xs, 0.0, false); mm.custom_aabb = AABB(Vector3(-600, -40, -600), Vector3(1200, 80, 1200)); get_child(-1).layers = 2; grass.append([mm, g, count, false])
# ---- people, animals, pickup
func actors() -> void:
	cam = Camera3D.new(); cam.fov = 62; cam.near = .08; cam.far = 2600; add_child(cam); cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hero = CharacterBody3D.new(); var c := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = .3; cp.height = 1.78; c.shape = cp; c.position.y = .89; hero.add_child(c); hero.position = Vector3(9.5, height(9.5, 36) + .1, 36); hero.floor_snap_length = .4; hero.floor_max_angle = deg_to_rad(50); hero.collision_mask = 1; add_child(hero); man = Rig.new(load("res://models/hand.glb"), M.hand1); hero.add_child(man); walker = Walker.new(self)
	horse = Rig.new(load("res://models/horse.glb"), M.horse0); horse.position = STALL + Vector3(0, height(STALL.x, STALL.z), 0); hyaw = PI + .2; horse.rotation.y = hyaw; add_child(horse)
	for q: Array in [["truck", 15.5, 24.0, .75], ["tractor", -17.0, 23.2, -1.62], ["trailer", -9.0, 23.0, -1.6], ["stocktrailer", -4.0, 27.5, 1.2], ["combine", -98.0, 50.0, -PI / 2]]:
		set(q[0], add_vehicle(q[0], q[1], q[2], q[3]))
	tractor.hook(trailer); veh = truck
	var hdust := puff(horse, Vector3(0, .05, -.5)); hdust.amount_ratio = .4; horse.set_meta("dust", hdust)
	blob(truck, 3.0, 6.0, .62); blob(tractor, 3.4, 5.6, .6); blob(trailer, 3.4, 6.6, .6); blob(combine, 4.6, 9.0, .6); blob(stocktrailer, 3.0, 6.0, .55); blob(horse, 1.3, 2.9, .5); blob(man, 1.0, 1.0, .5)
	sound("field", -15, true); sound("engine", -70, true); sound("hoof", -10); sound("boot", -16); sound("crack", -5); sound("horn", -8); sound("grain", -70, true); sound("rain", -70, true)
	for q: Array in [["chime", -12], ["cash", -11], ["radio", -14], ["thud", -9], ["pour", -12], ["howl", -9], ["shout", -9], ["thunder", -5], ["shot", -4]]: sound(q[0], q[1])
func add_vehicle(k: String, x: float, z: float, y: float) -> Vehicle:
	var v := Vehicle.new(self, k); v.position = Vector3(x, height(x, z) + .12, z); v.rotation.y = y; add_child(v); fleet.append(v); v.body_entered.connect(crash.bind(v))
	if not v.s.has("eyelet"):
		for sd: float in [-1.0, 1.0]: v.dust.append(puff(v, Vector3(sd * absf(v.s.wheels[2][0]), .1, v.s.wheels[2][1] - .3), 1.7 if k in ["tractor", "combine"] else 1.0))
	if k == "atv": blob(v, 1.7, 2.8, .6)
	elif k == "boxtruck": blob(v, 3.4, 8.2, .62)
	return v
func restore(f: Dictionary, me: Array) -> void:
	tractor.unhook()
	for v: Vehicle in fleet: if f.has(v.kind): var q: Array = f[v.kind]; place(v, Vector3(q[0], 0, q[1]), q[2]); if q.size() > 4 and v.s.has("tank"): v.fuel = q[4]
	for v: Vehicle in fleet: if f.has(v.kind) and f[v.kind][3] != "": for t: Vehicle in fleet: if t.kind == f[v.kind][3]: t.hook(v)
	hero.global_position = Vector3(me[0], height(me[0], me[1]) + .2, me[1])
var blobs := []
func blob(n: Node3D, w: float, d: float, a: float) -> void: # soft contact shadow, since phones skip screen-space shading
	var q := PlaneMesh.new(); q.size = Vector2(w, d); q.subdivide_depth = 3; q.subdivide_width = 1; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(.05, .04, .02, a); var g := Gradient.new(); g.set_color(0, Color.WHITE); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.45, Color(1, 1, 1, .8)); var t2 := GradientTexture2D.new(); t2.gradient = g; t2.width = 64; t2.height = 64; t2.fill = GradientTexture2D.FILL_RADIAL; t2.fill_from = Vector2(.5, .5); t2.fill_to = Vector2(1, .5); m.albedo_texture = t2; m.disable_receive_shadows = true
	var o := MeshInstance3D.new(); o.mesh = q; o.material_override = m; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; o.visibility_range_end = 60; add_child(o); o.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; blobs.append([o, n])
func unblob(n: Node3D) -> void:
	for b: Array in blobs.duplicate():
		if b[1] == n: b[0].queue_free(); blobs.erase(b)
func ground() -> void:
	for b: Array in blobs:
		var x: Transform3D = b[1].get_global_transform_interpolated(); var o: MeshInstance3D = b[0]; var y := atan2(x.basis.z.x, x.basis.z.z); var f := Vector3(sin(y), 0, cos(y)); var p := x.origin; var h := height(p.x, p.z); o.visible = p.y - h < 1.2 and b[1].is_visible_in_tree()
		var n := Vector3(height(p.x - .8, p.z) - height(p.x + .8, p.z), 1.6, height(p.x, p.z - .8) - height(p.x, p.z + .8)).normalized(); var s := n.cross(f).normalized(); o.global_transform = Transform3D(s, n, s.cross(n), Vector3(p.x, h + .035, p.z))
var au := {}
func sound(n: String, db: float, on := false) -> void:
	var a := AudioStreamPlayer.new(); var w: AudioStreamWAV = load("res://snd/" + n + ".wav")
	if on: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = int(w.get_length() * w.mix_rate)
	a.stream = w; a.volume_db = db; a.max_polyphony = 4; add_child(a); au[n] = a
	if on: a.play()
var beat := 0
func steps(ph: float, per: int, n: String, db: float) -> void: # one sound each time a foot lands
	var b := int(floor(ph / TAU * per))
	if b == beat: return
	beat = b; au[n].pitch_scale = randf_range(.88, 1.12); au[n].volume_db = db; au[n].play()
func hear(dt: float) -> void:
	if mode == "ride" and hv > .3: steps(horse.ph + .8, 4 if hv < 7.0 else 3, "hoof", -13.0 + hv * .5)
	elif mode == "walk" and hero.velocity.length() > .6: steps(man.ph + 1.0, 2, "boot", -20.0 + hero.velocity.length())
	var e: AudioStreamPlayer = au.engine; var on: bool = mode == "drive" and not veh.dry(); var low: float = {"truck": 1.0, "tractor": .74, "combine": .66, "atv": 1.35, "boxtruck": .82}[veh.kind]; e.pitch_scale = lerpf(e.pitch_scale, low * (.60 + veh.rpm * .78 + absf(gas) * .10 + (.25 if farm.thresh and veh == combine else 0.0)), dt * 5.0); e.volume_db = lerpf(e.volume_db, (-12.0 + absf(veh.throttle) * 5.0) if on else -70.0, dt * (6.0 if on else 3.0))
	au.grain.volume_db = lerpf(au.grain.volume_db, -9.0 if farm.pouring or farm.tipping else (-16.0 if farm.cutting > .3 else -70.0), dt * 6.0)
func puff(p: Node3D, o: Vector3, k := 1.0) -> GPUParticles3D:
	var g := GPUParticles3D.new(); g.amount = 40; g.lifetime = 1.8; g.local_coords = false; g.position = o; g.emitting = true; g.amount_ratio = 0.0; var m := ParticleProcessMaterial.new(); m.direction = Vector3(0, 1, 0); m.spread = 50; m.initial_velocity_min = .4; m.initial_velocity_max = 1.4; m.gravity = Vector3(.5, .15, .3); m.damping_min = .6; m.damping_max = 1.2; m.scale_min = .7 * k; m.scale_max = 1.5 * k; m.angle_min = 0; m.angle_max = 360
	var cv := CurveTexture.new(); var cu := Curve.new(); cu.max_value = 3.0; cu.add_point(Vector2(0, .5)); cu.add_point(Vector2(1, 2.6)); cv.curve = cu; m.scale_curve = cv; var gr := Gradient.new(); gr.set_color(0, Color(.62, .50, .38, .26)); gr.set_color(1, Color(.66, .56, .45, 0)); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt; g.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(.9, .9); var sm := StandardMaterial3D.new(); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.vertex_color_use_as_albedo = true; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.disable_receive_shadows = true; var gi := Gradient.new(); gi.set_color(0, Color.WHITE); gi.set_color(1, Color(1, 1, 1, 0)); var g2 := GradientTexture2D.new(); g2.gradient = gi; g2.fill = GradientTexture2D.FILL_RADIAL; g2.fill_from = Vector2(.5, .5); g2.fill_to = Vector2(1, .5); sm.albedo_texture = g2
	if not phone: sm.proximity_fade_enabled = true; sm.proximity_fade_distance = .6
	q.material = sm; g.draw_pass_1 = q; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_aabb = AABB(Vector3(-15, -3, -15), Vector3(30, 10, 30)); p.add_child(g); return g
func crash(o: Node, v: Vehicle) -> void:
	if o.is_in_group("fence") and o.freeze and v.before.length() * v.mass > 7000.0:
		if o.has_meta("mm"): var q: Array = o.get_meta("mm"); q[0].set_instance_transform(q[1], Transform3D(Basis.from_scale(Vector3.ONE * .001), o.position)); o.get_child(1).visible = true
		o.freeze = false; o.apply_impulse(v.before * 34.0 + Vector3.UP * 70.0, v.global_position - o.global_position + Vector3.UP * .5); v.linear_velocity = v.before * lerpf(.86, .98, clampf(v.mass / 9000.0, 0, 1)); hud.say("You broke a fence panel"); au.crack.play()
func near_action() -> String: var a = ranch.action(); return a.label if a else ""
func nearest() -> Vehicle:
	var best: Vehicle = null; var bd := 99.0
	for v: Vehicle in fleet:
		if v.s.has("eyelet"): continue
		var q := v.global_transform.affine_inverse() * hero.global_position; var d := maxf(absf(q.x) - absf(v.s.wheels[0][0]) - .3, 0) + maxf(absf(q.z) - 2.6, 0)
		if d < 1.9 and d < bd: bd = d; best = v
	return best
func board(v: Vehicle) -> void:
	if ranch.held: ranch.drop()
	ranch.stop_build(); ranch.rifle = false
	mode = "drive"; veh = v; v.driven = true; v.sleeping = false; cruise = 0; hero.get_child(0).disabled = true; snap = true; cyaw = heading(); hero.global_position = v.global_position
	hud.say({"truck": "Pickup", "tractor": "Tractor. Hitch drops or picks up the trailer", "combine": "Harvester. Header down, thresher on, drive into the wheat", "atv": "ATV", "boxtruck": "Box truck. Load it from the back"}[v.kind])
func alight() -> void:
	mode = "walk"; veh.driven = false; veh.throttle = 0; veh.steer = 0; veh.hand = false; cruise = 0; man.visible = true; man.top_level = false; var B := veh.global_basis; hero.global_position = step_out(B); hero.global_position.y = height(hero.position.x, hero.position.z) + .15; face = atan2(B.z.x, B.z.z); hero.velocity = Vector3.ZERO
	for i in 2: await get_tree().physics_frame # solid only once he stands outside: a body that appears inside the machine throws it
	if mode == "walk": hero.get_child(0).disabled = false
func step_out(B: Basis) -> Vector3: # the driver's side, or the first side with nothing in the way
	var q := PhysicsShapeQueryParameters3D.new(); q.shape = box(Vector3(.6, 1.2, .6)); q.exclude = [hero.get_rid(), earth.get_rid()]; var w: float = absf(veh.s.wheels[0][0]) + .95
	for o: Vector3 in [B.x * w, -B.x * w, -B.z * (5.2 if veh.kind == "boxtruck" else 3.8), B.z * 3.8]:
		var p := veh.global_position + o; q.transform = Transform3D(Basis(), Vector3(p.x, height(p.x, p.z) + 1.0, p.z)); if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): return p
	return veh.global_position + B.x * w
func heading() -> float:
	if mode == "drive": return atan2(veh.global_basis.z.x, veh.global_basis.z.z)
	return hyaw if mode == "ride" else cyaw
func focus() -> Vector3: return veh.global_position if mode == "drive" else (horse.position if mode == "ride" else hero.global_position)
func act() -> void:
	var a = ranch.action()
	if a and a.sec == 0: a.act.call()
func mount() -> void: mode = "ride"; hv = 0; cyaw = hyaw; hero.global_position = horse.position; hero.get_child(0).disabled = true; settle(); hud.say("Push forward to walk. Hold Gallop to run")
func dismount() -> void: mode = "walk"; hero.get_child(0).disabled = false; hero.global_position = horse.position + Vector3(cos(hyaw), .15, -sin(hyaw)) * 1.15; face = hyaw; hv = 0; horse.rotation.x = 0.0; go_stall(); settle()
func settle() -> void: walker.still(); hero.reset_physics_interpolation(); snap = true
func alight_() -> void: alight(); settle()
func go_stall() -> void:
	if Vector2(horse.position.x - STALL.x, horse.position.z - STALL.z).length() < 7.0: home()
	else: hud.say("The horse waits here, then goes home when you leave")
func home() -> void: horse.position = STALL + Vector3(0, height(STALL.x, STALL.z), 0); hyaw = PI + .2; horse.rotation.y = hyaw; horse.reset_physics_interpolation()
func keys() -> void:
	if hud.touching: return
	var k := func(a: Key, b: Key) -> float: return 1.0 if Input.is_key_pressed(a) or Input.is_key_pressed(b) else 0.0
	stick = Vector2(k.call(KEY_D, KEY_RIGHT) - k.call(KEY_A, KEY_LEFT), k.call(KEY_S, KEY_DOWN) - k.call(KEY_W, KEY_UP)); run = Input.is_key_pressed(KEY_SHIFT); duck = Input.is_key_pressed(KEY_Z if web else KEY_CTRL); gas = -stick.y; wheel = -stick.x; if ranch and ranch.seat != "": stick.x = 0.0
	veh.hand = mode == "drive" and Input.is_key_pressed(KEY_SPACE)
func _physics_process(dt: float) -> void:
	if not ready_: return
	time += dt; if not args.has("test") and not args.has("shot"): keys()
	var dir := Vector3(sin(cyaw), 0, cos(cyaw)) * -stick.y + Vector3(-cos(cyaw), 0, sin(cyaw)) * stick.x
	if mode == "walk":
		walker.go(dt, dir)
	elif mode == "ride": ride(dt, dir)
	elif mode == "drive":
		if absf(gas) > .1 and (gas < 0 or cruise <= 0): cruise = 0.0
		veh.throttle = clampf((cruise - veh.speed) * .9, -.4, 1.0) if cruise > 0 and gas <= .1 else gas; veh.steer = wheel; hero.global_position = veh.global_position; veh.body.set_instance_shader_parameter("stop", 1.0 if veh.throttle * veh.speed < -.3 or veh.hand else 0.0)
	farm.work(dt); sell(dt)
	if mode != "ride":
		horse.graze = lerpf(horse.graze, .9 if sin(time * .16) > .3 else 0.0, dt); horse.quad(0.0, dt); var off = horse.position.distance_to(cam.global_position)
		if Vector2(horse.position.x - STALL.x, horse.position.z - STALL.z).length() > .1 and (off > 90.0 or (off > 32.0 and not cam.is_position_in_frustum(horse.position + Vector3.UP))): home()
	for v: Vehicle in fleet:
		if v.dust.size() == 0: continue
		var q := clampf(absf(v.speed) / (12.0 if v.kind in CABS else 5.0), 0, 1) * (v.surf[2] * .8 + .03) * float(v.ground > 1) + v.slip * .5
		for g: GPUParticles3D in v.dust: g.amount_ratio = clampf(q, 0, 1); g.emitting = q > .04
	var hd: GPUParticles3D = horse.get_meta("dust"); hd.emitting = mode == "ride" and hv > 4.0 and dirt(horse.position.x, horse.position.z) > .3
	hear(dt)
	if spinning: spinning.rotation.z += dt * 1.6
func ride(dt: float, dir: Vector3) -> void:
	var push := dir.length(); var top := (12.5 if run else 4.4) * minf(push, 1.0); var turn := 0.0
	if push > .15:
		var d := wrapf(atan2(dir.x, dir.z) - hyaw, -PI, PI); turn = clampf(d * 1.6, -1, 1); hyaw += clampf(d, -1, 1) * dt * lerpf(2.7, 1.5, clampf(hv / 12.0, 0, 1)); top *= lerpf(1.0, .35, clampf(absf(d) - .5, 0, 1))
	hv = move_toward(hv, top, dt * (4.6 if top > hv else 7.0)); hero.get_child(0).disabled = false; hero.global_position = horse.position + Vector3(0, .05, 0); var f := Vector3(sin(hyaw), 0, cos(hyaw)); hero.velocity = f * hv + Vector3(0, -3, 0); hero.move_and_slide(); var got := Vector2(hero.get_real_velocity().x, hero.get_real_velocity().z).length(); hv = minf(hv, got + 1.2); var p := hero.global_position; var ahead := height(p.x + f.x, p.z + f.z) - height(p.x - f.x, p.z - f.z); p.y = height(p.x, p.z)
	horse.position = p; horse.rotation = Vector3(lerpf(horse.rotation.x, -atan2(ahead, 2.0) * .8, dt * 6.0), hyaw, 0); horse.graze = lerpf(horse.graze, 0.0, dt * 5.0); horse.quad(hv, dt, 1.25, turn); hero.global_position = p; var bob := absf(sin(horse.ph + .4)) * clampf(hv / 12.0, 0, 1) * .11
	man.position = Vector3(0, .56 + bob, 0); man.rotation.y = hyaw; man.tw = horse.ph; man.walk(hv, dt, "ride")
func _process(dt: float) -> void:
	if not ready_ or args.has("free"): return
	if not ranch.started: title(dt); reflect(); return
	seat(); view(dt); ground(); chevrons(); reflect(); lit(dt)
const CABS := ["truck", "boxtruck"] # closed cabs: the driver is not drawn
var shoulder := 0.0 # 1 while setting something down: closer, and to one side so his back is out of the way
func view(dt: float) -> void:
	idle += dt; var foc: Vector3; var dist := 3.6; var up := 1.55; var X := veh.get_global_transform_interpolated(); var inside = view_ == 1 or ranch.rifle; var keep_: Array[RID] = [hero.get_rid()]
	var wide := 0.0
	match mode:
		"walk": foc = hero.get_global_transform_interpolated().origin + Vector3(0, walker.ups - .42 * walker.low - .10 * walker.dip, 0); wide = clampf(walker.pace - 3.0, 0, 3.2) * 1.3; dist = 5.2 if view_ == 2 else 3.6; shoulder = lerpf(shoulder, 1.0 if ranch.W.placing else 0.0, 1.0 if snap else 1.0 - exp(-dt * 8.0)); dist = lerpf(dist, 2.5, shoulder)
		"ride":
			foc = horse.get_global_transform_interpolated().origin; dist = 5.4 + hv * .07 + (2.5 if view_ == 2 else 0.0); up = 2.0
			if idle > 1.2 and hv > 1.0: cyaw = lerp_angle(cyaw, hyaw, dt * 1.4)
		"drive":
			foc = X.origin; dist = (veh.s.cam[0] + absf(veh.speed) * .05 + (3.0 if veh.towing else 0.0)) * (1.6 if view_ == 2 else 1.0); up = veh.s.cam[1]
			for v: Vehicle in fleet: keep_.append(v.get_rid())
			if idle > 1.0: cyaw = lerp_angle(cyaw, heading(), 1.0 - exp(-dt * 2.6)); pitch = lerpf(pitch, -.10 if inside else (-.34 if view_ == 2 else -.20), dt)
	pitch = clampf(pitch, -1.1, .5); var d := Vector3(sin(cyaw) * cos(pitch), sin(pitch), cos(cyaw) * cos(pitch)); wide += clampf(maxf(hv if mode == "ride" else 0.0, absf(veh.speed) * .6 if mode == "drive" else 0.0) * .9, 0, 12)
	if ranch.close != Vector3.ZERO: # lean in over the work, as if looking down at your own hands
		var at = ranch.close; var o = foc - at; o.y = 0; var ep = at + o.normalized() * clampf(o.length(), .75, 1.0) + Vector3(0, .62, 0); cam.global_position = ep if snap else cam.global_position.lerp(ep, minf(1, dt * 7)); snap = false; var X2 := cam.global_transform.looking_at(at); cam.global_basis = cam.global_basis.slerp(X2.basis, minf(1, dt * 9)).orthonormalized() if not args.has("shot") else X2.basis; cam.fov = lerpf(cam.fov, 58.0, dt * 6); man.visible = false; camd = .7; field_eye(); return
	if inside: # eyes of the driver, rider or walker
		var eyep := X * Vector3(veh.s.eye) if mode == "drive" else foc + Vector3(0, walker.eye() if mode == "walk" else 2.32 + absf(sin(horse.ph + .4)) * clampf(hv / 12.0, 0, 1) * .08, 0) + Vector3(sin(cyaw), 0, cos(cyaw)) * .12
		cam.global_position = eyep; cam.look_at(eyep + d, X.basis.y if mode == "drive" else Vector3.UP); cam.fov = lerpf(cam.fov, 20.0 if ranch.aim else 70.0 + wide * .5, dt * 9.0); man.visible = false; field_eye(); return
	man.visible = ranch.started and not (mode == "drive" and veh.kind in CABS); foc.y += up
	var side := Vector3(-cos(cyaw), 0, sin(cyaw)) * (lerpf(.35, .85, shoulder) if mode == "walk" else 0.0); var q := PhysicsRayQueryParameters3D.create(foc, foc - d * (dist + .3) + side, 1, keep_); var h := get_world_3d().direct_space_state.intersect_ray(q); var want := minf(dist, foc.distance_to(h.position) - .3) if h else dist; camd = want if snap or want < camd else lerpf(camd, want, dt * 4.0); snap = false
	side *= clampf(camd / dist, .2, 1.0); var pos := foc - d * maxf(camd, .7) + side; pos.y = maxf(pos.y, height(pos.x, pos.z) + .3); cam.global_position = pos; cam.look_at(foc + side + d * 3.0); cam.fov = lerpf(cam.fov, 62.0 + wide, dt * 3.0); field_eye()
func title(dt: float) -> void: front.film(dt); field_eye(); ground()
func begin() -> void:
	front.leave(); ranch.started = true; hud.fade = 1.0; snap = true; ranch.snd("chime")
	if ranch.S.chapter == 0: face = PI * .85; cyaw = atan2(ranch.wade.position.x - hero.position.x, ranch.wade.position.z - hero.position.z)
	if ranch.S.free and ranch.S.tut == -2: ranch.tutor.begin(); return
	if ranch.S.tut >= 0: ranch.tutor.enter(); return
	if ranch.S.free: hud.say("Your ranch, your pace. %s" % ("The book lists the day" if hud.touching else "J opens the ranch book")); return
	if ranch.S.chapter > 0: var c: int = ranch.S.chapter; ranch.queue = Ranch.STORY[c][1].duplicate(); ranch.next_line(); hud.banner = 4.0
func seat() -> void: # the driver sits in the cab, so he follows the machine as drawn, not as simulated
	if mode != "drive" or veh.kind in CABS: man.top_level = false; return
	man.top_level = true; man.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var o: Vector3 = {"tractor": Vector3(0, .70, -.60), "atv": Vector3(0, .02, -.19)}.get(veh.kind, Vector3(0, 1.74, 1.46)); man.global_transform = veh.get_global_transform_interpolated() * Transform3D(Basis(), o); man.walk(0, get_process_delta_time(), "bars" if veh.kind == "atv" else "sit")
const PLACES := {"Yard": Vector3(14, 0, 30), "Stable": Vector3(0, 0, 38), "House": Vector3(-24, 0, -8), "Grain bins": Vector3(80, 0, -27), "Wheat field": Vector3(-104, 0, 38), "Pasture": Vector3(36, 0, 30), "Town store": Vector3(165, 0, -101), "Timber": Vector3(44, 0, 236)}
func place_name() -> String:
	var p := focus(); var b := "Open range"; var bd := 60.0
	if Farm.F.grow(6).has_point(Vector2(p.x, p.z)): return "Wheat field"
	for n: String in PLACES:
		var d := Vector2(p.x - PLACES[n].x, p.z - PLACES[n].z).length()
		if d < bd: bd = d; b = n
	return b
func travel(n: String) -> void:
	if ranch.held: hud.say("Put that down first"); return
	for c: Dictionary in ranch.coyotes: if c.mode == "stalk" and ranch.near(c.r.position, 60): hud.say("Not with coyotes this close"); return
	if mode == "drive" and veh.dry(): hud.say("Out of fuel"); return
	if mode == "drive": veh.fuel = minf(veh.fuel, maxf(.3, veh.fuel - veh.s.burn * .5 * focus().distance_to(PLACES[n]) / veh.s.top))
	ranch.S.hour += minf(1.5, .1 + Vector2(focus().x - PLACES[n].x, focus().z - PLACES[n].z).length() / 400.0); hud.fade = 1.0
	var p: Vector3 = PLACES[n]; var y: float = {"Grain bins": PI, "Wheat field": -PI / 2}.get(n, 0.0)
	if mode == "drive": place(veh, p, y)
	elif mode == "ride": horse.position = Vector3(p.x, height(p.x, p.z), p.z); hyaw = y; hv = 0; hero.global_position = horse.position; horse.reset_physics_interpolation()
	else: hero.global_position = Vector3(p.x, height(p.x, p.z) + .1, p.z); hero.velocity = Vector3.ZERO; hero.reset_physics_interpolation()
	cyaw = y; snap = true; cruise = 0; hud.say(n)
func place(v: Vehicle, p: Vector3, y: float) -> void: # moves a machine, and its trailer with it
	var tw := v.towing
	if tw: v.unhook()
	for q: Vehicle in ([v, tw] if tw else [v]): q.linear_velocity = Vector3.ZERO; q.angular_velocity = Vector3.ZERO; q.sleeping = false; q.global_transform = Transform3D(Basis(Vector3.UP, y), Vector3(p.x, height(p.x, p.z) + .1, p.z)); q.reset_physics_interpolation()
	if tw: v.hook(tw)
func next_view() -> void: view_ = (view_ + 1) % 3; snap = true; idle = 9.0; hud.say(["Behind", "First person" if mode != "drive" else "From the cab", "Wide"][view_])
func next_vehicle() -> void: # step straight into the next machine
	var l := fleet.filter(func(v: Vehicle) -> bool: return not v.s.has("eyelet")); var i := l.find(veh) + 1 if mode == "drive" else 0
	if ranch.coyotes.size(): hud.say("Not with coyotes about"); return
	if mode == "drive": alight()
	elif mode == "ride": dismount()
	hud.fade = 1.0; board(l[i % l.size()])
func jump() -> void:
	walker.ask = 0.0
func tool(n: String) -> void:
	match n:
		"rifle": ranch.draw_rifle(); return
		"fire": ranch.shoot(); return
		"aim": ranch.aim = not ranch.aim; return
		"turn": ranch.ghostry += PI / 4; return
		"cancel": ranch.stop_build(); return
		"shout": ranch.noise(); return
		"torch": torchon = not torchon; return
	if mode != "drive": return
	match n:
		"header": farm.down = not farm.down; hud.say("Header down" if farm.down else "Header up")
		"thresh": farm.thresh = not farm.thresh; hud.say("Thresher running" if farm.thresh else "Thresher off")
		"pipe": farm.out = not farm.out; hud.say("Pipe out. Park the trailer under it" if farm.out else "Pipe folding in")
		"light": lamps = not lamps; lights()
		"horn": ranch.noise()
		"music": ranch.dealer.radio.turn()
		"cruise": cruise = 0.0 if cruise > 0 else maxf(veh.speed, 1.2); hud.say("Cruise %d km/h" % roundi(cruise * 3.6) if cruise > 0 else "Cruise off")
		"tip":
			if veh.towing != trailer or not at_bins(): hud.say("Drive the grain trailer to the bins to unload")
			else: farm.tipping = not farm.tipping and farm.box > 0
		"hitch":
			if farm.gear != "" and veh == tractor: hud.say("Take the field tool off first")
			else: couple()
		"gear":
			if veh == tractor: farm.swap_gear()
		"lower":
			if veh == tractor and farm.gear != "": farm.low = not farm.low; hud.say("Lowering" if farm.low else "Lifting and folding")
		"seed":
			if farm.gear == "drill": farm.next_seed()
func couple() -> void:
	if veh.towing: veh.unhook(); hud.say("Trailer dropped"); return
	if veh.kind in ["combine", "atv", "boxtruck"]: hud.say("No drawbar on this one"); return
	var best: Vehicle = null; var bd := 1e9; var at: Vector3 = veh.global_transform * Vector3(veh.s.hitch)
	for t: Vehicle in [trailer, stocktrailer]:
		var d := at.distance_to(t.global_transform * Vector3(t.s.eyelet))
		if not t.tower and d < bd: bd = d; best = t
	if not best: hud.say("No free trailer"); return
	if bd > 9.0: hud.say("%s is %d m away. Back up to it" % [best.s.label, int(bd)]); return
	if veh.kind == "truck" and best == trailer and farm.box > 60: hud.say("Too heavy for the pickup"); return
	if bd > 1.8: # Wade backs it up for you
		var X := best.global_transform; var y := best.rotation.y; var e := X * Vector3(best.s.eyelet); veh.linear_velocity = Vector3.ZERO; veh.angular_velocity = Vector3.ZERO; veh.global_transform = Transform3D(Basis(Vector3.UP, y), Vector3.ZERO); veh.global_position = e - veh.global_basis * Vector3(veh.s.hitch); veh.global_position.y = height(veh.global_position.x, veh.global_position.z) + .08; veh.reset_physics_interpolation(); hud.fade = 1.0; snap = true
	veh.hook(best); hud.say("%s hitched" % best.s.label)
var tail: OmniLight3D; var torch: SpotLight3D; var torchon := false; var dusk := false
func lit(dt: float) -> void: # red glow behind the machine, and the hand torch
	if not tail:
		tail = OmniLight3D.new(); tail.light_color = Color(1, .10, .06); tail.omni_range = 4.6; tail.omni_attenuation = 1.3; add_child(tail); torch = SpotLight3D.new(); torch.spot_range = 34; torch.spot_angle = 24; torch.spot_angle_attenuation = .55; torch.spot_attenuation = .75; torch.light_color = Color(1, .95, .86); torch.light_energy = 0.0; torch.light_volumetric_fog_energy = .3; add_child(torch)
		for l: Light3D in [tail, torch]: l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var back := mode == "drive" and not veh.s.has("eyelet"); var braking: bool = back and (veh.throttle * veh.speed < -.3 or veh.hand); var e := (2.6 if braking else (.8 if lamps else 0.0)) if back else 0.0; tail.light_energy = lerpf(tail.light_energy, e, minf(1, dt * 12)); tail.visible = tail.light_energy > .02
	if back: var X := veh.get_global_transform_interpolated(); tail.global_position = X * Vector3(0, .75, {"truck": -3.3, "tractor": -2.4, "combine": -5.2, "boxtruck": -4.0}.get(veh.kind, -1.6))
	if ranch.night > .55 and not dusk: dusk = true; torchon = true
	elif ranch.night < .2: dusk = false
	var on := torchon and mode != "drive"; torch.visible = on; torch.light_energy = 9.0 if on else 0.0
	if on: var d := -cam.global_basis.z; torch.global_position = (cam.global_position if view_ == 1 or ranch.rifle else focus() + Vector3(0, 2.2 if mode == "ride" else 1.35, 0) + Vector3(sin(cyaw), 0, cos(cyaw)) * .35) + Vector3(-cos(cyaw), 0, sin(cyaw)) * .22; torch.look_at(torch.global_position + (d + Vector3(0, -.02, 0)).normalized())
func lights() -> void: # beams, glow and glass follow the switch
	for l: Node in lampn: l.queue_free()
	lampn.clear(); for v: Vehicle in fleet: v.body.set_instance_shader_parameter("on", 1.0 if lamps and v == veh else 0.0)
	if not lamps: return
	var big: bool = veh.kind == "combine"
	for x: float in [-.6, .6]:
		var l := SpotLight3D.new(); l.position = Vector3(x, 3.6 if big else 1.05, 2.9 if big else {"truck": 2.45, "tractor": 2.2, "boxtruck": 3.05}.get(veh.kind, 1.0)); l.rotation = Vector3(.12, PI, 0); l.spot_range = 45; l.spot_angle = 32; l.light_energy = 16.0; l.light_color = Color(1, .94, .84); l.light_volumetric_fog_energy = .5; veh.add_child(l); lampn.append(l); glow(l, 1.0, .9); beam(l, 13.0, 2.6, .07)
var night_ := 0.0; var lampm: Array = []
func glow(p: Node3D, power: float, size: float) -> MeshInstance3D: # soft halo in front of a bulb
	if not M.has("halo"): M.halo = sh("halo", {}); M.beam = sh("beam", {})
	var q := QuadMesh.new(); q.size = Vector2(size, size); var m := MeshInstance3D.new(); m.mesh = q; m.material_override = M.halo; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 1.0; p.add_child(m); m.set_instance_shader_parameter("power", power); return m
func beam(p: Node3D, long: float, wide: float, power: float) -> MeshInstance3D: # cone along the light's own direction
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 20
	for i in n: for q: Array in [[i, 0], [i + 1, 0], [i, 1], [i + 1, 0], [i + 1, 1], [i, 1]]: var a: float = q[0] * TAU / n; var d := Vector3(cos(a), sin(a), 0); st.set_normal(d); st.set_uv(Vector2(0, q[1])); st.add_vertex(d * (wide if q[1] else .09) + Vector3(0, 0, -long * q[1]))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var b: ShaderMaterial = M.beam.duplicate(); b.set_shader_parameter("power", power); m.material_override = b; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.add_child(m); return m
# ---- the creek mirror and the morning mist
const CREEK := -4.15; var mirror: SubViewport; var mcam: Camera3D; var woodfog: FogVolume; var creekfog: FogVolume; var mistm: ShaderMaterial; var tock := 0
func creek_x(z: float) -> float: return 338 + sin(z * .0062) * 70 + sin(z * .017 + 2) * 22
func mirrors() -> void:
	cam.cull_mask = 0xFFFFF & ~262144; mirror = SubViewport.new(); mirror.size = Vector2i(512, 256); mirror.use_hdr_2d = true; mirror.positional_shadow_atlas_size = 0; mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(mirror); mcam = Camera3D.new(); mcam.cull_mask = 1 | 262144; mcam.far = 900; mcam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mirror.add_child(mcam); mcam.current = true; M.creek.set_shader_parameter("mirror", mirror.get_texture())
	if phone:
		mistm = sh("mist", {}); var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = mistm; var g := RandomNumberGenerator.new(); g.seed = 8; var xs := []
		for i in 96: var z := g.randf_range(-260, 330) if i < 64 else g.randf_range(262, 470); var x := creek_x(z) + g.randf_range(-34, 34) if i < 44 else (g.randf_range(30, 250) if i < 64 else g.randf_range(-70, 290)); xs.append(Transform3D(Basis.from_scale(Vector3(g.randf_range(34, 62), g.randf_range(3.5, 6.5) if i < 64 else g.randf_range(8, 14), 1)), Vector3(x, height(x, z) + (1.7 if i < 64 else 4.0), z)))
		var mm := crowd(q, xs, 0.0, false); mm.custom_aabb = AABB(Vector3(-600, -20, -600), Vector3(1200, 60, 1200)); get_child(-1).layers = 2
	else: creekfog = FogVolume.new(); creekfog.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX; creekfog.size = Vector3(300, 16, 1024); creekfog.position = Vector3(330, 1, 0); creekfog.material = sh("creekfog", {}); add_child(creekfog); woodfog = FogVolume.new(); var wf := woodfog; wf.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX; wf.size = Vector3(420, 22, 270); wf.position = Vector3(112, 7, 370); wf.material = sh("creekfog", {amount = .010, low = 1.0}); add_child(wf)
func reflect() -> void: # the mirror camera is the player's camera flipped under the water line
	var p := cam.global_position; var on: bool = (tier > 0 or not phone) and absf(p.x - creek_x(p.z)) < 170 and p.y > CREEK; M.creek.set_shader_parameter("seen", 1.0 if on else 0.0); tock += 1
	if not on: mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED; return
	var B := cam.global_basis; var f := Vector3(1, -1, 1); mcam.global_transform = Transform3D(Basis(B.x * f, -B.y * f, B.z * f), Vector3(p.x, 2 * CREEK - p.y, p.z)); mcam.fov = cam.fov
	if not phone or tier == 2 or tock % 2 == 0: mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
func at_bins() -> bool: return Vector2(trailer.position.x - 80, trailer.position.z + 31).length() < 24
func sell(dt: float) -> void: # the trailer empties into the bins; the Market sells it from there
	if not farm.tipping: return
	var room: float = ranch.S.bins * 1500.0 - ranch.in_bins()
	if farm.box <= 0 or room <= 0 or not at_bins(): farm.tipping = false; hud.say("Trailer empty" if farm.box <= 0 else ("The bins are full. Sell some wheat" if room <= 0 else "Too far from the bins")); ranch.save_game(); return
	var g := minf(minf(farm.box, room), dt * 40.0); farm.box -= g; ranch.store(farm.bkind, g); farm.set_load(trailer, farm.box)
var goalt := -9.0; var goal_ := {}
func goal() -> Dictionary: # the current job, where it is, and how far
	if absf(time - goalt) > .2: goalt = time; goal_ = ranch.job()
	var p := focus(); if goal_.name == "": goal_.at = p
	goal_.dist = Vector2(p.x - goal_.at.x, p.z - goal_.at.z).length(); return goal_
var star := AStar2D.new(); var route: Array = []; var rt := -9.0
const NODES := [Vector2(12, 26), Vector2(10, -2), Vector2(4, -42), Vector2(4, -92), Vector2(165, -96), Vector2(-20, 19), Vector2(-60, 24.5), Vector2(-106, 30.5), Vector2(34, -24), Vector2(62, -29), Vector2(80, -30), Vector2(16, 70), Vector2(16, 120), Vector2(15, 200), Vector2(40, 262), Vector2(-240, 31), Vector2(-370, 31), Vector2(-117, 60), Vector2(-117, 200)]
const LINKS := [0, 1, 1, 2, 2, 3, 3, 4, 1, 5, 0, 5, 5, 6, 6, 7, 1, 8, 8, 9, 9, 10, 2, 8, 0, 11, 11, 12, 12, 13, 13, 14, 7, 15, 15, 16, 7, 17, 17, 18]
func path() -> Array:
	var a := Vector2(focus().x, focus().z)
	if time - rt < .4 and route.size(): route[0] = a; return route
	rt = time
	if star.get_point_count() == 0:
		for i in NODES.size(): star.add_point(i, NODES[i])
		for i in range(0, LINKS.size(), 2): star.connect_points(LINKS[i], LINKS[i + 1])
	var g := goal(); var b := Vector2(g.at.x, g.at.z); route = [a]
	if g.dist < 6: return route
	if g.dist > 45:
		var w := Array(star.get_point_path(star.get_closest_point(a), star.get_closest_point(b)))
		if w.size() > 1 and a.distance_to(w[1]) < w[0].distance_to(w[1]): w.pop_front()
		route.append_array(w)
	route.append(b); return route
var chev: MultiMeshInstance3D
func arrows_() -> void:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Vector2 in [Vector2(0, .9), Vector2(-1.1, -.2), Vector2(-1.1, -.8), Vector2(0, .9), Vector2(-1.1, -.8), Vector2(0, .3), Vector2(0, .9), Vector2(0, .3), Vector2(1.1, -.8), Vector2(0, .9), Vector2(1.1, -.8), Vector2(1.1, -.2)]: s.set_normal(Vector3.UP); s.add_vertex(Vector3(q.x, 0, q.y))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = s.commit(); mm.instance_count = 9; chev = MultiMeshInstance3D.new(); chev.multimesh = mm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; chev.material_override = m; chev.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; chev.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 100, 1200)); chev.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(chev)
func chevrons() -> void: # glowing arrows on the ground along the route
	var q := path(); chev.visible = mode == "drive" and goal().dist > 40 and farm.cutting < .3 and q.size() > 1
	if not chev.visible: return
	var at := 6.5; var k := 0; var seg := 0; var used := 0.0
	while k < 9:
		var l: float = q[seg].distance_to(q[seg + 1])
		if at - used > l:
			used += l; seg += 1
			if seg >= q.size() - 1: break
			continue
		var p: Vector2 = q[seg].lerp(q[seg + 1], (at - used) / maxf(l, .01)); var d: Vector2 = (q[seg + 1] - q[seg]).normalized(); var n := Vector3(height(p.x - 1, p.y) - height(p.x + 1, p.y), 2, height(p.x, p.y - 1) - height(p.x, p.y + 1)).normalized(); var f := Vector3(d.x, 0, d.y); var sd := n.cross(f).normalized()
		chev.multimesh.set_instance_transform(k, Transform3D(sd, n, sd.cross(n), Vector3(p.x, height(p.x, p.y) + .10, p.y))); chev.multimesh.set_instance_color(k, Color(.75, .97, 1, (.62 - k * .06) * (.65 + .35 * sin(time * 5.0 - k * .9)))); k += 1; at += 5.0
	chev.multimesh.visible_instance_count = k
func field_eye() -> void:
	var f := cam.global_position; M.ground.set_shader_parameter("eye", f); for q: Array in M.close: q[0].set_shader_parameter("eye", f)
	if farm: farm.eye(f, -cam.global_basis.z)
	for g: Array in grass:
		g[1].set_shader_parameter("eye", f - cam.global_basis.z * (g[1].get_shader_parameter("R") * .45)); g[1].set_shader_parameter("hole", f - cam.global_basis.z * (grass[0][1].get_shader_parameter("R") * .45)) # the outer grass starts where the inner patch ends
		g[1].set_shader_parameter("push", horse.position if mode == "ride" else hero.global_position)
var lean := false # below Low, for graphics built into the processor: less grass and no twigs, the trees as flat pictures sooner
func fine() -> float: return clampf(1.35 / maxf(1.0, DisplayServer.screen_get_scale()), .3, 1.0) if web else 1.0 # the page is as sharp as the screen; the 3D view behind the text is not drawn at every pixel of a Retina screen
var cap := 1.0; var res := 1.0; var top := 1.0; var auto := true; var late := 0; var easy := 0; var best := 3 # the game climbs to Ultra by itself; Cinematic is chosen by hand
const LEVELS := ["Low", "Medium", "High", "Ultra", "Cinematic"]
func pace(ms: float) -> void: # called once a second. First it changes how many pixels are drawn, then the graphics level, to fit whatever computer this is
	var w := get_window(); var gpu := RenderingServer.viewport_get_measured_render_time_gpu(w.get_viewport_rid()) if not web else (5.0 if ms < 17.6 else 0.0); var slow := ms > 24.0; late = late + 1 if slow else 0; easy = easy + 1 if not slow and gpu > .1 and gpu < 9.0 else 0
	if slow and res > .5: top = maxf(.5, res - .03); res = maxf(.5, res - (.12 if ms > 34.0 else .06)); easy = 0
	elif easy > 3 and res < minf(cap, top): res = minf(minf(cap, top), res + .04)
	if auto and late >= 5 and res <= .51 and tier == 0 and phone and not lean: lean = true; late = 0; easy = 0; apply(); keep("lean", true); hud.say("Lightest graphics, for a smoother game")
	if auto and late >= 5 and res <= .51 and tier > 0: best = tier - 1; tier -= 1; late = 0; easy = 0; apply(); hud.say("Graphics set to %s for a smoother game" % LEVELS[tier])
	elif auto and easy > 25 and res >= cap - .01 and tier < mini(best, 2 if phone else 3): tier += 1; easy = 0; apply(); hud.say("This computer has room to spare. Graphics set to %s" % LEVELS[tier])
	if absf(w.scaling_3d_scale - res * fine()) > .005: w.scaling_3d_scale = res * fine()
func apply() -> void:
	tier = clampi(tier, 0, 2 if phone else 4); lean = lean and tier == 0 and phone
	get_tree().root.mesh_lod_threshold = (6.0 if lean else 2.0) if phone and tier == 0 else 1.0 # how many pixels a simpler shape may be off
	var v := get_viewport(); var w := get_window(); cap = .62 if lean else [0.72, .85, 1.0][tier] if phone else [.70, .85, 1.0, 1.0, 1.0][tier]; res = cap; top = cap; RenderingServer.viewport_set_measure_render_time(w.get_viewport_rid(), not web); w.scaling_3d_scale = res * fine(); w.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if OS.get_name() == "macOS" and "apple" in RenderingServer.get_video_adapter_name().to_lower() else (Viewport.SCALING_3D_MODE_BILINEAR if phone else Viewport.SCALING_3D_MODE_FSR); w.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][tier] if phone else [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X, Viewport.MSAA_8X][tier]; w.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if phone and tier == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	twigs(0.0 if pocket or lean else ([10.0, 18.0, 28.0][tier] if phone else [12.0, 20.0, 30.0, 38.0, 50.0][tier]))
	for g in grass: g[0].visible_instance_count = int(g[2] * (.45 if lean else 1.0) * ([.0 if pocket else .3, .3 if phone else .25, .6, 1.0, 1.0][tier] if g[3] else ([.45, .75, 1.0][tier] if phone else [.35, .55, .75, 1.0, 1.0][tier])))
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if phone and tier < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = [45.0, 70.0, 110.0][tier] if phone else [80.0, 120.0, 180.0, 260.0, 380.0][tier]
	if web and tier == 0: sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; sun.directional_shadow_max_distance = 34.0 # one shadow picture instead of two: far fewer things to draw
	env.adjustment_contrast = .97 if web else (1.07 if phone else 1.16); env.adjustment_saturation = .76 if web else (.84 if phone else .94)
	env.glow_enabled = not phone or tier > 0; env.glow_intensity = .55; env.glow_bloom = .03; env.glow_hdr_threshold = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][tier] if phone else [RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA][tier]); sun.light_angular_distance = 0.0 if tier < (2 if phone else 3) else .5; sun.shadow_blur = 1.5 if tier < (2 if phone else 3) else 1.0; sun.shadow_normal_bias = 1.2 if phone else 2.0; RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM if tier >= 2 else RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_LOW)
	var vs := get_viewport().get_visible_rect().size; var mh: int = [256, 256, 400][tier] if phone else [384, 512, 640, 720, 1080][tier]; if mirror: mirror.size = Vector2i(int(mh * vs.x / maxf(vs.y, 1.0)), mh)
	env.ssao_enabled = not phone and tier > 0; env.ssao_radius = 1.4; env.ssao_intensity = 2.4; env.ssil_enabled = not phone and tier >= 3; env.ssil_intensity = .8; env.ssr_enabled = not phone and tier >= 3; env.ssr_max_steps = 48; env.volumetric_fog_enabled = not phone and tier > 0 and load("res://gpu.gd").fog(); env.volumetric_fog_albedo = Color(.95, .93, .88); env.volumetric_fog_anisotropy = .65; env.volumetric_fog_length = 200; env.volumetric_fog_temporal_reprojection_enabled = not args.has("shot"); env.volumetric_fog_detail_spread = 1.6; env.volumetric_fog_ambient_inject = .25; env.volumetric_fog_sky_affect = 0.0
	if v: v.positional_shadow_atlas_size = 0 if phone else 2048
	RenderingServer.directional_shadow_atlas_set_size(2048 if phone else [2048, 4096, 4096, 8192, 16384][tier], true)
	if M.has("close"): var fine := tier > 0 or not phone; M.close[0][1].visible = fine; M.close[1][0].set_shader_parameter("sink", M.close[0][0].get_shader_parameter("patch") if fine else 0.0)
	if farm:
		for g: Array in farm.fields:
			if g[0]: g[0].visible_instance_count = int(g[2] * [.75, .9, 1.0, 1.0, 1.0][tier])
	keep("tier", tier)
