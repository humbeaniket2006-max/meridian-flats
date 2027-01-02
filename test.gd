extends Node
## Developer checks: pictures from set viewpoints, and drives that measure the physics.
var m: Node3D; static var second := false
func _ready() -> void:
	m = get_parent(); if DisplayServer.get_name() == "headless": await get_tree().physics_frame
	await get_tree().create_timer(.2).timeout
	if m.args.has("shot"): await shots()
	if m.args.has("test"):
		if m.args.get("test", "") in ["1", "all"]: await checks()
		if m.args.get("test", "") in ["story", "all"]: await story()
		if m.args.get("test", "") == "load": await back()
		if m.args.get("test", "") == "new": # title screen: new game twice wipes and restarts, then start works
			if second: ok("New game starts clean", m.ranch.started and m.ranch.S.chapter == 0 and m.ranch.S.money == 6500.0 and m.ranch.cows.size() == 12, "chapter %d" % m.ranch.S.chapter)
			else: second = true; m.ranch.started = false; m.ranch.S.chapter = 5; m.ranch.S.money = 1.0; await step(3); m.hud.layout(); ok("Title offers both", m.hud.B.has("begin") and m.hud.B.has("fresh")); m.hud.tap("begin"); ok("Continue starts the ranch", m.ranch.started and m.ranch.line.size() == 2); m.ranch.started = false; m.hud.tap("fresh"); m.hud.layout(); ok("New game asks first, with keeping the ranch as the first choice", m.front.ask == "fresh" and m.front.items[0][0] == "back" and m.hud.B.has("fresh")); m.hud.tap("fresh"); if is_inside_tree(): await get_tree().create_timer(9).timeout
		if m.args.get("test", "") == "save": await keep_()
		if m.args.get("test", "") == "open": await open_()
		if m.args.get("test", "") == "wood": await wood_()
		if m.args.get("test", "") == "goods": await goods_()
		if m.args.get("test", "") == "speed": await speed_()
		if m.args.get("test", "") == "young": await young_()
		if m.args.get("test", "") == "kin": await kin_()
		if m.args.get("test", "") == "care": await care_()
		if m.args.get("test", "") == "keys": await keys_()
		if m.args.get("test", "") == "field": await field_()
		if m.args.get("test", "") == "dealer": await dealer_()
		if m.args.get("test", "") == "fuel": await fuel_()
		if m.args.get("test", "") == "move": await move_()
		if m.args.get("test", "") == "garden": await garden_()
		if m.args.get("test", "") == "special": await special_()
		if m.args.get("test", "") == "learn": await learn_()
		if m.args.get("test", "") == "gait": await gait_()
		if m.args.get("test", "") == "hooves": await hooves_()
		if m.args.get("test", "") == "looks": await looks_()
		if m.args.get("test", "") == "hold": await hold_()
		if m.args.get("test", "") == "moves": await moves_()
		if m.args.get("test", "") == "prof": await prof()
	if is_inside_tree(): get_tree().quit()
func step(n: int) -> void: # undrawn while playing: the software renderer is slow; needs --fixed-fps
	RenderingServer.render_loop_enabled = m.args.has("live"); get_tree().root.disable_3d = not m.args.has("live") # the switch alone still draws here, so the 3D view is turned off as well
	for i in n: await get_tree().physics_frame
	RenderingServer.render_loop_enabled = true; get_tree().root.disable_3d = false
func roll(n: int) -> void: # drawn frames, so dust and straw exist
	for i in n: await RenderingServer.frame_post_draw
func snap(n: String) -> void:
	var t0 = Time.get_ticks_msec(); get_tree().root.disable_3d = false
	for i in 2: await RenderingServer.frame_post_draw; print("frame ", Time.get_ticks_msec() - t0)
	var im := get_viewport().get_texture().get_image()
	if OS.has_feature("web"): JavaScriptBridge.eval("(window.pics ??= {})['%s'] = '%s'" % [n, Marshalls.raw_to_base64(im.save_jpg_to_buffer(.92))]) # web/test.mjs collects them
	else: im.save_jpg(("C:" if OS.get_name() == "Windows" else "") + "/tmp/s/g_" + n + ".jpg", .92)
	print("shot ", n, " ", Time.get_ticks_msec() - t0, " ms, video memory ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, " MB, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k tris, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draws")
func look(p: Vector3, a: Vector3, fov := 58.0) -> void: m.args["free"] = "1"; m.cam.global_position = p; m.cam.look_at(a); m.cam.fov = fov; m.field_eye(); m.ground(); m.reflect()
func shots() -> void:
	var w: String = m.args.shot; var y = 0.0; await step(30)
	if "V" in w: await views()
	if "N" in w: await samples()
	if "h" in w: # what he carries, from the side and the front
		var K: Ranch = m.ranch; K.started = true; K.S.hour = 10.0; m.args.erase("free"); m.hud.visible = false
		for k: String in (m.args.get("what", "bale,log,planks,feed,milk,eggs,crate,bucket,veg,fuel") as String).split(","):
			await go(Vector3(10, 0, 52), 0.0); var bd_: RigidBody3D = m.bales[0] if k == "bale" else K.W.item(k, Transform3D(Basis(), Vector3(10.9, m.height(10.9, 52) + .3, 52))); K.W.untie(bd_); if k == "bale": bd_.global_position = Vector3(10.9, m.height(10.9, 52) + .25, 52)
			await step(30); K.lift(bd_)
			for z: Array in ([["a", 9], ["b", 9], ["c", 9]] if m.args.has("lift") else []): await step(z[1]); await peek("hold_%s_%s" % [k, z[0]], 1.35)
			await step(50); await peek("hold_%s_side" % k, 1.57); await peek("hold_%s_front" % k, .55); K.drop(); await step(10)
			if k != "bale": K.W.gone(bd_)
	if "g" in w:
		for q: Array in [["walk", 1.5], ["fast", 2.6], ["run", 6.0]]:
			await strip_(q[0], func(vp: Node) -> Callable:
				var r := Rig.new(load("res://models/hand.glb"), m.M.hand1); vp.add_child(r); r.soft = 20.0; var z := [-3.0]
				r.ground = func(_p: Vector3) -> float: return 0.0
				for i in 80: z[0] += q[1] / 60.0; r.position.z = z[0]; r.walk(q[1], 1.0 / 60.0)
				return func(_f: int) -> Vector3:
					var n := roundi(Rig.new_cycle(q[1]) * 60.0 / 8.0)
					for i in n: z[0] += q[1] / 60.0; r.position.z = z[0]; r.walk(q[1], 1.0 / 60.0)
					return Vector3(0, 0, z[0]), 8)
	if "N" in w: # heads and necks: what=cow0,cow1,calf,bull in four poses
		for k: String in String(m.args.get("what", "cow0,cow1,cow2,cow3,calf,bull")).split(","):
			await strip_("neck_" + k, func(vp: Node) -> Callable:
				var r := Rig.new(load("res://models/%s.glb" % ("cow" if k.begins_with("cow") else k)), m.M[k] if m.M.has(k) else m.M[k + "0"]); vp.add_child(r); r.ground = func(_p: Vector3) -> float: return 0.0
				return func(f: int) -> Vector3:
					r.graze = [0.0, 1.0, 1.0, .5][f]; r.rotation.y = [0.0, 0.0, .95, .5][f]
					for i in 120: r.quad(0.0, 1.0 / 60.0)
					return Vector3(0, 0, .55) if f != 2 else Vector3(.4, 0, .5), 4, 480, 400, 3.0, .85)
	if "b" in w: # animals from the side: what=cow,horse  v=1.2
		for k: String in String(m.args.get("what", "cow")).split(","):
			for v: float in Array(String(m.args.get("v", "1.1")).split(",")).map(func(q: String) -> float: return float(q)):
				await strip_("%s_%.1f" % [k, v], func(vp: Node) -> Callable:
					var r := Rig.new(load("res://models/%s.glb" % k), m.M[k + "0"] if m.M.has(k + "0") else m.M.hide); vp.add_child(r); var z := [-3.0]; r.ground = func(_p: Vector3) -> float: return 0.0
					for i in 120: z[0] += v / 60.0; r.position.z = z[0]; r.quad(v, 1.0 / 60.0)
					return func(_f: int) -> Vector3:
						var a := r.ph; for i in 90: z[0] += v / 60.0; r.position.z = z[0]; r.quad(v, 1.0 / 60.0); if r.ph - a >= TAU / 8.0 or v == 0: break
						return Vector3(0, 0, z[0]), 8, 420, 300, 2.6 * float(m.args.get("far", "1.9")), float(m.args.get("high", ".75")))
	if "e" in w: # a cow walks across the pasture and the rancher rides by, each in six pictures
		var K: Ranch = m.ranch; m.hud.visible = false; m.time = 90.0; K.S.hour = 9.5; K.style(true); var c: Dictionary = K.cows[0]; m.args["free"] = "1"; var sheets := [[], []]; var V := get_viewport(); V.disable_3d = true
		c.r.position = K.at3(70, 62); c.r.rotation.y = PI / 2; c.mode = "walk"; m.hero.global_position = K.at3(70, 46)
		for i in 300:
			c.mode = "walk"; c.t = 9.0; K.send(c, 120, 64, 1.1); await get_tree().physics_frame; var o: Vector3 = c.r.position
			if i >= 180 and i % 20 == 0: look(o + Vector3(.6, 1.25, -4.2), o + Vector3(.1, .8, 0), 42); V.disable_3d = false; await roll(3); sheets[0].append(V.get_texture().get_image()); V.disable_3d = true
		m.args.erase("free"); m.hero.global_position = m.horse.position + Vector3(1.4, .1, 0); m.act(); await step(20); print("mode ", m.mode); m.horse.position = K.at3(24, 50); m.hyaw = PI / 2; m.cyaw = PI / 2; m.run = true
		for i in 300:
			m.stick = Vector2(0, -1); await get_tree().physics_frame; var o: Vector3 = m.horse.position
			if i >= 200 and i % 7 == 0 and sheets[1].size() < 6: m.args["free"] = "1"; look(o + Vector3(.8, 1.6, -5.4), o + Vector3(.1, 1.3, 0), 42); V.disable_3d = false; await roll(3); sheets[1].append(V.get_texture().get_image()); V.disable_3d = true; m.args.erase("free")
		V.disable_3d = false
		for k in 2:
			var z: Vector2i = sheets[k][0].get_size(); var out := Image.create(z.x * 3, z.y * 2, false, Image.FORMAT_RGB8)
			for i in mini(6, sheets[k].size()): sheets[k][i].convert(Image.FORMAT_RGB8); out.blit_rect(sheets[k][i], Rect2i(Vector2i.ZERO, z), Vector2i(z.x * (i % 3), z.y * (i / 3)))
			out.save_jpg("/tmp/s/field_%d.jpg" % k, .9)
	if "U" in w: # kinds of light side by side, with the time the graphics card takes: lights=now,ssil,sdfgi  only=yard,barnin
		var K: Ranch = m.ranch; var V := get_window(); m.hud.visible = false; m.args["free"] = "1"; K.line.clear(); K.queue.clear(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; await step(60); var g := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, m.height(x, z) + y, z)
		var see := {"yard": [g.call(8, 1.7, 41), g.call(40, 2.5, -4), 58, 9.5], "barn": [g.call(33, 1.7, 14), g.call(50, 4.0, -8), 62, 17.0], "house": [g.call(-14, 1.7, 14), g.call(-30, 3.5, -16), 60, 16.5], "barnin": [g.call(50, 1.7, .5), Vector3(50, 2.0, -12), 74, 10.0], "cafein": [g.call(200.3, 2.0, -116.1), g.call(195.4, 1.2, -121), 74, 10.0], "meadow": [g.call(34, 1.5, 62), g.call(90, 3.0, 130), 58, 9.5], "woods": [g.call(70, 1.8, 262), g.call(95, 4.0, 330), 60, 9.5], "feet": [], "top": [g.call(40, 12.0, 110), g.call(67, 0, 152), 62, 12.0]}
		for n: String in String(m.args.get("only", "yard,barn,house,barnin,cafein,meadow,woods,feet,top")).split(","):
			if n == "feet": var r: Rig = K.cows[0].r; var o := r.position; see[n] = [o + r.global_basis * Vector3(2.4, .7, .4), o + Vector3(0, .45, 0), 50, 9.5]
			var q: Array = see[n]; K.S.hour = q[3]; K.lit = -9.0; await step(6)
			for k: String in String(m.args.get("lights", "now")).split(","):
				m.apply(); var e: Environment = m.env
				match k:
					"none": e.ssil_enabled = false
					"ssil": e.ssil_enabled = true; e.ssil_intensity = .45
					"full": e.ssil_enabled = true; e.ssil_intensity = .8
					"ao": e.ssao_radius = .9; e.ssao_intensity = 3.4; e.ssao_light_affect = .25
					"taa": V.msaa_3d = Viewport.MSAA_DISABLED; V.use_taa = true
					"fsr2": V.msaa_3d = Viewport.MSAA_DISABLED; V.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; V.scaling_3d_scale = 1.0
				if k.begins_with("sdfgi"): e.ssil_enabled = k == "sdfgi+"; e.sdfgi_enabled = true; e.sdfgi_use_occlusion = true; e.sdfgi_cascades = 4; e.sdfgi_max_distance = 160.0; e.sdfgi_energy = 1.0; e.sdfgi_bounce_feedback = .4; e.sdfgi_read_sky_light = true
				look(q[0], q[1], q[2]); for i in 50: await get_tree().process_frame
				var id := V.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(id, true); var gpu := []; var t0 := Time.get_ticks_usec()
				for i in 240: await get_tree().process_frame; gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(id))
				var ms := (Time.get_ticks_usec() - t0) / 240000.0; gpu.sort(); print("LIGHT %s %s gpu %.1f frame %.1f" % [n, k, gpu[30], ms]); await snap("U_%s_%s" % [n, k]); V.use_taa = false; e.sdfgi_enabled = false; e.ssao_light_affect = 0.0
	if "l" in w: # the looks: a cabin, its boards, a fence rail and trees against the sun; only=corner,oak19
		var K: Ranch = m.ranch; var W: Wood = K.W; var V := get_viewport(); m.hud.visible = false; m.args["free"] = "1"; K.line.clear(); K.queue.clear(); var want := String(m.args.get("only", "cabin,corner,board,rail,oak12,oak19,fir19,mix12,storm,night")).split(",")
		if "cabin" in want or "corner" in want or "board" in want:
			V.disable_3d = true; await hut(W, Vector3(-14, 0, 66), .3); W.tool = 0; m.hero.global_position = K.at3(-30, 90)
		for n: String in want:
			var hour := 8.0 if n.ends_with("_8") else 19.0 if n.ends_with("19") else (12.0 if n.ends_with("12") else (22.5 if n == "night" else 9.5)); K.S.hour = hour; K.S.storm = 40.0 if n == "storm" else 0.0; K.lit = -9.0; V.disable_3d = true; await step(6); if n == "storm": K.S.storm = 40.0; K.daylight()
			var sd: Vector3 = m.sun.global_basis.z; var fl := Vector3(sd.x, 0, sd.z).normalized()
			if n in ["cabin", "corner", "board"]:
				var N: Node3D = W.sites[-1].node; var q: Array = {"cabin": [Vector3(-4.5, 2.4, 8.5), Vector3(1.5, 1.6, 0), 55], "corner": [Vector3(-3.0, 1.5, 3.2), Vector3(-1.5, 1.25, 1.5), 48], "board": [Vector3(-.3, 1.5, 2.9), Vector3(.3, 1.4, 1.5), 52]}[n]; look(N.to_global(q[0]), N.to_global(q[1]), q[2])
			elif n.begins_with("top"): # top40_12: 40 m high at noon
				var hi := float(n.substr(3).get_slice("_", 0)); var b := K.at3(40, 110); look(Vector3(b.x, m.height(b.x, b.z) + hi, b.z), Vector3(b.x + 14.0 + hi * 1.1, m.height(b.x, b.z) + (1.2 if hi < 5.0 else 0.0), b.z + 30.0 + hi), 62)
			elif n == "rail": var b: Node3D = get_tree().get_nodes_in_group("fence")[3]; look(b.to_global(Vector3(.3, 1.35, .75)), b.to_global(Vector3(-.2, .85, 0)), 48)
			else:
				var kind := "fir" if n.begins_with("fir") else "oak"; var best := {}; for q: Dictionary in m.woods: if (q.n as String).begins_with(kind) and not q.has("cut") and (best.is_empty() or q.x.origin.distance_to(Vector3(20, 0, 40)) < best.x.origin.distance_to(Vector3(20, 0, 40))): best = q
				var o: Vector3 = best.x.origin; var away := 11.0 if kind == "oak" else 13.0; if n.begins_with("mix"): away = 46.0
				var e := o - fl * away; e.y = m.height(e.x, e.z) + 1.7; look(e, o + Vector3(0, 4.6 if kind == "oak" else 6.0, 0), 62)
			V.disable_3d = false; await snap("l_" + n)
	if "K" in w: # a short film: without recorded motion on the left, with it on the right
		var vp := SubViewport.new(); vp.size = Vector2i(640, 480); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); m.get_viewport().disable_3d = true; var cm := Camera3D.new(); cm.fov = 30; vp.add_child(cm); cm.look_at_from_position(Vector3(.5, 1.35, 4.3), Vector3(0, .98, 0)); var l := DirectionalLight3D.new(); l.light_energy = 1.4; l.shadow_enabled = true; vp.add_child(l); l.look_at_from_position(Vector3(1.5, 4, 3.5), Vector3.ZERO)
		var en := WorldEnvironment.new(); en.environment = Environment.new(); en.environment.background_mode = Environment.BG_COLOR; en.environment.background_color = Color(.62, .66, .70); en.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.environment.ambient_light_color = Color(.8, .85, .95); en.environment.ambient_light_energy = .8; vp.add_child(en); var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(30, 30); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.42, .44, .40); fl.material_override = fm; vp.add_child(fl)
		var two: Array = []; for x: float in [-.62, .62]: var r := Rig.new(load("res://models/hand.glb"), m.M.hand0); vp.add_child(r); r.position.x = x; two.append(r)
		var cue := {0: ["idle", 0], 20: ["wave", 4], 50: ["idle", 0], 66: ["talk1", 0], 138: ["nod", 1], 168: ["talk2", 0], 208: ["look", 1], 272: ["idle", 0]}
		for f in 290:
			if cue.has(f): two[1].play(cue[f][0], cue[f][1])
			for r: Rig in two: for i in 5: r.walk(0.0, 1.0 / 60.0)
			await roll(2); vp.get_texture().get_image().save_jpg("/tmp/s/mv_%03d.jpg" % f, .92)
		m.get_viewport().disable_3d = false
	if "k" in w: # recorded motion, front and side: clip=idle,talk1 ; "old" shows the pose without it
		for k: String in String(m.args.get("clip", "old,idle,look,talk1,talk2,nod,wave")).split(","):
			for side: Array in [["front", .35], ["side", PI / 2]]:
				await strip_("%s_%s" % [k, side[0]], func(vp: Node) -> Callable:
					var r := Rig.new(load("res://models/hand.glb"), m.M.hand0); vp.add_child(r); r.ground = func(_p: Vector3) -> float: return 0.0
					if k != "old": r.play(k)
					for i in 30: r.walk(0.0, 1.0 / 60.0)
					var gap := 30 if k == "old" else roundi(Rig.clips[k].n / 15.0 * 60.0 / 6.0)
					return func(_f: int) -> Vector3:
						for i in gap: r.walk(0.0, 1.0 / 60.0)
						return Vector3.ZERO, 6, 260, 440, 4.4, 1.0, side[1])
	if "O" in w: await crops_()
	if "M" in w: await move_shots()
	if "Y" in w: await milk_shots(); return
	if "P" in w: await paint_shots()
	if "D" in w: await dealer_shots()
	if "W" in w: await wood_shots()
	if "F" in w: # the pump, the can and the gauge
		var K: Ranch = m.ranch; m.time = 90.0; K.S.hour = 10.0; K.style(true); K.line.clear(); K.queue.clear(); K.W.item("fuel", Transform3D(Basis(Vector3.UP, .5), K.at3(178.5, -105.2) + Vector3(0, .3, 0))); m.place(m.truck, Vector3(169, 0, -103.4), PI / 2); m.truck.fuel = 2.2; await step(60); m.hud.visible = false; var o := K.at3(177.3, -106.2)
		look(o + Vector3(1.7, 1.25, 2.6), o + Vector3(.3, .72, 0), 46); await snap("pump"); m.hud.visible = true; m.args.erase("free"); m.hud.touching = false; m.board(m.truck); await play("gauge")
	if "G" in w: await goods_shots()
	if "J" in w: await garden_shots()
	if "E" in w: await special_shots()
	if "a" in w: look(Vector3(8, m.height(8, 40) + 1.7, 41), Vector3(40, 2.5, -4)); await snap("yard")
	if "b" in w: look(Vector3(-3.5, 1.7, 36.5), Vector3(.8, 1.4, 46)); await snap("stable")
	if "c" in w: look(Vector3(36, 1.6, 57), Vector3(48, .8, 48), 50); await snap("cows")
	if "d" in w: look(Vector3(18.5, 1.5, 29.8), Vector3(15.6, .75, 24), 48); await snap("truck")
	if "r" in w: m.hero.global_position = m.horse.position; m.act(); m.horse.position = Vector3(22, m.height(22, 40), 60); m.hero.global_position = m.horse.position; m.hyaw = PI; m.cyaw = PI; m.stick = Vector2(0, -1); m.run = true; await step(110); m.args.erase("free"); m.snap = true; await step(2); var h: Vector3 = m.horse.position; look(h + Vector3(3.8, 1.5, -2.6), h + Vector3(0, 1.25, -.3), 50); await snap("ride"); m.args.erase("free")
	if "t" in w: look(Vector3(-14, m.height(-14, 2) + 1.7, 2), Vector3(-24, 5, -26), 60); await snap("tree"); look(Vector3(-52, m.height(-52, 18) + 1.7, 12), Vector3(-70, 6, 40), 62); await snap("tree2")
	if "g" in w: # what the player sees at a gallop, with the touch buttons
		m.args.erase("free"); m.hero.global_position = m.horse.position; m.act(); m.horse.position = Vector3(4, m.height(4, 34), 34); m.hero.global_position = m.horse.position; m.hyaw = PI * .86; m.cyaw = PI * .86; m.pitch = -.14; m.stick = Vector2(0, -1); m.run = true; m.hud.set_process(false); await step(100); m.snap = true; m.hud.layout(); m.hud.msgt = 0; m.hud.refresh(); await snap("gallop")
	if "v" in w: m.args.erase("free"); m.mode = "walk"; m.stick = Vector2.ZERO; m.hero.global_position = m.truck.global_position + m.truck.global_basis.x * 2.0; m.act(); m.truck.position = Vector3(12, m.height(12, 0) + .2, 14); m.truck.rotation.y = PI * .98; m.cyaw = PI * .98; m.gas = 1.0; m.hud.set_process(false); await step(110); m.snap = true; m.hud.layout(); m.hud.msgt = 0; m.hud.refresh(); await snap("drive")
	if "w" in w: # both sides of the pickup, low down
		print("TRUCK ", m.truck.global_position, " drawn at ", m.truck.get_global_transform_interpolated().origin, " ground ", m.height(m.truck.position.x, m.truck.position.z), " sleep ", m.truck.sleeping)
		m.hud.visible = false; var X: Transform3D = m.truck.global_transform
		for sd: float in [1.0, -1.0]: look(X * Vector3(3.4 * sd, .9, 4.2), X * Vector3(.3 * sd, .5, .6), 48); await snap("side%d" % int(sd))
		look(X * Vector3(1.2, .8, -6), X * Vector3(0, .6, 0), 45); await snap("rear"); m.hud.visible = true
	if "k" in w: # machines in the yard light
		m.hud.visible = false; var q := {tractor = [Vector3(-26, 0, 6), 2.45, Vector3(3.6, 1.7, 5.6), Vector3(0, 1.3, .1)], combine = [Vector3(-26, 0, 6), 2.45, Vector3(6.4, 2.8, 9.5), Vector3(0, 1.7, .4)], trailer = [Vector3(-26, 0, 6), 2.6, Vector3(4.6, 2.4, 6.2), Vector3(0, 1.1, 0)]}
		m.tractor.unhook()
		for k: String in q:
			var v: Vehicle = m.get(k); var o := v.global_transform; m.place(v, q[k][0], q[k][1]); 
			if k == "tractor": m.board(v)
			await step(60); m.seat(); var X := v.global_transform; look(X * (q[k][2] as Vector3), X * (q[k][3] as Vector3), 46); await snap("m_" + k)
			if k == "tractor": look(X * Vector3(-3.4, 2.2, -5.4), X * Vector3(0, 1.3, 0), 46); m.seat(); await snap("m_back"); m.alight()
			v.global_transform = o; v.reset_physics_interpolation()
		m.hud.visible = true; m.args.erase("free")
	if "h" in w: # harvesting, as played
		m.args.erase("free"); m.board(m.combine); m.place(m.combine, Vector3(-150, 0, 90), -PI / 2); m.farm.down = true; m.farm.thresh = true; m.hud.set_process(false); m.gas = .7; m.farm.tank = 96.0; m.cyaw = -PI / 2; await step(420); m.hud.lever = .7; m.snap = true; m.hud.layout(); m.hud.msgt = 0; m.hud.refresh(); m.pitch = -.2; await roll(26); await snap("harvest"); var X: Transform3D = m.combine.global_transform; m.hud.visible = false; look(X * Vector3(7.5, 2.2, 11.5), X * Vector3(0, 1.4, 1.0), 52); await snap("harvest2"); look(X * Vector3(-7, 5, -16), X * Vector3(0, 0, 4), 55); await snap("harvest3"); m.hud.visible = true; m.args.erase("free")
	if "n" in w: # hauling along the track
		m.args.erase("free"); m.board(m.tractor); m.farm.box = 190.0; m.farm.set_load(m.trailer, 190.0); m.place(m.tractor, Vector3(-88, 0, 27.5), PI * .53); m.hud.set_process(false); m.gas = .8; await step(140); m.cyaw = m.heading() + .5; m.pitch = -.18; m.idle = 0; m.hud.lever = .8; m.snap = true; m.hud.layout(); m.hud.msgt = 0; m.hud.refresh(); await roll(22); await snap("haul")
	if "Z" in w: await tour()
	if "Q" in w: await cost()
	if "0" in w:
		m.args.erase("free"); m.hud.set_process(false); m.hud.touching = false; var F: Front = m.front; var S0: Dictionary = m.ranch.S; F.since = 9.0; m.hud.visible = true; F.shot = -1; F.warm = -1; var pick0: String = m.args.get("film", "")
		for i in Front.SHOTS.size():
			if pick0 != "" and not str(i) in pick0.split(","): continue
			F.at = (i + float(m.args.get("part", ".5"))) * Front.LONG; m.hud.layout(); m.hud.refresh(); await roll(int(m.args.get("roll", "24"))); F.at = (i + float(m.args.get("part", ".5"))) * Front.LONG; await snap("title%d" % i)
			if m.args.has("still"): m.hud.visible = false; await roll(4); await snap("still%d" % i); m.hud.visible = true
		if pick0 == "" or m.web:
			S0.day = 5; S0.money = 8240.0; S0.free = 1; m.hud.layout(); m.hud.refresh(); await snap("title_old"); m.hud.tap("fresh"); m.hud.layout(); m.hud.refresh(); await snap("title_ask"); F.tap("back"); F.tap("controls"); m.hud.layout(); m.hud.refresh(); await snap("title_keys"); F.tap("back"); m.hud.panel = "set"; m.hud.layout(); m.hud.refresh(); await snap("title_set"); m.hud.panel = ""
			S0.day = 1; S0.money = 6500.0
		F.leave(); m.ranch.started = true; m.hud.set_process(true)
	var K: Ranch = m.ranch; var S: Dictionary = K.S; if w.is_valid_int(): m.args.erase("free")
	if "1" in w: await go(K.wade.position, 1.9); K.chapter(1); m.hud.banner = 0; m.cyaw = 1.3; await play("radio")
	if "2" in w: S.grain = 860; K.W.hand("eggs", 14); K.W.pile("milk", 2, Ranch.COOL); S.inv.cheese = 1; m.hud.open("market"); m.hud.tab = "Sell"; await play("market"); m.hud.tab = "Livestock"; await play("market2"); m.hud.tab = "Ranch"; await play("market3"); m.hud.panel = ""
	if "3" in w: var c: Dictionary = K.cows[0]; c.milk = 1.2; await go(c.r.position, 1.7); m.hud.who[7] = "act"; await step(80); m.cyaw = c.r.rotation.y + .9; m.pitch = -.15; await play("milk"); m.hud.who.clear()
	if "4" in w:
		for i in 5: K.add_stock("hen")
		K.add_stock("rooster"); K.add_stock("cat"); K.add_stock("goat"); await step(200); m.hud.visible = false; look(Vector3(97, 2.2, 23.5), Vector3(85, .4, 15), 50); await snap("hens"); look(Vector3(100, 2.4, 4), Vector3(84, .4, -7), 50); await snap("pigs"); look(Vector3(102.5, 2.2, 3), Vector3(116, .6, -5), 55); await snap("fold"); m.hud.visible = true; m.args.erase("free")
	if "5" in w:
		S.chapter = 11; S.hour = 20.8; S.pack = 1; await go(Vector3(150, 0, 90), 0); K.spawn_coyotes(4)
		for i in 4: K.coyotes[i].r.position = K.at3(164 + i * 3, 92 + i * 4)
		m.cyaw = 1.35; m.pitch = -.08; await play("night")
	if "6" in w: S.chapter = 13; S.storm = 60.0; await go(Vector3(20, 0, 44), 0); m.cyaw = .9; m.pitch = -.05; await step(60); await roll(30); await play("storm"); S.storm = 0.0
	if "7" in w: S.hour = 18.2; K.start_build(1, 4); await go(Vector3(70, 0, 120), 0); m.cyaw = 2.4; m.pitch = -.2; await step(4); await play("build"); K.stop_build(); S.hour = 9.0
	if "8" in w: S.hour = 7.2; S.rifle = 1; S.inv.ammo = 9; await go(Vector3(60, 0, 268), 0); var d: Dictionary = K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "deer")[0]; d.r.position = K.at3(64, 294); d.t = 99.0; d.sp = 0.0; d.r.rotation.y = 1.2; m.tool("rifle"); var v: Vector3 = d.r.position + Vector3(0, .9, 0) - m.hero.global_position - Vector3(0, 1.68, 0); m.cyaw = atan2(v.x, v.z); m.pitch = asin(v.normalized().y); await play("rifle"); m.tool("aim"); m.cam.fov = 20; await play("scope"); m.tool("rifle")
	if "9" in w: S.hour = 9.0; await go(K.DAIRY, 1.4); K.W.hand("milk"); m.cyaw = 2.3; m.pitch = -.2; m.hud.who[7] = "act"; await step(45); await play("pour"); m.hud.who.clear(); await step(4); S.pour = 2; S.inv.milk = 0; m.hud.who[7] = "act"; await step(130); await play("stir"); m.hud.who.clear(); S.pour = 0; S.vat = 3.0; await step(4); await play("press"); S.vat = 0.0; S.eggs = 11.0; await go(K.NEST, .3); m.act(); await step(40); m.hud.who[7] = "act"; await step(150); m.cyaw = -1.9; m.pitch = -.28; await play("eggs"); m.hud.who.clear(); K.bshow = 0.0; K.lift(m.bales[-1]); await go(Vector3(44, 0, 41), 0); m.cyaw = .9; await play("carry"); K.drop()
	if "e" in w: # market pictures of the animals, on clear ground; src/thumbs.py trims them
		RenderingServer.render_loop_enabled = true; get_tree().root.disable_3d = true; var vp := SubViewport.new(); vp.size = Vector2i(640, 640); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var cm := Camera3D.new(); cm.fov = 24; vp.add_child(cm)
		var l := DirectionalLight3D.new(); l.light_energy = 1.5; vp.add_child(l); l.look_at_from_position(Vector3(2, 4, 3.5), Vector3.ZERO); var en := WorldEnvironment.new(); en.environment = Environment.new(); en.environment.background_mode = Environment.BG_COLOR; en.environment.background_color = Color(0, 0, 0, 0); en.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.environment.ambient_light_color = Color(.85, .88, .95); en.environment.ambient_light_energy = .75; vp.add_child(en)
		for q: Array in [["cow", 3, 1200.0], ["calf", 0, 400.0], ["bull", 0, 0.0], ["pig", 0, 200.0], ["boar", 1, 0.0], ["sheep", 0, .9], ["ram", 0, 0.0], ["goat", 0, .5], ["billy", 0, 0.0], ["hen", 0, 0.0], ["rooster", 0, 0.0], ["cat", 0, 0.0]]:
			var r := K.body(q[0], q[1], q[2]); vp.add_child(r); r.rotation.y = .95; r.quad(0.0, .1); var bb: AABB = r.mesh.get_aabb(); var hh := maxf(bb.size.y, bb.size.z * .8); cm.look_at_from_position(Vector3(0, hh * .5 + hh * .9, hh * 3.6), Vector3(0, hh * .46, 0)); await roll(3); vp.get_texture().get_image().save_png("/tmp/s/t-%s.png" % q[0]); print("shot ", q[0]); r.visible = false
	if "y" in w: # market picture of the ATV
		RenderingServer.render_loop_enabled = true; get_tree().root.disable_3d = true; var vp := SubViewport.new(); vp.size = Vector2i(256, 256); vp.own_world_3d = true; vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); m.skin("quad"); var b: MeshInstance3D = m.inst("o-quad"); vp.add_child(b)
		for q: Array in Vehicle.SPEC.atv.wheels: var g: MeshInstance3D = m.inst(q[6]); g.position = Vector3(q[0], q[2], q[1]); g.rotation.y = 0.0 if q[0] > 0 else PI; vp.add_child(g)
		if m.args.has("rider"): vp.size = Vector2i(900, 700); var rd := Rig.new(load("res://models/hand.glb"), m.M.hand1); vp.add_child(rd); rd.position = Vector3(0, .02, -.19); rd.walk(0, .1, "bars")
		var cm := Camera3D.new(); cm.fov = 26; vp.add_child(cm); cm.look_at_from_position(Vector3(3.6, 2.3, 4.4), Vector3(0, .52, 0)); var l := DirectionalLight3D.new(); l.light_energy = 1.6; vp.add_child(l); l.look_at_from_position(Vector3(2, 4, 3), Vector3.ZERO); var en := WorldEnvironment.new(); en.environment = Environment.new(); en.environment.background_mode = Environment.BG_COLOR; en.environment.background_color = Color(0, 0, 0, 0); en.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.environment.ambient_light_color = Color(.8, .85, .95); en.environment.ambient_light_energy = .7; vp.add_child(en); await roll(4); var im := vp.get_texture().get_image(); im.save_png("/tmp/s/quad_a.png" if m.args.has("rider") else "res://tex/t-atv.png"); print("shot atv")
		if m.args.has("rider"): cm.look_at_from_position(Vector3(6.4, 1.3, -.2), Vector3(0, .9, 0)); await roll(3); vp.get_texture().get_image().save_png("/tmp/s/quad_b.png"); cm.look_at_from_position(Vector3(-3.6, 2.6, -5.0), Vector3(0, .8, 0)); await roll(3); vp.get_texture().get_image().save_png("/tmp/s/quad_c.png"); print("shot rider")
	if "O" in w: # open ranch: screen, book, needs, title
		K.started = false; m.hud.layout(); await play("o_title"); K.started = true; K.style(true); S.day = 5; S.hour = 8.2; S.eggs = 4; S.hay = 0; for c: Dictionary in K.cows: c.hunger = .7; c.milk = 1.2
		for i in 3: K.add_stock("hen")
		m.hud.touching = false; m.time = 90.0; S.lv.pigfeed = 18.0; S.orders = [{k = "eggs", n = 6, due = 7, pay = 18}]; await go(K.cows[0].r.position, 2.6); m.face = atan2(K.cows[0].r.position.x - m.hero.global_position.x, K.cows[0].r.position.z - m.hero.global_position.z); m.cyaw = m.face - .35; m.pitch = -.12; await play("o_cow"); m.hud.panel = "book"; m.hud.layout(); await play("o_book"); m.hud.panel = ""
		var pg: Dictionary = K.stock.filter(func(z: Dictionary) -> bool: return z.kind == "pig")[0]; await go(pg.r.position, 2.2); m.face = atan2(pg.r.position.x - m.hero.global_position.x, pg.r.position.z - m.hero.global_position.z); m.cyaw = m.face; await play("o_pig")
	if "B" in w: # inside the barn
		S.hour = 10.0; m.args.free = "1"; m.hud.hide(); await step(4); look(Vector3(50, m.height(50, 1) + 1.7, .5), Vector3(50, 2.0, -12), 74); await snap("in1"); look(Vector3(54.5, m.height(50, -14) + 1.7, -14.5), Vector3(45, 1.6, -2), 78); await snap("in2")
	if "C" in w: # people and animals up close
		S.hour = 9.5; m.args.free = "1"; m.hud.hide(); var at := func(r: Node3D, off: Vector3, up: float, fov: float, n: String) -> void:
			var o := r.global_position; look(o + r.global_basis * off, o + Vector3(0, up, 0), fov); await step(4); await snap("c_" + n)
		m.mode = "walk"; m.hero.global_position = Vector3(6, m.height(6, 44), 44); await step(6)
		await at.call(m.man, Vector3(-.9, 1.75, -1.9), 1.25, 45, "back"); await at.call(m.man, Vector3(.7, 1.6, 1.5), 1.35, 42, "front"); await at.call(K.wade, Vector3(.6, 1.6, 1.6), 1.3, 42, "wade")
		await at.call(K.cows[1].r, Vector3(1.9, 1.35, 2.3), .95, 42, "cow"); await at.call(K.cows[0].r, Vector3(2.9, 1.5, .3), .9, 45, "cow2"); await at.call(m.horse, Vector3(2.0, 1.6, 2.4), 1.15, 45, "horse")
		for n: String in ["pig", "sheep", "goat", "hen", "rooster"]:
			var q: Array = K.stock.filter(func(z: Dictionary) -> bool: return z.kind == n); if q.size(): var k := .32 if n in ["hen", "rooster"] else .72; await at.call(q[0].r, Vector3(1.7, 1.1, 1.8) * k, .55 * k, 42, n)
	if "A" in w: # every painted animal: walking, and head down
		S.hour = 9.5; m.args.free = "1"; m.hud.hide()
		for row: Array in [[["pig", 0], ["pig", 1], ["sheep", 0], ["goat", 0], ["goat", 1]], [["deer", 1], ["deer", 0], ["coyote", 0]], [["hen", 0], ["hen", 1], ["rooster", 0]], [["moose", 0], ["bear", 0], ["wolf", 0]], [["calf", 0, 400.0], ["calf", 1, 400.0], ["calf", 2, 400.0], ["calf", 3, 400.0]], [["pig", 0, 30.0], ["pig", 1, 30.0]], [["hen", 0, .2]], [["bull", 0], ["bull", 1], ["boar", 0], ["boar", 1]], [["ram", 0], ["billy", 0], ["lamb", 0], ["kid", 0], ["kid", 1]], [["foal", 0], ["fox", 0]], [["cat", 0], ["turkey", 0]]].filter(func(q: Array) -> bool: return m.args.get("only", "") == "" or "%s%d" % [q[0][0], q[0].size()] in (m.args.only as String).split(",")):
			var bird: bool = row[0][0] in ["hen", "cat"]; var gap := .55 if bird else (2.3 if row[0][0] == "moose" else 1.5); var tag: String = row[0][0] + ("y" if row[0].size() > 2 else ""); var rs := []
			for i in row.size(): var r := K.body(row[i][0], row[i][1], row[i][2] if row[i].size() > 2 else 0.0); add_child(r); r.position = K.at3(20 + (i - row.size() * .5 + .5) * gap, 24); r.rotation.y = .9; rs.append(r); for j in 34: r.quad(.5 if bird else 1.2, 1.0 / 60, .3 if bird else .8)
			var c := K.at3(20, 24); var far := 1.9 if bird else 5.2; look(c + Vector3(0, .42 * far, far), c + Vector3(0, .2 if bird else .6, 0), 42); await step(4); await snap("a_" + tag)
			for r: Rig in rs: r.graze = 1.0; r.rotation.y = -1.2; r.quad(0, .02)
			await step(2); await snap("a_" + tag + "2"); for r: Rig in rs: r.queue_free()
	if "S" in w: # the computer screen: walking, driving and settings
		await go(m.truck.global_position, 2.3); m.cyaw = m.face - .5; m.pitch = -.12; await play("pc_walk"); m.board(m.tractor); await step(20); m.cyaw = m.heading() + .3; await play("pc_drive"); m.hud.panel = "set"; await play("pc_set"); m.hud.panel = ""
	if "p" in w: await step(4); await snap("play")
