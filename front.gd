class_name Front extends RefCounted
## What you see before you play: a slow film of the living ranch at sunrise, and the menu on top of it.
const LONG := 11.0; const DIP := 1.1 # seconds a shot lasts, and how long it takes to fade
const SHOTS := [ # camera from and to, what it looks at from and to (x, height above the ground, z), lens, hour
	[Vector3(23, 1.6, 34.3), Vector3(27, 2.0, 29.5), Vector3(33, 3.4, -6), Vector3(35, 3.6, -6), 52.0, 6.75],
	[Vector3(33, .95, 55), Vector3(36.5, 1.1, 53.5), Vector3(70, 1.7, 46), Vector3(70, 1.7, 44), 40.0, 6.65],
	[Vector3(-7, 1.5, 15), Vector3(-10, 1.7, 11.5), Vector3(-35, 3.0, -14), Vector3(-36, 3.0, -14), 52.0, 6.9],
	[Vector3(-82, 1.6, 20), Vector3(-85, 2.1, 23), Vector3(-108, 1.8, 84), Vector3(-109, 1.8, 84), 50.0, 6.8],
	[Vector3(58, 1.9, 246), Vector3(62, 2.4, 251), Vector3(62, 6.0, 330), Vector3(63, 6.2, 330), 54.0, 7.1],
	[Vector3(-58, 30, 104), Vector3(-44, 26, 96), Vector3(14, 2, -6), Vector3(14, 2, -6), 46.0, 6.85]]
const KEYS := [["W A S D", "Walk, ride and steer"], ["Shift", "Run"], ["Mouse", "Look around"], ["E", "Do what the button says, hold if it fills"], ["Space", "Jump, climb a fence"], ["Ctrl", "Crouch"], ["1 to 5", "Tools"], ["Hold Tab", "Pick a tool from the ring"], ["T", "Building book"], ["J", "Ranch book, what needs doing"], ["M", "Map"], ["B", "Market"], ["C", "Change the view"], ["F", "Torch, or lights when driving"], ["Esc", "Settings, save and quit"], ["F11", "Full screen or window"]]
var main: Node3D; var hud: Control; var at := 0.0; var shot := -1; var kept := {}; var sel := 0; var items: Array = []; var ask := ""; var keys := false; var mouse := Vector2.ZERO; var since := 0.0; var misty := false; var warm := 4; var still: Array = []; var badge: Texture2D
func _init(m: Node3D, h: Control) -> void: main = m; hud = h; badge = m.t("badge.png")
# ---- the film
func flat() -> bool: return main.web or main.args.has("flat") # the browser shows finished pictures: sharp on every computer, and no load on the graphics card
func film(dt: float) -> void:
	at += dt; since += dt; var S: Dictionary = main.ranch.S
	if flat():
		if warm < 0: return
		warm -= 1; var d := Vector3(main.ranch.wade.position.x - main.hero.position.x, 0, main.ranch.wade.position.z - main.hero.position.z).normalized(); main.cam.global_position = main.hero.global_position - d * 3.6 + Vector3(0, 1.9, 0); main.cam.look_at(main.cam.global_position + d + Vector3(0, -.06, 0)); main.man.visible = true # drawn once out of sight from where play begins, so that the first step does not stall
		if warm < 0: main.get_tree().root.disable_3d = true
		since = 0.0; return
	if kept.is_empty(): kept = {hour = S.hour, storm = S.storm}; S.storm = 0.0 # the film has its own morning; begin() gives the clock back
	var n := int(at / LONG) % SHOTS.size(); var q: Array = SHOTS[n]; var k := fmod(at, LONG) / LONG
	if n != shot: shot = n; S.hour = q[5]; main.ranch.lit = -9.0
	if main.env.volumetric_fog_enabled: main.env.volumetric_fog_enabled = false; misty = true; main.ranch.lit = -9.0 # against a low sun the full mist turns trees and barn into flat bright shapes; it comes back with the game
	var spot := func(v: Vector3) -> Vector3: return Vector3(v.x, main.height(v.x, v.z) + v.y, v.z)
	var eye: Vector3 = spot.call(q[0]).lerp(spot.call(q[1]), k); var to: Vector3 = spot.call(q[2]).lerp(spot.call(q[3]), k); main.cam.global_position = eye; main.cam.look_at(to); main.cam.fov = q[4]; main.man.visible = false
	if main.spinning: main.spinning.rotation.z += dt * 1.1
