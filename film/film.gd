extends "res://test.gd"
## Films the launch video: every clip becomes a list of pictures in <out>/<clip>/. Run by .github/workflows/film.yml on a Mac.
## godot --path . --fixed-fps 30 --disable-vsync --audio-driver Dummy -- shot=film film=$PWD/film/film.gd out=/tmp/film [only=dawn,herd] [every=15] [size=480x270]
const LIST := ["dawn", "walk", "air", "herd", "wheat", "feed", "milk", "pour", "hens", "piglets", "goats", "fell", "saw", "build", "harvest", "harvest2", "till", "sun", "drive", "store", "board", "cafe", "garden", "quad", "gallop", "stalk", "lamps", "storm", "sunset", "over", "end"]
var K: Ranch
var S: Dictionary
var W: Wood
var out := "/tmp/film"
var every := 1
var eye := Callable()
var t := 0.0
var jobs: Array[int] = []

func _ready() -> void:
	m = get_parent()
	K = m.ranch
	S = K.S
	W = K.W
	out = m.args.get("out", out)
	every = int(m.args.get("every", "1"))
	process_priority = 100 # after the game has moved everything for this frame
	var w := get_window()
	var z: PackedStringArray = (m.args.get("size", "1920x1080") as String).split("x")
	w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	w.content_scale_size = Vector2i(int(z[0]), int(z[1]))
	await get_tree().create_timer(.2).timeout
	m.apply()
	m.env.volumetric_fog_temporal_reprojection_enabled = true
	K.started = true
	K.style(true)
	K.outline = null
	m.hud.visible = false
	m.hud.touching = false
	m.time = 90.0
	calm()
	await step(60)
	var only: PackedStringArray = (m.args.get("only", "") as String).split(",", false)
	for n: String in LIST:
		if not only.is_empty() and not n in only: continue
		var t0 := Time.get_ticks_msec()
		calm()
		await call("c_" + n)
		eye = Callable()
		m.hud.who.clear()
		m.stick = Vector2.ZERO
		m.run = false
		m.gas = 0.0
		m.wheel = 0.0
		print("film ", n, " ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	print("film done")
	get_tree().quit()

func _process(_dt: float) -> void:
	if eye.is_valid(): eye.call(t)

func look(p: Vector3, a: Vector3, fov := 58.0) -> void: # a tall picture (for phones) gets a wider lens, so the sides are not simply cut off
	var z := get_window().content_scale_size
	super(p, a, fov if z.x > z.y else rad_to_deg(2 * atan(1.28 * tan(deg_to_rad(fov) / 2))))

func calm() -> void: # nobody talks and nothing happens by itself
	K.line.clear()
	K.queue.clear()
	S.storm = 0.0
	S.front = 0.0
	S.day = 2
	S.pack = 1

func pt(x: float, y: float, z: float) -> Vector3: return Vector3(x, m.height(x, z) + y, z)

func hour(h: float) -> void:
	S.hour = h
	K.lit = -9.0
	await step(3)

func away(x := 0.0, z := 90.0) -> void: # the rancher waits out of the picture
	await stand(Vector3(x, 0, z), 0.0)

func dolly(a: Vector3, b: Vector3, ta: Vector3, tb: Vector3, fov: float, sec: float) -> Callable:
	return func(x: float) -> void:
		var u := x / sec
		look(a.lerp(b, u), ta.lerp(tb, u), fov)

func beside(n: Node3D, a: Vector3, b: Vector3, ta: Vector3, tb: Vector3, fov: float, sec: float) -> Callable: # a camera that travels with something
	return func(x: float) -> void:
		var u := x / sec
		var X := n.get_global_transform_interpolated()
		var y := X.basis.get_euler().y
		var B := Basis(Vector3.UP, y)
		var p: Vector3 = X.origin + B * a.lerp(b, u)
		p.y = maxf(p.y, m.height(p.x, p.z) + .35)
		m.seat()
		m.lit(1.0 / 30)
		look(p, X.origin + B * ta.lerp(tb, u), fov)

func film(n: String, sec: float, cam: Callable, each := Callable(), warm := 5) -> void:
	RenderingServer.render_loop_enabled = true
	get_tree().root.disable_3d = false
	DirAccess.make_dir_recursive_absolute(out + "/" + n)
	t = 0.0
	eye = cam
	if not cam.is_valid():
		m.args.erase("free")
		m.snap = true
	for i in warm: await RenderingServer.frame_post_draw
	for i in int(sec * 30):
		t = i / 30.0
		if each.is_valid(): each.call(t)
		if i % every != 0: # while testing, most pictures are not drawn
			RenderingServer.render_loop_enabled = false
			await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			continue
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		var p := "%s/%s/%04d.jpg" % [out, n, i]
		jobs.append(WorkerThreadPool.add_task(func() -> void: im.save_jpg(p, .95)))
	m.args["free"] = "1"

# ---- morning
func c_dawn() -> void:
	await away()
	await hour(6.7)
	await film("dawn", 3.4, dolly(pt(330, 3.2, 62), pt(334, 4.2, 55), pt(370, -1.0, 14), pt(372, -1.6, 10), 56, 3.4), Callable(), 20)

func c_walk() -> void: # to the barn at first light
	await hour(7.0)
	await stand(Vector3(16, 0, 36), 2.35)
	m.stick = Vector2(0, -1)
	await step(50)
	await film("walk", 3.6, walkcam(3.6), Callable(), 12)

func walkcam(sec: float) -> Callable:
	return func(x: float) -> void:
		var o: Vector3 = m.hero.get_global_transform_interpolated().origin
		var f := Vector3(sin(m.face), 0, cos(m.face))
		var r := Vector3(-f.z, 0, f.x)
		var u := x / sec
		look(o - f * lerpf(3.6, 4.8, u) + r * .9 + Vector3(0, 1.45, 0), o + f * 7.0 + Vector3(0, 2.0, 0), 52)

func c_air() -> void:
	await away()
	await hour(9.0)
	await film("air", 3.0, dolly(pt(-34, 25, 108), pt(6, 20, 92), pt(58, 0, -6), pt(62, 1, -10), 50, 3.0))

func c_herd() -> void:
	await away()
	await hour(8.4)
	var c := Vector3.ZERO
	for q: Dictionary in K.cows: c += q.r.position / K.cows.size()
	var best: Rig = K.cows[0].r
	for q: Dictionary in K.cows:
		if q.r.position.distance_to(c) < best.position.distance_to(c): best = q.r
	var o := best.position
	await film("herd", 3.0, dolly(o + Vector3(-3.0, 1.35, 2.3), o + Vector3(-2.2, 1.3, 2.8), o + Vector3(.1, .95, 0), o + Vector3(0, .95, 0), 46, 3.0))

func c_wheat() -> void:
	await away()
	await hour(17.6)
	await film("wheat", 3.0, dolly(pt(-246, 1.45, 84), pt(-240, 1.6, 77), pt(-190, 2.0, 30), pt(-186, 2.0, 26), 52, 3.0))

# ---- chores
func c_feed() -> void:
	await hour(8.6)
	await stand(Vector3(31, 0, 47.5), PI / 2)
	K.lift(m.bales[-1])
	m.stick = Vector2(0, -1)
	await step(40)
	await film("feed", 2.4, facecam(m.hero, 2.4))
	m.stick = Vector2.ZERO
	if K.held: K.drop()

func facecam(n: Node3D, sec: float) -> Callable: # walks backwards in front of him
	return func(x: float) -> void:
		var o := n.get_global_transform_interpolated().origin
		var f := Vector3(sin(m.face), 0, cos(m.face))
		var r := Vector3(-f.z, 0, f.x)
		var u := x / sec
		look(o + f * lerpf(3.4, 3.0, u) + r * lerpf(2.4, 1.8, u) + Vector3(0, 1.3, 0), o + Vector3(0, 1.05, 0) + r * -.3, 46)

func c_milk() -> void: # as the player sees it, on bare ground so that grass does not hide the pail
	await hour(9.0)
	S.day = 5
	var c: Dictionary = K.cows[0]
	c.milk = 1.2
	c.r.position = K.at3(12, 12)
	c.r.rotation.y = .5
	c.go = c.r.position
	await stand(c.r.position, c.r.rotation.y + 1.57, 1.5)
	m.hud.who["t"] = "act"
	await step(40)
	await film("milk", 2.4, Callable())

func c_pour() -> void:
	await hour(9.0)
	await go(K.DAIRY, 1.4)
	S.pour = 1
	W.hand("milk")
	m.cyaw = 2.3
	m.pitch = -.2
	m.hud.who[7] = "act"
	await step(24)
	await film("pour", 1.7, Callable())
	m.hud.who.clear()
	S.pour = 0
	if K.held: W.gone(K.held)

func c_hens() -> void:
	await away()
	await hour(9.0)
	for i in 5: K.add_stock("hen")
	K.add_stock("rooster")
	await step(200)
	var l := K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "hen" or q.kind == "rooster")
	var b: Vector3 = l[0].r.position
	var most := 0
	for q: Dictionary in l:
		var n := l.filter(func(w: Dictionary) -> bool: return w.r.position.distance_to(q.r.position) < 2.5).size()
		if n > most:
			most = n
			b = q.r.position
	await film("hens", 2.2, dolly(b + Vector3(2.3, .7, 1.9), b + Vector3(1.8, .6, 2.1), b + Vector3(-.2, .25, 0), b + Vector3(-.3, .25, 0), 46, 2.2))