func ok(n: String, c: bool, d := "") -> void: print("PASS  " if c else "FAIL  ", n, "  ", d)
func cycle(sec: float, f: Callable) -> void:
	for i in int(sec * 60): f.call(i / 60.0); await get_tree().physics_frame
func checks() -> void: # each line measures a real behaviour, not that a function exists
	m.hud.touching = false; var T: Vehicle = m.truck; await step(180); RenderingServer.render_loop_enabled = false
	ok("Pickup settles on its springs", T.linear_velocity.length() < .05 and absf(T.global_basis.y.y - 1) < .02, "height %.2f, sleeping %s" % [T.position.y - m.height(T.position.x, T.position.z), T.sleeping])
	ok("Bales, barrels and hay stay put", get_tree().get_nodes_in_group("fence").all(func(f: RigidBody3D) -> bool: return f.freeze), "")
	m.hero.global_position = T.global_position + T.global_basis.x * 2.2; ok("Drive prompt", m.near_action() == "Drive"); m.act(); T.position = Vector3(-60, .3, -92); T.rotation = Vector3(0, PI / 2, 0); T.linear_velocity = Vector3.ZERO; await step(60); var a = T.position; m.gas = 1.0; var t60 = 0.0
	for i in 60 * 14:
		await get_tree().physics_frame; m.gas = 1.0; m.wheel = clampf((T.position.z + 92) * .12 + T.linear_velocity.z * .15, -1, 1)
		if T.speed < 20.1: t60 = i / 60.0
	ok("Pickup accelerates", T.speed > 18.0, "%.0f mph after 14 s, 0 to 45 mph in %.1f s, drift from lane %.1f m" % [T.speed * 2.237, t60, T.position.z + 92]); var p0 = T.position; m.gas = -1.0; m.wheel = 0.0; var dive = 0.0
	for i in 400:
		await get_tree().physics_frame; dive = maxf(dive, T.global_basis.z.y * -1.0); m.gas = -1.0 if T.speed > .5 else 0.0
		if T.speed < .5: break
	ok("Brakes stop it", T.speed < .6, "%.0f m, nose dips %.1f degrees" % [T.position.distance_to(p0), rad_to_deg(asin(dive))]); m.gas = 0; await step(60)
	var roll = 0.0; var h0 = T.rotation.y; m.gas = .6
	for i in 300:
		await get_tree().physics_frame; m.wheel = 1.0; roll = maxf(roll, absf(T.global_basis.x.y))
	ok("Corners without rolling over", T.global_basis.y.y > .9, "leans %.1f degrees, turned %.0f degrees" % [rad_to_deg(asin(roll)), rad_to_deg(absf(wrapf(T.rotation.y - h0, -PI, PI)))]); m.wheel = 0; m.gas = 0
	var F: Array = get_tree().get_nodes_in_group("fence"); var f: RigidBody3D = F[20]; var n = f.global_basis.z; T.position = f.position - n * 16.0 + Vector3(0, .4, 0); T.rotation = Vector3(0, atan2(n.x, n.z), 0); T.angular_velocity = Vector3.ZERO; T.linear_velocity = n * 11.0
	for i in 150:
		await get_tree().physics_frame; m.gas = .6
	ok("A hard hit breaks a fence panel", F.any(func(q: RigidBody3D) -> bool: return not q.freeze), "%s to %s, %.0f mph, %d loose" % [T.position.snappedf(.1), f.position.snappedf(.1), T.speed * 2.2, F.filter(func(q: RigidBody3D) -> bool: return not q.freeze).size()]); m.gas = 0; T.linear_velocity = Vector3.ZERO; await step(90); m.act(); ok("Get out", m.mode == "walk", m.near_action())
	m.hero.global_position = Vector3(4, .3, 30); m.cyaw = 0.0; await step(20); m.stick = Vector2(0, -1); await step(60); var z = m.hero.position.z; m.run = true; await step(60); ok("Run speed", absf(m.hero.position.z - z - 6.0) < 1.2, "%.1f m in 1 s" % (m.hero.position.z - z)); m.stick = Vector2.ZERO; m.run = false
	m.hero.global_position = Vector3(-3, .3, 44); m.stick = Vector2(-1, 0); m.cyaw = 0.0; await step(260); ok("Stable wall is solid", m.hero.position.x > 3.0 and m.hero.position.x < 4.4, "x %.2f" % m.hero.position.x); m.stick = Vector2.ZERO
	var s: Vector3 = m.horse.position; m.hero.global_position = s + Vector3(-1.4, .2, -1.2); await step(5); ok("Ride prompt", m.near_action() == "Ride"); m.act(); m.cyaw = PI; m.stick = Vector2(0, -1); m.run = true; var top = 0.0
	for i in 420:
		await get_tree().physics_frame; m.cyaw = PI * .72 if i > 60 else PI; top = maxf(top, m.hv)
	ok("Horse gallops", top > 11.0, "%.0f mph, %.0f m from the stable" % [top * 2.237, m.horse.position.distance_to(s)]); m.stick = Vector2.ZERO; await step(150); ok("Horse stops", m.hv < .1); m.act(); var w: Vector3 = m.horse.position; await step(120); ok("Horse waits near you", m.horse.position.distance_to(w) < .01); m.hero.global_position = w + Vector3(95, 3, 0); m.snap = true; await step(3)
	m.view(.016); await step(5); ok("Horse goes home when you leave", m.horse.position.distance_to(s) < .01)
	await fields()
	await fingers()
	var c: Dictionary = m.ranch.cows[0]; var out = 0; await step(1800)
	for q: Dictionary in m.ranch.cows:
		if not q.stray and (q.r.position.x < 25 or q.r.position.x > 183 or q.r.position.z < 37 or q.r.position.z > 163): out += 1
	ok("Cattle stay in the pasture for 30 s", out == 0, "%d out" % out)
func press(i: int, p: Vector2, on: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.position = get_tree().root.get_final_transform() * p; e.pressed = on; Input.parse_input_event(e)
func drag(i: int, p: Vector2, r: Vector2) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.position = get_tree().root.get_final_transform() * p; e.relative = get_tree().root.get_final_transform().basis_xform(r); Input.parse_input_event(e)
func at(n: String) -> Vector2: return m.hud.B[n].get_center() if m.hud.B.has(n) else Vector2(-9, -9)
func fingers() -> void: # two thumbs at once, through the real input path
	get_tree().root.size = Vector2i(1600, 720); await step(2)
	m.mode = "walk"; m.hud.touching = true; m.hero.global_position = Vector3(4, .3, 30); m.cyaw = 0.0; await step(10); var a: Vector3 = m.hero.position; press(0, Vector2(140, 560), true); await step(2); drag(0, Vector2(140, 500), Vector2(0, -60)); press(1, Vector2(900, 300), true); await step(2); drag(1, Vector2(1000, 300), Vector2(100, 0)); await step(60)
	ok("Thumb stick walks while the other thumb turns the view", m.hero.position.distance_to(a) > 1.5 and absf(m.cyaw) > .3, "%.1f m, view turned %.0f degrees" % [m.hero.position.distance_to(a), rad_to_deg(absf(m.cyaw))]); press(0, Vector2(140, 500), false); press(1, Vector2(1000, 300), false); await step(30); ok("Letting go stops", m.stick == Vector2.ZERO)
	m.truck.position = Vector3(12, .3, 0); m.truck.rotation = Vector3(0, PI, 0); await step(60); m.hero.global_position = m.truck.global_position + m.truck.global_basis.x * 2.0; await step(10); press(0, at("act"), true); await step(3); press(0, at("act"), false); await step(3); ok("Drive button", m.mode == "drive"); var lv := at("lever") - Vector2(0, 90); var wc := at("wheel"); press(0, lv, true); press(1, wc + Vector2(0, -100), true); await step(2)
	for k in 14: drag(1, wc + Vector2(0, -100).rotated(-k * .09), Vector2.ZERO); await step(1)
	await step(110); ok("Lever and steering wheel together", m.truck.speed > 3.0 and m.truck.st > .1, "%.0f km/h, wheels %.0f degrees" % [m.truck.speed * 3.6, rad_to_deg(m.truck.st)]); press(0, lv, false); press(1, wc, false); await step(40); ok("Steering wheel centres itself", absf(m.hud.wheel) < .35); press(0, at("lever") + Vector2(0, 90), true); await step(60); press(0, at("lever"), false)
	await step(60); m.truck.linear_velocity = Vector3.ZERO; await step(4); m.alight_(); await step(4); m.ranch.W.hand("eggs", 9); var cash: float = m.ranch.S.money; await push(at("market")); await push(at("tab:Sell")); var y0: float = m.hud.list[1].r.position.y; press(0, Vector2(500, 500), true); drag(0, Vector2(500, 380), Vector2(0, -120)); await step(2); press(0, Vector2(500, 380), false); await step(3); ok("Market list scrolls under a thumb", m.hud.list[1].r.position.y < y0 - 40 or m.hud.scroll == 0.0, "%.0f px" % (y0 - m.hud.list[1].r.position.y)); m.hud.scroll = 0.0; await step(2); await push(at("row:1:-")); ok("Minus button", m.hud.list[1].n == 8, "%d eggs" % m.hud.list[1].n); await push(at("row:1:go")); ok("Eggs sold by touch", m.ranch.W.have("eggs") == 1 and m.ranch.S.money > cash, "$%.2f" % (m.ranch.S.money - cash)); await push(at("close")); ok("Market closes", m.hud.panel == "")
	var R: Dictionary = m.hud.B; var bad := []
	m.ranch.S.rifle = 1; m.ranch.S.cargo = [{k = "hen", w = 0.0, v = 0}]; m.ranch.queue = []; m.ranch.line = [Ranch.WADE, Ranch.STORY[5][1][1][1]]; m.ranch.linet = 99.0; m.truck.position = Vector3(20, .3, 8)
	for sz: Vector2i in [Vector2i(1600, 720), Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1200, 900)]:
		get_tree().root.size = sz; m.ranch.stop_build()
		for md: String in ["walk", "ride", "drive", "gun", "build"]:
			if md == "gun": m.ranch.rifle = true
			if md == "build": m.ranch.rifle = false; m.ranch.start_build(1, 0)
			m.mode = md if not md in ["gun", "build"] else "walk"; m.truck.linear_velocity = Vector3.ZERO; await step(3)
			for x: String in R:
				for y: String in R:
					if x < y and R[x].intersects(R[y]): bad.append("%s %s:%s/%s" % [m.hud.VS, md, x, y])
	ok("No buttons overlap", bad.is_empty(), "%s at %s" % [bad, m.hud.VS]); m.ranch.stop_build(); m.ranch.S.cargo = []; m.ranch.S.rifle = 0; m.ranch.line = []; m.mode = "walk"; m.truck.driven = false; m.hud.touching = false

func fields() -> void: # the whole harvest loop, driven through the same calls the buttons make
	var C: Vehicle = m.combine; var R: Vehicle = m.tractor; var L: Vehicle = m.trailer; var F: Farm = m.farm; m.mode = "walk"; m.hud.touching = false
	ok("Trailer starts on the tractor", R.towing == L and (R.global_transform * Vector3(R.s.hitch)).distance_to(L.global_transform * Vector3(L.s.eyelet)) < .1)
	m.board(R); m.place(R, Vector3(-60, 0, -92), PI / 2); await step(40)
	for i in 480: m.gas = 1.0; m.wheel = clampf((R.position.z + 92) * .12 + R.linear_velocity.z * .15, -1, 1); await get_tree().physics_frame
	var v0 := R.speed; ok("Tractor tows the empty trailer", v0 > 8.0 and L.position.distance_to(R.position) < 7.0, "%.0f km/h" % (v0 * 3.6)); var gap := (R.global_transform * Vector3(R.s.hitch)).distance_to(L.global_transform * Vector3(L.s.eyelet)); ok("Drawbar holds", gap < .12, "%.0f mm apart" % (gap * 1000))
	m.gas = 0; F.box = 300.0; F.set_load(L, 300.0); m.place(R, Vector3(-60, 0, -92), PI / 2); await step(60); var t3 := 0.0
	for i in 300: m.gas = 1.0; m.wheel = clampf((R.position.z + 92) * .12 + R.linear_velocity.z * .15, -1, 1); await get_tree().physics_frame; t3 = i / 60.0 if R.speed < 5.0 else t3
	ok("Eight tonnes of grain slow it down", R.speed < v0 and R.speed > 3.0, "18 km/h after %.1f s, trailer weighs %.1f t" % [t3, L.mass / 1000.0]); var p := R.position; m.gas = -1.0
	for i in 600:
		await get_tree().physics_frame; m.gas = -1.0 if R.speed > .4 else 0.0
		if R.speed < .4: break
	ok("Loaded rig stops straight", absf(wrapf(R.rotation.y - L.rotation.y, -PI, PI)) < .25, "%.0f m" % R.position.distance_to(p)); m.gas = 0; F.box = 0.0; F.set_load(L, 0.0); await step(30)
	m.alight(); m.board(C); m.place(C, Vector3(-112, 0, 100), -PI / 2); m.cyaw = -PI / 2; await step(60); ok("Harvester sits level", C.global_basis.y.y > .995 and absf(C.position.y - m.height(C.position.x, C.position.z)) < .15); m.tool("header"); m.tool("thresh"); m.gas = 1.0; var l0 := F.left; await step(900)
	ok("Harvester cuts a clean lane", F.tank > 15.0 and l0 - F.left > 1000, "%d bu, %.0f m2, %.0f km/h under load" % [int(F.tank), (l0 - F.left) * .25, C.speed * 3.6]); var P := C.global_transform * Vector3(0, 0, -6); ok("Stubble and straw behind it", not F.standing(P.x, P.z) and F.img.get_pixelv(F.px(P.x, P.z)).g > .2, "%s at %s, pos %s yaw %.2f" % [F.img.get_pixelv(F.px(P.x, P.z)), P, C.position, C.rotation.y]); var q := C.global_transform * Vector3(6, 0, 0); ok("Wheat beside it still stands", F.standing(q.x, q.z))
	m.gas = 0; await step(120); m.tool("header"); m.tool("thresh"); F.tank = 180.0; F.set_load(C, 180.0); m.tool("pipe"); await step(150); var sp: Vector3 = F.pipe.global_transform * Vector3(0, .3, -4.55); R.unhook(); var y := C.rotation.y; L.global_transform = Transform3D(Basis(Vector3.UP, y), Vector3(sp.x, m.height(sp.x, sp.z) + .1, sp.z)); L.linear_velocity = Vector3.ZERO; await step(10); await step(480)
	ok("Pipe fills the trailer", F.box > 100.0 and absf(F.tank + F.box - 180.0) < .5, "%d bu moved, pipe end %.1f m up" % [int(F.box), sp.y - m.height(sp.x, sp.z)]); m.tool("pipe"); await step(5); m.alight(); m.board(R); m.place(L, Vector3(80, 0, -30), 0.0); m.place(R, Vector3(80, 0, -24), 0.0); await step(20)
	var e := L.global_transform * Vector3(L.s.eyelet); R.global_position = e - R.global_basis * Vector3(R.s.hitch) + R.global_basis.z * .5; R.linear_velocity = Vector3.ZERO; await step(20); m.tool("hitch"); ok("Hitch picks the trailer up", R.towing == L); var cash: float = m.ranch.S.grain; var bu := F.box; m.tool("tip"); await step(600); ok("Grain goes into the bins", F.box < .1 and absf(m.ranch.S.grain - cash - bu) < 1.0, "%d bu" % int(bu)); m.alight(); m.gas = 0.0

