extends Control
## Screen layout: round map, task and money, tool tiles, steering wheel or joystick, forward and reverse lever, speed dial.
## Every control is a rectangle checked against each finger, so two thumbs always work together.
var main: Node3D; var touching := OS.has_feature("mobile"); var B := {}; var who := {}; var pos := {}; var origin := Vector2.ZERO; var msg := ""; var msgt := 0.0; var frames: Array[float] = []; var stat := ""; var statt := 0.0; var VS := Vector2(1280, 720); var f6: Font = load("res://fonts/b6.woff2"); var f7: Font = load("res://fonts/b7.woff2")
var mini: ColorRect; var over: Control; var big := false; var arrows := false; var wheel := 0.0; var wheel0 := 0.0; var lever := 0.0; var panel := ""; var tab := "Sell"; var qty := {}; var list: Array = []; var scroll := 0.0; var moved := 0.0; var pend := ""; var fade := 0.0; var banner := 0.0; var gain := 0.0; var gaint := 0.0; var sure := false; var sureof := ""; var rows: Array = []; var sens := 1.0; var full := false; var pt := 1.5; var thumbs := {}; var bigmap: Texture2D
const INK := Color(.96, .96, .94); const DIM := Color(.74, .78, .79); const SLATE := Color(.135, .165, .19, .84); const EDGE := Color(.62, .68, .72, .38); const GOLD := Color(.98, .78, .33); const GREEN := Color(.45, .85, .36); const RED := Color(.83, .27, .18); const ORANGE := Color(.97, .63, .20)
func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; bigmap = main.t("map.jpg"); mini = ColorRect.new(); mini.mouse_filter = MOUSE_FILTER_IGNORE; mini.material = main.sh("minimap", {map = bigmap, crop = main.farm.tex}); add_child(mini); over = Control.new(); over.mouse_filter = MOUSE_FILTER_IGNORE; add_child(over); over.draw.connect(marks); var cf := ConfigFile.new(); if cf.load("user://set.cfg") == OK: arrows = cf.get_value("g", "arrows", false); sens = cf.get_value("g", "sens", 1.0); full = cf.get_value("g", "full", OS.has_feature("template") and (OS.has_feature("windows") or OS.has_feature("macos")) and not main.args.has("shot") and not main.args.has("test"))
	if full and not touching: get_window().mode = Window.MODE_FULLSCREEN
func say(s: String) -> void: msg = s; msgt = 4.0
func free_mouse() -> bool: return touching or panel != "" or not main.ranch.started or main.args.has("test") or main.args.has("shot")
func open(p: String) -> void: panel = p; scroll = 0.0; qty.clear(); if p == "shop": tab = "Buy"
func flash_cash(n: float) -> void: gain = n; gaint = 2.2
func pressing() -> bool: return "act" in who.values() or (not touching and Input.is_key_pressed(KEY_E))
func trading() -> bool: return panel in ["shop", "market", "cafe", "dealer"]
func layout_cards() -> void: # one card per product, two across, scrolled by dragging
	B["close"] = Rect2(VS.x - 92, 20, 60, 56); if not panel in ["cafe", "dealer"]: for i in 4: B["tab:" + ["Buy", "Sell", "Livestock", "Ranch"][i]] = Rect2(40 + i * 158, 20, 150, 56)
	list = main.ranch.cafe() if panel == "cafe" else (main.ranch.dealer.wares() if panel == "dealer" else main.ranch.goods(tab)); var top := 124.0; var W := (VS.x - 96) / 2; scroll = clampf(scroll, minf(0, VS.y - top - ceilf(list.size() / 2.0) * 126 - 12), 0)
	for i in list.size():
		var it: Dictionary = list[i]; var o := Vector2(40 + (i % 2) * (W + 16), top + (i / 2) * 126 + scroll); it.r = Rect2(o, Vector2(W, 116)); var step: int = it.get("step", 1); it.n = clampi(qty.get(it.name, it.max if it.verb == "Sell" else step), 1, maxi(1, it.max))
		if it.off != "" or o.y < top - 60 or o.y > VS.y - 40: continue
		B["row:%d:go" % i] = Rect2(o + Vector2(W - 128, 60), Vector2(116, 46)); if not it.has("one"): B["row:%d:-" % i] = Rect2(o + Vector2(W - 316, 60), Vector2(50, 46)); B["row:%d:+" % i] = Rect2(o + Vector2(W - 190, 60), Vector2(50, 46))
func trade(n: String) -> void:
	var q := n.split(":"); var it: Dictionary = list[int(q[1])]; var step: int = it.get("step", 1)
	if q[2] == "+": qty[it.name] = mini(it.max, it.n + step)
	elif q[2] == "-": qty[it.name] = maxi(1, it.n - step)
	else: var d: float = it.act.call(it.n); qty.erase(it.name); if d != 0: main.ranch.pay(d); say("%s: %s" % [it.name, ("+" if d > 0 else "") + main.ranch.usd(d)]); main.ranch.save_game()
func layout() -> void:
	var s := VS; B.clear(); mini.visible = panel == "" and not main.ranch.aim; mini.position = Vector2(20, 16); mini.size = Vector2(176, 176); over.size = s
	if not main.ranch.started:
		var old: bool = main.ranch.S.chapter > 0 or main.ranch.S.day > 1; mini.visible = false; B["begin"] = Rect2(64, s.y - 290, 300, 72); B["story"] = Rect2(64, s.y - 130 if old else s.y - 202, 300, 60); if old: B["fresh"] = Rect2(64, s.y - 202, 300, 60)
		return
	if trading(): layout_cards(); return
	if panel == "map":
		B["close"] = Rect2(s.x - 84, 24, 60, 56); var i := 0
		for n: String in main.PLACES: B["go:" + n] = Rect2(s.x - 330, 104 + i * 62, 300, 54); i += 1
		return
	if panel == "book":
		rows = main.ranch.book(); var x := s.x / 2 - 470; B["close"] = Rect2(x + 880, 34, 54, 50); for i in rows.size(): B["pin%d" % i] = Rect2(x, 104 + i * 40, 940, 37)
		B["job"] = Rect2(x + 680, s.y - 86, 260, 50); B["style"] = Rect2(x + 408, s.y - 86, 260, 50); return
	if panel == "speed":
		if not Speed.on: B["close"] = Rect2(s.x / 2 + 336, s.y / 2 - 232, 54, 50)
		return
	if panel == "plans":
		var x := s.x / 2 - 600; var y := s.y / 2 - 340; B["close"] = Rect2(x + 1130, y + 14, 54, 50); var i := 0
		for k: String in Wood.PIECE: B["plan:" + k] = Rect2(x + 28 + (i % 3) * 190, y + 118 + (i / 3) * 182, 178, 170); i += 1
		for j in Ranch.BUILD.size(): B["site:%d" % j] = Rect2(x + 622 + (j % 2) * 278, y + 118 + (j / 2) * 109, 266, 98)
		return
	if panel == "set":
		B["close"] = Rect2(s.x / 2 + 236, s.y / 2 - 176, 54, 50); for i in 3: B["tier%d" % i] = Rect2(s.x / 2 - 260 + i * 176, s.y / 2 - 74, 164, 56)
		if not touching:
			var o := Vector2(s.x / 2 - 260, s.y / 2 - 40); for i in 6: B["tier%d" % i] = Rect2(o.x + i * 87, o.y - 74, 81, 50)
			for i in 2: B["rend%d" % i] = Rect2(o.x + i * 264, o.y + 22, 252, 50); B["win%d" % i] = Rect2(o.x + i * 264, o.y + 118, 252, 50); B["sens%d" % i] = Rect2(o.x + 330 + i * 98, o.y + 190, 86, 46)
			B["close"] = Rect2(s.x / 2 + 236, s.y / 2 - 232, 54, 50); B["quit"] = Rect2(o.x, o.y + 190, 212, 46); B["speed"] = Rect2(o.x, o.y + 250, 516, 46); return
		B["steer0"] = Rect2(s.x / 2 - 260, s.y / 2 + 46, 252, 56); B["steer1"] = Rect2(s.x / 2 + 4, s.y / 2 + 46, 252, 56); return
	B["mini"] = Rect2(20, 16, 176, 176); var top := ["book", "market", "map", "swap", "camera", "set"]
	for i in 6: B[top[i]] = Rect2(s.x - 24 - (6 - i) * 72, 18, 68, 64)
	var a: String = main.near_action(); var drive: bool = main.mode == "drive"; var R := s.x - 24.0
	if drive:
		var v: Vehicle = main.veh; var tiles: Array = {"truck": ["light", "horn", "hitch"], "tractor": ["light", "gear", "lower", "seed"] if main.farm.gear == "drill" else (["light", "gear", "lower"] if main.farm.gear != "" else ["light", "hitch", "tip", "gear"]), "combine": ["header", "thresh", "pipe", "light"], "atv": ["light", "horn"], "boxtruck": ["light", "horn"]}[v.kind]; tiles = ["cruise"] + tiles + ["music"]
		for i in tiles.size(): B[tiles[i]] = Rect2(R - 208 - (i / 3) * 104 * 1.0, s.y - 130 - (i % 3) * 106, 98, 98)
		B["exit"] = Rect2(R - 88, s.y - 440, 88, 72) if absf(v.speed) < 2.5 else Rect2(-200, -200, 1, 1); B["lever"] = Rect2(R - 88, s.y - 356, 88, 326)
		if a != "" and a != "Get out": B["act"] = Rect2(R - 440, s.y - 126, 100, 100)
		if not touching: B.erase("lever")
		elif arrows: B["left"] = Rect2(30, s.y - 168, 124, 124); B["right"] = Rect2(170, s.y - 168, 124, 124)
		else: B["wheel"] = Rect2(28, s.y - 274, 248, 248)
	else:
		var k: Ranch = main.ranch; if a != "": B["act"] = Rect2(R - 226, s.y - 126, 100, 100)
		if k.ghost: B["turn"] = Rect2(R - 112, s.y - 138, 112, 112); B["cancel"] = Rect2(R - 104, s.y - 250, 96, 96)
		elif k.rifle: B["fire"] = Rect2(R - 112, s.y - 138, 112, 112); B["aim"] = Rect2(R - 104, s.y - 250, 96, 96)
		elif touching: B["run"] = Rect2(R - 112, s.y - 138, 112, 112); if main.mode == "walk": B["jump"] = Rect2(R - 104, s.y - 250, 96, 96)
		if k.S.rifle and main.mode == "walk" and not k.ghost and not k.held: B["rifle"] = Rect2(R - 100, s.y - 354, 88, 88)
		if k.night > .25 or main.torchon: B["torch"] = Rect2(R - 200, s.y - 354, 88, 88)
		if k.coyotes.size(): B["shout"] = Rect2(R - 100, s.y - 452, 88, 88)
	if not touching: # keys do these jobs on a computer
		for n: String in B.keys(): if not n in ["exit", "act", "mini"]: B.erase(n)
	if main.ranch.line: var w := minf(760, s.x - (700 if drive else 640)); var tall := 74 + ceilf(f6.get_multiline_string_size(main.ranch.line[1], HORIZONTAL_ALIGNMENT_LEFT, w - 44, 21).y); B["radio"] = Rect2(s.x / 2 - w / 2 - (30 if drive else 0), s.y - tall - (150 if main.mode != "walk" else 26), w, tall)