func herdlet(kinds: Array, x: float, z: float, y: float) -> Array:
	var l := []
	for q: Array in kinds:
		var r := K.body(q[0], q[1], q[2])
		add_child(r)
		r.position = K.at3(x + q[3], z + q[4])
		r.rotation.y = y + q[5]
		r.scale = Vector3.ONE * K.size(q[0], q[2])
		r.set_meta("v", q[6])
		l.append(r)
	return l

func trot(l: Array, dt := 1.0 / 30) -> void:
	for r: Rig in l:
		var v: float = r.get_meta("v")
		var p := r.position + Vector3(sin(r.rotation.y), 0, cos(r.rotation.y)) * v * dt
		p.y = m.height(p.x, p.z)
		r.position = p
		r.quad(v, dt, .8 if v > .1 else 1.0)

func c_piglets() -> void:
	await away()
	await hour(10.0)
	var l := herdlet([["pig", 0, 250.0, 0.0, 0.0, 0.0, .55], ["pig", 0, 32.0, -.9, -.9, .1, .62], ["pig", 1, 30.0, -.2, -1.25, -.05, .6], ["pig", 0, 28.0, .75, -.8, .12, .64], ["pig", 1, 26.0, .4, -1.8, 0.0, .66]], 83.5, -4.5, PI * .62)
	for i in 30: trot(l)
	var o: Vector3 = l[0].position
	await film("piglets", 2.2, dolly(o + Vector3(1.7, .55, -2.9), o + Vector3(2.1, .55, -2.7), o + Vector3(.2, .3, -.3), o + Vector3(.9, .3, -.6), 44, 2.2), func(_x: float) -> void: trot(l))
	for r: Rig in l: r.queue_free()