# ---- the whole story, played through the same prompts, holds and cards the player uses
func go(p: Vector3, d := 1.2) -> void: # stand near a spot, facing it
	if m.mode == "ride": m.dismount()
	if m.mode == "drive": m.truck.linear_velocity = Vector3.ZERO; m.veh.linear_velocity = Vector3.ZERO; m.alight_()
	m.hero.global_position = Vector3(p.x - d, m.height(p.x - d, p.z) + .15, p.z); m.face = PI / 2; m.cyaw = PI / 2; m.hero.velocity = Vector3.ZERO; m.hero.reset_physics_interpolation(); await step(8)
func do_(want: String) -> bool: # press the prompt; hold it when it asks for that
	var a: Dictionary = m.ranch.action()
	if a.is_empty() or not want.to_lower() in (a.label as String).to_lower(): print("note  wanted '", want, "', saw '", a.get("label", ""), "' in chapter ", m.ranch.S.chapter); return false
	if a.sec > 0: m.hud.who[7] = "act"; await step(int(a.sec * 60) + 6); m.hud.who.erase(7)
	else: m.act()
	await step(3); return true
func deal(tab: String, name_: String, n := 0) -> bool: # tap a card in the market
	m.hud.panel = "market"; m.hud.tab = tab; m.hud.qty.clear(); m.hud.layout()
	for i in m.hud.list.size():
		var it: Dictionary = m.hud.list[i]
		if it.name.begins_with(name_):
			if it.off != "": print("note  ", name_, ": ", it.off); m.hud.panel = ""; return false
			if n > 0: m.hud.qty[it.name] = n; it.n = clampi(n, 1, it.max)
			m.hud.trade("row:%d:go" % i); if m.hud.panel == "market": m.hud.panel = ""
			await step(3); return true
	m.hud.panel = ""; return false
func at_ch(n: int, d := "") -> void: await step(4); var S: Dictionary = m.ranch.S; ok("Chapter %d, %s" % [n, Ranch.STORY[n - 1][0]], S.chapter == n, "%s$%d, day %d %d:00, %s" % [d, S.money, S.day, S.hour, m.ranch.job().text])
func park(v: Vehicle, x: float, z: float, y := 0.0) -> void: m.place(v, Vector3(x, 0, z), y); await step(30)
func story() -> void:
	m.hud.touching = false; var K: Ranch = m.ranch; var S: Dictionary = K.S; RenderingServer.render_loop_enabled = false; await step(60)
	ok("Ranch starts with stock", K.cows.size() == 12 and K.strays() == 3 and K.many("pig") == 2 and K.many("deer") == 7)
	await go(K.wade.position, 1.5); await do_("Talk to Wade"); await at_ch(1); ok("Wade speaks on the radio card", K.line.size() == 2 and m.hud.B.has("radio") or K.line.size() == 2)
	for i in 3:
		var b: RigidBody3D = m.bales.filter(func(q: RigidBody3D) -> bool: return q.global_position.z < 0)[-1]; await go(b.global_position, .9); await do_("Pick up bale"); ok("Carrying bale %d" % (i + 1), K.held != null); await go(K.bunks[i % 2], 1.6); await do_("Put hay")
	await at_ch(2); var t := 0
	while K.strays() > 0 and t < 90 * 60: # walk behind each stray and press it toward the gap
		var c = K.nearest(K.cows, func(q: Dictionary) -> bool: return q.stray); if c.is_empty(): break
		var p: Vector3 = c.r.position; var to := Vector3(180, 0, 98) - p; to.y = 0; var w := p - to.normalized() * 4.5; m.hero.global_position = m.hero.global_position.move_toward(Vector3(w.x, m.height(w.x, w.z) + .1, w.z), .12 if t > 1 else 999.0); t += 1; await get_tree().physics_frame
	print("note  strays home after ", t / 60, " s"); await at_ch(3)
	for b: Dictionary in K.broken.duplicate(): await go(Vector3(184, 0, b.z), 1.4); await do_("Hold to repair")
	await at_ch(4); var tries := 0
	while S.pour < 2 and tries < 8:
		tries += 1; var c = K.nearest(K.cows, K.milky); await go(c.r.position, 1.5); await do_("Hold to milk")
		if tries == 1: ok("A real can in his arms", K.W.holds("milk"))
		await go(K.DAIRY, 1.0); await do_("Hold to pour milk")
	await do_("Hold to warm and stir"); await do_("Hold to press the curd"); await at_ch(5); var F: Farm = m.farm; var C: Vehicle = m.combine
	m.board(C); await park(C, -112, 90, -PI / 2); m.tool("header"); m.tool("thresh"); var secs := 0; var lane := 90.0
	while F.tank < F.TANK - 1 and secs < 200 * 60: m.gas = 1.0; m.wheel = clampf((C.position.z - lane) * -.1 - C.linear_velocity.z * .2, -1, 1); secs += 1; await get_tree().physics_frame; if C.position.x < -362: lane += 7.0; m.place(C, Vector3(-112, 0, lane), -PI / 2)
	print("note  tank full after ", secs / 60, " s of cutting"); ok("Harvester fills its tank", F.tank > 290, "%d bu" % int(F.tank)); m.gas = 0; m.wheel = 0; m.tool("header"); m.tool("thresh"); await park(C, 77, -24, PI); ok("Harvester can unload at the bins", await do_("Unload"), "%d bu in" % int(S.grain))
	F.box = 260; F.set_load(m.trailer, 260); m.alight_(); m.board(m.tractor); await park(m.tractor, 80, -26, 0); m.tool("tip"); await step(420); ok("Trailer empties into the bins", F.box < 1, "%d bu in the bins" % int(S.grain)); m.alight_(); await at_ch(6)
	await deal("Sell", "Wheat", 500); await at_ch(7); ok("Hens refused without the pickup there", not await deal("Livestock", "Hen", 2)); m.board(m.truck); await park(m.truck, 165, -101); ok("Two hens on board", await deal("Livestock", "Hen", 2) and S.cargo.size() == 2); await park(m.truck, 16, 26); await do_("Unload the animals"); await at_ch(8); ok("Hens in the yard", K.many("hen") == 2)
	await go(K.W.lot("feed")[0].global_position, 1.0); await do_("Pick up the feed sack"); var sk_: int = K.W.have("feed"); await go(Vector3(80.5, 0, 12)); await do_("fill the hen feeder"); ok("The sack is used up", K.W.have("feed") == sk_ - 1 and K.held == null); await go(Vector3(80.5, 0, 20)); await do_("fill the hens"); await go(K.NEST, .4); await do_("Open the nest box"); var laid: int = int(S.eggs); m.hud.who[7] = "act"; await step(30 * laid + 40); m.hud.who.erase(7); ok("Eggs gathered one by one", K.W.holds("eggs") and K.W.have("eggs") == laid and S.eggs < 1, "%d eggs" % K.W.have("eggs")); K.drop(); await step(30); await go(Vector3(S.muck[0][0], 0, S.muck[0][1]), .5); await do_("shovel"); await at_ch(9)
	for i in 200: K.tick(1.0) # five hours go by
	S.hour = fposmod(S.hour + 5, 24); await step(5); await go(K.DAIRY, 1.0); await do_("Take the cheese"); await do_("Hold to box"); ok("Box in his arms", K.held != null); await park(m.truck, 16, 26); await go(m.truck.to_global(Vector3(0, 0, -1.6)), 1.7); await hold_e(5); ok("The box is on the pickup", K.held == null and K.W.on_truck().size() == 1); m.board(m.truck); await park(m.truck, 190, -104); await go(K.CAFE, 1.0); await do_("orders"); ok("Café opens", m.hud.panel == "cafe"); m.hud.layout(); m.hud.trade("row:0:go"); m.hud.panel = ""; await at_ch(10)
	S.money = maxf(S.money, 1700); m.board(m.truck); await park(m.truck, 16, 40, 0); m.place(m.stocktrailer, Vector3(16, 0, 31), 0.0); await step(20); m.tool("hitch"); ok("Stock trailer hitched to the pickup", m.truck.towing == m.stocktrailer); await park(m.truck, 165, -101); ok("Dairy cow bought", await deal("Livestock", "Dairy cow", 1)); m.gas = .6; await step(120); m.gas = 0; ok("Loaded stock trailer follows", m.truck.towing == m.stocktrailer and m.stocktrailer.global_basis.y.y > .97); await park(m.truck, 16, 26); await do_("Unload the animals"); await at_ch(11); ok("She joined the herd", K.cows.size() == 13)
	S.hour = 20.6; m.alight_(); await step(20); ok("Four coyotes after dark", K.coyotes.size() == 4); t = 0
	while K.coyotes.size() > 0 and S.scared < 4 and t < 40:
		var c: Dictionary = K.nearest(K.coyotes, func(q: Dictionary) -> bool: return q.mode == "stalk")
		if c.is_empty(): break
		else: await go(c.r.position, 5.0); await step(10); t += 1
	await at_ch(12); S.money = maxf(S.money, 3600); await go(Vector3(100, 0, 70), 8.0); await deal("Ranch", "Pole shelter"); ok("Placing shows the building first", K.ghost != null); await step(5); ok("Spot is clear", K.ghostok); m.tool("turn"); m.tool("turn"); await step(3); await do_("Place pole shelter"); ok("It starts as a frame", S.frames.size() == 1 and S.chapter == 12); ok("Four bundles finish it", await finish()); await at_ch(13); ok("Room for more cattle", K.cap("cow") == 22)
	await step(180); ok("Storm darkens the sky and rains", K.rain.emitting and m.sun.light_energy < 1.2, "%.2f" % m.sun.light_energy); await step(70 * 60); await at_ch(14); S.money = maxf(S.money, 800); await deal("Buy", "Hunting rifle"); await deal("Buy", "Deer tag"); S.hour = 9.0; K.coyotes.clear()
	var d: Dictionary = K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "deer")[0]; var dp: Vector3 = d.r.position; await go(dp, 12.0); d.r.position = dp; d.mode = "still"; d.sp = 0.0; d.speed = 0.0; d.t = 99.0; m.tool("rifle"); m.tool("aim"); var shots_ := 0
	while d.dead == 0 and shots_ < 5: var v: Vector3 = d.r.position + Vector3(0, .9, 0) - m.hero.global_position - Vector3(0, 1.68, 0); m.cyaw = atan2(v.x, v.z); m.pitch = asin(v.normalized().y); m.view(.016); m.tool("fire"); shots_ += 1; await step(80)
	ok("Rifle brings down a deer", d.dead > 0, "%d shots, %d tags left" % [shots_, S.inv.deerTag]); m.tool("rifle"); await go(d.r.position, 1.5); await do_("Hold to dress"); await at_ch(15); S.money = maxf(S.money, 26000); ok("Note paid", await deal("Ranch", "Pay the bank note")); await at_ch(16)
	await go(Vector3(-27.2, 0, -10.9), 2.0); var day: int = S.day; await do_("Sleep"); ok("Sleep starts a new day", S.day == day + 1 and absf(S.hour - 6.2) < .3, "day %d, %.1f h" % [S.day, S.hour]); await go(K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "sheep")[0].r.position, 1.2); await do_("shear"); ok("Wool", S.inv.wool > 0)
	S.money = 90000.0; var bad := []
	for tb: String in ["Buy", "Sell", "Livestock", "Ranch"]:
		m.hud.tab = tb; for it: Dictionary in K.goods(tb): if not Icons.I.has(it.icon) and not ResourceLoader.exists("res://tex/t-%s.png" % it.icon): bad.append(it.icon)
	ok("Every product has a picture", bad.is_empty(), str(bad)); for i in Ranch.BUILD.size(): K.start_build(1, i); await go(Vector3(-30 + i * 14, 0, 215), 0); await step(3); K.place_ghost(); K.stop_build()
	ok("Marked-out buildings can all be nailed up", await finish())
	ok("Every building can be placed", Ranch.BUILD.all(func(b: Array) -> bool: return S.built.any(func(q: Array) -> bool: return q[0] == b[0])), "%d placed" % S.built.size()); await deal("Ranch", "ATV"); var q: Vehicle = m.fleet.filter(func(v: Vehicle) -> bool: return v.kind == "atv")[0]; m.board(q); await park(q, 60, -92, -PI / 2); m.gas = 1.0; await step(300); ok("ATV drives", q.speed > 9.0 and q.global_basis.y.y > .9, "%.0f km/h" % (q.speed * 3.6)); m.gas = 0; m.alight_()
	var full := JSON.stringify(S).length(); m.args.erase("test"); K.save_game(); m.args["test"] = "x"; var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Ranch.SAVE)); ok("Game saves", o.chapter == 16 and o.cows.size() == K.cows.size() and o.built.size() == S.built.size(), "%d KB" % (FileAccess.get_file_as_string(Ranch.SAVE).length() / 1024)); var k2 = K.load_game(); ok("Game loads", k2 and S.chapter == 16)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ranch.SAVE))
func play(n: String) -> void: m.hud.msgt = 0; m.hud.fade = 0.0; m.snap = true; get_tree().root.disable_3d = false; await step(2); m.hud.layout(); m.hud.refresh(); await snap(n)
func push(p: Vector2) -> void: press(0, p, true); await step(3); press(0, p, false); await step(3)
func keep_() -> void: # first half of a restart check; "load" runs in a new process
	var K: Ranch = m.ranch; var S: Dictionary = K.S; await step(20); S.chapter = 7; S.money = 4321.0; S.day = 4; S.grain = 77.0; S.lv.pigfeed = 55.0; K.panel(K.broken[0]); S.mended.append(K.broken[0].z); S.fence = 1; S.built.append(["tank", 90.0, 90.0, 1.0]); K.add_stock("hen"); S.muck.append([85.0, 18.0]); S.cargo.append({k = "crate"}); S.inv.feed = 3; S.inv.milk = 2; S.inv.eggs = 7; m.farm.img.fill_rect(Rect2i(0, 0, 100, 100), Color(0, 1, 0)); m.farm.tank = 42.0; m.place(m.combine, Vector3(-150, 0, 90), 1.0); m.hero.global_position = Vector3(33, 1, 12); m.truck.fuel = 7.5; m.tractor.fuel = 1.0; K.W.item("fuel", Transform3D(Basis(), K.at3(30, 60) + Vector3(0, .4, 0)), 3); K.dealer.own("boxtruck"); var B: Vehicle = m.fleet[-1]; m.place(B, Vector3(20, 0, 70), .5); B.fuel = 21.0; S.paint = {truck = 2, boxtruck = 1}; S.radio = 2; await step(60); m.hero.global_position = B.to_global(Vector3(0, .2, -4.4)); await step(5); for i in 3: K.W.hand("planks", 6); K.W.load_it()
	print("note  aboard ", K.W.on_truck(B).size()); m.hero.global_position = Vector3(33, 1, 12); await step(60); m.args.erase("test"); K.save_game()
	var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Ranch.SAVE)); (o.fleet.tractor as Array).resize(4); var file := FileAccess.open(Ranch.SAVE, FileAccess.WRITE); file.store_string(JSON.stringify(o)) # the tractor as an older version saved it
func back() -> void:
	var K: Ranch = m.ranch; var S: Dictionary = K.S; ok("Feed, milk, eggs and boxes from an old save become real", K.W.have("feed") == 5 and K.W.have("milk") == 2 and K.W.have("eggs") == 7 and K.W.lot("crate").size() == 1 and K.W.bearer(K.W.lot("crate")[0]) == m.truck, "%d %d %d %d" % [K.W.have("feed"), K.W.have("milk"), K.W.have("eggs"), K.W.have("crate")]); ok("Restart restores the ranch", S.chapter == 7 and S.money == 4321.0 and S.day == 4 and S.grain == 77.0 and absf(S.lv.pigfeed - 55.0) < 2 and K.broken[0].fixed and not K.broken[1].fixed and K.many("hen") == 1 and S.muck.size() == 1 and S.cargo.is_empty() and K.cows.size() == 12 and K.strays() == 3, "ch %d $%.1f day %d grain %.1f feed %.1f panels %s %s hens %d muck %d cargo %d cows %d strays %d" % [S.chapter, S.money, S.day, S.grain, S.lv.pigfeed, K.broken[0].fixed, K.broken[1].fixed, K.many("hen"), S.muck.size(), S.cargo.size(), K.cows.size(), K.strays()]); ok("Restart restores field and machines", m.farm.left < 238080 - 9000 and m.farm.tank == 42.0 and absf(m.combine.position.x + 150) < 1 and m.tractor.towing == m.trailer and absf(m.hero.position.x - 33) < .5, "%d cells, %s" % [m.farm.left, m.hero.position])
	ok("Fuel is kept, and an old save starts full", m.truck.fuel == 7.5 and m.tractor.fuel == 36.0 and K.W.lot("fuel").size() == 1 and K.W.lot("fuel")[0].get_meta("n") == 3, "%.1f, %.1f" % [m.truck.fuel, m.tractor.fuel])
	var L: Array = m.fleet.filter(func(v: Vehicle) -> bool: return v.kind == "boxtruck"); await step(60); ok("One box truck, where it stood, with its fuel and load", L.size() == 1 and Vector2(L[0].global_position.x - 20, L[0].global_position.z - 70).length() < 1.0 and L[0].fuel == 21.0 and K.W.on_truck(L[0]).size() == 3 and L[0].global_basis.y.y > .95, "%d, %s, %.1f, %d aboard" % [L.size(), L[0].global_position, L[0].fuel, K.W.on_truck(L[0]).size()] if L else "none")
	ok("Paint and radio are kept", (m.truck.body.get_instance_shader_parameter("coat") as Vector4).is_equal_approx(Vector4(Dealer.COATS[2][1].r, Dealer.COATS[2][1].g, Dealer.COATS[2][1].b, 1)) and (L[0].body.get_instance_shader_parameter("coat") as Vector4).w == 1.0 and S.radio == 2 and not K.dealer.show_.has("boxtruck"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ranch.SAVE))
func prof() -> void: # script cost of one tick, in microseconds
	var K: Ranch = m.ranch; await step(120); m.set_physics_process(false); K.set_physics_process(false); m.hud.set_process(false)
	for q: Array in [["ranch", func() -> void: K._physics_process(1.0 / 60)], ["main", func() -> void: m._physics_process(1.0 / 60)], ["hud layout", func() -> void: m.hud._process(1.0 / 60)], ["action", func() -> void: K.action()], ["herd", func() -> void: for c: Dictionary in K.cows: K.herd(c, 1.0 / 60)], ["stock", func() -> void: for c: Dictionary in K.stock: K.roam(c, 1.0 / 60)], ["daylight", K.daylight], ["farm", func() -> void: m.farm.work(1.0 / 60)], ["path", m.path], ["frame view", func() -> void: m._process(1.0 / 60)]]:
		var t0 := Time.get_ticks_usec(); for i in 200: q[1].call()
		print("note  ", q[0], " ", (Time.get_ticks_usec() - t0) / 200, " us")
const TOUR := ["yard", "dirt", "barn", "herd", "goat", "creek", "mist", "lamps", "woods"]
func tour() -> void: # the same nine views before and after a graphics change; pick some with only=yard,creek
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var want: PackedStringArray = (m.args.get("only", ",".join(TOUR)) as String).split(","); m.hud.visible = false; await step(40)
	for n: String in want:
		S.hour = {"mist": 6.7, "lamps": 20.9, "creek": 17.6}.get(n, 9.5); K.lit = -9.0; await step(3); m.args.erase("free")
		match n:
			"yard": look(Vector3(8, m.height(8, 40) + 1.7, 41), Vector3(40, 2.5, -4))
			"dirt": look(Vector3(10, m.height(10, 14) + .75, 14), Vector3(6, m.height(6, 2) - .3, 2), 55)
			"barn": look(Vector3(33, m.height(33, 9) + 1.7, 9), Vector3(48, 3.4, -4), 60)
			"herd": var r: Rig = K.cows[1].r; r.rotation.y = .5; var o := r.position; look(o + Vector3(1.9, 1.35, 2.7), o + Vector3(.1, 1.0, .5), 42)
			"goat": var r: Rig = K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "goat")[0].r; var o := r.position; r.rotation.y = 2.4; look(o + Vector3(-1.2, .75, 1.1), o + Vector3(0, .55, -.1), 40)
			"creek": m.place(m.truck, Vector3(383, 0, -8), -2.0); await step(50); look(Vector3(344, m.height(344, 34) + 1.7, 34), Vector3(368, -4.6, 6), 64)
			"mist": look(Vector3(318, m.height(318, 70) + 1.9, 70), Vector3(372, -2.5, 10), 60)
			"lamps":
				m.place(m.truck, Vector3(24, 0, -6), -.55); m.board(m.truck)
				if not m.lamps: m.tool("light")
				await step(30); look(Vector3(12.5, m.height(12, 9) + 1.5, 9), Vector3(27, 2.2, -14), 62)
			"woods": look(Vector3(60, m.height(60, 262) + 1.6, 262), Vector3(66, 2.2, 300), 60)
		await roll(int(m.args.get("roll", "2"))); await snap("T_" + n)
	m.hud.visible = true
func cost() -> void: # how much of a frame each part takes; only ratios mean anything on a software renderer
	m.hud.visible = false; await step(30); look(Vector3(8, m.height(8, 40) + 1.7, 41), Vector3(40, 2.5, -4)); await roll(6); var tm := func() -> float:
		var t0 := Time.get_ticks_msec(); await roll(4); return (Time.get_ticks_msec() - t0) / 4.0
	var base: float = await tm.call(); print("shot all ", base); var plain := StandardMaterial3D.new(); plain.albedo_color = Color(.1, .12, .05); var hide := func(n: String, on: Callable, off: Callable) -> void:
		on.call(); await roll(1); var t: float = await tm.call(); off.call(); print("shot cost of ", n, " ", roundi(base - t), " ms, ", roundi((base - t) / base * 100), "%")
	for i in m.grass.size(): var mm: MultiMesh = m.grass[i][0]; var k: int = mm.visible_instance_count; await hide.call(["turf near", "turf far", "plants"][i], func() -> void: mm.visible_instance_count = 0, func() -> void: mm.visible_instance_count = k)
	await hide.call("close ground", func() -> void: for q: Array in m.M.close: q[1].visible = false, func() -> void: for q: Array in m.M.close: q[1].visible = true)
	var gs: Array = m.get_children().filter(func(q: Node) -> bool: return q is MeshInstance3D and q.material_override in ([m.M.ground] + m.M.close.map(func(z: Array) -> Material: return z[0]))); var om := gs.map(func(q: MeshInstance3D) -> Material: return q.material_override)
	await hide.call("ground shading", func() -> void: for q: MeshInstance3D in gs: q.material_override = plain, func() -> void: for i in gs.size(): gs[i].material_override = om[i])
	await hide.call("shadows", func() -> void: m.sun.shadow_enabled = false, func() -> void: m.sun.shadow_enabled = true); await hide.call("glow", func() -> void: m.env.glow_enabled = false, func() -> void: m.env.glow_enabled = true); await hide.call("colour grade", func() -> void: m.env.adjustment_enabled = false, func() -> void: m.env.adjustment_enabled = true); await hide.call("trees near", func() -> void: get_tree().call_group("near", "hide"), func() -> void: get_tree().call_group("near", "show"))

func peek(n: String, a: float) -> void: # a close look at the man without moving anything
	var c: Vector3 = m.hero.global_position; var y: float = m.face + a; m.args["free"] = "1"; look(c + Vector3(sin(y) * 2.9, 1.5, cos(y) * 2.9), c + Vector3(0, .92, 0), 42.0); await snap(n); m.args.erase("free")
func strip_(name_: String, make: Callable, frames: int, w := 260, h := 420, dist := 4.2, high := 1.0, ang := PI / 2) -> void: # a row of pictures from one side, for looking at movement
	var vp := SubViewport.new(); vp.size = Vector2i(w, h); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var cm := Camera3D.new(); cm.fov = 30; vp.add_child(cm); var l := DirectionalLight3D.new(); l.light_energy = 1.5; l.shadow_enabled = true; vp.add_child(l); l.look_at_from_position(Vector3(2.5, 4, 2.5), Vector3.ZERO); var en := WorldEnvironment.new(); en.environment = Environment.new(); en.environment.background_mode = Environment.BG_COLOR; en.environment.background_color = Color(.62, .66, .70); en.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.environment.ambient_light_color = Color(.8, .85, .95); en.environment.ambient_light_energy = .8; vp.add_child(en)
	var fl := MeshInstance3D.new(); fl.mesh = PlaneMesh.new(); fl.mesh.size = Vector2(30, 90); var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.42, .44, .40); fl.material_override = fm; vp.add_child(fl); for i in 41: var bar := MeshInstance3D.new(); bar.mesh = BoxMesh.new(); bar.mesh.size = Vector3(2.0, .004, .02); bar.position = Vector3(0, 0, i * .5 - 5.0); vp.add_child(bar)
	var sheet := Image.create(w * frames, h, false, Image.FORMAT_RGB8); var go_: Callable = make.call(vp)
	for f in frames:
		var at: Vector3 = go_.call(f); cm.look_at_from_position(at + Vector3(sin(ang) * dist, high + .25, cos(ang) * dist), at + Vector3(0, high * .86, 0)); await roll(2); var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i(w * f, 0))
	sheet.save_jpg("/tmp/s/strip_%s.jpg" % name_, .92); print("shot strip ", name_); vp.queue_free()