func at(p: Vector2) -> String:
	for n: String in B:
		if B[n].grow(6).has_point(p) and not (n.begins_with("row") and p.y < 112): return n
	if panel != "" or not main.ranch.started: return "none"
	return "stick" if touching and p.x < VS.x * .42 and p.y > 200 and main.mode != "drive" and not "stick" in who.values() else "look"
func tap(n: String) -> void:
	if n.begins_with("tab:"): tab = n.substr(4); scroll = 0.0; return
	if n.begins_with("row:"): trade(n); return
	if n.begins_with("plan:"): var w: Wood = main.ranch.W; w.tool = 2; w.pick = n.substr(5); main.ranch.rifle = false; panel = ""; say("%s. Aim with the mouse, Q turns it" % Wood.PIECE[w.pick].name); return
	if n.begins_with("site:"): main.ranch.start_build(1, int(n.substr(5))); panel = ""; return
	if n.begins_with("go:"): panel = ""; main.travel(n.substr(3)); return
	if n.begins_with("tier"):
		var q := int(n.substr(4)); main.auto = q == 5; main.keep("auto", main.auto); main.tier = q if q < 5 else main.tier
		if main.lite and q in [3, 4]: say("Ultra and Cinematic need the Mac or Windows app" if main.web else "Ultra and Cinematic need the Full renderer below")
		main.apply(); frames.clear(); return
	if n.begins_with("rend") and not main.web: var k := "fast" if n == "rend0" else "full"; if (k == "fast") != main.lite: main.renderer(k)
	if n.begins_with("rend"): return
	if n.begins_with("win"): full = n == "win1"; get_window().mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED; main.keep("full", full); return
	if n.begins_with("sens"): sens = clampf(sens + (.15 if n == "sens1" else -.15), .25, 3.0); main.keep("sens", sens); return
	if n == "speed": var sp := Speed.new(main); main.add_child(sp); sp.run(); return
	if n == "quit":
		main.ranch.save_game()
		if main.web: panel = ""; say("Saved in this browser. You can close the tab")
		else: get_tree().quit()
		return
	if n.begins_with("steer"): arrows = n == "steer1"; main.keep("arrows", arrows); return
	if n.begins_with("pin"): var q: Dictionary = rows[int(n.substr(3))]; main.ranch.pin = {name = q.name, at = q.at}; main.rt = -9.0; main.goalt = -9.0; panel = ""; return
	match n:
		"job":
			if main.ranch.S.job: main.ranch.drop_job()
			else: main.ranch.accept(); panel = ""
		"style": main.ranch.style(not main.ranch.S.free); panel = ""
		"book": open("book")
		"act": main.act()
		"exit": main.alight_()
		"market": open("market")
		"radio": main.ranch.next_line()
		"begin":
			if not B.has("fresh"): main.ranch.style(true)
			main.begin()
		"fresh", "story":
			if not B.has("fresh"): main.ranch.style(false); main.begin()
			elif sure and sureof == n: Ranch.again = true; Ranch.open_ = 1.0 if n == "fresh" else 0.0; main.ranch.erase()
			else: sure = true; sureof = n
		"rifle", "fire", "aim", "turn", "cancel", "shout": main.tool(n)
		"map", "mini": panel = "map"
		"set": panel = "set"
		"close": panel = ""
		"camera": main.next_view()
		"swap": main.next_vehicle()
		"jump": main.jump()
		"header", "thresh", "pipe", "hitch", "tip", "gear", "lower", "seed", "light", "cruise", "horn", "music", "torch": main.tool(n)
var caught := false # browser only: the mouse was held, so losing it means Esc was pressed or the tab was left
func _input(e: InputEvent) -> void:
	if main.web and e is InputEventMouseButton and e.pressed and not free_mouse() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; return
	handle(e)
	if main.web and (e is InputEventMouseButton or e is InputEventKey) and e.pressed and not free_mouse() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED # browsers only hold the mouse right after a click or key