func c_goats() -> void:
	await away()
	await hour(10.0)
	K.add_stock("goat")
	K.add_stock("sheep")
	await step(100)
	var g: Vector3 = K.stock.filter(func(q: Dictionary) -> bool: return q.kind == "sheep")[0].r.position
	await film("goats", 2.0, dolly(g + Vector3(-2.9, 1.0, 2.5), g + Vector3(-2.3, .95, 2.8), g + Vector3(0, .55, 0), g + Vector3(0, .55, 0), 46, 2.0))

# ---- wood
func c_fell() -> void:
	await hour(16.4)
	var w := {}
	for q: Dictionary in m.woods:
		if q.has("body") and q.n == "oak" and q.x.origin.length() < 160:
			w = q
			break
	W.tool = 1
	await stand(Vector3(w.x.origin.x, 0, w.x.origin.z), .6, 1.7)
	var tries := 0
	while w.get("hits", 0) < 4 and tries < 40:
		m.hud.who["t"] = "act"
		await step(10)
		tries += 1
	while not w.has("cut") and tries < 80:
		m.hud.who["t"] = "act"
		await step(4)
		tries += 1
	m.hud.who.clear()
	await step(18)
	var o: Vector3 = w.x.origin
	var d := Vector3(sin(.6), 0, cos(.6))
	var r := Vector3(d.z, 0, -d.x)
	await film("fell", 2.8, dolly(o + r * 12.5 - d * 2 + Vector3(0, 1.6, 0), o + r * 11.5 + Vector3(0, 1.5, 0), o + d * 2.5 + Vector3(0, 3.4, 0), o + d * 3.5 + Vector3(0, 1.6, 0), 58, 2.8))
	W.tool = 0