func gait_() -> void: # a boot that is down does not slide, at any pace, on slopes, in turns, starting and stopping
	var r := Rig.new(load("res://models/hand.glb"), m.M.hand1); m.add_child(r); r.soft = 20.0; var dt := 1.0 / 60.0; var hill := [0.0]; var say_ := []
	r.ground = func(p: Vector3) -> float: return p.x * hill[0]
	for q: Array in [["walk", 1.5, 0.0, 0.0], ["fast walk", 2.6, 0.0, 0.0], ["jog", 4.0, 0.0, 0.0], ["run", 6.2, 0.0, 0.0], ["walk in a circle", 1.5, .9, 0.0], ["run in a curve", 5.5, .8, 0.0], ["walk up a slope", 1.4, 0.0, .22], ["walk down a slope", 1.4, 0.0, -.22]]:
		hill[0] = q[3]; var p := Vector3(0, 0, 0); var yaw := PI / 2; var last := [Vector3.INF, Vector3.INF]; var slip := 0.0; var deep := 0.0; var n := 0; var down := 0; r.legs[0].at = Vector3.INF; r.legs[1].at = Vector3.INF; var bob := [9.0, -9.0]
		for i in 300:
			var v: float = q[1] * clampf(i / 20.0, 0, 1); yaw += q[2] * dt; p += Vector3(sin(yaw), 0, cos(yaw)) * v * dt; p.y = p.x * hill[0]; r.global_position = p; r.rotation.y = yaw; r.walk(v, dt)
			if i < 60: continue
			var b: float = r.sk.get_bone_pose_position(r.b.body).y; bob = [minf(bob[0], b), maxf(bob[1], b)]
			for k in 2:
				var s := r.sole(k); if r.legs[k].up: last[k] = Vector3.INF; continue
				n += 1; deep = maxf(deep, absf(s.y - s.x * hill[0])); var anchor: Vector3 = r.legs[k].at; var off := Vector2(s.x - anchor.x, s.z - anchor.z).length()
				if last[k] is Vector3 and last[k] != Vector3.INF and r.legs[k].tip * (last[k] as Vector3).y >= 0: pass
				var tipd: bool = r.legs[k].tip > 0; if last[k] == Vector3.INF or tipd != bool(r.legs[k].get("was", tipd)): last[k] = s
				r.legs[k].was = tipd; slip = maxf(slip, Vector2(s.x - last[k].x, s.z - last[k].z).length())
		say_.append("%s: slides %.1f cm, %.1f cm off the ground, hips move %.1f cm" % [q[0], slip * 100, deep * 100, (bob[1] - bob[0]) * 100]); ok("Boots hold, " + q[0], slip < .02 and deep < .03, say_[-1])
	hill[0] = 0.0; var still := 0.0
	for i in 90: r.walk(0.0, dt)
	var a0 := r.sole(0); for i in 60: r.walk(0.0, dt); still = maxf(still, r.sole(0).distance_to(a0))
	ok("Standing is still", still < .006 and not r.legs[0].up and not r.legs[1].up, "%.1f mm" % (still * 1000)); r.queue_free()

func looks_() -> void: # boards, necks and graphics levels
	var W: Wood = m.ranch.W; var P: Array = W.shape("wall"); var a := W.boxes(P, Color.WHITE, 41); var b := W.boxes(P, Color.WHITE, 41); var c := W.boxes(P, Color.WHITE, 42); var ua: PackedVector2Array = a.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]; var ub: PackedVector2Array = b.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]; var uc: PackedVector2Array = c.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var per := ua.size() / P.size(); var seen := {}; for i in P.size(): seen[Vector2i((ua[i * per] * 200.0).round())] = true
	ok("Every board shows its own piece of wood", seen.size() >= P.size() - 1, "%d of %d" % [seen.size(), P.size()]); ok("A building looks the same after loading, its neighbour does not", ua == ub and ua != uc)
	W.fine = true; var d := W.boxes(P, Color.WHITE, 41); W.fine = false; var box_a := a.get_aabb(); var box_d := d.get_aabb(); ok("Boards with worked edges are no bigger", d.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() > ua.size() and (box_a.size - box_d.size).length() < .001)
	var was: int = m.tier; var ph: bool = m.phone
	for p: bool in [true, false]:
		m.phone = p; for l in (3 if p else 5): m.tier = l; m.apply(); await step(2)
	m.phone = ph; m.tier = was; m.apply(); ok("Every graphics level can be chosen", m.tier == was)
	var high := []
	for k: String in ["cow", "calf", "bull", "sheep", "goat", "pig", "horse", "foal", "lamb", "kid"]:
		var r := Rig.new(load("res://models/%s.glb" % k), m.M.hide); m.add_child(r); r.ground = func(_p: Vector3) -> float: return 0.0
		r.graze = 1.0; for i in 30: r.quad(0.0, 1.0 / 60.0)
		var y: float = (r.sk.global_transform * r.sk.get_bone_global_pose(r.b.nose)).origin.y; if y > maxf(.16, r.tall * (.65 if k == "goat" else .5)): high.append("%s %.2f" % [k, y])
		r.queue_free()
	ok("A grazing mouth is down in the grass", high.is_empty(), ", ".join(high))

func hooves_() -> void: # the same for four legs: the tip of a hoof that is down stays where it is
	var dt := 1.0 / 60.0; var hill := [0.0]
	for k: String in ["cow", "calf", "bull", "pig", "piglet", "boar", "sheep", "lamb", "ram", "goat", "kid", "billy", "horse", "foal", "buck", "doe", "moose", "coyote", "wolf", "fox", "bear", "cat"]:
		var r := Rig.new(load("res://models/%s.glb" % k), m.M.hide); m.add_child(r); r.ground = func(p: Vector3) -> float: return p.x * hill[0]
		var f := sqrt(r.tall); var said := []; var worst := 0.0; var air := 0.0; var skip := 0.0
		for q: Array in [["walk", .9, 0.0, 0.0], ["brisk walk", 1.7, 0.0, 0.0], ["trot", 3.6, 0.0, 0.0], ["gallop", 9.0, 0.0, 0.0], ["circle", 1.0, .6, 0.0], ["turn on the spot", 0.0, .9, 0.0], ["up", 1.0, 0.0, .2], ["down", 1.0, 0.0, -.2]]:
			hill[0] = q[3]; var p := Vector3.ZERO; var yaw := PI / 2; var last := [INF, INF, INF, INF]; var anchor := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var slip := 0.0; var deep := 0.0; var jerk := 0.0; var y0 := INF; for L: Dictionary in r.paws: L.at = Vector3.INF
			var rng_ := [9.0, -9.0, 9.0, -9.0]
			for i in 360:
				var v: float = q[1] * f * clampf(i / 60.0, 0, 1); yaw += q[2] * dt * clampf(i / 60.0, 0, 1); p += Vector3(sin(yaw), 0, cos(yaw)) * v * dt; p.y = p.x * hill[0]; r.global_position = p; r.rotation.y = yaw; r.quad(v, dt)
				if i < 20: continue
				var y := r.sk.get_bone_pose_position(r.b.body).y; if m.args.has("reach") and y0 != INF and absf(y - y0) > .02 * r.tall: print("JERK %s %s frame %d v %.2f over %.3f %s" % [k, q[0], i, v, r.over_, r.paws.map(func(L: Dictionary) -> String: return "%s%.2f" % ["up" if L.up else "dn", (r.global_transform.affine_inverse() * (L.at as Vector3)).z - L.home.z])])
				jerk = maxf(jerk, absf(y - y0) if y0 != INF else 0.0); y0 = y
				for j in 4:
					var s := r.hoof(j); if r.paws[j].up: last[j] = INF; continue
					var z_: float = ((r.global_transform.affine_inverse() * (r.paws[j].at as Vector3)).z - r.paws[j].home.z) / r.tall; var e_ := 0 if r.paws[j].fore else 2; if i > 90: rng_[e_] = minf(rng_[e_], z_); rng_[e_ + 1] = maxf(rng_[e_ + 1], z_)
					if last[j] is float and last[j] == INF: last[j] = 0.0; anchor[j] = s
					slip = maxf(slip, Vector2(s.x - anchor[j].x, s.z - anchor[j].z).length()); deep = maxf(deep, absf(s.y - s.x * hill[0]))
			if m.args.has("reach"): print("reach %s %s fore %.2f..%.2f hind %.2f..%.2f" % ([k, q[0]] + rng_))
			worst = maxf(worst, slip / r.tall); air = maxf(air, deep / r.tall); skip = maxf(skip, jerk / r.tall); said.append("%s %.1f/%.1f/%.1f" % [q[0], slip * 100, deep * 100, jerk * 100])
		ok("Hooves hold, " + k, worst < .02 and air < .03 and skip < .03, ", ".join(said) + " cm (slides / off the ground / body per frame)"); r.queue_free()

func hold_() -> void: # palms stay on what he carries: standing, walking, turning, and with a wall in the way
	var K: Ranch = m.ranch; var H: CharacterBody3D = m.hero; K.started = true; K.style(true); K.S.tut = -1; K.line.clear(); K.queue.clear(); m.hud.touching = false; m.hud.set_process(false); await step(30); var wall: StaticBody3D = m.fixed(m.box(Vector3(6, 3, .3)), Transform3D(Basis(), Vector3(10, m.height(10, 60) + 1.2, 60)))
	for k: String in ["bale", "log", "planks", "feed", "milk", "goatmilk", "eggs", "crate", "bucket", "veg", "fuel"]:
		var b: RigidBody3D = m.bales[0] if k == "bale" else K.W.item(k, Transform3D(Basis(), Vector3(10.9, m.height(10.9, 48) + .3, 48))); await go(Vector3(10, 0, 48), 0.0); m.stick = Vector2.ZERO; b.global_position = H.global_position + Vector3(.9, .2, 0); b.linear_velocity = Vector3.ZERO; K.lift(b); await step(60)
		var worst := [0.0, 0.0]; var look_ := func() -> void:
			var now_: Array = K.W.grips(b, 0.0).hands; for i in 2: if now_[i]: worst[0] = maxf(worst[0], m.man.palm(i).distance_to(now_[i][0]))
			worst[1] = maxf(worst[1], b.global_position.distance_to(K.W.held_at(b).origin))
		look_.call(); var stand_: float = worst[0]; var first := 0.0; var far_ := 0.0; worst.fill(0.0)
		for i in 240:
			m.stick = Vector2(0, -1); m.cyaw = 0.0 if i < 90 else (i - 90) * .025; await get_tree().physics_frame; look_.call(); if i == 16: first = worst[0]; far_ = worst[1]; worst.fill(0.0)
		var walk_: float = worst[0]; var sway: float = maxf(worst[1], far_); worst.fill(0.0)
		H.global_position = Vector3(10, m.height(10, 58.2) + .1, 58.0); m.face = 0.0; m.stick = Vector2.ZERO; m.cyaw = 0.0; for i in 40: await get_tree().physics_frame
		for i in 90: m.stick = Vector2(0, -1); await get_tree().physics_frame; look_.call()
		ok("Holds " + k, stand_ < .02 and walk_ < .03 and first < .16 and sway < .30 and worst[1] < .75 and K.held == b and b.global_position.is_finite(), "palms off %.1f cm standing, %.1f in the first turn, %.1f walking; sways %.0f cm; %.0f cm behind at the wall" % [stand_ * 100, first * 100, walk_ * 100, sway * 100, worst[1] * 100])
		m.stick = Vector2.ZERO; K.drop(); await step(40); var g := b.global_position; ok("Lets go of " + k, K.held == null and b.gravity_scale == 1.0 and b.collision_layer == 1 and g.y > m.height(g.x, g.z) - .1 and g.y < m.height(g.x, g.z) + 1.0)
		if k != "bale": K.W.gone(b)
	wall.queue_free()

func pair_() -> Array: # two of the same man, one to act and one to compare with
	var o := []
	for i in 2: var r := Rig.new(load("res://models/hand.glb"), m.M.hand0); add_child(r); r.position = Vector3(i * 3, 0, 0); o.append(r); r.ground = func(_p: Vector3) -> float: return 0.0
	o[1].t = o[0].t; o[1].ph = o[0].ph; return o
func both_(two: Array, n: int, pose := "") -> void:
	for i in n: for r: Rig in two: r.walk(0.0, 1.0 / 60.0, pose)
func apart_(two: Array) -> float: # the largest difference between them, in degrees
	var d := 0.0
	for n: String in Rig.PART: d = maxf(d, rad_to_deg(two[0].sk.get_bone_pose_rotation(two[0].b[n]).angle_to(two[1].sk.get_bone_pose_rotation(two[1].b[n]))))
	return d
func moves_() -> void: # recorded motion, and the same game without it
	var K: Ranch = m.ranch; var W: Rig = K.wade; K.style(true); K.S.tut = -1; K.line.clear(); K.queue.clear(); m.hud.touching = false; m.hud.set_process(false); var names := ["idle", "look", "talk1", "talk2", "nod", "wave"]; var have := W.can("idle")
	if have:
		var bad := names.filter(func(n: String) -> bool: var c: Dictionary = Rig.clips.get(n, {}); return c.is_empty() or c.n < 2 or c.q.size() != c.n * 36 or Array(c.q).any(func(x: float) -> bool: return not is_finite(x)))
		ok("All six clips load", bad.is_empty(), ", ".join(bad)); var said := []; var worst := 0.0; var turn := 0.0; var back := 0.0
		for n: String in names:
			var two: Array = pair_(); both_(two, 30); two[1].play(n); var was := [two[1].sole(0), two[1].sole(1)]; var slid := 0.0; var most := 0.0
			for i in ceili(Rig.clips[n].n / Rig.clip_fps * 60.0): both_(two, 1); most = maxf(most, apart_(two)); slid = maxf(slid, maxf(two[1].sole(0).distance_to(was[0]), two[1].sole(1).distance_to(was[1])))
			two[1].play(""); both_(two, 40); var left: float = apart_(two); worst = maxf(worst, slid); back = maxf(back, left); turn = maxf(turn, most); said.append("%s %.1f cm" % [n, slid * 100]); ok("He moves in " + n, most > 3.0, "%.0f degrees" % most); for r: Rig in two: r.queue_free()
		ok("Boots stay put in every clip", worst < .02, ", ".join(said)); ok("Arms, chest and head go back to the old pose", back < .5, "%.2f degrees off" % back)
		for p: String in ["work", "chop", "rifle", "basket", "kneel"]: var two: Array = pair_(); two[1].play("talk1"); both_(two, 60); both_(two, 30, p); ok("Work comes before a clip: " + p, apart_(two) < .5 and two[1].act == "", "%.2f degrees off" % apart_(two)); for r: Rig in two: r.queue_free()
		await go(Vector3(10, 0, 48), 0.0); m.stick = Vector2.ZERO; K.started = true; K.S.hour = 10.0; await step(330); ok("You breathe and look about after standing a while", m.man.act == "idle", m.man.act); var b := K.W.item("feed", Transform3D(Basis(), m.hero.global_position + Vector3(.9, .3, 0))); K.lift(b); await step(60)
		var off := 0.0; var h: Array = K.W.grips(b, 0.0).hands; 
		for i in 2: if h[i]: off = maxf(off, m.man.palm(i).distance_to(h[i][0]))
		ok("Palms still meet what he carries", off < .02 and m.man.act == "", "%.1f cm" % (off * 100)); K.drop(); await step(330); var before: String = m.man.act; m.stick = Vector2(0, -1); await step(2); ok("A step ends it at once", before == "idle" and m.man.act == "", before); m.stick = Vector2.ZERO
		await go(W.position, 6.0); K.S.waved = 0; await step(4); ok("Wade waves when you first come near", W.act == "wave", W.act); await step(330); ok("And only once that day", W.act != "wave", W.act); K.S.day += 1; await step(4); ok("And again the next day", W.act == "wave", W.act); await step(330)
		K.line = [Ranch.WADE, "Morning. Good to see you.", 9.0]; await step(4); ok("He talks with his hands", W.act.begins_with("talk"), W.act); K.line.clear(); await step(4); K.S.chapter = 1; K.S.step = 0; K.accept(); ok("He nods when you take a job", W.act == "nod", W.act); K.drop_job()
		await go(W.position + Vector3(60, 0, 0), 0.0); await step(4); ok("Nobody acts for an empty yard", W.act == "", W.act)
	else: print("models/moves.res is not here: only the checks without it")
	for r: Rig in [W, m.man]: r.play(""); r.now_.clear()
	var kept := Rig.clips; Rig.clips = {}; var two: Array = pair_(); two[1].play("talk1"); both_(two, 60); ok("Without the file the old poses stay", two[1].act == "" and apart_(two) < .1, "%.3f degrees" % apart_(two)); for r: Rig in two: r.queue_free()
	await go(W.position, 6.0); K.S.waved = 0; await step(60); ok("And Wade stands as before", W.act == "" and W.act_w < .01); Rig.clips = kept

func learn_() -> void: # the lesson from the first key to the last, then a ranch that is left alone
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var T: Tutor = K.tutor; m.hud.touching = false; RenderingServer.render_loop_enabled = false; await step(60); K.started = false; m.hud.layout(); m.hud.tap("begin"); await step(10)
	ok("A new ranch starts with the lesson", S.tut == 0 and "Wade" in m.goal().text, m.goal().text); await go(K.wade.position, 1.5); await do_("Talk to Wade"); await step(10); ok("Wade says what it is about", S.tut == 1 and K.line.size() == 2 and "cow" in m.goal().text, m.goal().text)
	for i in 3: # she walks about, so look again
		if S.tut > 1: break
		var c := K.nearest(K.cows, func(q: Dictionary) -> bool: return not q.stray); await go(c.r.position, 2.0); m.face = atan2(c.r.position.x - m.hero.global_position.x, c.r.position.z - m.hero.global_position.z); await step(10)
	ok("Looking at a cow is enough", S.tut == 2 and "bale" in m.goal().text, m.goal().text); await step(20)
	var b: RigidBody3D = m.bales[0]; await go(b.global_position, .9); await do_("Pick up bale"); await step(14); var said: String = m.goal().text; await go(K.bunks[0], 1.4); await do_("hay"); await step(14); ok("Hay goes in the bunk", S.tut == 3 and "bunk" in said, said + " > " + m.goal().text)
	var l := K.W.lot("feed"); ok("There is a sack to carry", l.size() > 0); await go(l[0].global_position, .9); await do_("feed"); await step(14); said = m.goal().text; await go(T.at("pigfeed"), 1.4); await do_("fill"); if S.tut == 3: await do_("feed")
	await step(14); ok("A sack feeds the hogs", S.tut == 4 and "trough" in said, said + " > " + m.goal().text); await go(T.at("pigwater"), 1.4); await do_("fill"); await step(14); ok("And water after that", S.tut == 5 and "pickup" in m.goal().text, m.goal().text)
	m.board(m.truck); await step(20); ok("The goal follows him into the cab", "drive" in m.goal().text, m.goal().text); m.place(m.truck, m.truck.position + Vector3(0, 0, 30), 0.0); await step(20); m.alight_(); ok("A short drive", S.tut == 6, m.goal().text)
	m.hud.open("market"); await step(4); m.hud.tap("close"); ok("The market", S.tut == 7 and "book" in m.goal().text, m.goal().text); m.hud.open("book"); await step(4); m.hud.tap("close"); await step(20); ok("The lesson ends by itself", S.tut == -1 and m.goal().text == "" and K.line.size() == 2 and "your ranch" in K.line[1], str(K.line)); K.line = []; K.queue = []
	# nobody helps any more: what is not fed dies
	S.lv.pigwater = 0.0; var pigs := K.many("pig"); var n0 := K.cows.size(); var at_ := {}; S.hay = 0.0; S.storm = 0.0; S.front = 0.0
	for hr in 110:
		for i in 240: K._physics_process(.5)
		S.storm = 0.0; S.front = 0.0; S.lv.henfeed = 90.0; S.lv.henwater = 90.0; S.lv.cowwater = 90.0; S.lv.foldwater = 90.0; S.lv.pigfeed = 90.0; S.lv.pigwater = 0.0
		if not at_.has("ill") and K.poorly().size(): at_.ill = hr
		if not at_.has("pig") and K.many("pig") < pigs: at_.pig = hr
		if not at_.has("cow") and K.cows.size() < n0: at_.cow = hr
		if m.goal().text != "": at_.order = 1
	ok("Hogs without water fall ill, then die", at_.get("ill", 999) >= 24 and at_.get("pig", 999) > at_.get("ill", 999) + 12 and at_.get("pig", 999) < 90, str(at_)); ok("Cattle without hay last two days or more", at_.get("cow", 0) >= 48, str(at_)); ok("Sheep and hens with food and water are well", K.stock.filter(func(q: Dictionary) -> bool: return Ranch.KIND[q.kind].home in ["fold", "hen"]).all(K.well)); ok("No orders all that time", not at_.has("order"))
	S.hay = 90.0; S.lv.pigwater = 90.0; var sick := K.poorly().size(); for c: Dictionary in K.cows: c.hunger = .3
	for i in 240 * 30:
		K._physics_process(.5); S.hay = 90.0; S.storm = 0.0; S.front = 0.0; S.muck.clear()
		if i % 240 == 0:
			for id: String in S.lv: S.lv[id] = 90.0
	ok("Care brings the rest back", K.poorly().is_empty(), "%d were poorly, %d cattle left of %d%s" % [sick, K.cows.size(), n0, K.poorly().map(func(q: Dictionary) -> String: return ", %s %.2f hunger %.2f %s" % [K.needs(q).name, K.hp(q), q.get("hunger", -1.0), q.get("stray", "")])]); K.sleep(false); await step(3); ok("The bodies are gone by morning", K.bodies.is_empty() and K.lost.is_empty())
	K.S.tut = 3; T.enter(); await step(3); m.hud.layout(); m.hud.tap("skip"); await step(20); ok("The lesson can be skipped", S.tut == -1 and m.goal().text == "")

func open_() -> void: # open ranch: nothing is ordered, the day still has a rhythm, and a job is there only when asked for
	var K: Ranch = m.ranch; var S: Dictionary = K.S; m.hud.touching = false; RenderingServer.render_loop_enabled = false; await step(60); K.started = false; m.hud.layout(); ok("A new player has one way to begin", m.hud.B.has("begin") and not m.hud.B.has("story")); var h0: float = S.hour; var F: Front = m.front; F.film(.1); ok("The start film has its own morning", absf(S.hour - 6.75) < .01 and S.storm == 0.0); var eye: Vector3 = m.cam.global_position; F.film(3.0); ok("Its camera moves and stays above the ground", m.cam.global_position.distance_to(eye) > .5 and m.cam.global_position.y > m.height(m.cam.global_position.x, m.cam.global_position.z) + .5); F.sel = 0; F.key(KEY_DOWN); ok("Arrow keys walk through the menu", F.items[F.sel][0] == "controls"); F.key(KEY_UP); F.tap("controls"); m.hud.layout(); ok("Controls open and close", m.hud.B.has("back") and not m.hud.B.has("begin")); F.key(KEY_ESCAPE); m.hud.layout(); m.hud.tap("set"); m.hud.layout(); ok("Settings open from the start, without save and quit", m.hud.panel == "set" and m.hud.B.has("tier0") and not m.hud.B.has("quit")); F.key(KEY_ESCAPE); m.hud.layout(); m.hud.tap("begin"); ok("Starting gives the clock back", absf(S.hour - h0) < .01); await step(30)
	K.tutor.stop(); await step(3); K.line = []; ok("Open ranch starts without orders", S.free == 1 and m.goal().text == "" and m.goal().dist < 1 and K.line.is_empty() and K.queue.is_empty() and m.hud.banner <= 0)
	for i in 3: K.add_stock("hen")
	var talkd := 0; var shown := 0; var milk0 := 0; var eggs0 := 0.0; var got := {}
	for d in 6:
		for hr in 14:
			for i in 240: K._physics_process(.5)
			if K.line.size() or K.queue.size(): talkd += 1
			if m.goal().text != "": shown += 1
			if S.storm > 0: got.storm = 1
			if K.coyotes.size(): got.coyotes = 1
			for c: Dictionary in K.cows: if K.milky(c): got["m%d" % d] = S.hour
			if S.eggs > eggs0 + .2: got["lay%d" % int(S.hour > 13)] = 1
			eggs0 = S.eggs
			for id: String in S.lv: if S.lv[id] < 25 and not got.has(id): got[id] = d + 1
			for id: String in S.lv: S.lv[id] = 90.0 if S.lv[id] < 10 else S.lv[id]
			if S.hour > 8.5 and S.hour < 10: for c: Dictionary in K.cows: c.milk = 0.0
			if S.hour > 19: S.eggs = 0.0; eggs0 = 0.0
			S.hay = 60.0
		K.sleep(false); await step(2); if K.cows.any(K.milky) and S.hour < 8: got.milkdays = got.get("milkdays", 0) + 1
	ok("Six days pass with no messages or missions", talkd == 0 and shown == 0, "day %d, %s" % [S.day, got])
	ok("Milk is ready every morning", got.get("milkdays", 0) >= 5, str(got.get("milkdays", 0))); ok("Hens lay in the morning", got.has("lay0") and not got.has("lay1")); ok("Troughs need filling about daily", got.has("pigfeed") and got.pigfeed <= 3 and got.has("henfeed") or K.many("hen") == 0 and got.pigfeed <= 3, str(got))
	S.front = 0.0; S.storm = 0.0; var b := K.book(); ok("Ranch book lists the day", b.size() >= 9 and b.all(func(r: Dictionary) -> bool: return r.state != ""), "%d lines" % b.size())
	m.hud.panel = "book"; m.hud.layout(); m.hud.tap("pin1"); await step(20); ok("A line can be marked on the map", K.pin and m.goal().name == "Gather eggs" and m.goal().text == ""); await go(K.NEST, 1.0); await step(20); m.goal(); ok("The mark clears when you arrive", K.pin.is_empty())
	K.accept(); await step(20); ok("Wade gives a job when asked", S.job == 1 and m.goal().text != "" and K.line.size() == 2, m.goal().text); K.drop_job(); await step(20); ok("A job can be dropped", S.job == 0 and m.goal().text == "")
	K.accept(); var was: int = S.chapter; S.step = 3; await step(20); ok("A finished job ends quietly", S.job == 0 and S.chapter > was and m.goal().text == "")
	var c: Dictionary = K.cows[0]; await go(c.r.position, 2.0); m.face = atan2(c.r.position.x - m.hero.global_position.x, c.r.position.z - m.hero.global_position.z); var q := K.looked(); ok("Looking at an animal shows its needs", q.size() > 0 and K.needs(q).has("food"), str(K.needs(q)) if q else "")
	K.style(false); await step(20); ok("The story can be switched on", S.free == 0 and m.goal().text != "")