func handle(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		touching = true
		if e.pressed:
			var n := at(e.position); who[e.index] = n; pos[e.index] = e.position
			if n == "stick": origin = e.position
			elif trading() and (n == "none" or n.begins_with("row")): who[e.index] = "scroll"; pend = n; moved = 0.0
			elif n == "wheel": wheel0 = (e.position - B.wheel.get_center()).angle() - wheel
			else: tap(n)
		else:
			if who.get(e.index, "") == "scroll" and moved < 14 and pend != "none": tap(pend)
			who.erase(e.index)
			pos.erase(e.index)
	elif e is InputEventScreenDrag:
		pos[e.index] = e.position
		if who.get(e.index, "") == "look" or who.get(e.index, "") == "fire": look(e.relative)
		elif who.get(e.index, "") == "scroll": scroll += e.relative.y; moved += e.relative.length()
		elif who.get(e.index, "") == "wheel" and B.has("wheel"): wheel = clampf(wheel + wrapf((e.position - B.wheel.get_center()).angle() - wheel0 - wheel, -PI, PI), -2.3, 2.3)
	elif e is InputEventMouseButton and not touching:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: tap("fire" if main.ranch.rifle else ("radio" if main.ranch.line else "none")); return
				var n := at(e.position); who[99] = n; tap("fire" if n == "look" and main.ranch.rifle and main.ranch.aim else n)
			else: who.erase(99)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and main.ranch.W.tool in [2, 4] and panel == "": main.ranch.W.next(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: scroll += 60.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -60.0
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT and main.ranch.rifle: tap("aim")
	elif e is InputEventMouseMotion and ring: ringv = (ringv + e.relative).limit_length(110)
	elif e is InputEventMouseMotion and not touching:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or (e.button_mask and panel == ""): look(e.relative * .55 * sens)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_E: tap("exit" if B.has("exit") and not B.has("act") else "act")
			KEY_J: panel = "" if panel == "book" else "book"
			KEY_B: panel = "" if trading() else "market"
			KEY_ENTER, KEY_KP_ENTER: tap("radio" if main.ranch.started else "begin")
			KEY_G: main.ranch.draw_rifle()
			KEY_Q:
				if main.ranch.W.tool == 2 or main.ranch.W.placing: main.ranch.W.turn += 1
				elif main.ranch.ghost or not main.ranch.garden.other(): tap("turn" if main.ranch.ghost else "aim")
			KEY_X: tap("cancel")
			KEY_V: main.ranch.noise()
			KEY_M: panel = "" if panel == "map" else "map"
			KEY_ESCAPE: if not Speed.on: panel = "" if panel != "" else "set"
			KEY_C: tap("camera")
			KEY_F11: if not main.web: tap("win0" if full else "win1")
			KEY_TAB:
				if main.mode == "walk" and panel == "": ring = true; ringv = Vector2.ZERO
				else: tap("swap")
			KEY_T: panel = "" if panel == "plans" or main.mode != "walk" else "plans"
			KEY_SPACE: if main.mode == "walk": main.jump()
			KEY_1: tool_key(0)
			KEY_2: tool_key(1)
			KEY_3: tool_key(2)
			KEY_4: tool_key(3)
			KEY_A, KEY_LEFT: main.ranch.stroke(0)
			KEY_D, KEY_RIGHT: main.ranch.stroke(1)
			KEY_5: if main.mode == "walk": tool_key(4)
			KEY_R: tap("cruise")
			KEY_N: if main.mode == "drive": tap("music")
			KEY_F: tap("light" if main.mode == "drive" else "torch")
			KEY_H: visible = not visible
	elif e is InputEventKey and not e.pressed and e.keycode == KEY_TAB and ring: ring = false; ring_pick()
var ring := false; var ringv := Vector2.ZERO; var plan := {}
func ring_list() -> Array: return Wood.TOOLS + (["Rifle"] if main.ranch.S.rifle else []) + ["Building book"]
func ring_at() -> int: var n := ring_list().size(); return -1 if ringv.length() < 26 else posmod(roundi((ringv.angle() + PI / 2) / TAU * n), n)
func ring_pick() -> void:
	var i := ring_at(); if i < 0: return
	match ring_list()[i]:
		"Rifle": if not main.ranch.rifle: main.ranch.draw_rifle()
		"Building book": panel = "plans"
		_: if main.ranch.W.tool != i: main.ranch.W.choose(i)
func tractor_keys() -> Array: return ["hitch", "tip", "gear", "light"] if main.farm.gear == "" else ["lower", "seed" if main.farm.gear == "drill" else "light", "gear", "light"]
func tool_key(i: int) -> void:
	if main.mode == "walk": main.ranch.W.choose(i); return
	if main.mode == "drive": tap({"truck": ["hitch", "horn", "light"], "tractor": tractor_keys(), "combine": ["header", "thresh", "pipe"], "atv": ["light", "horn", "light"], "boxtruck": ["horn", "light", "light"]}[main.veh.kind][mini(i, 2 if main.veh != main.tractor else 3)])
func look(r: Vector2) -> void: var k := .28 if main.ranch.aim else 1.0; main.cyaw -= r.x * .0052 * k; main.pitch -= r.y * .0042 * k; main.idle = 0.0
func _process(dt: float) -> void:
	VS = get_viewport_rect().size; frames.append(dt); if frames.size() > 240: frames.pop_front()
	statt -= dt
	if statt < 0 and frames.size() > 20:
		statt = .5; var q := frames.duplicate(); q.sort(); var sum := 0.0; for f: float in q: sum += f
		stat = "" if main.args.has("shot") else "%d fps, low %d" % [roundi(q.size() / sum), roundi(1.0 / q[int(q.size() * .98)])]
	msgt -= dt; banner -= dt; gaint -= dt; fade = maxf(0, fade - dt * 1.4); layout()
	if not touching and DisplayServer.get_name() != "headless":
		var want := Input.MOUSE_MODE_VISIBLE if free_mouse() else Input.MOUSE_MODE_CAPTURED
		if main.web:
			var on := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			if caught and not on and not free_mouse() and not Speed.on: panel = "set"
			caught = on
		if Input.mouse_mode != want and (not main.web or want == Input.MOUSE_MODE_VISIBLE): Input.mouse_mode = want
	pt -= dt
	if pt < 0 and frames.size() > 60 and main.ranch.started and not Speed.on and not main.args.has("shot") and not main.args.has("test"):
		pt = 1.0; var sm := 0.0
		for f: float in frames.slice(-60): sm += f
		main.pace(sm / 60.0 * 1000.0)
	if touching: controls(dt)
	refresh()
func refresh() -> void:
	var m := mini.material as ShaderMaterial; var p: Vector3 = main.focus(); m.set_shader_parameter("at", Vector2(p.x, p.z)); m.set_shader_parameter("turn", PI - main.heading()); m.set_shader_parameter("span", 95.0 if main.mode == "walk" else 150.0); queue_redraw(); over.queue_redraw()
func controls(dt: float) -> void:
	var h := who.values(); var sv := Vector2.ZERO; var lv := 0.0; var held := "wheel" in h
	for i: int in who:
		if who[i] == "stick": sv = ((pos[i] - origin) / 74.0).limit_length(1.0)
		if who[i] == "lever" and B.has("lever"): lv = clampf((B.lever.get_center().y - pos[i].y) / 112.0, -1, 1)
	if arrows: wheel = move_toward(wheel, (float("right" in h) - float("left" in h)) * 1.6, dt * 5.5)
	elif not held: wheel = move_toward(wheel, 0.0, dt * (1.6 + absf(main.veh.speed) * .45)) # self-centres as the wheels roll
	lever = lv; main.stick = sv; main.run = "run" in h or (main.mode == "walk" and sv.length() > .97); main.gas = lever; main.wheel = -wheel / 1.6
# ---- drawing
func txt(s: String, c: Vector2, sz: int, col := INK, f: Font = null, al := 0) -> void: # al: 0 centre, -1 left, 1 right
	var ft := f if f else f6; var w := ft.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; draw_string(ft, c + Vector2(-w / 2 if al == 0 else (0.0 if al < 0 else -w), sz * .35), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
func plate(r: Rect2, on := false, col := SLATE) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = Color(.24, .42, .22, .92) if on else col; s.set_corner_radius_all(12); s.border_color = Color(GREEN, .9) if on else EDGE; s.set_border_width_all(2); s.shadow_color = Color(0, 0, 0, .28); s.shadow_size = 5; s.shadow_offset = Vector2(0, 2); draw_style_box(s, r)
func bar(r: Rect2, v: float, col: Color) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = Color(.05, .06, .07, .8); s.set_corner_radius_all(6); draw_style_box(s, r); if v > .01: var q := StyleBoxFlat.new(); q.bg_color = col; q.set_corner_radius_all(5); draw_style_box(q, Rect2(r.position + Vector2(2, 2), Vector2(maxf(8, (r.size.x - 4) * v), r.size.y - 4)))
const NAME := {torch = "Torch", market = "Market", rifle = "Rifle", shout = "Shout", map = "Map", swap = "Switch", camera = "View", set = "Settings", header = "Header", thresh = "Thresher", pipe = "Pipe", hitch = "Hitch", tip = "Unload", light = "Lights", cruise = "Cruise", horn = "Horn", music = "Radio", exit = "Get out", book = "Book", gear = "Field tool", lower = "Lower", seed = "Seed"}
func tile(n: String, r: Rect2, on: bool, lit: bool) -> void:
	plate(r, lit, SLATE.lightened(.16) if on else SLATE); var ic: String = {"set": "gear", "lower": "header", "seed": "wheat"}.get(n, n); var c := r.get_center(); Icons.draw(self, ic, c - Vector2(0, r.size.y * .11), r.size.y * .46, INK, 2.4); txt(NAME[n], Vector2(c.x, r.end.y - r.size.y * .17), int(clampf(r.size.y * .185, 13, 17)), INK)
func _draw() -> void:
	if B.is_empty(): return
	draw_all(who.values()); if fade > 0: draw_rect(Rect2(Vector2.ZERO, VS), Color(0, 0, 0, minf(1, fade)))
func draw_all(h: Array) -> void:
	if not main.ranch.started: draw_title(); return
	if panel == "map": draw_map(); return
	if trading(): draw_cards(); return
	if main.ranch.aim: draw_scope(h); return
	var k: Ranch = main.ranch
	var f: Farm = main.farm; var c := VS.x / 2; plate(Rect2(c - 240, 14, 480, 50)); txt("$%s" % commas(int(k.S.money)), Vector2(c - 172, 39), 27, GREEN, f7); Icons.draw(self, "rain" if k.S.storm > 0 else ("moon" if k.night > .5 else "sun"), Vector2(c - 84, 39), 24, GOLD, 2.0); var mins := int(k.S.hour * 60); txt("Day %d, %d:%02d %s" % [k.S.day, (mins / 60 + 11) % 12 + 1, mins % 60 / 5 * 5, "am" if mins < 720 else "pm"], Vector2(c + 10, 39), 20, INK); txt(main.place_name(), Vector2(c + 162, 39), 19, DIM); if gaint > 0: txt(("+" if gain > 0 else "") + k.usd(gain), Vector2(c - 262, 39), 22, Color(GREEN if gain > 0 else ORANGE, minf(1, gaint)), f7, 1)
	var g: Dictionary = main.goal(); var line: String = g.text; if line != "": var w := f6.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 62; plate(Rect2(c - w / 2, 70, w, 38)); Icons.draw(self, "wheat", Vector2(c - w / 2 + 24, 89), 22, GOLD, 2.0); txt(line, Vector2(c + 14, 89), 20, INK)
	if msgt > 0: var a := minf(msgt, 1.0); var mw := f6.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40; plate(Rect2(c - mw / 2, 116, mw, 38), false, Color(.30, .20, .06, .86 * a)); txt(msg, Vector2(c, 135), 20, Color(1, .9, .68, a))
	if touching: for n: String in ["book", "market", "map", "swap", "camera", "set"]: if B.has(n): tile(n, B[n], n in h, false)
	if stat != "": txt(main.LEVELS[main.tier] + "  " + stat, Vector2(VS.x - 26, 98 if touching else 30), 16, Color(INK, .9), null, 1)
	var y := 116.0; var hauling: bool = main.mode == "drive" and (main.veh == main.combine or main.veh.towing == main.trailer)
	if hauling and main.veh == main.combine: plate(Rect2(VS.x - 312, y, 288, 60)); txt("Grain tank  %d%%  (%d of %d bu)" % [roundi(f.tank / f.TANK * 100), int(f.tank), int(f.TANK)], Vector2(VS.x - 168, y + 19), 18); bar(Rect2(VS.x - 298, y + 36, 260, 14), f.tank / f.TANK, ORANGE); y += 68
	if hauling and (f.box > 0 or main.veh != main.combine): plate(Rect2(VS.x - 312, y, 288, 60)); txt("Trailer  %d%%  (%d of %d bu)" % [roundi(f.box / f.BOX * 100), int(f.box), int(f.BOX)], Vector2(VS.x - 168, y + 19), 18); bar(Rect2(VS.x - 298, y + 36, 260, 14), f.box / f.BOX, GREEN)
	var lab: String = g.name + ("  %d m" % int(g.dist) if g.dist > 6 else ""); var lw := f6.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; draw_string_outline(f6, Vector2(108 - lw / 2, 214), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, .6)); draw_string(f6, Vector2(108 - lw / 2, 214), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
	if main.mode == "drive": draw_drive(h)
	else: draw_foot(h)
	draw_act(h); draw_radio(); if banner > 0: draw_banner()
	if panel == "set": draw_set()
	if panel == "book": draw_book()
	if panel == "plans": draw_plans()
	if panel == "speed": draw_speed()
	if ring: draw_ring()
	if panel == "": draw_needs()
	if not touching and panel == "": draw_keys()
func draw_foot(h: Array) -> void:
	for n: String in ["run", "jump", "fire", "aim", "turn", "cancel"]: if B.has(n): var lab: String = {"run": "Gallop" if main.mode == "ride" else "Run", "jump": "Jump", "fire": "Fire", "aim": "Aim", "turn": "Turn", "cancel": "Cancel"}[n]; round_(B[n], Color(RED, .92) if n == "fire" else (SLATE.lightened(.2) if n in h else Color(SLATE, .72)), "horse" if lab == "Gallop" else {"cancel": "close"}.get(n, n), lab)
	for n: String in ["rifle", "shout", "torch"]: if B.has(n): tile(n, B[n], n in h, (n == "rifle" and main.ranch.rifle) or (n == "torch" and main.torchon))
	if touching:
		var held := "stick" in who.values(); var o := origin if held else Vector2(150, VS.y - 146); draw_circle(o, 82, Color(SLATE, .42), true, -1, true); draw_arc(o, 82, 0, TAU, 64, Color(INK, .55), 2.6, true)
		for i in 4: var d := Vector2.RIGHT.rotated(i * PI / 2); var q := o + d * 66; var sd := d.orthogonal(); draw_colored_polygon(PackedVector2Array([q + d * 8, q - d * 3 + sd * 8, q - d * 3 - sd * 8]), Color(INK, .7))
		draw_circle(o + main.stick * 74.0, 36, Color(.20, .24, .27, .95), true, -1, true); draw_arc(o + main.stick * 74.0, 36, 0, TAU, 44, Color(INK, .7), 2.4, true)
	if main.mode == "ride": dial(main.hv, 13.0, "")
func round_(r: Rect2, col: Color, ic: String, lab := "") -> void: var c := r.get_center(); var rad := r.size.x / 2; draw_circle(c, rad, col, true, -1, true); draw_arc(c, rad, 0, TAU, 56, Color(INK, .5), 2.2, true); Icons.draw(self, ic, c - Vector2(0, 11 if lab != "" else 0), rad * (.72 if lab != "" else .95), INK, 2.6); if lab != "": txt(lab, c + Vector2(0, rad * .56), 17)
func cap_(k: String, p: Vector2, lab: String, lit := false, big := false) -> float: # a key and what it does; returns the width used
	var sz := 22 if big else 16; var kw := maxf(f7.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + 16, 38 if big else 27); var hh := 38.0 if big else 27.0; var s := StyleBoxFlat.new(); s.bg_color = Color(.24, .42, .22, .95) if lit else Color(.88, .90, .88, .94); s.set_corner_radius_all(6); s.border_color = Color(.42, .45, .45); s.border_width_bottom = 3; draw_style_box(s, Rect2(p.x, p.y - hh / 2, kw, hh)); txt(k, p + Vector2(kw / 2, -1), sz, INK if lit else Color(.10, .12, .13), f7)
	var lw := (f7 if big else f6).get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 23 if big else 17).x; draw_string_outline(f7 if big else f6, p + Vector2(kw + 9, (23 if big else 17) * .35), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 23 if big else 17, 5, Color(0, 0, 0, .55)); draw_string(f7 if big else f6, p + Vector2(kw + 9, (23 if big else 17) * .35), lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 23 if big else 17, INK); return kw + 9 + lw
func draw_keys() -> void: # what each key does right now, listed at the lower right
	var k: Ranch = main.ranch; var f: Farm = main.farm; var l: Array = []
	if main.web and not free_mouse() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: txt("Click to look around with the mouse", Vector2(VS.x / 2, VS.y * .62), 24)
	if k.ghost: l = [["Q", "Turn"], ["X", "Cancel"]]
	elif main.mode == "drive":
		var v: Vehicle = main.veh; var lit := {header = f.down, thresh = f.thresh, pipe = f.out, hitch = v.towing != null, light = main.lamps, tip = f.tipping, gear = f.gear != "", lower = f.low}; var t: Array = {"truck": ["hitch", "horn", "light"], "tractor": tractor_keys(), "combine": ["header", "thresh", "pipe"], "atv": ["light", "horn"], "boxtruck": ["horn", "light"]}[v.kind]
		for i in t.size(): l.append([str(i + 1), NAME[t[i]], lit.get(t[i], false)])
		l.append(["R", "Cruise", main.cruise > 0]); l.append(["N", "Radio", k.S.radio > 0]); l.append(["Space", "Handbrake"])
	else:
		if k.W.tool == 2: l = [["Wheel", Wood.PIECE[k.W.pick].name], ["Q", "Turn"]]
		elif k.W.tool == 4: l = [["Wheel", k.W.hue_name()]]
		elif k.W.placing: l = [["Q", "Turn"]]
		if main.mode == "walk" and not k.rifle: l.append(["1-5", Wood.TOOLS[k.W.tool], k.W.tool > 0])
		if k.rifle: l = [["LMB", "Fire, %d shells" % k.S.inv.ammo], ["RMB", "Aim"]]
		if k.S.rifle: l.append(["G", "Rifle", k.rifle])
		if k.night > .25 or main.torchon: l.append(["F", "Torch", main.torchon])
		if k.coyotes.size(): l.append(["V", "Shout"])
		l.append(["Shift", "Gallop" if main.mode == "ride" else "Run"])
		if main.mode == "walk" and (k.rifle or main.duck): l.append(["Z" if main.web else "Ctrl", "Crouch", main.duck])
	var row: bool = (main.time < 45 and k.S.day < 2) or panel != "" # the key row along the bottom
	for i in l.size(): cap_(l[i][0], Vector2(VS.x - 188, VS.y - (72 if row else 34) - (l.size() - 1 - i) * 35), l[i][1], l[i].size() > 2 and l[i][2])
	var x := 24.0; if row: for q: Array in [["WASD", "Move"], ["J", "Ranch book"], ["B", "Market"], ["M", "Map"]] + ([["Space", "Jump, climb"], ["Z" if main.web else "Ctrl", "Crouch"], ["Tab", "Hold for tools"], ["T", "Building book"]] if main.mode == "walk" else [["Tab", "Next vehicle"]]) + [["C", "View"], ["Esc", "Settings"]]: x += cap_(q[0], Vector2(x, VS.y - 26), q[1]) + 18
	if main.mode == "walk" and not k.rifle: draw_circle(VS / 2, 2.4, Color(INK, .75), true, -1, true)
func draw_act(h: Array) -> void: # one button does the job in front of you; a ring fills while you hold it
	if not B.has("act") or panel != "": return
	var a: Dictionary = main.ranch.action(); if a.is_empty(): return
	var dead: bool = a.act == Callable(main.ranch, "none") and not a.has("place")
	if not touching: # one line in the middle of the view, with a ring that fills while the key is held
		var w := (0.0 if dead else 47.0) + f7.get_string_size(a.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x; var p := Vector2(VS.x / 2 - w / 2, VS.y * .64); if dead: txt(a.label, Vector2(VS.x / 2, p.y), 22, DIM, f7); return
		cap_("E", p, ("   " if a.sec > 0 else "") + a.label, false, true); if a.sec > 0: draw_arc(p + Vector2(19, -1), 29, 0, TAU, 40, Color(0, 0, 0, .35), 5, true); if main.ranch.hold > 0: draw_arc(p + Vector2(19, -1), 29, -PI / 2, -PI / 2 + TAU * main.ranch.hold, 40, GOLD, 5, true)
		if "to milk" in a.label: var y := p.y + 44; var kx := VS.x / 2 - 84; var sd: int = main.ranch.side if main.ranch.seat != "" else -1; kx += cap_("A", Vector2(kx, y), "", sd == 1) + 8; kx += cap_("D", Vector2(kx, y), "", sd == 0) + 10; txt("in turn", Vector2(kx, y), 18, INK, null, -1)
		return
	round_(B.act, Color(SLATE, .8) if dead else Color(RED, .92) if not "act" in h else Color(RED.lightened(.15), 1), a.icon); var c: Vector2 = B.act.get_center(); if a.sec > 0: draw_arc(c, 57, -PI / 2, -PI / 2 + TAU, 60, Color(0, 0, 0, .45), 8, true); if main.ranch.hold > 0: draw_arc(c, 57, -PI / 2, -PI / 2 + TAU * main.ranch.hold, 60, GOLD, 8, true)
	var w := f7.get_string_size(a.label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 30; var x := minf(c.x - w / 2, (B.jump.position.x if B.has("jump") else (B.aim.position.x if B.has("aim") else (B.cancel.position.x if B.has("cancel") else VS.x - 24))) - w - 10); plate(Rect2(x, B.act.position.y - 52, w, 38), false, Color(.10, .12, .14, .94)); txt(a.label, Vector2(x + w / 2, B.act.position.y - 33), 20, DIM if dead else INK, f7)
func draw_radio() -> void:
	if not B.has("radio"): return
	var r: Rect2 = B.radio; plate(r, false, Color(.09, .11, .13, .93)); draw_circle(r.position + Vector2(26, 26), 6, GREEN, true, -1, true); txt(main.ranch.line[0], r.position + Vector2(42, 26), 19, GOLD, f7, -1); txt(("Tap to continue" if touching else "Enter to continue"), Vector2(r.end.x - 18, r.position.y + 26), 15, DIM, null, 1); draw_multiline_string(f6, r.position + Vector2(22, 64), main.ranch.line[1], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 44, 21, -1, INK)
func draw_banner() -> void:
	var a := clampf(minf(banner, 4.0 - banner) * 2.0, 0, 1); var n: int = main.ranch.S.chapter; var y := VS.y * .34; var g := StyleBoxFlat.new(); g.bg_color = Color(.07, .09, .10, .72 * a); g.set_corner_radius_all(14); draw_style_box(g, Rect2(VS.x / 2 - 250, y - 44, 500, 104)); txt("A job from Wade" if main.ranch.S.free else "Chapter %d" % (n + 1), Vector2(VS.x / 2, y - 14), 20, Color(GOLD, a)); txt(Ranch.STORY[n][0], Vector2(VS.x / 2, y + 26), 40, Color(INK, a), f7)
func draw_scope(h: Array) -> void: # sight picture
	var c := VS / 2; var R := VS.y * .45; draw_arc(c, R + 900, 0, TAU, 128, Color(.01, .012, .015), 1800); draw_arc(c, R, 0, TAU, 128, Color(.1, .1, .1), 6, true); for d: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]: draw_line(c + d * 8, c + d * R, Color(0, 0, 0, .8), 1.6); draw_line(c + d * R * .5, c + d * R, Color(0, 0, 0, .9), 5)
	draw_circle(c, 2.2, RED, true, -1, true); draw_foot(h); txt("%d shells" % main.ranch.S.inv.ammo, Vector2(VS.x - 150, VS.y - 160), 20, INK, f7, 1)
func draw_title() -> void:
	draw_rect(Rect2(0, 0, VS.x, VS.y), Color(.03, .05, .06, .30)); draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(VS.x * .6, 0), Vector2(VS.x * .6, VS.y), Vector2(0, VS.y)]), PackedColorArray([Color(.03, .05, .06, .7), Color(.03, .05, .06, 0), Color(.03, .05, .06, 0), Color(.03, .05, .06, .7)]))
	txt("Meridian Flats", Vector2(62, VS.y * .30), 84, INK, f7, -1); txt("250 acres, twelve head and a bank note", Vector2(66, VS.y * .30 + 66), 26, Color(INK, .86), null, -1); var S: Dictionary = main.ranch.S; var old := B.has("fresh")
	plate(B.begin, true); txt("Continue" if old else "Open ranch", B.begin.get_center(), 30, INK, f7); plate(B.story)
	if old: plate(B.fresh)
	for n: String in ["fresh", "story"]:
		if not B.has(n): continue
		var yes := sure and sureof == n; txt("Again to erase and restart" if yes else ({"fresh": "New open ranch", "story": "New story"}[n] if old else "Story"), B[n].get_center(), 21 if yes else 24)
	if old: txt(("Day %d, open ranch, $%s" % [S.day, commas(int(S.money))]) if S.free else "Day %d, chapter %d: %s, $%s" % [S.day, S.chapter + 1, Ranch.STORY[S.chapter][0], commas(int(S.money))], Vector2(384, B.begin.get_center().y), 22, INK, null, -1)
	else: txt("No orders. Run the place your way", Vector2(384, B.begin.get_center().y), 21, Color(INK, .85), null, -1); txt("Seventeen chapters with Wade", Vector2(384, B.story.get_center().y), 21, Color(INK, .85), null, -1)