func c_saw() -> void:
	await hour(16.0)
	var a := K.at3(Wood.SAW.x, Wood.SAW.z)
	W.item("log", Transform3D(Basis(), a + Vector3(-1.6, .5, 1.4)))
	await step(30)
	await stand(Vector3(a.x - 1.5, 0, a.z + 1.2), 1.9)
	K.lift(W.lot("log")[-1])
	await step(4)
	m.hud.who["t"] = "act"
	await step(22)
	await film("saw", 1.9, dolly(a + Vector3(2.1, 1.75, -1.9), a + Vector3(1.8, 1.55, -1.7), a + Vector3(0, .95, .1), a + Vector3(0, .95, 0), 48, 1.9))

func c_build() -> void: # board by board
	await away(40, 100)
	await hour(16.8)
	var s := W.site(Transform3D(Basis(Vector3.UP, .3), K.at3(-14, 66)))
	var l := []
	for q: Array in [["base", 0, 0, 0, 0], ["base", 1, 0, 0, 0], ["wall", 0, 0, 0, 1], ["window", 1, 0, 0, 1], ["wall", 0, -1, 0, 3], ["door", 1, -1, 0, 3], ["window", -1, 0, 0, 2], ["wall", 1, 0, 0, 0], ["roof", 0, 0, 1, 0], ["roof", 1, 0, 1, 0]]: l.append(W.put(s, q[0], q[1], q[2], q[3], q[4]))
	var sum := 0
	for q: Dictionary in l:
		sum += Wood.PIECE[q.k].n
		q.air.visible = false
	var each := func(x: float) -> void:
		var left := int(clampf(x / 2.0, 0, 1) * sum + .5)
		for q: Dictionary in l:
			var n := mini(left, Wood.PIECE[q.k].n)
			left -= n
			if n != q.n:
				q.n = n
				W.dress(q)
			q.air.visible = false
	var n: Node3D = s.node
	await film("build", 2.6, dolly(n.to_global(Vector3(-4.6, 1.7, 7.0)), n.to_global(Vector3(-3.2, 2.1, 7.4)), n.to_global(Vector3(1.4, 1.5, 0)), n.to_global(Vector3(1.4, 1.8, 0)), 54, 2.6), each)

# ---- field
func c_harvest() -> void:
	await hour(17.4)
	m.board(m.combine)
	m.place(m.combine, Vector3(-150, 0, 90), -PI / 2)
	m.farm.down = true
	m.farm.thresh = true
	m.farm.tank = 96.0
	m.gas = .8
	await step(360)
	m.gas = .8
	await film("harvest", 3.0, beside(m.combine, Vector3(7.8, 1.9, 11.0), Vector3(6.6, 1.7, 13.0), Vector3(0, 1.7, 2.0), Vector3(0, 1.9, 2.0), 50, 3.0), Callable(), 20)

func c_harvest2() -> void:
	if m.mode != "drive": await c_harvest_start()
	m.gas = .8
	await step(20)
	m.gas = .8
	await film("harvest2", 2.0, beside(m.combine, Vector3(9, 7.5, 16), Vector3(7, 9.5, 19), Vector3(0, .5, 0), Vector3(0, .5, -1), 52, 2.0), Callable(), 20)
	m.farm.thresh = false
	m.gas = 0.0
	m.alight_()

func c_harvest_start() -> void:
	await hour(17.4)
	m.board(m.combine)
	m.place(m.combine, Vector3(-150, 0, 90), -PI / 2)
	m.farm.down = true
	m.farm.thresh = true
	m.gas = .8
	await step(360)

func quarters() -> void: # soil in the west, sunflowers and corn in the east
	var F: Farm = m.farm
	F.img.fill_rect(Rect2i(0, 0, 248, 240), Color(0, .5, 0))
	F.img.fill_rect(Rect2i(0, 0, 120, 240), Color(0, 0, .5))
	F.img.fill_rect(Rect2i(248, 0, 248, 240), Color(1, 0, 0, .66))
	F.img.fill_rect(Rect2i(248, 240, 248, 240), Color(1, 0, 0, .33))
	S.crops = ["wheat", "corn", "wheat", "sunflower"]
	S.plots = [1.0, .8, .35, .8]
	F.recount()
	F.tex.update(F.img)

func c_till() -> void:
	await hour(9.5)
	quarters()
	if not S.own.has("cultivator"): S.own.append_array(["cultivator", "drill"])
	var F: Farm = m.farm
	if m.tractor.towing: m.tractor.unhook()
	m.board(m.tractor)
	F.gear = "cultivator"
	F.low = true
	F.sunk = 1.0
	m.place(m.tractor, Vector3(-255, 0, 70), -PI / 2)
	m.gas = 1.0
	await step(150)
	F.sunk = 1.0
	m.gas = 1.0
	await film("till", 1.8, beside(m.tractor, Vector3(5.2, 1.3, 6.8), Vector3(4.4, 1.2, 7.4), Vector3(0, 1.1, -.6), Vector3(0, 1.2, -.6), 50, 1.8), Callable(), 14)
	F.low = false
	F.gear = ""
	m.gas = 0.0
	m.alight_()

