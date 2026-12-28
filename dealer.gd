class_name Dealer extends Node3D
## The used machine lot beside the store: a box truck and an ATV for sale, and paint for the pickup and the box truck.
const LOT := Vector3(151.0, 0, -106.5); const BOOTH := Vector3(145.6, 0, -106.0); const PAINT := 120.0
const SALE := {boxtruck = [Vector3(150.6, 0, -107.2), .12, 8400.0, "Box truck, used"], atv = [Vector3(155.6, 0, -106.6), -.35, 5200.0, "ATV"]}
const COATS := [["Ranch blue", Color(.030, .085, .150)], ["Barn red", Color(.190, .022, .014)], ["Forest green", Color(.020, .085, .034)], ["Wheat gold", Color(.42, .25, .045)], ["Clay orange", Color(.36, .105, .022)], ["Charcoal", Color(.030, .032, .035)], ["Chalk white", Color(.55, .54, .50)], ["Creek teal", Color(.022, .150, .140)]]
var R: Ranch; var main: Node3D; var show_ := {}
func _init(r: Ranch) -> void: R = r; main = r.main
func _ready() -> void:
	var W := R.W; var M: Dictionary = main.M; var b := Node3D.new(); b.position = R.at3(BOOTH.x, BOOTH.z); b.rotation.y = PI / 2; add_child(b); var P := [[Vector3(2.2, .5, 1.7), Vector3(0, -.12, 0)], [Vector3(2.0, 1.0, .06), Vector3(0, .62, .75)], [Vector3(2.0, 2.2, .06), Vector3(0, 1.22, -.75)], [Vector3(.06, 2.2, 1.5), Vector3(.97, 1.22, 0)], [Vector3(.06, 2.2, 1.5), Vector3(-.97, 1.22, 0)], [Vector3(2.2, .06, .34), Vector3(0, 1.14, .86)]] # a plank booth with a counter
	W.part(b, W.boxes(P, Color(.60, .50, .36)), M.timber); W.part(b, W.boxes([[Vector3(2.5, .07, 2.3), Vector3(0, 2.42, .12), Basis(Vector3.RIGHT, .10)]], Color(.19, .022, .014)), M.paint); main.fixed(main.box(Vector3(2.1, 2.4, 1.7)), b.transform * Transform3D(Basis(), Vector3(0, 1.2, 0)))
	var s := Node3D.new(); s.position = R.at3(147.2, -101.2); s.rotation.y = .30; add_child(s); W.part(s, W.boxes([[Vector3(.12, 3.3, .12), Vector3(-1.45, 1.4, 0)], [Vector3(.12, 3.3, .12), Vector3(1.45, 1.4, 0)], [Vector3(3.3, 1.0, .07), Vector3(0, 2.5, .04)]], Color(.50, .44, .34)), M.timber)
	for q: Array in [["DRY GULCH MACHINES", 2.68, .30, 1], ["used, honest, painted to order", 2.28, .19, 1], ["DRY GULCH MACHINES", 2.50, .30, -1]]: lettering(s, q[0], Vector3(0, q[1], .085 * q[3]), q[2], q[3] < 0)
	for x: float in [-1.45, 1.45]: main.fixed(main.box(Vector3(.2, 3, .2)), s.transform * Transform3D(Basis(), Vector3(x, 1.4, 0)))
func lettering(p: Node3D, t: String, at: Vector3, sz: float, back := false) -> void: var l := Label3D.new(); l.text = t; l.font = load("res://fonts/b7.woff2"); l.font_size = 96; l.pixel_size = sz / 96.0; l.modulate = Color(.13, .10, .07); l.outline_modulate = Color(.13, .10, .07); l.outline_size = 6; l.shaded = false; l.no_depth_test = false; l.position = at + Vector3(0, 0, -.03 if back else .03); l.rotation.y = PI if back else 0.0; p.add_child(l)
# ---- the two machines for sale stand on the lot until they are yours
func stage() -> void:
	for k: String in SALE:
		if show_.has(k) == not R.S.own.has(k): continue
		if show_.has(k): # gone at once, or the new machine would be born inside the old one
			for n: Node in show_[k]: n.free()
			show_.erase(k); continue
		var q: Array = SALE[k]; var s: Dictionary = Vehicle.SPEC[k]; var n := Node3D.new(); n.position = R.at3(q[0].x, q[0].z); n.rotation.y = q[1]; add_child(n)
		if s.mesh.begins_with("o-"): main.skin(s.mesh.substr(2))
		var m: MeshInstance3D = main.inst(s.mesh); m.position.y = s.get("my", 0.0); n.add_child(m)
		for w: Array in s.wheels: var g: MeshInstance3D = main.inst(w[6] if w.size() > 6 else s.wheel); g.position = Vector3(w[0], w[2], w[1]); g.rotation.y = 0.0 if w[0] > 0 else PI; g.scale = Vector3.ONE * s.get("ws", 1.0); n.add_child(g)
		if k == "boxtruck": door(n)
		else: R.W.part(n, R.W.boxes([[Vector3(.56, .20, .012), Vector3(0, 1.07, .945)]], Color(.86, .84, .78)), main.M.paint)
		lettering(n, R.usd(q[2]), Vector3(0, 1.68, 3.0) if k == "boxtruck" else Vector3(0, 1.07, .93), .30 if k == "boxtruck" else .16); var z := 0.0; for b: Array in s.boxes: z = maxf(z, absf(b[1].z) + b[0].z * .5)
		show_[k] = [n, main.fixed(main.box(Vector3(absf(s.wheels[0][0]) * 2 + .3, 2.0, z * 2)), n.transform * Transform3D(Basis(), Vector3(0, 1.0, 0)))]