func picture(n: String, r: Rect2) -> void:
	if not thumbs.has(n): thumbs[n] = load("res://tex/t-%s.png" % n) if ResourceLoader.exists("res://tex/t-%s.png" % n) else null
	if thumbs[n]: draw_texture_rect(thumbs[n], r, false)
	else: Icons.draw(self, n if Icons.I.has(n) else "market", r.get_center(), r.size.y * .62, GOLD, 2.6)
func draw_cards() -> void:
	draw_rect(Rect2(Vector2.ZERO, VS), Color(.085, .11, .125, .985)); var S: Dictionary = main.ranch.S; var low: float = VS.y - 6
	for it: Dictionary in list:
		var r: Rect2 = it.r; if r.end.y < 112 or r.position.y > low: continue
		plate(r, false, Color(.15, .185, .21, 1)); var pr := Rect2(r.position + Vector2(10, 10), Vector2(96, 96)); var bg := StyleBoxFlat.new(); bg.bg_color = Color(.20, .245, .27); bg.set_corner_radius_all(9); draw_style_box(bg, pr); var x := r.position.x + 122
		if it.has("tint"): swatch(it.tint, pr.get_center())
		else: picture(it.icon, pr.grow(-5))
		txt(it.name, Vector2(x, r.position.y + 24), 22, INK, f7, -1); if str(it.have) != "" and str(it.have) != "0": txt("Have %s" % it.have, Vector2(r.end.x - 14, r.position.y + 24), 17, DIM, null, 1)
		txt(it.note, Vector2(x, r.position.y + 48), 16, DIM, null, -1); var by := r.position.y + 83; var u: float = it.unit; var ps: String = ("$%.2f" % u) if u < 20 and u != roundf(u) else main.ranch.usd(u); txt(ps, Vector2(x, by), 23, GREEN if it.verb in ["Sell", "Deliver"] else INK, f7, -1)
		if it.trend != 0: var tx := x + f7.get_string_size(ps, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 16; var d: float = -7.0 * it.trend; draw_colored_polygon(PackedVector2Array([Vector2(tx, by + d), Vector2(tx + 8, by - d * .7), Vector2(tx - 8, by - d * .7)]), GREEN if it.trend > 0 else ORANGE)
		if it.off != "": txt(it.off, Vector2(r.end.x - 14, by), 18, DIM, null, 1); continue
		var i := list.find(it); if not B.has("row:%d:go" % i): continue
		var go: Rect2 = B["row:%d:go" % i]; plate(go, true); txt(it.verb, go.get_center(), 21, INK, f7)
		if B.has("row:%d:-" % i): var m: Rect2 = B["row:%d:-" % i]; var q: Rect2 = B["row:%d:+" % i]; plate(m); plate(q); txt("-", m.get_center() - Vector2(0, 2), 30, INK, f7); txt("+", q.get_center(), 28, INK, f7); txt(commas(it.n), Vector2((m.end.x + q.position.x) / 2, by), 21, INK, f7); if it.n > 1: txt(main.ranch.usd(u * it.n), Vector2(x, by + 22), 15, DIM, null, -1)
	draw_rect(Rect2(0, 0, VS.x, 112), Color(.07, .09, .105)); Icons.draw(self, "close", B.close.get_center(), 26, INK, 2.8); txt("$%s" % commas(int(S.money)), Vector2(VS.x - 116, 48), 30, GREEN, f7, 1)
	if panel in ["cafe", "dealer"]: txt("Bluestem Café" if panel == "cafe" else "Dry Gulch Machines", Vector2(40, 48), 34, INK, f7, -1)
	else: for n: String in ["Buy", "Sell", "Livestock", "Ranch"]: plate(B["tab:" + n], tab == n); txt(n, B["tab:" + n].get_center(), 22, INK, f7)
	txt(msg if msgt > 0 else "Paint is $120, for whatever stands on the lot" if panel == "dealer" else ("Orders and the day's specials pay more than the market. Bring the goods on the pickup" if panel == "cafe" else ("At the store counter: full prices" if main.ranch.full() else ("The store %s. You are trading by phone" % main.ranch.shut()) if main.ranch.at_store() else "By phone: you pay or lose about 10%. Go to the store for full prices")), Vector2(42, 95), 17, GOLD if msgt > 0 else DIM, null, -1)
func dial(v: float, top: float, tag: String) -> void:
	var c := Vector2(VS.x / 2 + (0 if touching else 290), VS.y - 60); var R := 60.0; draw_circle(c, R + 6, Color(.09, .11, .13, .92), true, -1, true); draw_arc(c, R + 6, 0, TAU, 72, EDGE, 2.0, true); var a0 := PI * .78; var sp := PI * 1.44; draw_arc(c, R - 6, a0, a0 + sp, 60, Color(.3, .34, .37), 8, true); var k := clampf(v / top, 0, 1); if k > .01: draw_arc(c, R - 6, a0, a0 + sp * k, 60, GREEN if k < .85 else RED, 8, true)
	txt("%d" % roundi(v * 3.6), c - Vector2(0, 8), 36, INK, f7); txt("km/h", c + Vector2(0, 19), 15, DIM); if tag != "": txt(tag, c + Vector2(0, 40), 17, GOLD, f7)
func swatch(c: Color, o: Vector2) -> void: draw_circle(o, 34, c.linear_to_srgb(), true, -1, true); draw_arc(o, 34, 0, TAU, 48, Color(INK, .5), 2.0, true)
func draw_fuel(v: Vehicle) -> void: # an upright bar beside the dial
	var k: float = v.fuel / v.s.tank; var r := Rect2(VS.x / 2 + (0 if touching else 290) + 76, VS.y - 118, 12, 84); var bad := k < .15; draw_rect(r.grow(4), Color(.09, .11, .13, .92)); draw_rect(r, Color(.3, .34, .37)); draw_rect(Rect2(r.position.x, r.end.y - 84 * k, 12, 84 * k), RED if bad else GREEN)
	if not bad or fposmod(main.time, 1.0) < .65: Icons.draw(self, "fuel", Vector2(r.get_center().x, r.end.y + 17), 20, RED if bad else INK, 1.8)
func draw_drive(h: Array) -> void:
	var v: Vehicle = main.veh; var f: Farm = main.farm; var lit := {header = f.down, thresh = f.thresh, pipe = f.out, hitch = v.towing != null, light = main.lamps, cruise = main.cruise > 0.0, tip = f.tipping, gear = f.gear != "", lower = f.low, music = main.ranch.S.radio > 0}
	if touching: for n: String in ["header", "thresh", "pipe", "hitch", "tip", "gear", "lower", "seed", "light", "cruise", "horn", "music", "exit"]: if B.has(n): tile(n, B[n], n in h, lit.get(n, false))
	dial(absf(v.speed), v.s.top * 1.05, "R" if v.speed < -.3 else str(v.gear + 1)); draw_fuel(v); if v == main.combine: var on: bool = f.cutting > .3; var c := Vector2(VS.x / 2 + (-190 if touching else 290), VS.y - (36 if touching else 156)); plate(Rect2(c - Vector2(104, 18), Vector2(208, 36))); draw_circle(c - Vector2(84, 0), 6, GREEN if on else DIM, true, -1, true); txt("Cutting" if on else "Tank full" if f.tank >= f.TANK else "Not cutting", c + Vector2(8, 0), 18)
	if B.has("lever"):
		var r: Rect2 = B.lever; plate(r); var c := r.get_center(); txt("Forward", Vector2(c.x, r.position.y + 19), 16, DIM); txt("Reverse", Vector2(c.x, r.end.y - 32), 16, DIM); txt("Brake", Vector2(c.x, r.end.y - 15), 16, DIM)
		for i in 13: var y := c.y - 114 + i * 19.0; var l := 11.0 if i % 3 == 0 else 7.0; draw_line(Vector2(c.x - 25, y), Vector2(c.x - 25 + l, y), Color(INK, .4), 2); draw_line(Vector2(c.x + 25 - l, y), Vector2(c.x + 25, y), Color(INK, .4), 2)
		draw_line(Vector2(c.x, c.y - 116), Vector2(c.x, c.y + 116), Color(.04, .05, .06), 9); draw_line(c, c - Vector2(0, lever * 112), GREEN if lever > 0 else RED, 5); var k := Rect2(c.x - 34, c.y - lever * 112 - 15, 68, 30); var s := StyleBoxFlat.new(); s.bg_color = Color(.80, .83, .85); s.set_corner_radius_all(7); s.border_color = Color(.36, .40, .43); s.border_width_bottom = 5; s.shadow_color = Color(0, 0, 0, .4); s.shadow_size = 4; draw_style_box(s, k); for i in 3: draw_line(Vector2(k.position.x + 12, k.position.y + 8 + i * 5), Vector2(k.end.x - 12, k.position.y + 8 + i * 5), Color(.45, .5, .53), 1.6)
	if B.has("wheel"):
		var c: Vector2 = B.wheel.get_center(); var R := 112.0; draw_arc(c, R, 0, TAU, 96, Color(.07, .08, .09, .96), 25, true); draw_arc(c, R + 7, 0, TAU, 96, Color(.30, .33, .35, .9), 3, true); draw_arc(c, R - 8, 0, TAU, 96, Color(.20, .22, .24, .9), 2, true)
		for a: float in [0.0, PI, PI / 2]:
			var d := Vector2.RIGHT.rotated(a + wheel); var s := d.orthogonal(); draw_colored_polygon(PackedVector2Array([c + d * 26 + s * 25, c + d * 102 + s * 12, c + d * 102 - s * 12, c + d * 26 - s * 25]), Color(.12, .13, .15, .97)); draw_colored_polygon(PackedVector2Array([c + d * 52 + s * 11, c + d * 96 + s * 7, c + d * 96 - s * 7, c + d * 52 - s * 11]), Color(.58, .61, .63, .95))
		draw_circle(c, 40, Color(.10, .11, .12, .98), true, -1, true); draw_arc(c, 30, 0, TAU, 48, Color(.42, .46, .48), 2.2, true); draw_arc(c, R, wheel - PI / 2 - .10, wheel - PI / 2 + .10, 8, GOLD, 25)
	for n: String in ["left", "right"]:
		if B.has(n): var r: Rect2 = B[n]; plate(r, false, SLATE.lightened(.2) if n in h else SLATE); var c := r.get_center(); var s := -1.0 if n == "left" else 1.0; draw_colored_polygon(PackedVector2Array([c + Vector2(s * 26, 0), c + Vector2(-s * 17, -26), c + Vector2(-s * 17, 26)]), INK)
func draw_set_pc() -> void:
	draw_rect(Rect2(Vector2.ZERO, VS), Color(0, 0, 0, .5)); var c := Vector2(VS.x / 2 - 260, VS.y / 2 - 40); plate(Rect2(c.x - 36, c.y - 206, 592, 526), false, Color(.12, .15, .17, .97)); txt("Settings", Vector2(c.x, c.y - 166), 28, INK, f7, -1); Icons.draw(self, "close", B.close.get_center(), 24, INK, 2.6); txt("Graphics", Vector2(c.x, c.y - 96), 18, DIM, null, -1); txt("%sdrawing at %d%%" % [stat + ", " if stat != "" else "", roundi(main.res * 100)], Vector2(c.x + 516, c.y - 96), 18, GOLD, null, 1)
	for i in 6: plate(B["tier%d" % i], main.auto if i == 5 else (main.tier == i and not main.auto)); txt((main.LEVELS + ["Auto"])[i], B["tier%d" % i].get_center(), 17, Color(INK, .45) if main.lite and i in [3, 4] else INK)
	if main.auto: txt("Auto chose %s" % main.LEVELS[main.tier], Vector2(c.x + 86, c.y - 96), 16, DIM, null, -1)
	txt("Browser version" if main.web else "Renderer. Changing it reopens the game", Vector2(c.x, c.y + 2), 18, DIM, null, -1)
	if main.web: txt("Your ranch is saved in this browser only", B.rend0.position + Vector2(0, 25), 20, INK, null, -1)
	for i in 2:
		if not main.web: plate(B["rend%d" % i], main.lite == (i == 0)); txt(["Fast (Intel)", "Full (M1 and up)"][i], B["rend%d" % i].get_center(), 21)
		plate(B["win%d" % i], full == (i == 1)); txt(["Window", "Fullscreen"][i], B["win%d" % i].get_center(), 21); plate(B["sens%d" % i]); txt(["-", "+"][i], B["sens%d" % i].get_center(), 28, INK, f7)
	txt("Display", Vector2(c.x, c.y + 98), 18, DIM, null, -1); plate(B.quit); txt("Save" if main.web else "Save and quit", B.quit.get_center(), 21); txt("Mouse %d%%" % roundi(sens * 100), Vector2(c.x + 318, c.y + 213), 17, DIM, null, 1)
	if B.has("speed"): plate(B.speed); txt("Run the speed test, under a minute", B.speed.get_center(), 21)
func draw_set() -> void:
	if not touching: draw_set_pc(); return
	draw_rect(Rect2(Vector2.ZERO, VS), Color(0, 0, 0, .45)); var c := VS / 2; plate(Rect2(c.x - 296, c.y - 190, 592, 336), false, Color(.12, .15, .17, .97)); txt("Settings", Vector2(c.x - 262, c.y - 150), 28, INK, f7, -1); Icons.draw(self, "close", B.close.get_center(), 24, INK, 2.6); txt("Graphics", Vector2(c.x - 260, c.y - 96), 19, DIM, null, -1); txt(stat, Vector2(c.x + 256, c.y - 96), 19, GOLD, null, 1)
	for i in 3: plate(B["tier%d" % i], main.tier == i); txt(["Low", "Medium", "High"][i], B["tier%d" % i].get_center(), 21)
	txt("Steering", Vector2(c.x - 260, c.y + 24), 19, DIM, null, -1); for i in 2: plate(B["steer%d" % i], arrows == (i == 1)); txt(["Steering wheel", "Arrow buttons"][i], B["steer%d" % i].get_center(), 21)
func draw_book() -> void: # the day at a glance; click a line to mark it on the map
	draw_rect(Rect2(Vector2.ZERO, VS), Color(0, 0, 0, .5)); var k: Ranch = main.ranch; var x := VS.x / 2 - 470; plate(Rect2(x - 26, 18, 992, VS.y - 36), false, Color(.12, .15, .17, .97)); txt("Ranch book", Vector2(x, 58), 30, INK, f7, -1); txt("Day %d, %s. %s" % [k.S.day, k.clock(k.S.hour), k.forecast()], Vector2(x + 190, 60), 20, GOLD, null, -1); Icons.draw(self, "close", B.close.get_center(), 24, INK, 2.6)
	for i in rows.size():
		var r: Rect2 = B["pin%d" % i]; var q: Dictionary = rows[i]; var y := r.get_center().y; plate(r, false, Color(.30, .22, .08, .9) if q.hot else Color(.16, .195, .22, .9)); txt(q.when, Vector2(x + 16, y), 17, DIM, null, -1); txt(q.name, Vector2(x + 200, y), 20, INK, f7, -1); txt(q.state, Vector2(x + 480, y), 19, GOLD if q.hot else INK, null, -1); txt("Mark", Vector2(r.end.x - 16, y), 16, DIM, null, 1)
	var more: bool = k.S.chapter < Ranch.STORY.size() - 1; txt(("Working for Wade: %s" % Ranch.STORY[maxi(1, k.S.chapter)][0]) if k.S.job else ("Wade pays $200 a job, if you want one" if more and k.S.free else ""), Vector2(x, VS.y - 61), 19, INK, null, -1)
	plate(B.style); txt("Play the story" if k.S.free else "Play open ranch", B.style.get_center(), 20); if k.S.free and more: plate(B.job, k.S.job > 0); txt("Drop the job" if k.S.job else "Ask for a job", B.job.get_center(), 20)
func iso(k: String) -> Array: # a small drawing of a plank piece, made from its own boards
	if plan.has(k): return plan[k]
	var b := Basis(Vector3.RIGHT, .42) * Basis(Vector3.UP, 2.5 if k == "roof" else -.62); var l := []; var box_ := Rect2(); var first := true; var g := RandomNumberGenerator.new(); g.seed = 5
	for q: Array in main.ranch.W.shape(k):
		var bb: Basis = q[2] if q.size() > 2 else Basis(); var h: Vector3 = q[0] * .5; var sh := g.randf_range(.86, 1.06)
		for f: Array in [[Vector3(0, h.y, 0), Vector3(h.x, 0, 0), Vector3(0, 0, h.z), 1.0], [Vector3(0, 0, h.z), Vector3(h.x, 0, 0), Vector3(0, h.y, 0), .80], [Vector3(h.x, 0, 0), Vector3(0, h.y, 0), Vector3(0, 0, h.z), .60], [Vector3(-h.x, 0, 0), Vector3(0, h.y, 0), Vector3(0, 0, h.z), .60]]:
			var c: Vector3 = b * (q[1] + bb * f[0]); if (b * (bb * f[0])).z < 0: continue
			var p := PackedVector2Array(); for e: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]: var v: Vector3 = b * (q[1] + bb * (f[0] + f[1] * e[0] + f[2] * e[1])); var o := Vector2(v.x, -v.y); p.append(o); box_ = Rect2(o, Vector2.ZERO) if first else box_.expand(o); first = false
			l.append([p, Color(.80, .62, .42) * (f[3] * sh), c.z])
	l.sort_custom(func(a: Array, z: Array) -> bool: return a[2] < z[2]); plan[k] = [l, box_]; return plan[k]