func c_sun() -> void:
	await away()
	await hour(9.5)
	quarters()
	await step(12)
	await film("sun", 1.8, dolly(pt(-250.8, 1.75, 192), pt(-250.2, 1.75, 196.5), pt(-220, 1.2, 198), pt(-220, 1.3, 201), 50, 1.8))

# ---- the road and town
func c_drive() -> void:
	await hour(16.8)
	m.place(m.truck, Vector3(20, 0, 60), 0.0)
	await step(60)
	m.hero.global_position = m.truck.global_transform * Vector3(1.4, .1, -1.8)
	await step(4)
	for k: String in ["milk", "milk", "feed", "feed", "crate", "crate", "eggs"]:
		W.hand(k, 11)
		W.load_it()
	await step(20)
	m.board(m.truck)
	m.place(m.truck, Vector3(-130, 0, -92), PI / 2)
	m.gas = .8
	await step(330)
	m.gas = .8
	await film("drive", 2.4, beside(m.truck, Vector3(4.4, .95, 6.4), Vector3(3.4, .9, 7.4), Vector3(0, .8, -.4), Vector3(0, .85, -.4), 46, 2.4), func(_x: float) -> void: m.wheel = clampf((m.truck.position.z + 92) * .12 + m.truck.linear_velocity.z * .15, -1, 1), 14)
	m.gas = 0.0
	m.alight_()

func c_store() -> void:
	await away(150, -90)
	await hour(10.0)
	await film("store", 1.8, dolly(pt(158.5, 1.7, -103.5), pt(161.5, 1.7, -105), pt(169, 2.5, -120), pt(170, 2.5, -120), 54, 1.8))

func c_cafe() -> void:
	await away(186, -100)
	await hour(10.0)
	await step(30)
	var y: float = m.height(200.3, -116.1)
	await film("cafe", 1.8, dolly(Vector3(200.7, y + 1.95, -115.9), Vector3(199.6, y + 1.85, -116.7), Vector3(195.4, y + 1.15, -121), Vector3(195.0, y + 1.15, -121), 68, 1.8))

func c_board() -> void: # the specials of the day, on the board outside the cafe
	await away(186, -100)
	await hour(10.0)
	S.special = [["goatmilk", 1.6, 3], ["veg", 1.4, 4]]
	K.write_board()
	await step(20)
	var b: Vector3 = K.board.global_position
	var z: Vector3 = K.board.global_basis.z
	await film("board", 1.8, dolly(b + z * 2.3 + Vector3(.5, .35, 0), b + z * 1.9 + Vector3(.25, .3, 0), b + Vector3(0, .1, 0), b + Vector3(0, .05, 0), 46, 1.8))

func c_garden() -> void:
	await away()
	await hour(9.5)
	S.beds = [[0, 1.0, 80.0], [1, 1.0, 50.0], [3, 1.0, 0.0], [4, 1.0, 40.0], [5, .9, 50.0], [1, .8, 50.0]]
	await step(60)
	await film("garden", 1.8, dolly(pt(-12.2, 1.6, 2.6), pt(-13.4, 1.45, 2.0), pt(-14.6, .35, -1.6), pt(-15.4, .4, -2.2), 56, 1.8))

func c_quad() -> void:
	await hour(16.8)
	if not S.own.has("atv"): K.dealer.own("atv")
	var v: Vehicle = m.fleet.filter(func(q: Vehicle) -> bool: return q.kind == "atv")[0]
	m.board(v)
	m.place(v, Vector3(12, 0, 170), PI)
	m.gas = 1.0
	await step(200)
	m.gas = 1.0
	await film("quad", 1.8, beside(v, Vector3(-3.0, 1.0, 4.2), Vector3(-2.4, .95, 4.8), Vector3(0, .85, -.2), Vector3(0, .9, -.2), 48, 1.8), Callable(), 14)
	m.gas = 0.0
	m.alight_()