func dark() -> float: # how far the picture is faded down just now
	var t := fmod(at, LONG); return clampf(maxf(1.0 - t / DIP, 1.0 - (LONG - t) / DIP), 0, 1)
func leave() -> void:
	if flat(): main.get_tree().root.disable_3d = false
	if kept.is_empty(): return
	if misty: main.env.volumetric_fog_enabled = main.tier > 0; misty = false
	main.ranch.S.hour = kept.hour; main.ranch.S.storm = kept.storm; main.ranch.lit = -9.0; kept = {}; shot = -1
# ---- the menu
func old() -> bool: return main.ranch.S.chapter > 0 or main.ranch.S.day > 1 or main.ranch.S.tut > -2
func layout(B: Dictionary, s: Vector2) -> void:
	items = []
	if keys: B["back"] = Rect2(s.x / 2 - 380 + 700, s.y / 2 - 292, 54, 50); return
	if ask != "": items = [["back", "Keep my ranch"], [ask, "Erase it and start"]]
	elif old(): items = [["begin", "Continue"], ["fresh", "New ranch"]]
	else: items = [["begin", "New ranch"]]
	if ask == "":
		if not hud.touching: items.append(["controls", "Controls"])
		items.append(["set", "Settings"])
		if not main.web and not hud.touching: items.append(["leave", "Quit"])
	var h := 52.0 if not hud.touching else 62.0; var y := s.y - 44 - items.size() * h; sel = clampi(sel, 0, items.size() - 1)
	for i in items.size(): B[items[i][0]] = Rect2(52, y + i * h, 330, h)
func tap(n: String) -> bool: # true when the menu dealt with it
	match n:
		"controls": keys = true
		"back": keys = false; ask = ""; sel = 0
		"leave": main.get_tree().quit()
		"fresh":
			if not old() or ask == n: return false
			ask = n; sel = 0
		_: return false
	return true
func key(c: int) -> void:
	if hud.panel == "set":
		if c == KEY_ESCAPE: hud.panel = ""
		return
	match c:
		KEY_UP, KEY_W: sel = posmod(sel - 1, maxi(1, items.size()))
		KEY_DOWN, KEY_S: sel = posmod(sel + 1, maxi(1, items.size()))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E: hud.tap(items[sel][0] if sel < items.size() else "back")
		KEY_ESCAPE: tap("back")
func point(p: Vector2) -> void: # the mouse chooses only while it moves, so the arrow keys keep their choice
	if p.distance_to(mouse) < 1.0: return
	mouse = p
	for i in items.size(): if hud.B.has(items[i][0]) and hud.B[items[i][0]].has_point(p): sel = i
func about(n: String) -> String:
	var S: Dictionary = main.ranch.S
	match n:
		"begin":
			if not old(): return "A short lesson from Wade, then it is all yours"
			return ("Day %d, $%s" % [S.day, hud.commas(int(S.money))]) if S.free else "Day %d, chapter %d: %s, $%s" % [S.day, S.chapter + 1, Ranch.STORY[S.chapter][0], hud.commas(int(S.money))]
		"fresh": return "Start again from the first morning" if ask == "" else "This cannot be undone"
		"controls": return "Every key on one page"
		"set": return "Graphics, screen and mouse"
		"back": return "Back to the menu"
	return ""