func draw_speed() -> void:
	var c := Vector2(VS.x / 2 - 360, VS.y / 2 - 200)
	if Speed.on: plate(Rect2(VS.x / 2 - 230, 24, 460, 74), false, Color(.12, .15, .17, .94)); txt("Speed test: %s" % Speed.note, Vector2(VS.x / 2, 50), 22, INK, f7); txt("Leave the mouse alone for a moment", Vector2(VS.x / 2, 78), 17, DIM); return
	draw_rect(Rect2(Vector2.ZERO, VS), Color(0, 0, 0, .5)); plate(Rect2(c.x - 30, c.y - 50, 780, 480), false, Color(.12, .15, .17, .97)); txt("Speed test", c, 28, INK, f7, -1); Icons.draw(self, "close", B.close.get_center(), 24, INK, 2.6); var y := 48.0
	for i in 4: txt(["Frames a second", "Slowest", "Graphics ms", "Physics ms"][i], Vector2(c.x + 330 + i * 130, c.y + y), 15, DIM, null, 1)
	for r: Array in Speed.out: y += 40; txt(r[0], Vector2(c.x, c.y + y), 20, INK, null, -1); for i in 4: txt(("%d" if i < 2 else "%.1f") % r[i + 1], Vector2(c.x + 330 + i * 130, c.y + y), 20, GOLD if i == 0 else INK, null, 1)
	txt("Copied. Paste it into the chat.", Vector2(c.x, c.y + 384), 19, DIM, null, -1)