func c_gallop() -> void:
	await hour(18.2)
	m.hero.global_position = m.horse.position
	m.mount()
	m.horse.position = pt(12, 0, 238)
	m.hero.global_position = m.horse.position
	m.hyaw = PI
	m.cyaw = PI
	m.stick = Vector2(0, -1)
	m.run = true
	await step(190)
	m.stick = Vector2(0, -1)
	m.run = true
	await film("gallop", 3.6, func(x: float) -> void:
		var h: Vector3 = m.horse.get_global_transform_interpolated().origin
		var u := x / 3.6
		look(h + Vector3(lerpf(3.9, 4.3, u), lerpf(1.7, 1.35, u), lerpf(3.9, -.5, u)), h + Vector3(0, 1.35, lerpf(-2.0, -.4, u)), 48), Callable(), 14)
	m.stick = Vector2.ZERO
	await step(150)
	m.dismount()

# ---- night and weather
func c_stalk() -> void:
	await hour(20.4)
	await away(20, 30)
	S.pack = 1
	K.spawn_coyotes(3)
	var o := [Vector2(128, 92), Vector2(131.5, 95.5), Vector2(133.5, 90.5)]
	for i in 3: K.coyotes[i].r.position = K.at3(o[i].x, o[i].y)
	await step(50)
	var r: Rig = K.coyotes[0].r
	await film("stalk", 2.4, func(x: float) -> void:
		var h := r.get_global_transform_interpolated().origin
		var f := Vector3(sin(r.rotation.y), 0, cos(r.rotation.y))
		var s := Vector3(-f.z, 0, f.x)
		look(h + f * lerpf(2.5, 2.8, x / 2.4) + s * 1.5 + Vector3(0, .85, 0), h + Vector3(0, .5, 0), 44), Callable(), 14)
	for c: Dictionary in K.coyotes: c.r.queue_free()
	K.coyotes.clear()

func c_lamps() -> void: # headlamps, the horn, and they run
	await hour(20.45)
	S.pack = 1
	K.spawn_coyotes(4)
	var o := [Vector2(138, 90), Vector2(141, 94.5), Vector2(143, 88), Vector2(146, 92.5)]
	for i in 4: K.coyotes[i].r.position = K.at3(o[i].x, o[i].y)
	m.board(m.truck)
	m.place(m.truck, Vector3(108, 0, 91), PI / 2)
	if not m.lamps: m.tool("light")
	m.gas = 1.0
	await step(50)
	m.gas = .9
	var done := [false]
	await film("lamps", 4.0, dolly(pt(149, 1.5, 93.5), pt(150.5, 1.5, 93), pt(128, .9, 91), pt(134, .9, 91.2), 30, 4.0), func(x: float) -> void:
		m.lit(1.0 / 30)
		if x > 2.3 and not done[0]:
			done[0] = true
			K.noise(), 14)
	m.gas = 0.0
	if m.lamps: m.tool("light")
	m.alight_()
	for c: Dictionary in K.coyotes: c.r.queue_free()
	K.coyotes.clear()

func c_storm() -> void:
	await away()
	S.storm = 58.0
	K.damp = 1.0
	await hour(17.0)
	await film("storm", 3.0, dolly(pt(17, 1.7, 26), pt(19, 1.8, 24), pt(46, 5.0, -8), pt(47, 5.4, -8), 56, 2.6), func(x: float) -> void:
		S.storm = 50.0
		if absf(x - .5) < .02 or absf(x - 1.7) < .02: K.flash = 1.0, 40)
	S.storm = 0.0
	K.damp = 0.0
	K.flash = 0.0
	await step(120)

# ---- evening
func c_sunset() -> void:
	await hour(19.0)
	await stand(Vector3(10, 0, 53), -1.75)
	await film("sunset", 3.6, dolly(pt(14.2, 1.5, 54.4), pt(13.4, 1.6, 54.2), pt(-90, 5, 32), pt(-90, 6, 32), 50, 3.2), Callable(), 16)

func c_over() -> void:
	await away(-60, 200)
	await hour(18.75)
	await film("over", 5.0, dolly(pt(150, 12, 52), pt(112, 27, 40), pt(-40, 0, 2), pt(-50, -4, 2), 52, 4.6), Callable(), 16)

func c_end() -> void: # the next morning, under the title
	await away(0, 200)
	await hour(6.65)
	await film("end", 9.0, dolly(pt(-58, 20, 66), pt(-34, 23, 50), pt(60, 7, -8), pt(60, 8, -8), 50, 9.0), Callable(), 20)
