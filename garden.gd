class_name Garden extends Node3D
## Raised beds, the well with its bucket, and the tower that keeps the feeders full. A bed in S.beds is [crop or -1, how grown 0 to 1, water 0 to 100].
const CROPS := [["tomatoes", 44.0, 3], ["peppers and lettuce", 36.0, 2], ["cabbages", 48.0, 3], ["carrots and strawberries", 32.0, 2], ["pumpkins", 60.0, 4], ["potatoes", 52.0, 3]] # name, hours to ripen while watered, crates
const WELL := Vector3(-17, 0, -19); const TOWER := Vector3(75, 0, -35.5); const DIPS := 3; const DRY := 26.0; const ROOM := 12.0; const REACH := 55.0; const FIX := 850.0
var R: Ranch; var main: Node3D; var S: Dictionary; var beds: Array = []; var next_ := 0; var ring: MeshInstance3D; var wait := 0.0; var home := 0
func _init(r: Ranch) -> void: R = r; main = r.main; S = r.S
func _ready() -> void:
	for q: Array in main.L.set: if q[0] == "planter": add(R.at3(q[1], q[2]), q[3])
	home = beds.size(); circle()
func add(p: Vector3, ry: float) -> void:
	var n := Node3D.new(); n.transform = Transform3D(Basis(Vector3.UP, ry), p); add_child(n); beds.append({at = p, node = n, plant = null, crop = -2}); if S.beds.size() < beds.size(): S.beds.append([-1, 0.0, 40.0])
func circle() -> void: # the land the tower looks after: a low band of light standing on the ground
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 145:
		var a := i / 144.0 * TAU; var p: Vector3 = R.at3(TOWER.x + cos(a) * REACH, TOWER.z + sin(a) * REACH); st.set_color(Color(1, 1, 1, .75)); st.add_vertex(p - Vector3(0, .1, 0)); st.set_color(Color(1, 1, 1, 0)); st.add_vertex(p + Vector3(0, 1.5, 0))
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.vertex_color_use_as_albedo = true; m.albedo_color = Color(.55, .95, .42, .55)
	ring = MeshInstance3D.new(); ring.mesh = st.commit(); ring.material_override = m; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.visible = false; add_child(ring)
# ---- what you can do here
func here() -> int: # the bed within arm's reach; between two rows, the one you face
	var best := -1; var bd := 1.6; var p: Vector3 = main.focus()
	for i in beds.size(): var d := Vector2(beds[i].at.x - p.x, beds[i].at.z - p.z).length(); d = d - R.ahead(beds[i].at) * .9 if d < 2.3 else 9.0; if d < bd: bd = d; best = i
	return best
func crop(i: int) -> int: return int(S.beds[i][0])
func name_(i: int) -> String: return CROPS[crop(i)][0]
func ripe(i: int) -> bool: return crop(i) >= 0 and S.beds[i][1] >= 1.0
func thirsty(i: int) -> bool: return crop(i) >= 0 and S.beds[i][1] < 1.0 and S.beds[i][2] < 12.0
func action() -> Dictionary: # empty hands
	if R.near(WELL, 2.4): return {} if R.W.reach() else R.a("Bring the bucket to draw water", R.none)
	if R.near(TOWER, 3.0): return tower()
	var i := here(); if i < 0 or R.W.reach() or R.W.tool > 0: return {}
	if crop(i) < 0: return R.a("Hold to plant %s. Q for others" % CROPS[next_][0], plant.bind(i), 1.2) if S.inv.packets > 0 else R.a("The store sells seed packets for this bed", R.none)
	if ripe(i): return R.a("Hold to pick the %s" % name_(i), pick.bind(i), 1.8).merged({node = beds[i].plant})
	return R.a("%s, %d%% grown, %s" % [(name_(i) as String).capitalize() if not " " in name_(i) else name_(i)[0].to_upper() + name_(i).substr(1), int(S.beds[i][1] * 100), "bone dry" if S.beds[i][2] <= 0 else "water %d%%" % int(S.beds[i][2])], R.none)
func holding() -> Dictionary: # with something in the arms
	if R.W.holds("feed") and R.near(TOWER, 3.0) and S.tower >= 0: return R.a("Hold to tip the sack in, %d of %d" % [int(S.tower), int(ROOM)], tip, 1.4) if S.tower <= ROOM - 1 else R.a("The feed hopper is full", R.none)
	if not R.W.holds("bucket"): return {}
	var n: int = R.held.get_meta("n")
	if n < DIPS and R.near(WELL, 2.4): return R.a("Hold to draw water", draw, 1.8)
	if n < 1: return {}
	var i := here(); if i >= 0 and crop(i) >= 0 and S.beds[i][1] < 1.0 and S.beds[i][2] < 85: return R.a("Hold to water the %s, %d left" % [name_(i), n], water.bind(i), .9)
	for id: String in Ranch.POINT: var q: Array = Ranch.POINT[id]; if q[1] == "water" and S.lv[id] < 85 and R.near(Vector3(q[2], 0, q[3]), 3.2 if q[0] == "cow" else 2.3): return R.a("Hold to pour into the %s" % q[4], pour.bind(id), .9)
	return {}