func draw_plans() -> void: # the building book: plank pieces on the left, the ranch's own buildings on the right
	draw_rect(Rect2(Vector2.ZERO, VS), Color(0, 0, 0, .5)); var o := Vector2(VS.x / 2 - 600, VS.y / 2 - 340); plate(Rect2(o, Vector2(1200, 680)), false, Color(.12, .15, .17, .97)); txt("Building book", o + Vector2(30, 40), 30, INK, f7, -1); txt("$%s" % commas(int(main.ranch.S.money)), o + Vector2(1116, 40), 26, GREEN, f7, 1); Icons.draw(self, "close", B.close.get_center(), 24, INK, 2.6); var bp: Vector2 = get_local_mouse_position()
	txt("Plank pieces. Free to mark out", o + Vector2(30, 92), 18, DIM, null, -1); txt("Ranch buildings. Hardware is paid now, planks are nailed on", o + Vector2(624, 92), 18, DIM, null, -1)
	for k: String in Wood.PIECE:
		var r: Rect2 = B["plan:" + k]; var on := r.has_point(bp); plate(r, false, Color(.24, .31, .30, 1) if on else Color(.17, .21, .235, 1)); var d := iso(k); var bx: Rect2 = d[1]; var z := minf((r.size.x - 34) / bx.size.x, 92.0 / bx.size.y); draw_set_transform(Vector2(r.get_center().x, r.position.y + 60) - bx.get_center() * z, 0, Vector2(z, z))
		for f: Array in d[0]: draw_colored_polygon(f[0], Color(f[1], 1))
		draw_set_transform(Vector2.ZERO); txt(Wood.PIECE[k].name, Vector2(r.get_center().x, r.end.y - 42), 20, INK, f7); txt("%d planks" % Wood.PIECE[k].n, Vector2(r.get_center().x, r.end.y - 19), 16, GOLD)
	for j in Ranch.BUILD.size():
		var r: Rect2 = B["site:%d" % j]; var b: Array = Ranch.BUILD[j]; plate(r, false, Color(.24, .31, .30, 1) if r.has_point(bp) else Color(.17, .21, .235, 1)); picture(b[0], Rect2(r.position + Vector2(10, 11), Vector2(76, 76))); txt(b[1], r.position + Vector2(98, 28), 20, INK, f7, -1); txt(main.ranch.usd(b[2]), r.position + Vector2(98, 54), 18, INK if main.ranch.S.money >= b[2] else RED, null, -1); if Wood.FRAME.has(b[0]): txt("+ %d planks" % Wood.FRAME[b[0]], r.position + Vector2(98, 76), 16, GOLD, null, -1)