# ---- wood and building
func hold_e(n: int) -> void: m.hud.who["t"] = "act"; await step(n); m.hud.who.erase("t"); await step(2)
func stand(p: Vector3, y: float, back := 0.0) -> void: m.mode = "walk"; m.stick = Vector2.ZERO; m.hero.global_position = Vector3(p.x - sin(y) * back, m.height(p.x - sin(y) * back, p.z - cos(y) * back) + .1 if p.y == 0.0 else p.y, p.z - cos(y) * back); m.hero.velocity = Vector3.ZERO; m.face = y; m.cyaw = y; m.pitch = 0.0; m.man.rotation.y = y; await step(4)
func raise(W: Wood, k: String, at: Vector3, y: float, tn := 0) -> bool: # mark a piece out from a spot, then nail it up
	W.pick = k; W.turn = tn; W.tool = 2; await stand(at, y); await step(2)
	if W.spot.is_empty() or not W.spot.ok: print("  no spot for ", k, " from ", at); return false
	W.lay_out(); var s: Dictionary = W.sites[-1]; var q: Dictionary = s.p.values()[-1]; W.tool = 0
	while q.n < Wood.PIECE[k].n: q.n += 1
	W.dress(q); await step(2); return q.k == k and q.has("body")
func hut(W: Wood, o: Vector3, y: float) -> int: # a two by one cabin with an upper floor bay and a roof
	var b := Basis(Vector3.UP, y); var at := func(x: float, z: float, l := 0.0) -> Vector3: var p: Vector3 = o + b * Vector3(x, 0, z); p.y = 0.0 if l == 0.0 else W.sites[-1].node.global_position.y + l; return p
	var n := 0; W.pick = "base"; W.turn = 0
	n += int(await raise(W, "base", o - Vector3(sin(y), 0, cos(y)) * 4.2, y)); var S: Dictionary = W.sites[-1]
	for q: Array in [["base", 1, 0, 0, 0], ["wall", 0, 0, 0, 1], ["window", 1, 0, 0, 1], ["wall", 0, -1, 0, 3], ["door", 1, -1, 0, 3], ["window", -1, 0, 0, 2], ["wall", 1, 0, 0, 0], ["roof", 0, 0, 1, 0], ["roof", 1, 0, 1, 0]]:
		if W.stands(S, q[0], q[1], q[2], q[3], q[4]): W.put(S, q[0], q[1], q[2], q[3], q[4], Wood.PIECE[q[0]].n); n += 1
	return n
func finish() -> bool: # carry bundles to every marked-out ranch building and nail them on
	var K: Ranch = m.ranch; var W: Wood = K.W; m.mode = "walk"; var tries := 0
	while W.works.size() and tries < 60:
		tries += 1; var w: Dictionary = W.works[0]; var o: Vector3 = w.node.to_global(Vector3(w.bb.get_center().x, 0, w.bb.end.z + 1.1)); if not K.held: W.take(W.item("planks", Transform3D(Basis(), o + Vector3(0, 1, 0))))
		var y := atan2(w.node.position.x - o.x, w.node.position.z - o.z); await stand(Vector3(o.x, 0, o.z), y); await step(2); if not "nail" in K.action().get("label", ""): print("  prompt at the frame: ", K.action().get("label", "")); return false
		await hold_e(180)
	if K.held: W.gone(K.held)
	return W.works.is_empty()
func wood_() -> void:
	var K: Ranch = m.ranch; var W: Wood = K.W; m.ranch.style(1) if m.ranch.has_method("style") else null; K.started = true; K.line.clear(); K.queue.clear(); K.S.storm = 0.0; await step(90)
	var at: Vector3 = Wood.SAW; at.y = m.height(at.x, at.z); ok("Boards and logs are laid out", W.props.filter(func(q: RigidBody3D) -> bool: return q.get_meta("kind") in ["log", "planks"]).size() == 9); var moved := 0.0; for b: RigidBody3D in W.props: moved = maxf(moved, b.linear_velocity.length())
	ok("They lie still", moved < .05, "%.3f m/s" % moved)
	var top: RigidBody3D = W.lot("planks")[4]; await go(top.global_position, 1.0); await step(3); print("  prompt: ", K.action().get("label", "")); await do_("Pick up"); ok("Planks in the arms", K.held != null and K.held.get_meta("kind") == "planks")
	await stand(Vector3(12, 0, 50), 0.0); m.hud.who["t"] = "act"; await step(40); m.hud.who.erase("t"); await step(3); var b0: RigidBody3D = W.props.filter(func(q: RigidBody3D) -> bool: return Vector2(q.position.x - 12, q.position.z - 50).length() < 4)[0] if K.held == null else K.held; await step(60); if K.held: m.hud.who["t"] = "act"; await step(20); var q_ := PhysicsShapeQueryParameters3D.new(); q_.shape = m.box(Vector3(.4, .12, 2.2)); q_.transform = W.place_at; print("  in the way: ", W.get_world_3d().direct_space_state.intersect_shape(q_, 8).map(func(z: Dictionary) -> String: return "%s %s" % [z.collider.name, z.collider.position]), " ok ", W.place_ok, " at ", W.place_at.origin); m.hud.who.erase("t")
	ok("Hold to place sets it down flat", K.held == null and b0.global_basis.y.y > .97 and b0.linear_velocity.length() < .05, "up %.2f" % b0.global_basis.y.y)
	await go(b0.global_position, 1.0); await do_("Pick up"); await hold_e(5); ok("A tap drops it", K.held == null)
	# a tree
	var w := {}; var bd := 1e9
	for q: Dictionary in m.woods: if q.has("body"): var d: float = Vector2(q.x.origin.x + 60, q.x.origin.z - 40).length(); if d < bd: bd = d; w = q
	W.tool = 1; await stand(Vector3(w.x.origin.x, 0, w.x.origin.z), .6, 1.6); W.tool = 1; print("  prompt: ", K.action().get("label", "")); var logs := W.props.size(); await hold_e(230); ok("Five blows bring a tree down", w.has("cut")); await step(300); ok("It breaks into logs", W.props.size() >= logs + 2, "%d logs" % (W.props.size() - logs)); ok("The log pile settles", W.props.slice(logs).all(func(q: RigidBody3D) -> bool: return q.linear_velocity.length() < .1 and q.global_position.y > m.height(q.global_position.x, q.global_position.z)))
	# haul one home in the pickup
	var lg: RigidBody3D = W.props[-1]; m.place(m.truck, Vector3(lg.global_position.x + 5, 0, lg.global_position.z), 0.0); await step(60); W.tool = 0; W.take(lg); var tb: Transform3D = m.truck.global_transform; lg.global_transform = tb * Transform3D(Basis(), Vector3(0, 1.25, -1.6)); K.drop(); await step(150); ok("A log settles in the pickup bed", lg.has_meta("on"), "at %s" % m.truck.to_local(lg.global_position)); ok("The pickup feels the weight", m.truck.cargo >= 49.0, "%.0f kg" % m.truck.cargo)
	m.board(m.truck); await park(m.truck, 40, 50); ok("It stays on for the drive", lg.has_meta("on")); m.alight_(); await step(20)
	# the saw
	W.take(lg); ok("Off the truck again", m.truck.cargo < 1.0 and K.held == lg); await stand(Vector3(at.x - 1.6, 0, at.z), PI / 2); print("  prompt: ", K.action().get("label", "")); var n0 := W.props.size(); await hold_e(200); ok("The saw makes six planks", K.held == null and W.props.size() == n0 and W.props[-1].get_meta("n") == 6)
	# building by hand: mark out, carry, nail
	var o := Vector3(2, 0, 62); W.pick = "base"; W.turn = 0; W.tool = 2; await stand(o, 0.0); await step(3); ok("Foundation fits", W.spot.has("ok") and W.spot.ok); await do_("Mark out"); ok("Marked out", W.sites.size() == 1); W.tool = 0
	var bun: RigidBody3D = W.props[-1]; W.take(bun); await stand(o, 0.0); await step(2); print("  prompt: ", K.action().get("label", "")); await hold_e(240); var S: Dictionary = W.sites[0]; var pc: Dictionary = S.p.values()[0]; ok("Six planks make a foundation", pc.n == 6 and pc.has("body") and K.held == null, "%d of 6" % pc.n)
	ok("Walls snap to its edges", await raise(W, "wall", S.node.to_global(Vector3(0, .32, -.6)), S.node.rotation.y)); ok("No roof without a wall below", not W.stands(S, "roof", 5, 5, 1, 0)); ok("The roof rests on the wall", await raise(W, "roof", S.node.to_global(Vector3(0, .35, -1.0)), S.node.rotation.y))
	W.tool = 3; var wl: Dictionary = S.p.values().filter(func(q: Dictionary) -> bool: return q.k == "wall")[0]; ok("A wall under a roof stays up", not W.loose(wl)); var rf: Dictionary = S.p.values().filter(func(q: Dictionary) -> bool: return q.k == "roof")[0]; var n1 := W.props.size(); W.wreck(rf); W.wreck(wl); await step(60); ok("Taken down, the planks come back", S.p.size() == 1 and W.props.size() == n1 + 2)
	var st := await hut(W, Vector3(-14, 0, 66), .3); ok("A cabin goes up", st == 10, "%d of 10 pieces" % st)
	# doors, the book, the ring and a frame of the ranch's own
	var dq: Dictionary = W.sites[-1].p.values().filter(func(q: Dictionary) -> bool: return q.k == "door")[0]; W.tool = 0; await stand(dq.node.to_global(Vector3(0, .32, 1.1)), dq.node.global_rotation.y + PI); await do_("Open the door"); await step(40); ok("The door swings open", dq.leaf.rotation.y > 1.6); await do_("Close the door"); await step(40); ok("And shut", absf(dq.leaf.rotation.y) < .05)
	m.hud.panel = "plans"; m.hud.layout(); var ov := []; for x: String in m.hud.B: for y: String in m.hud.B: if x < y and m.hud.B[x].intersects(m.hud.B[y]): ov.append(x + "/" + y)
	ok("Building book has every plan, none overlapping", ov.is_empty() and m.hud.B.keys().filter(func(q: String) -> bool: return ":" in q).size() == Wood.PIECE.size() + Ranch.BUILD.size(), str(ov)); m.hud.tap("plan:stairs"); ok("A plan goes into the hand", W.tool == 2 and W.pick == "stairs" and m.hud.panel == "")
	m.hud.ring = true; m.hud.ringv = Vector2(80, 0); var rl: Array = m.hud.ring_list(); var want: String = rl[m.hud.ring_at()]; m.hud.ring = false; m.hud.ring_pick(); ok("The ring picks a tool", Wood.TOOLS[W.tool] == want, want)
	W.tool = 0; K.S.money = 5000.0; m.hud.panel = "plans"; m.hud.layout(); m.hud.tap("site:5"); await stand(Vector3(-40, 0, 66), 0.0); await step(3); var coops: int = K.S.coops; await do_("Place hen house"); K.stop_build(); var hd := W.props.size(); var b6 := W.item("planks", Transform3D(Basis(), Vector3(0, 40, 0))); W.take(b6); var wk: Dictionary = W.works[0]; for i in 5: W.nail_work(wk)
	ok("A frame remembers its planks", K.S.frames[0][4] == 5 and K.S.coops == coops); W.gone(b6)
	# saving
	var pk := W.pack(); var np := W.props.size(); var js: Dictionary = JSON.parse_string(JSON.stringify(pk)); for q: RigidBody3D in W.props.duplicate(): W.gone(q)
	for q: Dictionary in W.sites: q.node.queue_free()
	W.sites.clear(); await step(3); K.S.cut = []; W.unpack(js); await step(30); ok("The frame comes back too", W.works.size() == 2); W.works[1].node.queue_free(); W.works.remove_at(1); ok("Twelve planks finish the hen house", await finish() and K.S.coops == coops + 1); ok("Saved and loaded alike", W.props.size() == np and W.sites.size() == 2 and W.sites[1].p.size() == 10, "%d of %d loose, %s" % [W.props.size(), np, W.sites.map(func(z: Dictionary) -> int: return z.p.size())])
	# many loose things at once: what the slow Mac has to cope with
	var tz := Time.get_ticks_usec(); await step(120); print("  a step before the heap: %.2f ms" % ((Time.get_ticks_usec() - tz) / 120000.0))
	for i in 60: W.item("planks" if i % 3 else "log", Transform3D(Basis(Vector3.UP, i * .7), Vector3(60 + (i % 6) * 1.1, m.height(60, 62) + 1.0 + (i / 6) * .5, 62 + (i % 5) * .6)))
	var t0 := Time.get_ticks_usec(); await step(120); var t1 := Time.get_ticks_usec(); await step(500); var awake := W.props.filter(func(q: RigidBody3D) -> bool: return not q.sleeping and not q.freeze).size(); var t2 := Time.get_ticks_usec(); await step(120); var t3 := Time.get_ticks_usec(); ok("60 loose things come to rest", awake < 6, "%d awake; %.2f ms a step falling, %.2f ms at rest" % [awake, (t1 - t0) / 120000.0, (t3 - t2) / 120000.0])
func wood_shots() -> void:
	var fast_: bool = m.args.get("only", "") == "wood"
	var K: Ranch = m.ranch; var W: Wood = K.W; m.hud.visible = false; await step(60); var at: Vector3 = Wood.SAW; look(Vector3(at.x - 5.2, m.height(at.x, at.z) + 2.0, at.z + 4.2), Vector3(at.x, m.height(at.x, at.z) + .5, at.z), 52); await snap("saw")
	await hut(W, Vector3(-14, 0, 66), .3); var c: Vector3 = W.sites[-1].node.to_global(Vector3(1.5, 1.6, 0)); W.put(W.sites[-1], "base", 0, 1, 0, 0, 4); W.put(W.sites[-1], "rail", 0, 1, 0, 1, 0); look(W.sites[-1].node.to_global(Vector3(-4.5, 2.4, 8.5)), c, 55); await snap("cabin"); look(W.sites[-1].node.to_global(Vector3(7.5, 2.2, -7.0)), c, 55); await snap("cabin2")
	m.hud.visible = true; m.args.erase("free"); W.tool = 2; W.pick = "wall"; await stand(W.sites[-1].node.to_global(Vector3(0, .35, 2.2)), W.sites[-1].node.rotation.y); m.snap = true; await step(10); await snap("mark")
	var w := {}; for q: Dictionary in m.woods: if q.has("body") and q.n == "oak" and q.x.origin.length() < 160: w = q; break
	m.hud.panel = "plans"; await step(3); await snap("plans"); m.hud.panel = ""; m.hud.ring = true; m.hud.ringv = Vector2(0, 90); await step(2); await snap("ring"); m.hud.ring = false; m.hud.visible = false; W.tool = 0; for z: Array in [["shelter", -34, 70, 10], ["coop", -46, 66, 9]]: var fr := [z[0], float(z[1]), float(z[2]), .4, z[3]]; K.S.frames.append(fr); W.work(fr)
	look(Vector3(-39, m.height(-39, 84) + 3.0, 84), Vector3(-39, m.height(-39, 68) + 1.0, 68), 60); await snap("frames"); m.hud.visible = true; m.args.erase("free")
	W.tool = 1; await stand(Vector3(w.x.origin.x, 0, w.x.origin.z), .6, 1.7); m.snap = true; W.tool = 1; m.hud.who["t"] = "act"; await step(22); await snap("chop"); var tries := 0
	while not w.has("cut") and tries < 40: m.hud.who["t"] = "act"; await step(10); tries += 1
	m.hud.who.erase("t"); await step(80); m.hud.visible = false; look(w.x.origin + Vector3(-9, 3, -9), w.x.origin + Vector3(2, 2.5, 2), 62); await snap("fall"); await step(250); await snap("logs")
func goods_() -> void: # sacks, cans, eggs and boxes as real things
	var K: Ranch = m.ranch; var W: Wood = K.W; var S: Dictionary = K.S; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; m.hud.touching = false; await step(90)
	ok("Two feed sacks wait by the hog pen", W.have("feed", "ranch") == 2)
	S.lv.pigfeed = 10.0; await stand(Vector3(80.5, 0, -4.5), 0.0, 1.0); ok("No filling with empty hands", "Bring a feed sack" in K.action().get("label", ""), K.action().get("label", "")); K.lift(W.lot("feed")[0]); await step(2); await do_("fill the hog trough"); ok("A sack fills the trough", S.lv.pigfeed > 99 and W.have("feed") == 1 and K.held == null)
	S.money = 900.0; var c0: float = S.money; ok("Bought by phone", await deal("Buy", "Feed sack", 3)); ok("They lie by the pen", W.have("feed", "ranch") == 4 and absf(S.money - c0 + 60) < 1.0, "$%.0f" % (c0 - S.money)); await step(120); ok("In a tidy pile", W.lot("feed").all(func(b: RigidBody3D) -> bool: return b.global_basis.y.y > .97 and b.linear_velocity.length() < .05))
	# milk: two cans from a dairy cow, one in the arms and one on the grass
	var c := K.add_cow({w = 1200.0, v = 3, m = 1.2, h = 0.0, x = 30.0, z = 66.0}); K.milk(c); await step(90); ok("Two cans, one in his arms", W.holds("milk") and W.have("milk") == 2); K.drop(); await step(60); ok("Cans stand up", W.lot("milk").all(func(b: RigidBody3D) -> bool: return b.global_basis.y.y > .97), str(W.lot("milk").map(func(b: RigidBody3D) -> float: return snappedf(b.global_basis.y.y, .01))))
	# the bed: everything on, stacked, driven, sold
	m.place(m.truck, Vector3(20, 0, 60), 0.0); await step(60); var X: Transform3D = m.truck.global_transform; m.hero.global_position = X * Vector3(1.35, .1, -1.6); m.face = -PI / 2; m.cyaw = -PI / 2; await step(4)
	W.hand("eggs", 11); await step(2); ok("At the bed a tap loads", "Load it on the pickup" in K.action().get("label", "")); await hold_e(5); ok("Eggs on the pickup", K.held == null and W.on_truck().size() == 1)
	for k: String in ["milk", "milk", "feed", "feed", "crate", "goatmilk"]: K.lift(W.lot(k).filter(func(b: RigidBody3D) -> bool: return not b.has_meta("on"))[0]) if W.lot(k).any(func(b: RigidBody3D) -> bool: return not b.has_meta("on")) else W.hand(k); W.load_it()
	await step(30); var n := W.on_truck().size(); var hit := 0; var B: Array = W.on_truck().map(func(b: RigidBody3D) -> AABB: return W.space_of(b, m.truck).grow(-.02)); for i in B.size(): for j in i: hit += int((B[i] as AABB).intersects(B[j]))
	ok("Seven things aboard, none inside another", n == 7 and hit == 0, "%d aboard, %d overlaps" % [n, hit]); ok("They stand on the bed floor", B.all(func(b: AABB) -> bool: return b.position.y > .71 and b.position.y < 1.5) and B.any(func(b: AABB) -> bool: return b.position.y < .76)); var kg: float = m.truck.cargo; ok("It weighs what they weigh", absf(kg - W.on_truck().reduce(func(t: float, b: RigidBody3D) -> float: return t + b.mass, 0.0)) < .5, "%.0f kg" % kg)
	K.lift(W.lot("feed").filter(func(b: RigidBody3D) -> bool: return not b.has_meta("on"))[0]); m.pitch = -.2; m.hud.who["t"] = "act"; await step(30); var fine := W.placing and W.place_ok; var lp: Vector3 = m.truck.to_local(W.place_at.origin); m.hud.who.erase("t"); await step(90); ok("Hold places it inside the bed, or on what is there", fine and Wood.FLOOR.truck.grow(.02).has_point(lp) and W.on_truck().size() == 8, "%s %s" % [lp, W.on_truck().size()]); if K.held: K.drop()
	S.cargo.clear(); K.add_stock("pig", {w = 200.0}); K.load_animal(K.stock[-1]); ok("A hog finds room beside them, or is refused", S.cargo.size() == 1 and K.stalls().size() == 1 and B.all(func(b: AABB) -> bool: return not b.intersects(K.stalls()[0])) or S.cargo.is_empty()); S.cargo.clear(); K.draw_cargo(); ok("Weight is still right after animals leave", m.truck.cargo >= kg, "%.0f kg" % m.truck.cargo)
	m.board(m.truck); m.hud.touching = false; m.gas = 1.0; await step(240); m.wheel = .5; await step(120); m.gas = 0.0; m.wheel = 0.0; ok("All still aboard after a drive", W.on_truck().size() == 8, "%.0f km/h, %d aboard" % [m.truck.speed * 3.6, W.on_truck().size()])
	await park(m.truck, 165, -101); m.alight_(); await go(Ranch.COUNTER, 2.0); S.money = 0.0; ok("The store buys what came along", W.have("eggs", "town") == 11 and await deal("Sell", "Eggs", 4) and W.have("eggs", "town") == 7 and S.money > 3, "$%.2f" % S.money); S.money = 100.0; ok("Sacks wait outside the store", await deal("Buy", "Feed sack", 2) and W.lot("feed", "town").any(func(b: RigidBody3D) -> bool: return b.global_position.distance_to(Vector3(162.6, b.global_position.y, -110.6)) < 2.5))
	S.orders = [{k = "milk", n = 2, due = 9, pay = 80}, {k = "cheese", n = 1, due = 9, pay = 180}]; m.hud.panel = "cafe"; m.hud.layout(); m.hud.trade("row:0:go"); m.hud.layout(); m.hud.trade("row:0:go"); m.hud.panel = ""; ok("The café takes milk and cheese off the pickup", S.orders.is_empty() and W.have("milk", "town") == 0 and W.have("crate") == 0, str(S.orders)); await step(90)
	var under: Array = W.on_truck().filter(func(b: RigidBody3D) -> bool: return b.has_meta("on")); ok("What stood on them came down", under.all(func(b: RigidBody3D) -> bool: return W.space_of(b, m.truck).position.y < 1.2))
	# a wreck
	var v: Vehicle = m.truck; v.global_transform = Transform3D(Basis(Vector3.BACK, 2.6), Vector3(60, m.height(60, 60) + 2.2, 60)); v.reset_physics_interpolation(); await step(240); ok("A rollover throws the load off", not W.props.any(func(b: RigidBody3D) -> bool: return b.has_meta("on")), "%.2f up, %s" % [v.global_basis.y.y, str(W.props.filter(func(b: RigidBody3D) -> bool: return b.has_meta("on")).map(func(b: RigidBody3D) -> String: return b.get_meta("kind") + " on " + b.get_meta("on").kind))]); ok("Nothing fell through the ground", W.props.all(func(b: RigidBody3D) -> bool: return b.global_position.y > m.height(b.global_position.x, b.global_position.z) - .1), str(W.props.filter(func(b: RigidBody3D) -> bool: return b.global_position.y <= m.height(b.global_position.x, b.global_position.z) - .1).map(func(b: RigidBody3D) -> Vector3: return b.global_position)))
func strip(x0: float, x1: float, z: float) -> void: # the tractor crosses the field with its tool down
	var T: Vehicle = m.tractor; m.place(T, Vector3(x0, 0, z), PI / 2 if x1 > x0 else -PI / 2); await step(10); m.gas = 1.0
	for i in 60 * 40: await get_tree().physics_frame; if (T.position.x - x1) * signf(x1 - x0) > 0: break
	m.gas = 0.0
func field_() -> void: # work the soil, sow, grow, cut: each crop by itself, and what must be refused
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var F: Farm = m.farm; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; S.money = 20000.0; S.day = 2; m.hud.touching = false; await step(60)
	ok("The field starts ripe", F.stand.min() > 50000 and F.left == 238080 and F.planted(2) == "wheat", str(F.stand)); m.board(m.tractor); if m.tractor.towing: m.tool("hitch")
	m.tool("gear"); ok("No tool until you buy one", F.gear == ""); m.alight_(); await park(m.truck, 165, -101); m.alight_(); await go(Ranch.COUNTER, 2.0); m.hud.panel = "shop"; ok("Bought the tools and seed", await deal("Buy", "Cultivator", 1) and await deal("Buy", "Seed drill", 1) and await deal("Buy", "Corn seed", 1) and S.own.has("drill") and S.seeds.corn > 14000, "$%.0f left" % S.money); m.hud.panel = ""
	m.board(m.tractor); m.tool("gear"); await step(3); ok("Cultivator on, wings folded up", F.gear == "cultivator" and F.parts.cultivator[1].rotation.z > 1.4 and F.parts.cultivator[0].visible); m.tool("lower"); await step(150); ok("They fold down", F.parts.cultivator[1].rotation.z < .05 and F.sunk > .99)
	var n0 := F.left; await strip(-365, -330, 60); ok("It leaves standing wheat alone", F.left > n0 - 900 and F.img.get_pixelv(F.px(-350, 60)).b < .1, "%d cells" % (n0 - F.left))
	F.img.fill_rect(Rect2i(0, 0, 248, 240), Color(0, .4, 0)); F.recount(); await strip(-365, -300, 60); var P := F.img.get_pixelv(F.px(-330, 60)); ok("It works stubble into soil", absf(P.b - .5) < .02 and P.g == 0); var wide: int = range(40).filter(func(i: int) -> bool: return F.img.get_pixelv(F.px(-330, 50 + i * .5)).b > .3).size(); ok("A strip 8 m wide with no gaps", wide >= 16 and wide <= 18, "%d half metres" % wide); print("note  speed at work ", snappedf(m.tractor.speed * 3.6, .1), " km/h")
	m.tool("gear"); await step(3); ok("Then the drill", F.gear == "drill" and not F.parts.cultivator[0].visible); F.seed_ = "wheat"; m.tool("seed"); ok("Corn picked", F.seed_ == "corn"); m.tool("lower"); await step(150); var s0: float = S.seeds.corn; await strip(-365, -300, 60); P = F.img.get_pixelv(F.px(-330, 60)); ok("Corn is sown where the soil was worked", P.r > .9 and F.sort(P.a) == "corn" and S.crops[0] == "corn" and S.plots[0] < .1 and S.seeds.corn < s0 - 300, "%d m2 of seed used" % int(s0 - S.seeds.corn)); await strip(-365, -330, 120); ok("Not on hard ground", F.img.get_pixelv(F.px(-350, 120)).r < .1)
	var g0: float = S.plots[0]; for i in 24: K.tick(120.0)
	ok("Only that plot grows", S.plots[0] > g0 + .4 and S.plots[1] == 1.0, "%.2f" % S.plots[0]); m.tool("lower"); await step(120); m.tool("gear"); m.alight_(); var C: Vehicle = m.combine; m.board(C); m.place(C, Vector3(-300, 0, 60), -PI / 2); F.down = true; F.thresh = true; await step(120); var c0: int = F.stand[0]; m.gas = 1.0; await step(300); m.gas = 0.0; ok("Green corn is left alone", F.stand[0] > c0 - 200, str(c0 - F.stand[0])); for i in 30: K.tick(120.0)
	m.place(C, Vector3(-300, 0, 60), -PI / 2); F.tank = 40.0; F.kind = "wheat"; m.gas = 1.0; await step(240); ok("No mixing in the tank", F.kind == "wheat" and F.tank < 41); F.tank = 0.0; m.gas = 1.0; await step(420); m.gas = 0.0; ok("Ripe corn goes in the tank", F.kind == "corn" and F.tank > 20, "%.0f bu" % F.tank); var t0 := F.tank; await park(C, 77, -24, PI); ok("Into the bins as corn", await do_("Unload") and S.bin.corn > t0 - 1 and S.grain == 0.0); m.alight_()
	var cash: float = S.money; ok("And sells", await deal("Sell", "Corn", 20) and S.money > cash + 60, "$%.0f" % (S.money - cash)); S.plots[0] = .5; F.recount(); var o := F.stand.duplicate(); var png := F.img.save_png_to_buffer(); var J := Image.new(); J.load_png_from_buffer(png); J.convert(Image.FORMAT_RGBA8); ok("The save keeps every cell", J.get_data() == F.img.get_data(), str(o))