func own(k: String) -> void: var q: Array = SALE[k]; R.S.own.append(k); stage(); equip(main.add_vehicle(k, q[0].x, q[0].z, q[1])); R.S.did[k] = 1
func door(p: Node3D) -> Node3D: # roll-up slats, hung from the top so that they shrink upwards
	var n := Node3D.new(); n.position = Vector3(0, 3.03, -3.55); p.add_child(n); var l := []; for i in 10: l.append([Vector3(2.12, .186, .035), Vector3(0, -.10 - i * .197, 0)])
	l.append([Vector3(.30, .05, .06), Vector3(0, -1.78, -.04)]); R.W.part(n, R.W.boxes(l, Color(.56, .56, .53)), main.M.paint); return n
func equip(v: Vehicle) -> void: # the box truck's door, its paint, and its shadow
	if v.kind == "boxtruck": var d := door(v); v.set_meta("door", d); var c := CollisionShape3D.new(); c.shape = main.box(Vector3(2.1, 2.0, .06)); c.position = Vector3(0, 2.03, -3.55); v.add_child(c); v.set_meta("shut", c); v.set_meta("up", 0.0)
	coat(v)
func at_door(v: Vehicle) -> bool: var o: Vector3 = v.to_local(main.hero.global_position); return main.mode == "walk" and absf(v.speed) < .5 and absf(o.x) < 2.2 and o.z < -3.2 and o.z > -7.0
func step(dt: float) -> void:
	stage(); radio.step(dt)
	if Engine.get_physics_frames() % 40 == 0: # colours set in the frame a machine appears can land on another one, so they are set again
		for v: Vehicle in main.fleet: if v.kind in ["truck", "boxtruck"]: coat(v)
	for v: Vehicle in main.fleet: if v.has_meta("door"):
		var u: float = move_toward(v.get_meta("up"), 1.0 if at_door(v) else 0.0, dt * 1.6); if u == v.get_meta("up"): continue
		v.set_meta("up", u); v.get_meta("door").scale.y = lerpf(1.0, .06, smoothstep(0, 1, u)); v.get_meta("shut").disabled = u > .3
# ---- paint
func coat(v: Vehicle) -> void: var i := int(R.S.paint.get(v.kind, 0)); var c: Color = COATS[i][1]; v.body.set_instance_shader_parameter("coat", Vector4(c.r, c.g, c.b, 1.0 if i else 0.0))
func bay() -> Vehicle: # what stands on the lot, ready to paint
	var best: Vehicle = null; var bd := 17.0; for v: Vehicle in main.fleet: if v.kind in ["truck", "boxtruck"]: var d := Vector2(v.global_position.x - LOT.x, v.global_position.z - LOT.z).length(); if d < bd: bd = d; best = v
	return best
func paint(_n: int, i: int) -> float: var v := bay(); R.S.paint[v.kind] = i; coat(v); R.snd("pour"); return -PAINT
# ---- the price list
func action() -> Dictionary:
	if main.mode != "walk" or not R.near(BOOTH + Vector3(1.4, 0, 0), 2.4): return {}
	return R.a("Look at the machines and paint", main.hud.open.bind("dealer")) if R.is_open() else R.a("Closed until 7 am. Hold to wait", R.wait_open, 1.4)
func wares() -> Array:
	var l := []; var v := bay(); var note := {boxtruck = "Holds far more than the pickup, and keeps the rain off", atv = "Quick way to reach the timber"}
	for k: String in SALE: l.append(R.buying(k, SALE[k][3], k, note[k], SALE[k][2], "", own.bind(k), {one = 1, flat = 1, off = "Owned" if R.S.own.has(k) else ""}))
	for i in COATS.size(): l.append({verb = "Paint", name = COATS[i][0], icon = "", tint = COATS[i][1], note = "For the %s. The cream stays, so does the rust" % R.fuel.name_(v) if v else "For the pickup or the box truck", have = "", unit = PAINT, trend = 0, max = 1, one = true, off = "Park it on the lot first" if not v else ("On it now" if int(R.S.paint.get(v.kind, 0)) == i else ("Not enough cash" if R.S.money < PAINT else "")), act = paint.bind(i)})
	return l
var radio: Radio