func draw_ring() -> void: # hold Tab, move the mouse toward a tool, let go
	var l := ring_list(); var c := VS / 2; var on := ring_at(); var n := l.size(); draw_circle(c, 172, Color(.07, .09, .105, .82), true, -1, true); draw_arc(c, 172, 0, TAU, 96, Color(INK, .35), 2, true)
	for i in n:
		var a := i * TAU / n - PI / 2; var h := TAU / n * .5 - .03; var cur: bool = l[i] == ("Rifle" if main.ranch.rifle else Wood.TOOLS[main.ranch.W.tool]); draw_arc(c, 124, a - h, a + h, 24, Color(.35, .56, .30, .95) if i == on else (Color(.30, .36, .38, .95) if cur else Color(.17, .21, .235, .95)), 84, true); var wd: PackedStringArray = (l[i] as String).split(" "); for j in wd.size(): txt(wd[j].capitalize() if j == 0 else wd[j], c + Vector2.RIGHT.rotated(a) * 122 + Vector2(0, (j - (wd.size() - 1) * .5) * 21), 19, INK, f7)
	draw_circle(c, 62, Color(.09, .11, .125, 1), true, -1, true); txt(l[on] if on >= 0 else "Tools", c, 19, GOLD if on >= 0 else DIM, f7); if on >= 0: draw_circle(c + ringv.normalized() * 72, 5, GOLD, true, -1, true)