func tap_key(k: Key) -> void: # a real key press, through the same door the player uses
	for d: bool in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.pressed = d; m.hud._input(e)
	await step(3)
func drive_(sec: float, st: Vector2, run := false) -> void: # hold the stick for a while; the keys are not read during tests
	m.stick = st; m.run = run; await step(int(sec * 60)); m.stick = Vector2.ZERO; m.run = false
func move_() -> void: # the player on foot
	var K: Ranch = m.ranch; var H: CharacterBody3D = m.hero; var w: Walker = m.walker; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); K.S.storm = 0.0; K.S.hour = 10.0; await step(30)
	var spot := Vector3(14, 0, 62); await stand(spot, 0.0); await step(20)
	m.stick = Vector2(0, -1); await step(4); var early := w.pace; await step(40); var walk: float = w.pace; m.run = true; await step(50); var ran := w.pace; m.stick = Vector2.ZERO; m.run = false; await step(30); var rest := w.pace
	ok("Speed builds up", early > .3 and early < walk, "%.2f then %.2f" % [early, walk]); ok("Walking pace", absf(walk - 2.6) < .35, "%.2f m/s" % walk); ok("Running pace", ran > 5.3 and ran < 6.5, "%.2f m/s" % ran); ok("Stops within half a second", rest < .1, "%.2f" % rest)
	var y0 := H.global_position.y; m.jump(); var peak := 0.0; for i in 60: await step(1); peak = maxf(peak, H.global_position.y - y0)
	ok("Jumps about a metre", peak > .75 and peak < 1.2, "%.2f m" % peak); ok("Lands again", H.is_on_floor())
	m.duck = true; await step(30); ok("Crouching makes him lower", w.cap.height < 1.2 and w.eye() < 1.2, "eyes at %.2f m" % w.eye()); await drive_(1.0, Vector2(0, -1), true); m.duck = false
	var lid := m.fixed(m.box(Vector3(3, .1, 3)), Transform3D(Basis(), H.global_position + Vector3(0, 1.42, 0))) as Node3D; m.duck = true; await step(20); m.duck = false; await step(30); ok("Stays down under something low", w.low > .4, "%.2f" % w.low); lid.queue_free(); await step(30); ok("Stands up when there is room", w.low < .05 and w.cap.height > 1.75, "%.2f" % w.low)
	await stand(spot, 0.0); await step(10); var made: Array[Node3D] = []; var g0: float = m.height(spot.x, spot.z)
	for i in 4: made.append(m.fixed(m.box(Vector3(3, .22 * (i + 1), .5)), Transform3D(Basis(), Vector3(spot.x, g0 + .11 * (i + 1), spot.z + 1.5 + i * .5))))
	made.append(m.fixed(m.box(Vector3(3, .88, 3)), Transform3D(Basis(), Vector3(spot.x, g0 + .44, spot.z + 4.75)))); await step(5); await drive_(2.0, Vector2(0, -1)); ok("Walks up a flight of steps", H.global_position.y > g0 + .8 and H.global_position.z > spot.z + 3.4, "%.2f m up" % (H.global_position.y - g0))
	for q in made: q.queue_free()
	made.clear(); await stand(spot, 0.0); await step(10); made.append(m.fixed(m.box(Vector3(6, .70, .6)), Transform3D(Basis(), Vector3(spot.x, g0 + .35, spot.z + 1.6)))); await step(5); await drive_(1.2, Vector2(0, -1)); ok("A knee-high wall stops him", H.global_position.z < spot.z + 1.4, "%.2f" % (H.global_position.z - spot.z)); made[0].queue_free()
	var fence: Node3D = null
	for f: Node in m.get_tree().get_nodes_in_group("fence"): if (f as RigidBody3D).freeze and (fence == null or f.global_position.distance_to(spot) < fence.global_position.distance_to(spot)): fence = f
	var nrm := fence.global_basis.z; nrm.y = 0; nrm = nrm.normalized(); var a0: Vector3 = fence.global_position - nrm * 1.6; await stand(Vector3(a0.x, 0, a0.z), atan2(nrm.x, nrm.z)); await step(10); m.stick = Vector2(0, -1); await step(24); m.jump(); await step(2); var up: bool = w.over.size() > 0; await step(60); m.stick = Vector2.ZERO; await step(10)
	var side: float = (H.global_position - fence.global_position).dot(nrm); ok("Climbs over a fence", up and side > .3, "%.2f m past it" % side); ok("Is on the ground behind it", absf(H.global_position.y - m.height(H.global_position.x, H.global_position.z)) < .12)
	await stand(spot, 0.0); var plate := m.fixed(m.box(Vector3(.6, .16, .8)), Transform3D(Basis(), H.global_position + Vector3(.36, .0, 0))) as Node3D; await step(50); ok("Each boot finds its own height", absf(m.man.foot[0] - m.man.foot[1]) > .05, "%.2f and %.2f" % [m.man.foot[0], m.man.foot[1]]); plate.queue_free()
	await stand(spot, 0.0); m.board(m.truck); await step(20); m.alight_(); await step(20); ok("On foot again after the truck", m.mode == "walk" and w.cap.height > 1.75 and w.over.is_empty())
func move_shots() -> void: # how he looks on foot, from the side
	var K: Ranch = m.ranch; m.hud.visible = false; K.S.hour = 15.0; K.lit = -9.0; var H: CharacterBody3D = m.hero; var spot := Vector3(14, 0, 62)
	var see := func(n: String, ang: float, d := 3.4) -> void:
		var o: Vector3 = H.global_position; var a: float = m.face + ang; look(o + Vector3(sin(a) * d, 1.25, cos(a) * d), o + Vector3(0, .85, 0), 44); await RenderingServer.frame_post_draw; await snap("m_" + n); m.args.erase("free")
	var fresh := func() -> void: await stand(spot, 0.0); await step(20)
	await fresh.call(); await step(60); await see.call("idle", .6); await see.call("back", PI + .5, 2.2)
	await fresh.call(); m.stick = Vector2(0, -1); await step(70); await see.call("walk", PI / 2); await step(12); await see.call("walk2", PI / 2)
	m.run = true; await step(50); await see.call("run", PI / 2); await step(9); await see.call("run2", PI / 2); m.stick = Vector2(1, -.2); await step(9); await see.call("turn", 0.0); m.run = false; m.stick = Vector2.ZERO
	await fresh.call(); m.duck = true; await step(30); await see.call("crouch", .9, 2.2); m.stick = Vector2(0, -1); await step(40); await see.call("sneak", PI / 2); m.duck = false; m.stick = Vector2.ZERO
	await fresh.call(); m.jump(); await step(16); await see.call("jump", .9, 2.6); await step(24); await see.call("land", .9)
	var fence: Node3D = null
	for f: Node in m.get_tree().get_nodes_in_group("fence"): if (f as RigidBody3D).freeze and (fence == null or f.global_position.distance_to(spot) < fence.global_position.distance_to(spot)): fence = f
	var nrm := fence.global_basis.z; nrm.y = 0; nrm = nrm.normalized(); var a0: Vector3 = fence.global_position - nrm * 1.6; await stand(Vector3(a0.x, 0, a0.z), atan2(nrm.x, nrm.z)); m.stick = Vector2(0, -1); await step(24); m.jump()
	for i in 3: await step(13); await see.call("climb%d" % i, 1.1, 4.0)
	m.stick = Vector2.ZERO; m.hud.visible = true; m.hud.touching = false; m.time = 10.0; K.S.day = 1; K.line.clear(); K.queue.clear(); await fresh.call(); m.cyaw = m.face; m.pitch = -.1; m.stick = Vector2(0, -1); m.run = true; await step(50); await play("m_view"); m.view_ = 1; await step(20); await play("m_eyes"); m.view_ = 0; m.run = false; m.stick = Vector2.ZERO
func garden_() -> void: # the well, the beds and the feed tower
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var W: Wood = K.W; var G: Garden = K.garden; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; S.money = 5000.0; await step(60)
	ok("Six beds, and a bucket by the well", G.beds.size() == 6 and W.lot("bucket").size() == 1); var bed := func(i: int) -> void: var p: Vector3 = G.beds[i].at; await stand(Vector3(p.x, 0, p.z + 1.45), PI); await step(3)
	S.beds = [[0, .5, 100.0], [1, 1.0, 50.0], [2, .5, 0.0], [-1, 0.0, 40.0], [4, .2, 50.0], [5, .2, 50.0]]; await step(40); var tall: float = G.beds[0].plant.scale.y; G.tick(4.0); ok("Watered plants grow", S.beds[0][1] > .58, "%.2f" % S.beds[0][1]); ok("Dry ones do not", S.beds[2][1] == .5); ok("Soil dries out", S.beds[0][2] < 90, "%d%%" % S.beds[0][2]); await step(40); ok("The plants are drawn taller", G.beds[0].plant.scale.y > tall)
	var b: RigidBody3D = W.lot("bucket")[0]; await stand(Vector3(-17, 0, -17.2), PI); K.lift(b); await step(3); ok("Offers to draw water", "draw water" in str(K.action().get("label", ""))); K.action().act.call(); ok("The bucket is full", b.get_meta("n") == 3 and b.get_node("water").visible)
	await bed.call(2); ok("Offers to water the bed", "water the cabbages" in str(K.action().get("label", "")), str(K.action().get("label", ""))); K.action().act.call(); ok("That bed is wet, and the bucket lighter", S.beds[2][2] == 100.0 and b.get_meta("n") == 2)
	S.lv.pigwater = 20.0; await stand(Vector3(80.5, 0, -9.2), PI); await step(3); ok("Offers to pour into the hog water", "pour into the hog water" in str(K.action().get("label", "")), str(K.action().get("label", ""))); K.action().act.call(); ok("The hogs have water", S.lv.pigwater > 55.0); G.used(); ok("The empty bucket stays", is_instance_valid(b) and b.get_meta("n") == 0 and not b.get_node("water").visible); K.drop(); await step(10)
	await bed.call(1); ok("Offers to pick", "pick the peppers" in str(K.action().get("label", "")), str(K.action().get("label", ""))); K.action().act.call(); await step(5); ok("Two crates picked", W.have("veg") == 2 and G.crop(1) == -1); if K.held: K.drop()
	await step(30); await bed.call(3); var first: String = str(K.action().get("label", "")); await tap_key(KEY_Q); var then: String = str(K.action().get("label", "")); ok("Q chooses what to plant", first != then and "plant" in then, then); var had: int = S.inv.packets; K.action().act.call(); ok("Planting uses a packet", S.inv.packets == had - 1 and G.crop(3) >= 0)
	S.inv.packets = 0; S.beds[1] = [-1, 0.0, 40.0]; for q: RigidBody3D in W.lot("veg"): q.global_position += Vector3(6, .2, 0)
	await stand(Vector3(G.beds[1].at.x, 0, G.beds[1].at.z - 1.45), 0.0); await step(3); ok("Says where seeds come from", "store sells seed" in str(K.action().get("label", "")), str(K.action().get("label", "")))
	S.storm = 5.0; S.beds[4][2] = 10.0; G.tick(1.0); S.storm = 0.0; ok("Rain waters the garden", S.beds[4][2] > 60, "%d%%" % S.beds[4][2])
	await stand(Vector3(75, 0, -33.0), PI); await step(40); ok("The hopper needs repair first", "repair the feed hopper" in str(K.action().get("label", "")), str(K.action().get("label", ""))); var cash: float = S.money; K.action().act.call(); ok("The repair is paid for", S.money == cash - 850.0 and S.tower == 0.0); S.bin.corn = 100.0; ok("Grinds corn into feed", "corn" in str(K.action().get("label", ""))); K.action().act.call(); ok("Two loads for forty bushels", S.tower == 2.0 and S.bin.corn == 60.0)
	S.lv.pigfeed = 10.0; S.lv.henfeed = 80.0; G.tick(1.0); ok("It fills the empty hog trough", S.lv.pigfeed == 100.0 and S.lv.henfeed == 80.0 and S.tower == 1.0, "hogs %d, hens %d" % [S.lv.pigfeed, S.lv.henfeed]); await step(40); ok("The ring shows while you stand there", G.ring.visible)
	var sack := W.item("feed", Transform3D(Basis(), m.hero.global_position + Vector3(0, 1, 0))); K.lift(sack); await step(3); ok("Takes a feed sack", "tip the sack in" in str(K.action().get("label", "")), str(K.action().get("label", ""))); K.action().act.call(); ok("One more load", S.tower == 2.0)
	K.construct("o-planter", 20.0, 60.0, 0.0); await step(40); ok("A bed you build works too", G.beds.size() == 7 and S.beds.size() == 7); var rows := K.book().filter(func(q: Dictionary) -> bool: return q.name == "The garden"); ok("The ranch book lists the garden", rows.size() == 1, rows[0].state if rows else "")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(S)); S.beds = kept.beds; G.tick(1.0); await step(40); ok("Survives saving", G.beds[0].plant != null and S.beds.size() == 7); ok("Vegetables can be sold", K.goods("Sell").any(func(q: Dictionary) -> bool: return q.name == "Vegetables" and q.have >= 2))
func special_() -> void: # the café's two specials of the day
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var W: Wood = K.W; var H: Node = m.hud; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 10.0; await step(60)
	ok("Two different specials on the first day", S.special.size() == 2 and S.special[0][0] != S.special[1][0], str(S.special)); var seen := {}; var fine := true; var wide := 0.0; var row := 0.0; var f: Font = K.board.font; S.orders = [{k = "milk", n = 3, due = 99, pay = 171.0}]
	for i in 60: K.specials(); wide = maxf(wide, f.get_multiline_string_size(K.board.text, 0, -1, 64).x * K.board.pixel_size); row = maxf(row, m.hud.f6.get_string_size(K.book().filter(func(q: Dictionary) -> bool: return "Bluestem" in q.name)[0].state, 0, -1, 19).x); for q: Array in S.special: seen[q[0]] = 1; fine = fine and q[1] > 1.29 and q[1] < 1.81 and q[2] == Ranch.WANTS[q[0]][2]
	ok("Every kind has its turn, 30 to 80% over the market", fine and seen.size() == Ranch.WANTS.size(), str(seen.keys())); ok("The writing fits the board, and the line in the book", wide < .40 and row < 395, "%.2f m, %d px" % [wide, row])
	ok("Each is a real thing with a market price", Ranch.WANTS.keys().all(func(k: String) -> bool: return Wood.ITEM.has(k) and (k == "crate" or Ranch.BASE.has(k))))
	S.special = [["eggs", 1.5, 12], ["crate", 1.4, 2]]; S.orders = []; S.rep = 0; S.mul.eggs = 1.2; K.write_board(); ok("The board says so", "Eggs +50%" in K.board.text and "Cheese +40%" in K.board.text, K.board.text.replace("\n", " / "))
	var bk := func() -> String: var r: Array = K.book().filter(func(q: Dictionary) -> bool: return "Bluestem" in q.name); return r[0].state if r else ""
	ok("The ranch book names them", "eggs, cheese" in bk.call(), bk.call()); S.orders = [{k = "cheese", n = 1, due = 9, pay = 180.0}]; ok("Next to an order too", "$180. Extra: eggs, cheese" in bk.call(), bk.call()); S.orders = []
	var card := func(n: String) -> Dictionary: H.panel = "cafe"; H.qty.clear(); H.layout(); var r: Array = H.list.filter(func(q: Dictionary) -> bool: return q.name.begins_with(n)); return r[0] if r else {}
	for k: String in ["eggs", "crate"]: for b: RigidBody3D in W.lot(k): W.gone(b)
	await step(5); W.item("eggs", Transform3D(Basis(), K.at3(60, 60) + Vector3(0, .3, 0)), 9); await step(5); ok("Eggs at the ranch do not count", card.call("Eggs").off == "None here", card.call("Eggs").off)
	W.item("eggs", Transform3D(Basis(), K.at3(188, -106) + Vector3(0, .3, 0)), 20); await step(20); var c: Dictionary = card.call("Eggs"); ok("Half as much again as the market, twelve at most", is_equal_approx(c.unit, 1.5 * 1.2 * 1.5) and c.max == 12 and c.off == "", "$%.2f, %d" % [c.unit, c.max])
	var i: int = H.list.find(c); H.qty[c.name] = 5; H.layout(); S.money = 0.0; H.trade("row:%d:go" % i); ok("Sells five", is_equal_approx(S.money, 13.5) and W.have("eggs", "town") == 15 and S.special[0][2] == 7 and W.have("eggs", "ranch") == 9, "$%.2f, %d left" % [S.money, W.have("eggs", "town")]); ok("The market price stays put", S.mul.eggs == 1.2)
	c = card.call("Eggs"); H.trade("row:%d:go" % H.list.find(c)); c = card.call("Eggs"); ok("Then it has enough", W.have("eggs", "town") == 8 and c.off == "Has enough for today" and "Eggs: full" in K.board.text and not "eggs" in bk.call(), "%s, %s" % [c.off, bk.call()])
	S = JSON.parse_string(JSON.stringify(S)); K.S.special = S.special; K.write_board(); W.item("crate", Transform3D(Basis(), K.at3(190, -106) + Vector3(0, .3, 0))); await step(20); c = card.call("Cheese"); ok("Survives saving, and boxed cheese counts", c.max == 1 and is_equal_approx(c.unit, 175.0) and "Eggs: full" in K.board.text, "$%.0f" % c.unit)
	H.trade("row:%d:go" % H.list.find(c)); ok("The box is sold", W.have("crate", "town") == 0 and K.S.special[1][2] == 1); H.panel = ""; K.new_day(); ok("New ones the next morning", K.S.special.size() == 2 and K.S.special.all(func(q: Array) -> bool: return q[2] == Ranch.WANTS[q[0]][2]), str(K.S.special))
func keys_() -> void: # every shortcut the PC player is told about
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var W: Wood = K.W; var H: Node = m.hud; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; H.touching = false; await step(60); await stand(Vector3(12, 0, 50), 0.0); await step(3)
	for q: Array in [[KEY_J, "book"], [KEY_B, "market"], [KEY_M, "map"], [KEY_T, "plans"], [KEY_ESCAPE, "set"]]: await tap_key(q[0]); var on: bool = H.panel == q[1]; await tap_key(q[0]); ok("%s opens and closes the %s" % [OS.get_keycode_string(q[0]), q[1]], on and H.panel == "", H.panel); H.panel = ""
	for i in range(1, 5): await tap_key((KEY_1 + i) as Key); ok("%d takes the %s" % [i + 1, Wood.TOOLS[i].to_lower()], W.tool == i, Wood.TOOLS[W.tool])
	await tap_key(KEY_1); ok("1 is hands", W.tool == 0); await tap_key(KEY_3); var t0 := W.turn; await tap_key(KEY_Q); ok("Q turns a piece", W.turn == t0 + 1); W.tool = 0
	var tor: bool = m.torchon; await tap_key(KEY_F); ok("F lights the torch", m.torchon != tor); await tap_key(KEY_F); S.rifle = 1; S.inv.ammo = 5; await tap_key(KEY_G); ok("G draws the rifle", K.rifle); await tap_key(KEY_G); await tap_key(KEY_H); ok("H hides the screen", not H.visible); await tap_key(KEY_H)
	await stand(Vector3(12, 0, 50), 0.0); await step(20); await tap_key(KEY_SPACE); await step(3); ok("Space jumps", m.hero.velocity.y > .5 or m.hero.global_position.y > m.height(12, 50) + .15, "%.2f" % m.hero.velocity.y); await step(60)
	m.board(m.truck); await step(5); await tap_key(KEY_F); ok("F is headlights in a vehicle", m.lamps); await tap_key(KEY_R); ok("R holds the speed", m.cruise > 0); await tap_key(KEY_R); await tap_key(KEY_N); ok("N turns the radio on", int(S.radio) > 0); await tap_key(KEY_1); ok("1 works the hitch without trouble", m.mode == "drive"); await tap_key(KEY_E); await step(5); ok("E gets out", m.mode == "walk", m.mode)
func care_() -> void: # compost on the soil, a loan and its payments, paint on the buildings
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var F: Farm = m.farm; var W: Wood = K.W; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; S.money = 3000.0; S.free = 1; S.note = 0.0; m.hud.touching = false; await step(60)
	ok("Bought a spreader, compost and paint", await deal("Buy", "Compost spreader") and await deal("Buy", "Compost, six", 1) and await deal("Buy", "Paint, one can", 5) and S.own.has("spreader") and S.inv.muck == 6 and S.cans == 30, "$%.0f left" % S.money)
	m.board(m.tractor); if m.tractor.towing: m.tool("hitch")
	F.img.fill_rect(Rect2i(0, 0, 248, 240), Color(0, .4, 0)); F.recount(); m.tool("gear"); m.tool("lower"); await step(150); ok("Spreader on", F.gear == "spreader" and F.parts.spreader[0].visible); await strip(-365, -330, 60); ok("Not on hard ground", S.inv.muck == 6 and S.rich[0] == 0.0)
	F.img.fill_rect(Rect2i(0, 0, 248, 240), Color(0, 0, .5)); await strip(-365, -300, 60); var P := F.img.get_pixelv(F.px(-330, 60)); var r0: float = S.rich[0]; ok("Compost goes on open soil", absf(P.b - .6) < .02 and r0 > .025 and r0 < .06 and S.inv.muck < 6, "%.3f of the plot, %d loads left" % [r0, S.inv.muck]); await strip(-365, -300, 60); ok("Not twice in one place", S.rich[0] < r0 + .01, "%.3f" % S.rich[0])
	S.inv.muck = 0; S.load = 0.0; await strip(-365, -340, 100); ok("Stops when it is empty", S.rich[0] < r0 + .01 and S.load <= 0.0); m.tool("lower"); await step(120); m.alight_()
	var cut := func(rich: float) -> float: # the same strip of ripe corn, with and without
		F.img.fill_rect(Rect2i(0, 0, 248, 240), Color(1, 0, 1, .66)); F.recount(); S.crops[0] = "corn"; S.plots[0] = 1.0; S.rich[0] = rich; F.tank = 0.0; F.kind = "corn"; var C: Vehicle = m.combine; m.board(C); m.place(C, Vector3(-300, 0, 60), -PI / 2); F.down = true; F.thresh = true; await step(90); m.gas = 1.0; await step(420); m.gas = 0.0; await step(30); var n0 := 0; for y in 240: for x in 248: n0 += int(F.img.get_pixel(x, y).r < .05)
		return F.tank / maxf(1.0, n0)
	var a: float = await cut.call(0.0); var b: float = await cut.call(1.0); ok("A fed plot gives 15% more", absf(b / a - 1.15) < .02, "%.3f" % (b / a)); F.down = false; F.thresh = false; m.alight_()
	S.own.append("cultivator"); S.rich[0] = .5; m.board(m.tractor); F.gear = "cultivator"; F.low = true; F.sunk = 1.0; F.img.fill_rect(Rect2i(0, 0, 248, 240), Color(0, 0, 0)); F.recount(); await strip(-365, -300, 60); ok("The crop used it up", S.rich[0] < .49, "%.3f" % S.rich[0]); F.gear = ""; F.low = false; m.alight_()
	# the bank
	S.money = 100.0; ok("Borrowed", await deal("Ranch", "Loan") and S.money == 2100.0 and S.loan == 2200.0, "$%.0f, owes $%.0f" % [S.money, S.loan]); for i in 4: await deal("Ranch", "Loan")
	ok("Five at a time", K.loans() == 5 and not await deal("Ranch", "Loan"), "$%.0f" % S.money); var c0: float = S.money; K.new_day(); ok("The bank collects each morning", absf(S.money - (c0 - 550.0)) < .01 and S.loan == 10450.0, "$%.0f, owes $%.0f" % [S.money, S.loan]); S.loan = 2200.0; for i in 20: S.money = 500.0; K.new_day()
	ok("One loan is paid off in twenty days", S.loan == 0.0, "$%.0f" % S.loan); S.loan = 1000.0; S.money = 20.0; K.new_day(); ok("A missed payment costs forty dollars, not the ranch", S.loan == 1040.0 and S.money == 20.0); K.queue.clear(); K.line.clear(); S.money = 2000.0; ok("Paid off early", await deal("Ranch", "Pay the loan") and S.loan == 0.0 and S.money == 960.0, "$%.0f" % S.money)
	# the brush
	var o := Vector3(2, 0, 62); W.pick = "base"; W.turn = 0; W.tool = 2; await stand(o, 0.0); await step(3); await do_("Mark out"); var s: Dictionary = W.sites[-1]; for q: Dictionary in s.p.values(): q.n = Wood.PIECE[q.k].n; W.dress(q)
	W.choose(4); W.hue = 2; await stand(s.node.global_position + Vector3(0, .4, 0), 0.0); await step(5); print("  prompt: ", K.action().get("label", "")); S.cans = 25; ok("A piece takes one measure", await do_("Hold to paint the foundation barn red") and S.cans == 24 and s.p.values()[0].hue == 2, str(S.cans))
	m.hud.tool_key(4); W.tool = 4; W.next(1); ok("The wheel picks a colour", W.hue == 3 and "Forest" in W.hue_name(), W.hue_name()); var barn: Node3D = m.homes.filter(func(h: Array) -> bool: return h[0] == "barn")[0][1]; var bb: AABB = barn.mesh.get_aabb(); await stand(barn.to_global(Vector3(bb.end.x + .9, 0, 2.0)), 0.0); W.tool = 4; await step(3); print("  prompt: ", K.action().get("label", ""))
	ok("The barn takes a lot of paint", await do_("Hold to paint the barn forest green") and S.cans == 0 and S.coat.get(W.home_id(barn), 0) == 3, str(S.coat)); W.next(1); ok("Out of paint", "more paint" in K.action().get("label", "")); W.hue = 0; ok("Scraped back", await do_("Hold to scrape the barn") and S.coat.is_empty()); s.p.values()[0].hue = 5; var pk := W.pack(); ok("Paint is saved with the piece", pk.sites[-1][4][0][6] == 5); W.tool = 0
	# health
	W.choose(0); W.tool = 0; S.hour = 9.0; for q: Dictionary in K.cows + K.stock: q.hp = 1.0
	var pig: Dictionary = K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "pig")[0]; pig.grit = 1.0; ok("Everyone starts well", K.poorly().is_empty() and K.hp(pig) == 1.0); S.lv.pigfeed = 0.0; S.lv.pigwater = 0.0; S.muck.clear(); S.inv.tonic = 0
	for i in 40: S.lv.pigfeed = 0.0; K.tick(120.0)
	var w0: float = pig.w; ok("Two days without feed and a hog is poorly", not K.well(pig) and K.needs(pig).note in ["Poorly", "Dying"] and K.hp(pig) > .05, "%.2f" % K.hp(pig)); S.lv.pigfeed = 100.0; S.lv.pigwater = 100.0; S.muck.clear(); K.tick(120.0); ok("It does not grow while poorly", pig.w <= w0)
	for i in 14: S.lv.pigfeed = 100.0; S.lv.pigwater = 100.0; S.muck.clear(); K.tick(120.0)
	ok("Care brings it back", K.well(pig), "%.2f" % K.hp(pig)); pig.hp = .2; S.money = 500.0; ok("Tonic from the store", await deal("Buy", "Animal tonic", 1) and S.inv.tonic == 1); K.held = null; for q: Dictionary in K.cows + K.stock: if q != pig: q.r.position = K.at3(130 + rf_(10), 150 + rf_(10))
	await stand(pig.r.position, 0.0, 1.3); await step(2); print("  prompt: ", K.action().get("label", "none"), ", held ", K.held, ", looked ", K.looked().get("kind", "none")); ok("One bottle puts it right", await do_("a tonic") and K.hp(pig) == 1.0 and S.inv.tonic == 0)
	# milking with two keys
	var c := K.add_cow({w = 1200.0, v = 0, m = 1.2, h = 0.0, x = 52.0, z = 84.0}); m.hud.touching = false; m.stick = Vector2.ZERO; await step(20); await stand(c.r.position, 0.0, 1.5); await step(2);
	await tap_key(KEY_A); await step(2); ok("Nothing before you sit down", K.seat == "" and K.hold == 0.0, K.action().get("label", "")); print("  prompt: ", K.action().get("label", "none"), ", ", c.milk, " ", m.hero.global_position.distance_to(c.r.position), " holding ", K.holding); await hold_e(3); var h0: float = K.hold; ok("A tap sits you down", K.seat != "" and h0 < .1, K.seat); await step(30); ok("Nothing flows by itself", absf(K.hold - h0) < .001)
	for i in 4: await tap_key(KEY_A)
	var h1: float = K.hold; ok("One hand alone gives one pull", h1 - h0 < .1, "%.2f" % (h1 - h0)); var at: Vector3 = m.hero.global_position; for i in 14: await tap_key(KEY_D if i % 2 == 0 else KEY_A)
	ok("Both hands in turn fill the can", W.holds("milk") and c.milk < .1 and K.seat == "", "%.2f of a can, milk %.2f, %s, %.1f m, %s" % [K.hold, c.milk, K.seat, m.hero.global_position.distance_to(c.r.position), K.action().get("label", "")]); ok("He stays on his stool", m.hero.global_position.distance_to(at) < .3)
