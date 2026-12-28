class_name Fuel extends Node3D
## Fuel: the pump in town, the can in your arms, and Wade with three gallons when both are far away. Also puts rolled and stuck machines back on their wheels.
const PUMP := Vector3(177.2, 0, -106.4); const PRICE := 3.6; const CAN := 5; const HELP := 3.0
var R: Ranch; var main: Node3D
func _init(r: Ranch) -> void: R = r; main = r.main
func _ready() -> void:
	position = R.at3(PUMP.x, PUMP.z); var W := R.W; var M: Dictionary = main.M
	W.part(self, W.boxes([[Vector3(1.5, .5, .9), Vector3(0, -.10, 0)]], Color(.52, .51, .48)), M.plaster)
	W.part(self, W.boxes([[Vector3(.64, 1.36, .42), Vector3(0, .83, 0)], [Vector3(.72, .07, .50), Vector3(0, 1.54, 0)], [Vector3(.72, .09, .50), Vector3(0, .19, 0)]], Color(.022, .075, .06)), M.paint)
	W.part(self, W.boxes([[Vector3(.50, .40, .44), Vector3(0, 1.22, 0)], [Vector3(.40, .22, .10), Vector3(0, 1.69, 0)]], Color(.86, .82, .70)), M.paint)
	W.part(self, W.boxes([[Vector3(.05, .30, .08), Vector3(.36, 1.02, .02)], [Vector3(.03, .04, .20), Vector3(.37, 1.16, .10), Basis(Vector3.RIGHT, .5)]], Color(.30, .31, .33)), M.screw)
	var h := TorusMesh.new(); h.inner_radius = .27; h.outer_radius = .31; h.rings = 28; h.ring_segments = 8; var hose := W.part(self, h, main.std(Color(.03, .03, .03), .7), Vector3(.35, .72, 0)); hose.rotation.z = PI / 2; hose.scale = Vector3(1, 1, .62)
	for q: Array in [["FUEL", 1.69, .16, .055], ["$%.2f a gallon" % PRICE, 1.24, .075, .225]]: var l := Label3D.new(); l.text = q[0]; l.font = load("res://fonts/b7.woff2"); l.font_size = 96; l.pixel_size = q[2] / 96.0; l.modulate = Color(.10, .14, .14); l.outline_size = 0; l.shaded = true; l.position = Vector3(0, q[1], q[3]); add_child(l)
	main.fixed(main.box(Vector3(1.4, 1.7, .8)), Transform3D(Basis(), position + Vector3(0, .85, 0)))
# ---- reach: how far a machine's side is from where you stand
func gap_to(v: Vehicle) -> float: var o: Vector3 = v.to_local(main.hero.global_position); return Vector2(maxf(0, absf(o.x) - absf(v.s.wheels[0][0]) - .25), maxf(0, absf(o.z) - wide(v).z * .5)).length()
func wide(v: Vehicle) -> Vector3:
	var z := 0.0; for b: Array in v.s.boxes: z = maxf(z, absf(b[1].z) + b[0].z * .5)
	return Vector3(absf(v.s.wheels[0][0]) * 2.0 + .5, 1.5, z * 2.0)
func closest(ok: Callable, r: float, d_: Callable) -> Vehicle:
	var best: Vehicle = null; var bd := r
	for v: Vehicle in main.fleet: if ok.call(v): var d: float = d_.call(v); if d < bd: bd = d; best = v
	return best
func thirsty(v: Vehicle) -> bool: return v.s.has("tank") and v.fuel < v.s.tank * .96
func name_(v: Vehicle) -> String: return (v.s.label as String).to_lower()
# ---- the prompts
func pump() -> Dictionary: # empty hands, on foot or from the seat
	if main.mode == "drive" and absf(main.veh.speed) > .5 or not (R.near(PUMP, 3.0) or main.mode == "drive" and R.near(PUMP, 6.0)): return {}
	var v: Vehicle = closest(thirsty, 6.0, func(q: Vehicle) -> float: return Vector2(q.global_position.x - PUMP.x, q.global_position.z - PUMP.z).length()) if main.mode != "drive" else (main.veh if thirsty(main.veh) else null)
	if not v: return {} if main.mode == "drive" else R.a("Bring a machine or a fuel can to the pump", R.none)
	if R.S.money < 1: return R.a("The pump takes cash, and you have none", R.none)
	return R.a("Hold to fill the %s, %d of %d gallons" % [name_(v), int(v.fuel), int(v.s.tank)], fill.bind(v), .5, "fuel").merged({again = 1, node = v.body})
func fill(v: Vehicle) -> void: var g := minf(minf(v.s.tank / 12.0, v.s.tank - v.fuel), R.S.money / PRICE); v.fuel += g; R.pay(-g * PRICE); R.snd("pour")
func can(b: RigidBody3D) -> Dictionary: # with a can in the arms
	var n: int = b.get_meta("n")
	if n < CAN and R.near(PUMP, 3.0): return R.a("Hold to fill the can, %d of %d gallons" % [n, CAN], fill_can.bind(b), .5, "fuel").merged({again = 1}) if R.S.money >= PRICE else R.a("The pump takes cash, and you have none", R.none)
	var v: Vehicle = closest(func(q: Vehicle) -> bool: return q.s.has("tank") and q.fuel < q.s.tank - 1.0 and not (R.W.at_bed() and q == R.W.lorry() and q.fuel > q.s.tank * .15), 1.5, gap_to) if n > 0 else null
	return R.a("Hold to pour a gallon into the %s, %d left" % [name_(v), n], pour.bind(b, v), .8, "fuel").merged({again = 1, node = v.body}) if v else {}