func draw() -> void:
	var s: Vector2 = hud.VS; var ink: Color = hud.INK; var d := Color(.035, .03, .025)
	if flat(): pictures(s)
	else: hud.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, dark()))
	for i in 8: # darker to the left, easing out so no edge shows
		var x0 := s.x * .66 * i / 8.0; var x1 := s.x * .66 * (i + 1) / 8.0; var a0 := .76 * pow(1.0 - i / 8.0, 2.0); var a1 := .76 * pow(1.0 - (i + 1) / 8.0, 2.0); hud.draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, s.y), Vector2(x0, s.y)]), PackedColorArray([Color(d, a0), Color(d, a1), Color(d, a1), Color(d, a0)]))
	hud.draw_polygon(PackedVector2Array([Vector2(0, s.y - 130), Vector2(s.x, s.y - 130), s, Vector2(0, s.y)]), PackedColorArray([Color(d, 0), Color(d, 0), Color(d, .5), Color(d, .5)]))
	var a := clampf(since / 1.4, 0, 1); var b := 132.0; hud.draw_texture_rect(badge, Rect2(52, 34, b, b), false, Color(1, 1, 1, a))
	hud.txt("Version " + str(ProjectSettings.get_setting("application/config/version", "")), Vector2(s.x - 28, s.y - 30), 16, Color(ink, .6), null, 1)
	if keys: page(s, ink); return
	if ask != "": var y: float = hud.B[items[0][0]].position.y; hud.txt("Start again?", Vector2(64, y - 92), 40, ink, hud.f7, -1); hud.txt("Your ranch on day %d, with $%s, will be erased." % [main.ranch.S.day, hud.commas(int(main.ranch.S.money))], Vector2(66, y - 44), 21, Color(ink, .9), null, -1)
	for i in items.size():
		var r: Rect2 = hud.B[items[i][0]]; var on := i == sel; var c := Vector2(66, r.get_center().y)
		if on: hud.draw_polygon(PackedVector2Array([r.position, r.position + Vector2(460, 0), r.position + Vector2(460, r.size.y), r.position + Vector2(0, r.size.y)]), PackedColorArray([Color(d, .62), Color(d, 0), Color(d, 0), Color(d, .62)])); hud.draw_rect(Rect2(r.position + Vector2(0, 7), Vector2(5, r.size.y - 14)), hud.GOLD); c.x += 10
		hud.txt(items[i][1], c, 34, (ink if on else Color(ink, .74)), hud.f7, -1)
		if on: hud.txt(about(items[i][0]), Vector2(c.x + hud.f7.get_string_size(items[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 22, c.y + 3), 20, Color(ink, .86), null, -1)
func pictures(s: Vector2) -> void: # one after another, each drawn slowly nearer
	if still.is_empty(): for i in 3: still.append(main.t("menu%d.jpg" % i))
	var n := still.size(); var i := int(since / 13.0); var k := fmod(since, 13.0)
	hud.draw_rect(Rect2(Vector2.ZERO, s), Color(.078, .066, .055))
	for z: Array in [[i, 1.0, k + 2.0], [i + 1, clampf((k - 11.0) / 2.0, 0, 1), k - 11.0]]:
		if z[1] <= 0: continue
		var t: Texture2D = still[z[0] % n]; var g: float = maxf(s.x / t.get_width(), s.y / t.get_height()) * (1.0 + .004 * z[2]); var q: Vector2 = t.get_size() * g; hud.draw_texture_rect(t, Rect2((s - q) * Vector2(.5, .62), q), false, Color(1, 1, 1, z[1] * (clampf(since / .8, 0, 1) if i == 0 and z[0] == 0 else 1.0)))
func page(s: Vector2, ink: Color) -> void:
	var o := Vector2(s.x / 2 - 380, s.y / 2 - 306); hud.plate(Rect2(o, Vector2(768, 612)), false, Color(.12, .15, .17, .97)); hud.txt("Controls", o + Vector2(34, 42), 30, ink, hud.f7, -1); Icons.draw(hud, "close", hud.B.back.get_center(), 24, ink, 2.6)
	for i in KEYS.size():
		var y := o.y + 92 + i * 31.0; var k: String = KEYS[i][0]
		if main.web and k == "F11": continue
		if main.web and k == "Ctrl": k = "Z"
		hud.txt(k, Vector2(o.x + 34, y), 20, hud.GOLD, hud.f7, -1); hud.txt(KEYS[i][1], Vector2(o.x + 210, y), 20, ink, null, -1)