func draw_needs() -> void: # name, health, food and water over the animal in front of you
	var q: Dictionary = main.ranch.looked(); if q.is_empty(): return
	var n: Dictionary = main.ranch.needs(q); if n.is_empty(): return
	var cam: Camera3D = main.cam; var w: Vector3 = q.r.global_position + Vector3(0, {"cow": 1.75, "pig": 1.05, "hen": .62, "rooster": .72, "sheep": 1.2, "goat": 1.25, "bull": 1.95, "boar": 1.15, "ram": 1.35, "billy": 1.4}.get(q.get("kind", "cow"), 1.2), 0); if cam.is_position_behind(w): return
	var s := cam.unproject_position(w); s = Vector2(clampf(s.x, 230, VS.x - 230), clampf(s.y, 190, VS.y * .56)); var t: String = n.name + (",  " + n.note if n.note != "" else ""); var tw := f7.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; draw_string_outline(f7, s + Vector2(-tw / 2, -10), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, .6)); draw_string(f7, s + Vector2(-tw / 2, -10), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GOLD if "ready" in n.note else INK)
	for i in 3: var v: float = clampf([main.ranch.hp(q), n.food, n.water][i], 0, 1); var r := Rect2(s.x - 94 + i * 64, s.y, 60, 7); draw_rect(r.grow(1.5), Color(0, 0, 0, .55)); draw_rect(Rect2(r.position, Vector2(60 * v, 7)), RED if v < .25 else [Color(.96, .62, .56), Color(.42, .80, .30), Color(.30, .66, .95)][i])
func draw_map() -> void:
	draw_rect(Rect2(Vector2.ZERO, VS), Color(.07, .10, .10, .97)); var s := VS.y - 60; var r := Rect2(40, 30, minf(s, VS.x - 420), s); txt("Map", Vector2(VS.x - 330, 52), 30, INK, f7, -1); Icons.draw(self, "close", B.close.get_center(), 26, INK, 2.6); var src := Rect2(100, 180, 1500, 1500); draw_texture_rect_region(bigmap, r, src); draw_rect(r, EDGE, false, 2); var P := func(x: float, z: float) -> Vector2: return r.position + (Vector2((x + 512) * 2, (z + 512) * 2) - src.position) / src.size * r.size
	var q: Array = main.path(); var l := PackedVector2Array(); for p: Vector2 in q: l.append(P.call(p.x, p.y))
	if l.size() > 1: draw_polyline(l, GREEN, 5, true)
	for n: String in main.PLACES: var p: Vector3 = main.PLACES[n]; var c: Vector2 = P.call(p.x, p.z); draw_circle(c, 7, GOLD, true, -1, true); txt(n, c + Vector2(0, -19), 18, INK, f7)
	for v: Vehicle in main.fleet: draw_circle(P.call(v.position.x, v.position.z), 6, ORANGE, true, -1, true)
	var me: Vector3 = main.focus(); arrow(self, P.call(me.x, me.z), PI - main.heading(), 13)
	for n: String in main.PLACES: var b: Rect2 = B["go:" + n]; plate(b); txt(n, b.position + Vector2(18, 27), 21, INK, null, -1); txt("Travel", Vector2(b.end.x - 18, b.position.y + 27), 19, GOLD, null, 1)
func arrow(c: CanvasItem, p: Vector2, a: float, s: float) -> void:
	var f := func(v: Vector2) -> Vector2: return p + v.rotated(a) * s
	c.draw_colored_polygon(PackedVector2Array([f.call(Vector2(0, -1.25)), f.call(Vector2(.85, 1)), f.call(Vector2(0, .5)), f.call(Vector2(-.85, 1))]), Color.WHITE)
func marks() -> void: # drawn above the map picture: route, machines, and the pin over the target in the world
	if panel != "" or not main.ranch.started or main.ranch.aim: return
	var c := Vector2(108, 104); var p: Vector3 = main.focus(); var t = PI - main.heading(); var span := 95.0 if main.mode == "walk" else 150.0; var M := func(x: float, z: float) -> Vector2: return ((Vector2(x - p.x, z - p.z)).rotated(-t) / span * 88.0)
	var q: Array = main.path(); for i in q.size() - 1:
		var a: Vector2 = M.call(q[i].x, q[i].y); var b: Vector2 = M.call(q[i + 1].x, q[i + 1].y); var s := Geometry2D.segment_intersects_circle(a, b, Vector2.ZERO, 80); var out := a.length() > 80; if out and b.length() > 80 and s < 0: continue
		if out and s >= 0: a = a.lerp(b, s)
		if b.length() > 80: var s2 := Geometry2D.segment_intersects_circle(b, a, Vector2.ZERO, 80); if s2 >= 0: b = b.lerp(a, s2)
		over.draw_line(c + a, c + b, GREEN, 4.5, true)
	for q2: Dictionary in main.ranch.coyotes + main.ranch.cows.filter(func(k: Dictionary) -> bool: return k.stray): var o: Vector2 = M.call(q2.r.position.x, q2.r.position.z); if o.length() < 80: over.draw_circle(c + o, 5, INK if q2.has("stray") else RED, true, -1, true)
	for v: Vehicle in main.fleet: var o: Vector2 = M.call(v.position.x, v.position.z); if o.length() < 78 and v != main.veh: over.draw_circle(c + o, 5, ORANGE, true, -1, true)
	var hp: Vector2 = M.call(main.horse.position.x, main.horse.position.z); if hp.length() < 78 and main.mode != "ride": over.draw_circle(c + hp, 4.5, Color(.55, .32, .16), true, -1, true)
	arrow(over, c, 0, 11); var g: Dictionary = main.goal(); if g.dist < 6: return
	var gm: Vector2 = M.call(g.at.x, g.at.z); if gm.length() > 80: gm = gm.normalized() * 80
	pin(c + gm, .62); var w: Vector3 = g.at + Vector3(0, 3.4, 0); var cam: Camera3D = main.cam; if cam.is_position_behind(w) or g.dist < 14: return
	var s: Vector2 = cam.unproject_position(w); if s.x < 230 or s.x > VS.x - 330 or s.y < 160 or s.y > VS.y - 200: return
	pin(s, 1.0); var tx := "%d m" % int(g.dist); var tw := f7.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x; over.draw_string_outline(f7, s + Vector2(-tw / 2, 24), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 6, Color(0, 0, 0, .55)); over.draw_string(f7, s + Vector2(-tw / 2, 24), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GOLD); tw = f6.get_string_size(g.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; over.draw_string_outline(f6, s + Vector2(-tw / 2, 44), g.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, .55)); over.draw_string(f6, s + Vector2(-tw / 2, 44), g.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
func pin(p: Vector2, k: float) -> void:
	var o := p - Vector2(0, 26) * k; var pts := PackedVector2Array()
	for i in 19: var a := PI * .84 + i / 18.0 * PI * 1.32; pts.append(o + Vector2(cos(a), sin(a)) * 13 * k)
	pts.append(p); over.draw_colored_polygon(pts, Color(.96, .68, .16)); over.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(.42, .24, .03, .9), 1.6, true); over.draw_circle(o, 5.2 * k, Color.WHITE, true, -1, true)
func commas(n: int) -> String:
	var s := str(absi(n)); var o := ""
	while s.length() > 3: o = "," + s.right(3) + o; s = s.left(-3)
	return ("-" if n < 0 else "") + s + o