func fill_can(b: RigidBody3D) -> void: R.pay(-PRICE); R.W.count(b, b.get_meta("n") + 1); R.snd("pour")
func pour(b: RigidBody3D, v: Vehicle) -> void: v.fuel += 1.0; R.W.count(b, b.get_meta("n") - 1); R.snd("pour"); if b.get_meta("n") < 1: R.say("The can is empty. The pump in town fills it")
# ---- the market cards: a can to keep, and somebody with a jug when it runs dry
func needy() -> Vehicle: return closest(func(q: Vehicle) -> bool: return q.s.has("tank") and q.fuel < HELP, 60.0, func(q: Vehicle) -> float: return q.global_position.distance_to(main.focus()))
func wares() -> Array:
	var v := needy(); var cost := minf(30.0, floorf(maxf(0.0, R.S.money))) # he takes what you have
	return [R.buying("fuelcan", "Fuel can, five gallons", "fuel", "A can you carry. Waiting outside the store", 34, R.W.have("fuel"), R.W.pile.bind("fuel", 1, Ranch.PAD), {off = "" if R.full() else ("The store %s" % R.shut() if R.at_store() else "Sold at the store")}),
		{verb = "Call", name = "Wade brings three gallons", icon = "fuel", note = "For the %s. About an hour" % name_(v) if v else "For a machine that has run dry. Takes an hour", have = "", unit = cost, trend = 0, max = 1, one = true, off = "On his way" if R.S.help > 0 else ("" if v else "Nothing near you is dry"), act = func(_n: int) -> float: R.S.help = 1.0; R.S.helpv = v.kind; R.say("Wade is on his way with a jug"); return -cost}]
func tick(hr: float) -> void:
	if R.S.help <= 0: return
	R.S.help -= hr; if R.S.help > 0: return
	R.S.help = 0.0; for v: Vehicle in main.fleet: if v.kind == R.S.helpv: v.fuel = minf(v.s.tank, v.fuel + HELP); R.say("Wade poured three gallons into the %s" % name_(v)); R.snd("pour")
func low() -> Array: return main.fleet.filter(func(v: Vehicle) -> bool: return v.s.has("tank") and v.fuel < v.s.tank * .15)
# ---- each frame: warnings, and a harvester without fuel does not thresh
func step() -> void:
	if main.combine.dry(): main.farm.thresh = false
	if main.mode != "drive": return
	var v: Vehicle = main.veh; if not v.s.has("tank"): return
	var now := 2 if v.dry() else (1 if v.fuel < v.s.tank * .15 else 0); var was: int = v.get_meta("low", 0); v.set_meta("low", now)
	if now > was: R.say("Out of fuel. Pour some from a can, or call Wade from the market" if now == 2 else "Low fuel, %d gallon%s left" % [ceili(v.fuel), "" if ceili(v.fuel) == 1 else "s"])
	if v.mired > 3.0 and not v.has_meta("mired"): v.set_meta("mired", 1); R.say("Stuck. Get out and set it free")
	elif v.mired == 0.0 and v.has_meta("mired"): v.remove_meta("mired")
# ---- back on its wheels
func over(v: Vehicle) -> bool: return v.linear_velocity.length() < 1.5 and (v.global_basis.y.y < .55 or v.mired > 3.0)
func fallen() -> Dictionary:
	var v := closest(over, 2.4, func(q: Vehicle) -> float: return maxf(0.0, q.global_position.distance_to(main.hero.global_position) - wide(q).z * .5)); if not v: return {}
	return R.a("Hold to set the %s %s" % [name_(v), "upright" if v.global_basis.y.y < .55 else "free"], upright.bind(v), 2.0).merged({node = v.body})
func upright(v: Vehicle) -> void: # the nearest clear, level spot, facing the way it faced
	var z := v.global_basis.z; var y := atan2(z.x, z.z) if Vector2(z.x, z.z).length() > .25 else atan2(v.global_basis.y.x, v.global_basis.y.z); var lead := v.tower if v.tower else v; var o := v.global_position; var at := o; var best := 1e9
	var q := PhysicsShapeQueryParameters3D.new(); var s := wide(v); q.shape = main.box(s); q.exclude = [main.earth.get_rid(), lead.get_rid()] + ([lead.towing.get_rid()] if lead.towing else [])
	for r: float in [0.0, 1.5, 3.0, 5.0, 8.0]:
		for i in (8 if r > 0 else 1):
			var p := o + Vector3(sin(i * TAU / 8), 0, cos(i * TAU / 8)) * r; var b := Basis(Vector3.UP, y); var hs := [R.h(p.x, p.z)]; for e: Array in [[1, 1], [1, -1], [-1, 1], [-1, -1]]: var c := p + b * Vector3(e[0] * s.x * .5, 0, e[1] * s.z * .5); hs.append(R.h(c.x, c.z))
			var tilt: float = hs.max() - hs.min(); q.transform = Transform3D(b, Vector3(p.x, hs.max() + .15 + s.y * .5, p.z))
			var score := tilt * 6.0 + r + (6.0 if r == 0 and v.mired > 3.0 else 0.0); if score < best and tilt < 1.1 and get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(): best = score; at = p
	main.place(lead, at, y); for k: Vehicle in [v, lead]: k.mired = 0.0; k.before = Vector3.ZERO; k.throttle = 0.0
	R.snd("thud"); R.say("The %s is back on its wheels" % name_(v))