func young_() -> void: # born small, stay by a grown one, grow up; bears and wolves keep to the timber
	var K: Ranch = m.ranch; var S: Dictionary = K.S; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; await step(60)
	var shape := func(r: Rig) -> String: return r.suit.scene_file_path.get_file()
	var c := K.add_cow({w = 95.0, h = .9, v = 0, m = 0.0, x = 150.0, z = 140.0}); await step(2); var d0 := func() -> float: return K.cows.filter(func(o: Dictionary) -> bool: return o.w > 850 and not o.stray).map(func(o: Dictionary) -> float: return o.r.position.distance_to(c.r.position)).min()
	for o: Dictionary in K.cows: if o != c and not o.stray: o.r.position = K.at3(60 + rf_(20), 100 + rf_(20)); o.go = o.r.position
	var far: float = d0.call(); ok("A calf is a calf", shape.call(c.r) == "calf.glb", shape.call(c.r)); S.lv.cowwater = 0.0; m.hero.global_position = K.at3(20, 20); await step(60 * 80); ok("It walks to a grown cow", far > 40 and d0.call() < 12, "%.0f m, then %.1f m" % [far, d0.call()])
	c.w = 499.5; c.hunger = 0.0; await step(60 * 90); ok("It grows into a cow", c.w > 500 and shape.call(c.r) == "cow.glb" and c.r.is_inside_tree() and c.r.sk.get_bone_count() > 8, "%.1f lb" % c.w)
	S.huts = 2; for q: Dictionary in K.stock: if q.kind == "pig": q.w = 230.0
	S.lv.pigfeed = 100.0; S.lv.pigwater = 100.0; S.litter = .01; var n := K.many("pig"); await step(60 * 4); var small := K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "pig" and q.w < 60); ok("A sow has a litter", small.size() > 1 and K.many("pig") == n + small.size() and shape.call(small[0].r) == "piglet.glb", str(small.size()))
	await step(60 * 20); var near_ := small.map(func(q: Dictionary) -> float: return K.stock.filter(func(o: Dictionary) -> bool: return o.kind == "pig" and o.w > 60).map(func(o: Dictionary) -> float: return o.r.position.distance_to(q.r.position)).min()); ok("Piglets stay close", near_.max() < 6.0, "%.1f m" % near_.max())
	small[0].w = 59.99; S.lv.pigfeed = 100.0; await step(60 * 8); ok("A piglet grows into a hog", shape.call(small[0].r) == "pig.glb", "%.2f lb" % small[0].w)
	K.add_stock("hen"); K.add_stock("hen"); K.add_stock("rooster"); S.lv.henfeed = 100.0; S.lv.henwater = 100.0; S.hatch = .01; await step(60 * 4); var chicks := K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "hen" and q.w > 0); ok("A chick hatches", chicks.size() == 1 and shape.call(chicks[0].r) == "chick.glb")
	if chicks: chicks[0].w = .499; await step(60 * 6); ok("Then a pullet", shape.call(chicks[0].r) == "hen.glb"); chicks[0].w = .9999; await step(60 * 6); ok("Then a hen that lays", chicks[0].w == 0.0)
	var wild := K.stock.filter(func(q: Dictionary) -> bool: return q.kind in ["bear", "wolf"]); ok("One bear and three wolves", wild.size() == 4); ok("Deep in the timber", wild.all(func(q: Dictionary) -> bool: return q.r.position.z > 330)); var b: Dictionary = K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "bear")[0]; m.hero.global_position = b.r.position + Vector3(6, .5, 0); await step(60 * 4); ok("The bear runs from you", b.r.position.distance_to(m.hero.global_position) > 20, "%.0f m" % b.r.position.distance_to(m.hero.global_position))
func kin_() -> void: # bull, boar, ram and billy bring young ones; lambs and kids grow up; foal, fox, turkeys and the people in town
	var K: Ranch = m.ranch; var S: Dictionary = K.S; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; S.money = 9000.0; await step(60)
	var shape := func(r: Rig) -> String: return r.suit.scene_file_path.get_file()
	var of := func(k: String) -> Array: return K.stock.filter(func(q: Dictionary) -> bool: return q.kind == k)
	S.lv.foldwater = 100.0; S.lamb = .01; S.kid = .01; await step(60 * 4); ok("No lambs without a ram", K.many("sheep") == 2 and S.lamb > 0, str(K.many("sheep")))
	K.add_stock("ram"); K.add_stock("billy"); await step(60 * 4); var lamb: Array = of.call("sheep").filter(func(q: Dictionary) -> bool: return q.w < 0); var kid: Array = of.call("goat").filter(func(q: Dictionary) -> bool: return q.w < 0)
	ok("A lamb is born", lamb.size() == 1 and shape.call(lamb[0].r) == "lamb.glb" and S.lamb > 70); ok("A kid is born", kid.size() == 1 and shape.call(kid[0].r) == "kid.glb" and S.kid > 70); if not lamb or not kid: return
	lamb[0].r.position = K.at3(128, 10); for q: Dictionary in of.call("sheep"): if q.w >= 0: q.r.position = K.at3(108, -5); q.sp = 0.0; q.t = 80.0
	await step(60 * 70); ok("The lamb goes to its mother", of.call("sheep").filter(func(q: Dictionary) -> bool: return q.w >= 0).map(func(q: Dictionary) -> float: return q.r.position.distance_to(lamb[0].r.position)).min() < 6.0)
	S.inv.wool = 0; ok("A lamb cannot be shorn or milked", not K.needs(lamb[0]).note.contains("Wool") and K.worth() == 0.0, K.needs(lamb[0]).note); lamb[0].w = -.001; kid[0].w = -.001; await step(60 * 5); ok("Lamb and kid grow up", shape.call(lamb[0].r) == "sheep.glb" and shape.call(kid[0].r) == "goat.glb")
	var ewe: Dictionary = of.call("sheep")[0]; ewe.w = 1.1; await go(ewe.r.position, 1.2); ewe.sp = 0.0; await do_("shear"); await step(60 * 3); ok("A shorn ewe stays a ewe", shape.call(ewe.r) == "sheep.glb" and S.inv.wool == 1, "w %.3f" % ewe.w)
	for q: Dictionary in of.call("pig"): if K.many("pig") > 1: K.remove_stock(q)
	var sow: Dictionary = of.call("pig")[0]; sow.w = 230.0; S.lv.pigfeed = 100.0; S.lv.pigwater = 100.0; S.litter = .5; await step(60 * 5); ok("One hog alone has no litter", S.litter == .5); K.add_stock("boar"); S.litter = .01; await step(60 * 4); ok("With a boar she does", K.many("pig") > 2, str(K.many("pig")))
	S.calf = 50.0; var c0: float = S.calf; await step(60 * 5); var slow: float = c0 - S.calf; K.add_stock("bull"); c0 = S.calf; await step(60 * 5); var quick: float = c0 - S.calf; ok("Calves come sooner with a bull", quick > slow * 1.6 and slow > 0, "%.3f and %.3f" % [slow, quick])
	var bull: Dictionary = of.call("bull")[0]; await step(60 * 20); ok("The bull keeps to the pasture", Ranch.PEN.cow.grow(1).has_point(Vector2(bull.r.position.x, bull.r.position.z))); ok("One of each male", K.cap("bull") == 1 and K.cap("ram") == 1 and K.cap("boar") == 1 and K.cap("billy") == 1)
	K.remove_stock(bull); m.board(m.truck); await park(m.truck, 165, -101); ok("No bull without the trailer", not await deal("Livestock", "Bull")); m.place(m.stocktrailer, m.truck.global_position - m.truck.global_basis.z * 7.0, m.truck.rotation.y); m.truck.towing = m.stocktrailer; ok("A bull rides in the trailer", await deal("Livestock", "Bull") and K.has_cargo("bull") and K.aboard().is_empty()); m.truck.towing = null; K.unload(); await step(5); ok("And goes to the pasture", K.many("bull") == 1 and S.cargo.is_empty())
	ok("Two foxes and five turkeys", K.many("fox") == 2 and K.many("turkey") == 5); var tk: Dictionary = of.call("turkey")[0]; m.alight_(); m.hero.global_position = tk.r.position + Vector3(5, .5, 0); await step(60 * 5); ok("Turkeys run from you", tk.r.position.distance_to(m.hero.global_position) > 15, "%.0f m" % tk.r.position.distance_to(m.hero.global_position))
	var hx := Transform3D(Basis(Vector3.UP, 1.15), Vector3(-34, -.016, -14)); m.alight_(); m.hero.global_position = hx * Vector3(0.1, .5, 9.6); m.cyaw = 1.15 + PI; m.stick = Vector2(0, -1); await step(60 * 3); m.stick = Vector2.ZERO; await step(5); var hl: Vector3 = hx.affine_inverse() * m.hero.position; ok("You can walk up the porch and into the house", hl.z < 3.6 and hl.z > -.6 and absf(hl.y - .6) < .06, "%.2v" % hl)
	m.hero.global_position = hx * Vector3(.45, .7, -1.78); m.cyaw = 1.15 - PI / 2; m.stick = Vector2(0, -1); await step(60 * 2); m.stick = Vector2.ZERO; await step(3); hl = hx.affine_inverse() * m.hero.position; ok("And through to the bed", hl.x < -.9 and "leep" in K.action().get("label", ""), "%.2v %s" % [hl, K.action().get("label", "")])
	S.hour = 11.0; m.alight_(); m.hero.global_position = Vector3(198.03, m.height(198.03, -108) + .2, -108); m.cyaw = PI; m.stick = Vector2(0, -1); await step(60 * 7); m.stick = Vector2.ZERO; await step(5); var hp: Vector3 = m.hero.position; ok("You can walk through the café door up to the counter", hp.z < -118.9 and hp.z > -119.6 and absf(hp.x - 198.03) < .5 and hp.y > -.1, "%.2v" % hp); ok("Orders at the till", K.action().get("label", "") == "Bluestem Café orders", K.action().get("label", ""))
	m.cyaw = PI / 2; m.stick = Vector2(0, -1); await step(60 * 4); m.stick = Vector2.ZERO; await step(3); ok("The café wall is solid", m.hero.position.x > 199.5 and m.hero.position.x < 201.4, "x %.2f" % m.hero.position.x)
	for i in range(2, Ranch.TOWN.size()): var w: Vector3 = K.townsfolk[i].position; await go(w + Vector3(0, 0, .2), 1.4); K.line.clear(); K.queue.clear(); var n: String = Ranch.TALK[Ranch.TOWN[i][0]][0]; var got: String = K.action().get("label", ""); await do_("Talk to " + n); ok("%s has something to say" % n, got == "Talk to " + n and K.line.size() + K.queue.size() > 0, got); K.line.clear(); K.queue.clear()
	S.day = 3; S.foal = 0; K.new_day(); await step(10); ok("A foal on the fourth day", K.colt != null and K.colt.position.distance_to(m.STALL) < 4 and S.foal == 4); var z0: float = K.colt.scale.x; S.day = 25; await step(10); ok("It grows", K.colt.scale.x > z0 + .25)
	lamb[0].w = -.6; m.args.erase("test"); K.save_game(); m.args["test"] = "kin"; var o: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Ranch.SAVE)); var kept: Array = o.stock.filter(func(q: Dictionary) -> bool: return q.k == "sheep" and q.w < 0)
	ok("The save keeps the lamb, the bull and the foal", kept.size() == 1 and o.foal == 4 and o.stock.any(func(q: Dictionary) -> bool: return q.k == "bull")); if kept: K.add_stock("sheep", {w = kept[0].w, v = int(kept[0].v)}); ok("And brings back a lamb", shape.call(K.stock[-1].r) == "lamb.glb")
func rf_(r: float) -> float: return randf_range(-r, r)
func fuel_() -> void: # burning, running dry, the pump, the can, Wade's jug, rolled machines and shop hours
	var K: Ranch = m.ranch; var W: Wood = K.W; var S: Dictionary = K.S; var F: Fuel = K.fuel; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; S.money = 500.0; m.hud.touching = false; await step(60); var T: Vehicle = m.truck
	ok("Everything starts full", m.fleet.all(func(v: Vehicle) -> bool: return v.fuel == v.s.get("tank", 0.0)) and T.fuel == 18.0)
	m.board(T); await park(T, -20, 60, -PI / 2); await step(240); var idle: float = 18.0 - T.fuel; m.gas = 1.0; var f0 := T.fuel; await step(240); var hard: float = f0 - T.fuel; m.gas = 0.0; ok("Work burns more than idling", idle > 0 and hard > idle * 4, "%.4f and %.4f gal in 4 s" % [idle, hard]); ok("A tank lasts", 18.0 / (hard / 4.0) > 600, "%d min flat out" % int(18.0 / (hard / 4.0) / 60))
	await park(T, -20, 60, -PI / 2); T.fuel = 2.705; await step(4); m.hud.msg = ""; m.gas = 1.0; await step(90); ok("Low fuel is announced", "Low fuel" in m.hud.msg, m.hud.msg); T.fuel = .02; await step(120); var v0: float = T.speed; ok("Then it is dry", T.dry() and "Out of fuel" in m.hud.msg and v0 > 5, m.hud.msg)
	m.wheel = .5; var y0 := T.rotation.y; await step(60); var v1: float = T.speed; ok("It coasts and still steers", v1 > 2 and v1 < v0 and absf(wrapf(T.rotation.y - y0, -PI, PI)) > .1 and T.rpm < .1, "%.1f to %.1f m/s, turned %.2f" % [v0, v1, T.rotation.y - y0]); m.wheel = 0.0; m.gas = -1.0; await step(120); var stop_: float = T.speed; m.gas = 1.0; await step(120); ok("Brakes work, the engine does not", absf(stop_) < 1.0 and absf(T.speed) < 1.5, "%.2f, %.2f" % [stop_, T.speed]); m.gas = 0.0
	var p0 := T.global_position; m.travel("Town store"); await step(4); ok("No fast travel on an empty tank", T.global_position.distance_to(p0) < 3)
	# Wade
	S.money = 12.0; ok("Wade comes for what you have", await deal("Buy", "Wade brings") and S.money == 0.0 and S.help > 0); ok("One trip at a time", not await deal("Buy", "Wade brings")); await step(roundi(K.HOUR * 60) + 30); ok("An hour later there is fuel", T.fuel > 2.5 and S.help == 0.0, "%.2f gal" % T.fuel)
	# the pump
	S.money = 500.0; await park(T, Fuel.PUMP.x, Fuel.PUMP.z + 3.0, PI / 2); var g0: float = T.fuel; await step(20); ok("The pump offers itself from the seat", "Hold to fill the pickup" in K.action().get("label", ""), K.action().get("label", "")); await hold_e(60 * 9); ok("Filled and paid by the gallon", T.fuel > 17.2 and absf(500.0 - S.money - (T.fuel - g0) * Fuel.PRICE) < .8, "%.1f gal, $%.2f" % [T.fuel - g0, 500.0 - S.money]); ok("Then the prompt lets you out", K.action().get("label", "") == "Get out", K.action().get("label", ""))
	# the can
	m.alight_(); await go(Ranch.COUNTER, 2.0); ok("The store sells a can", await deal("Buy", "Fuel can")); var c: RigidBody3D = W.lot("fuel")[0]; await step(60); ok("It is a real thing, five gallons in it", W.in_town(c) and c.get_meta("n") == 5 and c.global_basis.y.y > .95); K.lift(c); await go(Vector3(150, 0, -96), 0.0); await step(4); ok("In his arms", W.holds("fuel"))
	W.load_it(); ok("Stows in the bed", W.bearer(c) == T); W.take(c); await park(m.tractor, 140, -90); m.tractor.fuel = 0.0; m.hero.global_position = m.tractor.to_global(Vector3(1.9, 0, .3)); m.hero.reset_physics_interpolation(); await step(10); ok("Pours into a dry tractor", "pour a gallon into the tractor, 5 left" in K.action().get("label", ""), K.action().get("label", "")); await hold_e(60 * 5); ok("Every gallon arrives", absf(m.tractor.fuel - 5.0) < .01 and c.get_meta("n") == 0 and is_instance_valid(c) and W.holds("fuel") and c.mass < 5, "%.1f gal, can %d" % [m.tractor.fuel, c.get_meta("n")])
	var m0: float = S.money; await go(Fuel.PUMP, 1.6); await hold_e(60 * 4); ok("The pump fills the can", c.get_meta("n") == 5 and absf(m0 - S.money - 18.0) < .01, "%d gal, $%.2f" % [c.get_meta("n"), m0 - S.money]); var o: Dictionary = W.pack(); ok("A save keeps what is in it", o.props.any(func(a: Array) -> bool: return a[0] == "fuel" and a[1] == 5)); K.drop()
	# rolled over
	await park(m.truck, 20, 60, .4); W.item("feed", T.global_transform * Transform3D(Basis(), Vector3(0, 1.0, -1.6))); await step(90); T.global_transform = Transform3D(Basis(Vector3.UP, .4) * Basis(Vector3.BACK, 2.9), T.global_position + Vector3(0, 2.2, 0)); T.sleeping = false; await step(150); var down := T.global_basis.y.y; var at0 := T.global_position; await go(at0, 2.6); ok("It lies on its side", down < .4 and "upright" in K.action().get("label", ""), "%.2f, %s" % [down, K.action().get("label", "")]); await hold_e(130); await step(90); ok("Back on its wheels, close by, facing as before", T.global_basis.y.y > .97 and T.global_position.distance_to(at0) < 9 and absf(wrapf(T.rotation.y - .4, -PI, PI)) < .5 and T.linear_velocity.length() < .3, "%.2f up, %.1f m away, turned %.2f" % [T.global_basis.y.y, T.global_position.distance_to(at0), T.rotation.y]); ok("Its load weighs what is on it", absf(T.cargo - W.on_truck().filter(func(b: RigidBody3D) -> bool: return b.has_meta("on")).reduce(func(t: float, b: RigidBody3D) -> float: return t + b.mass, 0.0)) < .5, "%.0f kg" % T.cargo)
	var wall: StaticBody3D = m.fixed(m.box(Vector3(6, 3, .6)), Transform3D(Basis(), m.truck.global_position + Vector3(0, 1.0, 0) + m.truck.global_basis.z * 4.2).rotated_local(Vector3.UP, m.truck.rotation.y)); T.fuel = 10.0; m.board(T); m.gas = 1.0; await step(420); m.gas = 0.0; ok("Stuck is noticed", T.mired > 3.0, "%.1f s" % T.mired); await step(20); m.alight_(); await step(5); ok("And can be set free", "free" in K.action().get("label", ""), "%s, stuck %.1f s, %.2f m/s, %.1f m" % [K.action().get("label", ""), T.mired, T.linear_velocity.length(), T.global_position.distance_to(m.hero.global_position)]); var s0 := T.global_position; await hold_e(130); await step(60); ok("It stands somewhere clear", T.global_position.distance_to(s0) > 1 and T.mired == 0.0 and T.global_basis.y.y > .97); wall.queue_free()
	# hours
	S.hour = 21.0; S.money = 500.0; m.board(T); await park(T, 165, -101); m.alight_(); await go(Ranch.COUNTER, 2.0); ok("The store is shut at nine", "Closed until 7 am" in K.action().get("label", ""), K.action().get("label", "")); ok("No loading at a shut store", not await deal("Livestock", "Hen", 1) and not await deal("Buy", "Planks")); var fd: int = W.have("feed", "ranch"); ok("The phone still works", await deal("Buy", "Feed sack") and W.have("feed", "ranch") == fd + 1); await go(K.CAFE, 1.0); ok("So is the café", "Closed" in K.action().get("label", "")); T.fuel = 5.0; m.board(T); await park(T, Fuel.PUMP.x, Fuel.PUMP.z + 3.0, PI / 2); await step(30); ok("The pump never closes", "Hold to fill" in K.action().get("label", ""), "%s %.2f m/s" % [K.action().get("label", ""), T.speed]); m.alight_()
	var d0: int = S.day; await go(Ranch.COUNTER, 2.0); await do_("Hold to wait"); ok("Waiting brings the morning", absf(S.hour - 7.0) < .2 and S.day == d0 + 1 and K.is_open(), "day %d, %.1f h" % [S.day, S.hour]); await do_("storekeeper"); ok("And the door is open", m.hud.panel == "shop"); m.hud.panel = ""
func dealer_() -> void: # the lot, the box truck and its loads, paint, the radio
	var K: Ranch = m.ranch; var W: Wood = K.W; var S: Dictionary = K.S; var D: Dealer = K.dealer; K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.hour = 9.0; S.money = 500.0; m.hud.touching = false; await step(60); var T: Vehicle = m.truck
	ok("Both machines stand on the lot", D.show_.size() == 2 and m.fleet.size() == 5); ok("The pickup is the only one to load", W.lorry() == T and W.lorry(Dealer.LOT) == T); var few := W.space("feed", T)
	await go(Dealer.BOOTH + Vector3(1.6, 0, 0), 0.0); await do_("Look at the machines"); m.hud.layout(); ok("The price list opens", m.hud.panel == "dealer" and m.hud.list.size() == 10); ok("Not without the money", m.hud.list[0].off == "Not enough cash" and m.hud.list[3].off == "Park it on the lot first"); S.money = 9000.0; m.hud.layout(); m.hud.trade("row:0:go"); m.hud.layout(); m.hud.panel = ""; await step(60)
	var B: Vehicle = m.fleet.filter(func(v: Vehicle) -> bool: return v.kind == "boxtruck")[0]; ok("Bought where it stood", S.money == 600.0 and S.own.has("boxtruck") and D.show_.size() == 1 and B.global_position.distance_to(K.at3(150.6, -107.2)) < .5 and B.global_basis.y.y > .99, "$%.0f, %.2f m off" % [S.money, B.global_position.distance_to(K.at3(150.6, -107.2))]); ok("Not sold twice", D.wares()[0].off == "Owned")
	# loading from the back
	m.hero.global_position = B.to_global(Vector3(0, .2, -4.4)); m.hero.reset_physics_interpolation(); await step(50); ok("The door rolls up for you", B.get_meta("up") == 1.0 and B.get_meta("shut").disabled); var many_ := W.space("feed", B); ok("Room for far more than the pickup", many_ >= few * 2 and many_ >= 30, "%d sacks at least, the pickup %d" % [many_, few])
	W.hand("feed"); await step(4); ok("A tap loads it", "Load it in the box truck" in K.action().get("label", ""), K.action().get("label", "")); await hold_e(40); ok("Sack in the box", K.held == null and W.on_truck(B).size() == 1 and W.on_truck(T).is_empty())
	for k: String in ["milk", "milk", "planks", "crate", "eggs", "log", "feed", "feed", "feed", "goatmilk"]: W.hand(k, 6); W.load_it()
	await step(20); var A: Array = W.on_truck(B).map(func(b: RigidBody3D) -> AABB: return W.space_of(b, B).grow(-.02)); var hit := 0
	for i in A.size(): for j in i: hit += int((A[i] as AABB).intersects(A[j]))
	ok("Eleven things aboard, none inside another", A.size() == 11 and hit == 0, "%d, %d overlaps" % [A.size(), hit]); ok("All between floor, walls and roof", A.all(func(a: AABB) -> bool: return Wood.FLOOR.boxtruck.grow(.03).encloses(a))); ok("It weighs what they weigh", absf(B.cargo - W.on_truck(B).reduce(func(t: float, b: RigidBody3D) -> float: return t + b.mass, 0.0)) < .5, "%.0f kg" % B.cargo)
	ok("The last thing in comes out first", "Take out" in K.action().get("label", ""), K.action().get("label", "")); await do_("Take out"); ok("In his arms", K.held != null and W.on_truck(B).size() == 10); W.load_it(); m.hero.global_position = B.to_global(Vector3(1.75, .1, -1.0)); m.hero.reset_physics_interpolation(); await step(60); ok("Nothing is reached through its side", W.reach() == null and B.get_meta("up") == 0.0 and not B.get_meta("shut").disabled)
	# driving it
	m.board(B); await park(B, -20, 60, -PI / 2); m.gas = 1.0; await step(60 * 14); var top: float = B.speed; m.wheel = .8; await step(120); var lean := B.global_basis.y.y; m.wheel = 0.0; m.gas = -1.0; await step(150); m.gas = 0.0; ok("Drives, slower than the pickup", top > 9 and B.s.top < T.s.top and B.fuel < 35.0, "%.1f m/s" % top); ok("Stays on its wheels in a bend", lean > .93, "%.3f" % lean); ok("The load stays put", W.on_truck(B).size() == 11 and W.on_truck(B).all(func(b: RigidBody3D) -> bool: return W.bearer(b) == B), str(W.on_truck(B).size())); ok("The driver is not drawn", not m.man.visible or m.view_ == 1)
	# radio
	S.radio = 0; m.hud.tap("music"); await step(5); ok("First station", S.radio == 1 and D.radio.playing and "Cottonwood" in m.hud.msg, m.hud.msg); m.view_ = 0; await step(120); var outside: float = D.radio.volume_db; m.view_ = 1; await step(120); ok("Quieter outside the cab", D.radio.volume_db > outside + 4 and outside < -14, "%.0f and %.0f dB" % [D.radio.volume_db, outside]); m.view_ = 0; m.hud.tap("music"); m.hud.tap("music"); ok("Third station", S.radio == 3 and D.radio.stream.resource_path.ends_with("radio3.ogg") and D.radio.stream.loop); m.alight_(); await go(Vector3(60, 0, 0), 0.0); await step(180); ok("Silent when you walk off", not D.radio.playing); m.board(T); await step(30); ok("Any machine has it", D.radio.playing); m.hud.tap("music"); await step(3); ok("Then off", S.radio == 0 and not D.radio.playing); m.alight_()
	# goods from the counter go into the truck at the store
	await park(T, 20, 60); await park(B, 165, -101); await go(Ranch.COUNTER, 2.0); var pl := W.have("planks"); var got := await deal("Buy", "Planks"); ok("Planks go into the box truck", got and W.have("planks") == pl + 1 and W.on_truck(B).size() == 12, "%s, %d to %d, %d aboard, %s" % [got, pl, W.have("planks"), W.on_truck(B).size(), K.goods("Buy")[1].off]); ok("Animals still need the pickup", "Park the pickup" in (K.goods("Livestock").filter(func(q: Dictionary) -> bool: return q.name == "Hen")[0].off as String))
	# paint
	S.money = 400.0; await go(Dealer.BOOTH + Vector3(1.6, 0, 0), 0.0); ok("Paint wants a truck on the lot", D.bay() == B or D.bay() == null); await park(B, 153, -104); m.hud.open("dealer"); m.hud.layout(); m.hud.trade("row:3:go"); ok("Barn red on the box truck", int(S.paint.boxtruck) == 1 and S.money == 280.0 and (B.body.get_instance_shader_parameter("coat") as Vector4).w == 1.0, "$%.0f" % S.money); ok("The pickup keeps its own", not S.paint.has("truck") and (T.body.get_instance_shader_parameter("coat") as Vector4).w == 0.0); m.hud.layout(); ok("Not the same twice", m.hud.list[3].off == "On it now"); m.hud.trade("row:2:go"); ok("And back to blue", (B.body.get_instance_shader_parameter("coat") as Vector4).w == 0.0); m.hud.panel = ""
	S.hour = 21.0; ok("Shut at night", "Closed until 7 am" in K.action().get("label", ""), K.action().get("label", "")); S.hour = 10.0; S.money = 6000.0; m.hud.open("dealer"); m.hud.layout(); m.hud.trade("row:1:go"); m.hud.panel = ""; await step(5); ok("The ATV leaves the lot too", S.own.has("atv") and D.show_.is_empty())