func used() -> void: R.W.count(R.held, int(R.held.get_meta("n")) - 1); R.snd("pour"); if int(R.held.get_meta("n")) < 1: R.say("The bucket is empty. The well is by the house")
func draw() -> void: R.W.count(R.held, DIPS); R.snd("pour")
func water(i: int) -> void: S.beds[i][2] = 100.0; used()
func pour(id: String) -> void: S.lv[id] = minf(100.0, S.lv[id] + (12.0 if id == "cowwater" else 40.0)); used()
func plant(i: int) -> void: S.inv.packets -= 1; S.beds[i] = [next_, 0.0, S.beds[i][2]]; next_ = (next_ + 1) % CROPS.size(); R.snd("thud"); R.say("Planted. Keep it watered" if S.beds[i][2] > 12 else "Planted. It needs water"); draw_(i)
func pick(i: int) -> void:
	var c: Array = CROPS[crop(i)]; for j in int(c[2]): R.W.hand("veg")
	S.beds[i] = [-1, 0.0, S.beds[i][2]]; S.did.veg = 1; R.snd("chime"); R.say("%d crates of %s" % [c[2], c[0]]); draw_(i); R.save_game()
func other() -> bool: # Q beside an empty bed
	var i := here(); if main.mode != "walk" or R.held or i < 0 or crop(i) >= 0: return false
	next_ = (next_ + 1) % CROPS.size(); R.snd("boot"); return true
# ---- the feed hopper
func tower() -> Dictionary:
	if S.tower < 0: return R.a("Hold to repair the feed hopper, %s" % R.usd(FIX), repair, 2.4)
	if S.tower <= ROOM - 2: for k: String in ["corn", "wheat"]: if (S.bin.corn if k == "corn" else S.grain) >= 40: return R.a("Hold to grind 40 bushels of %s, %d of %d" % [k, int(S.tower), int(ROOM)], grind.bind(k), 1.6)
	return R.a("Feed hopper, %d of %d. %s" % [int(S.tower), int(ROOM), "Bring feed sacks, or corn to the bins" if S.tower < ROOM - 1 else "Full"], R.none)
func repair() -> void:
	if S.money < FIX: R.say("The parts cost %s" % R.usd(FIX)); return
	R.pay(-FIX); S.tower = 0.0; R.snd("chime"); R.say("Fill it, and it keeps every feeder inside the ring full"); R.save_game()
func tip() -> void: R.W.gone(R.held); S.tower += 1.0; R.snd("thud")
func grind(k: String) -> void:
	if k == "corn": S.bin.corn -= 40.0
	else: S.grain -= 40.0
	S.tower += 2.0; R.snd("pour")
# ---- time
func tick(hr: float) -> void:
	for i in S.beds.size():
		var b: Array = S.beds[i]; if S.storm > 0: b[2] = minf(100.0, b[2] + hr * 60.0)
		if int(b[0]) >= 0 and b[1] < 1.0: var wet: float = minf(hr, b[2] / 100.0 * DRY); b[1] = minf(1.0, b[1] + wet / float(CROPS[int(b[0])][1]))
		b[2] = maxf(0.0, b[2] - hr * 100.0 / DRY)
	if S.tower >= 1: for id: String in Ranch.POINT: var q: Array = Ranch.POINT[id]; if q[1] == "feed" and S.tower >= 1 and S.lv[id] < 45 and Vector2(q[2] - TOWER.x, q[3] - TOWER.z).length() < REACH: S.lv[id] = 100.0; S.tower -= 1.0
func step(dt: float) -> void:
	S = R.S; wait -= dt; if wait > 0: return
	wait = .5; ring.visible = S.tower >= 0 and R.near(TOWER, 14.0) and main.mode == "walk"
	while S.beds.size() < beds.size(): S.beds.append([-1, 0.0, 40.0])
	for i in beds.size(): draw_(i)
	if R.started and R.W.lot("bucket").is_empty(): R.W.item("bucket", Transform3D(Basis(), R.at3(WELL.x + 1.55, WELL.z + .75) + Vector3(0, .2, 0)), 0)
func draw_(i: int) -> void:
	var b: Dictionary = beds[i]; var c := crop(i)
	if b.crop != c:
		if b.plant: b.plant.queue_free(); b.plant = null
		b.crop = c; if c >= 0: b.plant = main.inst(main.skin("veg%d" % c)); b.plant.visibility_range_end = 70.0; b.node.add_child(b.plant)
	if b.plant: var g: float = clampf(S.beds[i][1], 0, 1); b.plant.scale = Vector3(lerpf(.90, 1.0, g), lerpf(.16, 1.0, g) * (.86 if S.beds[i][2] <= 0 and g < 1 else 1.0), lerpf(.90, 1.0, g))
func row() -> Array: # for the ranch book: how it stands, and whether it needs you
	var r_ := 0; var d := 0; var e := 0; var at := 0
	for i in beds.size(): if ripe(i): r_ += 1; at = i
	for i in beds.size(): if thirsty(i): d += 1; at = i if r_ == 0 else at
	for i in beds.size(): if crop(i) < 0: e += 1
	return [", ".join(([("%d ready to pick" % r_) if r_ else "", ("%d dry" % d) if d else "", ("%d empty" % e) if e else ""] as Array).filter(func(s: String) -> bool: return s != "")) if r_ + d + e else "Growing", beds[at].at, r_ + d > 0]