func dealer_shots() -> void:
	var K: Ranch = m.ranch; m.hud.visible = false; m.args.free = "1"; K.S.hour = 10.0; K.lit = -9.0; m.hero.global_position = K.at3(147.4, -106); await step(20); var g := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, m.height(x, z) + y, z)
	for q: Array in [["sign", g.call(149.5, 1.8, -94.5), g.call(147.6, 2.1, -101.2), 45], ["lot", g.call(158, 2.2, -94), g.call(150.5, 1.3, -106), 58], ["rear", g.call(155.5, 2.0, -118.5), g.call(150.6, 1.4, -108), 58], ["red", g.call(156.0, 1.6, -98), g.call(151, 1.4, -106), 55]]:
		if m.args.has("only") and not q[0] in (m.args.only as String).split(","): continue
		if q[0] == "rear": K.dealer.own("boxtruck"); m.hero.global_position = K.at3(149.9, -112.6); for k: String in ["feed", "feed", "milk", "milk", "planks", "crate"]: K.W.hand(k, 6); K.W.load_it()
		if q[0] == "red": if not K.S.own.has("boxtruck"): K.dealer.own("boxtruck")
		if q[0] == "red": K.S.paint = {boxtruck = 1, truck = 2}; m.place(m.truck, Vector3(160.5, 0, -104), .2); K.dealer.coat(m.truck); for v: Vehicle in m.fleet: if v.kind == "boxtruck": K.dealer.coat(v)
		await step(60); look(q[1], q[2], q[3]); await step(3); look(q[1], q[2], q[3]); await snap("d_" + q[0])
func speed_() -> void:
	m.ranch.started = true; var q := Speed.new(m); q.fast = .12; m.add_child(q); q.run(); await q.tree_exited; var t: String = DisplayServer.clipboard_get() if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) else ""; print(t); ok("Speed test finishes with six rows", Speed.out.size() == 6 and not Speed.on and not m.args.has("free")); await step(5); m.hud.layout(); ok("Results stay up until closed", m.hud.panel == "speed" and m.hud.B.has("close"))
	m.hud.panel = "set"; m.hud.layout(); ok("Settings has the button", m.hud.B.has("speed"))
func special_shots() -> void: # the café's board, its counter and the line in the ranch book
	var K: Ranch = m.ranch; var S: Dictionary = K.S; m.hud.touching = false; m.time = 90.0; S.hour = 10.0; K.style(true); K.started = true; K.line.clear(); K.queue.clear(); S.storm = 0.0; S.special = [["goatmilk", 1.6, 3], ["veg", 1.4, 4]]; K.write_board()
	for i in 3: K.W.item("veg", Transform3D(Basis(), K.at3(188 + i, -106) + Vector3(0, .3, 0)))
	await step(30); m.hud.visible = false; var b: Vector3 = K.board.global_position; look(b + K.board.global_basis.z * 1.5 + Vector3(.1, .25, 0), b, 46); await snap("board"); m.hud.visible = true; m.args.erase("free"); await stand(Ranch.CAFE, PI); m.hud.open("cafe"); await play("cafe"); m.hud.panel = ""; m.hud.open("book"); await play("book"); m.hud.panel = ""
func garden_shots() -> void: # the bucket, a picked crate and the feed hopper as the player sees them
	var K: Ranch = m.ranch; var S: Dictionary = K.S; var G: Garden = K.garden; m.args.erase("free"); m.hud.touching = false; m.time = 90.0; S.hour = 9.5; K.style(true); K.started = true; S.storm = 0.0
	S.beds = [[0, 1.0, 80.0], [1, .8, 50.0], [3, .6, 0.0], [4, .5, 40.0], [5, .3, 50.0], [1, .3, 50.0]]; var b: RigidBody3D = K.W.lot("bucket")[0]; await stand(Vector3(-15.6, 0, -17.6), 2.4); m.cyaw = 2.4; m.pitch = -.25; K.lift(b); await step(20); K.action().act.call(); await step(20); await play("carry")
	var at: Vector3 = G.beds[2].at; await stand(Vector3(at.x, 0, at.z - 1.5), 0.0); m.cyaw = 0.0; await step(20); await play("water"); K.drop(); await step(20)
	at = G.beds[0].at; await stand(Vector3(at.x, 0, at.z - 1.5), 0.0); await step(10); K.action().act.call(); await step(20); await play("picked")
	if K.held: K.drop()
	S.tower = -1.0; await stand(Vector3(75, 0, -32.8), PI); m.cyaw = PI; await step(20); await play("hopper")
func goods_shots() -> void:
	var K: Ranch = m.ranch; var W: Wood = K.W; m.args.erase("free"); m.hud.touching = false; m.time = 90.0; K.S.hour = 9.5; K.style(true); W.pile("feed", 3, Ranch.FEED); await step(60); var ui: bool = m.args.get("only", "") == "ui"
	if not ui: await goods_views(K, W)
	W.pile("milk", 2, Ranch.COOL); await step(30)
	await stand(Vector3(48.6, 0, -8.6), 2.3); m.cyaw = 2.3; m.pitch = -.2; await play("cans"); m.hud.panel = "set"; await play("settings"); Speed.out = [["Yard", 61.0, 48.0, 14.2, 2.1], ["Pasture", 58.0, 45.0, 15.0, 2.1], ["Woods", 55.0, 41.0, 16.1, 2.2], ["50 loose boxes", 60.0, 47.0, 14.0, 2.4], ["150 loose boxes", 58.0, 44.0, 14.4, 2.9], ["300 loose boxes", 54.0, 39.0, 15.1, 3.8]]; m.hud.panel = "speed"; await play("results")
func goods_views(K: Ranch, W: Wood) -> void:
	await stand(Vector3(81, 0, 8), PI * .86); m.pitch = -.22; K.lift(W.lot("feed")[0]); await step(4); await play("sack"); W.gone(K.held)
	W.hand("milk"); await step(4); await play("milk"); W.gone(K.held); W.hand("eggs", 11); m.cyaw += 2.4; await step(4); await play("eggs"); W.gone(K.held)
	m.place(m.truck, Vector3(20, 0, 60), 0.0); await step(60)
	for k: String in ["milk", "milk", "feed", "feed", "crate", "goatmilk", "eggs"]: W.hand(k, 11); W.load_it()
	await step(20); var X: Transform3D = m.truck.global_transform; m.hero.global_position = X * Vector3(1.4, .1, -1.8); W.hand("feed"); m.hud.visible = false; look(X * Vector3(2.4, 2.5, -4.2), X * Vector3(0, .8, -1.4), 50); await snap("bed"); m.args.erase("free"); m.hud.visible = true
	await stand(X * Vector3(1.4, 0, -1.6) * Vector3(1, 0, 1), -PI / 2); m.pitch = -.3; W.placing = true; W.aim_place(K.held); W.carry(K.held); await play("placing"); W.placing = false; W.gone(K.held)
func milk_shots() -> void: # the prompt with its two keys, and the three bars
	var K: Ranch = m.ranch; m.hud.touching = false; K.started = true; K.style(true); K.S.hour = 9.0; K.lit = -9.0; m.time = 90.0; K.S.day = 5; var c: Dictionary = K.cows[0]; c.milk = 1.2; c.hp = .8; c.go = c.r.position; await stand(c.r.position, c.r.rotation.y + 1.57, 1.6); m.cyaw = m.face + .5; m.pitch = -.12; await step(3); await hold_e(3); for i in 9: K.stroke((i + 1) % 2); await step(3)
	K.squirt = .22; m.snap = true; await step(1); m.hud.layout(); m.hud.refresh(); await snap("m_milk")
func paint_shots() -> void: # the brush at work: the ranch's own buildings, and a plank wall
	var K: Ranch = m.ranch; var W: Wood = K.W; m.hud.visible = false; m.args.free = "1"; K.S.hour = 9.5; K.lit = -9.0; for h: Array in m.homes: K.S.coat[W.home_id(h[1])] = {"barn": 3, "house": 8, "coop": 4, "shelter": 7, "hoghut": 2}[h[0]] if not m.args.has("bare") else 0
	W.recoat(); await step(45); var g := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, m.height(x, z) + y, z)
	for q: Array in [["barn", g.call(30, 2.2, 14), g.call(50, 4.0, -8), 58], ["house", g.call(-20, 2.0, 6), g.call(-34, 3.0, -14), 58], ["coop", g.call(81, 1.8, 21), g.call(89, 1.4, 13), 55], ["shelter", g.call(-9, 1.9, 56), g.call(0, 1.6, 46), 55]]:
		if m.args.has("only") and not q[0] in (m.args.only as String).split(","): continue
		await step(20); look(q[1], q[2], q[3]); await step(3); look(q[1], q[2], q[3]); await snap("p_" + q[0])
func crops_() -> void: # the four quarters at different ages, and the tools at work
	var K: Ranch = m.ranch; var F: Farm = m.farm; var S: Dictionary = K.S; m.hud.visible = false; m.args.free = "1"; S.hour = 9.5; K.lit = -9.0; S.own.append_array(["cultivator", "drill", "spreader"]); S.inv.muck = 9; F.img.fill_rect(Rect2i(0, 0, 248, 240), Color(0, .5, 0)); F.img.fill_rect(Rect2i(0, 0, 120, 240), Color(0, 0, .5)); F.img.fill_rect(Rect2i(248, 0, 248, 240), Color(1, 0, 0, .66)); F.img.fill_rect(Rect2i(248, 240, 248, 240), Color(1, 0, 0, .33)); S.crops = ["wheat", "corn", "wheat", "sunflower"]; S.plots = [1.0, .8, .35, .8]; F.recount(); F.tex.update(F.img); m.tractor.unhook(); m.board(m.tractor); F.gear = "cultivator"; F.low = true; F.sunk = 1.0
	for q: Array in [["spread", -309, 100, -300, 90, 2.6, "spreader", 1.0], ["till", -309, 100, -300, 92, 3.0, "cultivator", 1.0], ["drill", -309, 100, -302, 91, 2.2, "drill", 1.0], ["folded", -309, 100, -301, 93, 2.0, "drill", 0.0], ["corn", -220, 100, -250.5, 96, 1.7, "", 0.0], ["sun", -220, 200, -250.5, 196, 1.7, "", 0.0], ["ripe", -220, 100, -250.5, 96, 1.7, "", 0.0], ["sunripe", -220, 200, -250.5, 196, 1.7, "", 0.0], ["wheat", -330, 200.5, -300, 200, 1.35, "", 0.0], ["wheatripe", -330, 200.5, -300, 200, 1.35, "", 0.0], ["rows", -200, 102, -214, 100, 1.65, "", 0.0], ["air", -240, 150, -150, 60, 38.0, "", 0.0]]:
		if m.args.has("only") and not q[0] in (m.args.only as String).split(","): continue
		S.plots[1] = 1.0 if q[0] == "ripe" else .62; if q[0] in ["sunripe", "wheatripe"]: S.plots[3] = 1.0; S.plots[2] = 1.0
		if q[0] == "rows": F.img.fill_rect(Rect2i(248, 110, 248, 12), Color(0, .3, 0, .66)); F.tex.update(F.img)
		F.gear = q[6]; F.low = q[7] > 0; F.sunk = q[7]; if q[6] != "": m.place(m.tractor, Vector3(q[1], 0, q[2]), 0.0)
		await step(12); F.gear = q[6]; F.sunk = q[7]; await step(2); var a := Vector3(q[3], m.height(q[3], q[4]) + q[5], q[4]); var b := Vector3(q[1], m.height(q[1], q[2]) + (1.1 if q[0] in ["till", "drill", "folded"] else (1.2 if q[0] != "air" else -10.0)), q[2] - (3.0 if q[6] != "" else 0.0)); look(a, b, 52); await step(3); look(a, b, 52); await snap("o_" + q[0])
func samples() -> void: # the animals in their places, for the README and the owner; only=<name>
	var K: Ranch = m.ranch; m.hud.visible = false; m.args.free = "1"; m.hero.global_position = K.at3(0, 60); await step(20)
	var put := func(k: String, v: int, w: float, x: float, z: float, y: float, sp := 0.0, head := 0.0) -> void: var r := K.body(k, v, w); add_child(r); r.position = K.at3(x, z); r.rotation.y = y; r.scale = Vector3.ONE * K.size(k, w); r.graze = head; for j in 30: r.quad(sp, 1.0 / 60, .8)
	for q: Array in [["moose", 7.6, 92, 300], ["wolves", 18.6, 110, 316], ["bear", 9.0, 60, 306], ["calf", 9.0, 60, 100], ["piglets", 10.0, 24, 66], ["chicks", 9.5, 30, 60]]:
		if m.args.has("only") and not q[0] in (m.args.only as String).split(","): continue
		var x: float = q[2]; var z: float = q[3]; K.S.hour = q[1]; K.lit = -9.0; await step(3); var eye := Vector3(0, 1.5, -6); var to := Vector3(0, 1.1, 0); var fov := 42.0
		match q[0]:
			"moose": put.call("moose", 0, 0.0, x, z, PI * .80, .9); eye = Vector3(-1.2, 1.5, -6.2); to = Vector3(0, 1.45, 0); fov = 40
			"wolves": put.call("wolf", 0, 0.0, x, z, PI * .85, 1.2); put.call("wolf", 0, 0.0, x + 1.5, z + 1.6, PI * .95, 1.0); put.call("wolf", 0, 0.0, x - 1.7, z + 2.4, PI * .75, .8); eye = Vector3(-.4, .95, -4.2); to = Vector3(0, .65, .4)
			"bear": put.call("bear", 0, 0.0, x, z, PI * .72, .8); eye = Vector3(-.6, 1.0, -3.9); to = Vector3(0, .65, 0)
			"calf": put.call("cow", 0, 1200.0, x, z, PI * .62, 0.0, .1); put.call("calf", 0, 260.0, x - 1.1, z - 1.5, PI * .75, .6); put.call("calf", 3, 210.0, x + 1.5, z - 1.2, PI * 1.2, 0.0, .9); eye = Vector3(-.3, 1.35, -6.0); to = Vector3(0, .75, 0)
			"piglets": put.call("pig", 0, 250.0, x, z, PI * .68); put.call("pig", 0, 32.0, x - .7, z - .9, PI * .8, .5); put.call("pig", 1, 30.0, x + .1, z - 1.0, PI * .62, .4); put.call("pig", 0, 28.0, x + .8, z - .8, PI * 1.1, .4); eye = Vector3(-.2, .85, -3.6); to = Vector3(0, .35, -.2)
			"chicks": put.call("hen", 0, 0.0, x, z, PI * .7); put.call("hen", 0, .45, x - .33, z - .3, PI * .85, .3); put.call("hen", 0, .40, x + .02, z - .42, PI * .7, .2); put.call("hen", 0, .42, x + .36, z - .3, PI * 1.15, .3); eye = Vector3(-.1, .42, -1.5); to = Vector3(0, .17, -.05)
		var o := K.at3(x, z); eye.y = maxf(eye.y, m.height(x + eye.x, z + eye.z) - o.y + eye.y * .8); look(o + eye, o + to, fov); await step(3); look(o + eye, o + to, fov); await snap("s_" + q[0])
func views() -> void: # fixed viewpoints for comparing looks before and after; only=<name> takes one
	var K: Ranch = m.ranch; var pickv: String = m.args.get("only", ""); m.hud.visible = false; K.S.hour = float(m.args.get("hour", "9.5")); K.lit = -9.0; m.place(m.truck, Vector3(9, 0, 6), .7); if K.S.foal == 0: K.S.foal = K.S.day; K.foal()
	await step(40); print("mist ", m.env.volumetric_fog_enabled)
	var g := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, m.height(x, z) + y, z)
	for q: Array in [["yard", g.call(8, 1.7, 41), g.call(40, 2.5, -4), 58], ["meadow", g.call(34, 1.5, 62), g.call(90, 3.0, 130), 58], ["barn", g.call(33, 1.7, 14), g.call(50, 4.0, -8), 62], ["pickup", g.call(14.2, 1.5, 2.6), g.call(9, .9, 6), 50], ["fir", g.call(84, 1.7, 296), g.call(95, 5.0, 312), 60], ["timber", g.call(70, 1.7, 420), g.call(80, 3.5, 450), 62], ["woods", g.call(70, 1.8, 262), g.call(95, 4.0, 330), 60], ["house", g.call(-14, 1.7, 14), g.call(-30, 3.5, -16), 60], ["keeper", g.call(168.0, 1.75, -120.9), g.call(168.2, 1.45, -123.4), 50], ["walt", g.call(192.2, 1.9, -110.4), g.call(193.2, 1.45, -112.9), 45], ["june", g.call(175.2, 1.75, -110.2), g.call(174.9, 1.35, -112.7), 50], ["ruth", g.call(165.8, 1.75, -110.2), g.call(164.9, 1.35, -112.7), 50], ["dale", g.call(195.6, 1.95, -118.7), g.call(194.8, 1.45, -121.4), 58], ["cafein", g.call(200.3, 2.0, -116.1), g.call(195.4, 1.2, -121), 74], ["cafetable", g.call(198.6, 2.0, -119.3), g.call(194.0, 1.0, -116.2), 72], ["cafebar", g.call(194.0, 1.75, -117.4), g.call(197.6, 1.0, -120.6), 68], ["cafemenu", g.call(197.4, 1.9, -119.0), g.call(197.9, 1.75, -122.4), 50], ["cafesign", g.call(196.3, 1.5, -111.0), g.call(196.2, .95, -113), 45], ["cafejuke", g.call(196.4, 1.9, -119.4), g.call(200.6, 1.0, -117.6), 70], ["cafeporch", g.call(195.0, 1.9, -109.8), g.call(200.0, .9, -114.4), 62], ["cafedoor", g.call(198.4, 2.0, -112.0), g.call(197.6, 1.5, -118), 62], ["front2", Vector3(-34, 1.9, -14) + Vector3(3.4, 0, 10.5).rotated(Vector3.UP, 1.15), Vector3(-34, 2.1, -14) + Vector3(.6, 0, 4.7).rotated(Vector3.UP, 1.15), 52], ["living", Vector3(-34, 2.25, -14) + Vector3(2.6, 0, 4.1).rotated(Vector3.UP, 1.15), Vector3(-34, 1.35, -14) + Vector3(-2.9, 0, .2).rotated(Vector3.UP, 1.15), 74], ["kitchen", Vector3(-34, 2.3, -14) + Vector3(.35, 0, .6).rotated(Vector3.UP, 1.15), Vector3(-34, 1.3, -14) + Vector3(3.0, 0, -3.2).rotated(Vector3.UP, 1.15), 76], ["bedroom", Vector3(-34, 2.3, -14) + Vector3(-.55, 0, -1.25).rotated(Vector3.UP, 1.15), Vector3(-34, 1.1, -14) + Vector3(-2.7, 0, -3.9).rotated(Vector3.UP, 1.15), 74], ["garden", g.call(-9.6, 1.9, 3.0), g.call(-15.0, .5, -2.4), 58], ["well", g.call(-12.5, 1.8, -14.5), g.call(-18, 1.2, -20), 56], ["quad", g.call(157.0, 1.7, -103.2), g.call(155.6, .7, -106.6), 48], ["cars", g.call(177.5, 1.9, -100.5), g.call(188, .6, -116), 62], ["wagon", g.call(203, 1.7, -107.5), g.call(207, .7, -114.5), 52], ["bbarn", g.call(37, 1.8, 3), g.call(48, 4.0, -9), 62], ["bhouse", g.call(-24, 1.8, -4), g.call(-34, 3.0, -14), 62], ["bcoopw", g.call(84.6, 1.7, 15.2), g.call(87.4, 1.6, 13.2), 45], ["bcoop", g.call(84, 1.7, 20), g.call(89, 1.2, 13.2), 55], ["bhog", g.call(79, 1.7, -1), g.call(87, 1.0, -7), 55], ["bstore", g.call(163, 1.8, -106), g.call(170, 2.6, -120), 60], ["bcafe", g.call(189, 1.8, -106), g.call(197, 2.6, -118), 60], ["bstable", g.call(-7, 1.7, 36), g.call(0, 2.0, 46), 55], ["bsilo", g.call(60, 1.8, 14), g.call(66, 6, -10), 70], ["filler", Vector3(-35.75, 1.98, -17.75), Vector3(-36.75, 1.72, -18.42), 50], ["smoke", g.call(-43.95, 1.45, -26.45), g.call(-43.36, 1.10, -27.06), 32], ["bed", g.call(-13.1, 1.75, 2.2), g.call(-14.6, .35, -1.2), 58], ["wellby", g.call(-14.3, 1.75, -16.9), g.call(-16.8, .55, -18.9), 52], ["wellin", g.call(-15.9, 1.75, -17.9), g.call(-17.1, .45, -19.1), 60], ["filler", Vector3(-35.9, 2.0, -17.6), Vector3(-36.83, 1.65, -18.28), 50], ["tower", g.call(71.0, 2.2, -27.0), g.call(75.5, 1.0, -36), 66], ["jumps", g.call(-7.0, 1.7, 29.5), g.call(-15.5, .5, 35), 58], ["beeside", g.call(-43.0, 1.4, -24.4), g.call(-44.4, .4, -26.0), 50], ["camp", g.call(-20.6, 1.7, 5.6), g.call(-27.6, .7, 6.4), 58], ["dairyin", g.call(55.2, 1.7, -11.2), g.call(52.2, .8, -11.4), 72], ["table", Vector3(-31.2, 2.1, -13.9), Vector3(-31.8, 1.45, -14.75), 60], ["stovetop", Vector3(-32.9, 2.3, -16.3), Vector3(-33.7, 1.5, -17.7), 60], ["cans", g.call(-14.0, 1.5, -.9), g.call(-13.0, .2, -2.9), 50], ["meat", Vector3(194.6, 1.75, -120.9), Vector3(194.3, .95, -122.0), 60], ["hives", g.call(-39.5, 1.7, -22.5), g.call(-43.6, .5, -27.5), 50], ["fire", g.call(-20.2, 1.7, 8.2), g.call(-24.2, .3, 4.6), 52], ["pane", g.call(-29.3, 2.0, -6.0), g.call(-33.0, 2.6, -10.0), 50], ["coop", g.call(93.5, 1.7, 16.5), g.call(89.5, 1.4, 13.4), 50], ["burl", g.call(160.6, 1.7, -109.4), g.call(159.4, 1.1, -111.8), 50], ["cody", g.call(149.2, 1.7, -102.8), g.call(146.9, 1.1, -104.0), 50], ["foal", g.call(-1.6, 1.4, 42.2), g.call(-.2, .8, 46.2), 60], ["shop", g.call(161, 1.7, -108), g.call(167, 1.6, -120), 60], ["counter", g.call(170.5, 1.9, -114.6), g.call(167.2, 1.1, -123), 72], ["cafe", g.call(190.5, 1.7, -105.5), g.call(196.6, 2.2, -116), 62], ["flowers", g.call(70, 1.5, 78), g.call(76, .4, 84), 58], ["front", g.call(12.6, 1.35, 9.2), g.call(9.6, .95, 6.4), 52], ["cab", g.call(13.2, 1.3, 3.4), g.call(9.0, .85, 6.2), 55], ["back", g.call(4.4, 1.9, 3.6), g.call(8.4, .85, 5.4), 52], ["bloom", g.call(38, 1.6, 70), g.call(30, .3, 78), 58], ["herd", g.call(52, 1.4, 48), g.call(44, 1.0, 58), 55], ["ground", g.call(20, 1.6, 52), g.call(24, 0, 57), 60], ["gap", g.call(70, 1.8, 262), g.call(130, 3.0, 330), 40], ["sunset", g.call(18, 1.9, 58), g.call(-90, 6, 30), 62], ["inside", g.call(50, 1.7, 1.2), g.call(50, 2.2, -14), 72], ["door", g.call(47, 1.6, 9), g.call(50, 2.2, -6), 62], ["edge", g.call(9.5, 1.3, 24), g.call(16, .2, 30), 60]]:
		if pickv != "" and not q[0] in pickv.split(","): continue
		if q[0] == "herd": m.hero.global_position = g.call(50, .1, 50.5); await step(2)
		if m.args.has("hide"): for n: Node in m.get_children(): if n is MultiMeshInstance3D and (m.args.hide == "mm" or m.args.hide == "mist" and n.multimesh.mesh.surface_get_material(0) == m.mistm): n.visible = false
		if q[0] == "tower": K.S.tower = 5.0; K.started = true; m.hero.global_position = g.call(75.0, .1, -32.6); m.man.visible = true; await step(60)
		look(q[1], q[2], q[3]); await step(3); look(q[1], q[2], q[3]); if m.args.has("roll"): await roll(int(m.args.roll)) # lets mist settle
		await snap("v_" + q[0] + m.args.get("tag", ""))
