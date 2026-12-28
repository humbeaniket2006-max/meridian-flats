class_name Vehicle extends RigidBody3D
## Every machine on the ranch. Each wheel has its own spring, load, slip and grip; the engine has limited power and gears;
## cargo changes the weight. A trailer is a vehicle without an engine, joined at the drawbar.
## Wheels: x, z, radius, steers, driven, static spring travel. The body origin sits at ground level.
const SPEC := {
	truck = {label = "Pickup", mesh = "truck", wheel = "wheel", wr = .4, mass = 1900.0, com = Vector3(0, .58, .12), inertia = Vector3(3300, 3700, 900), boxes = [[Vector3(1.9, .55, 3.07), Vector3(0, .86, .915)], [Vector3(1.6, .62, 1.7), Vector3(0, 1.45, .15)], [Vector3(1.9, .14, 2.0), Vector3(0, .65, -1.6)], [Vector3(.13, .42, 2.0), Vector3(.86, .93, -1.6)], [Vector3(.13, .42, 2.0), Vector3(-.86, .93, -1.6)], [Vector3(1.9, .42, .09), Vector3(0, .93, -2.58)]], wheels = [[.8, 1.55, .4, 1, 0, .12], [-.8, 1.55, .4, 1, 0, .12], [.8, -1.5, .4, 0, 1, .12], [-.8, -1.5, .4, 0, 1, .12]], power = 140e3, pull = 9400.0, top = 29.0, brake = 9.0, steer = .60, tight = .12, gears = [7.0, 12.0, 19.0, 30.0], arb = 9000.0, cam = [7.4, 1.9], seat = 1.75, hitch = Vector3(0, .5, -2.95), eye = Vector3(.36, 1.42, .1), tank = 18.0, burn = .030},
	tractor = {label = "Tractor", mesh = "tractor", mass = 5200.0, com = Vector3(0, .84, .05), inertia = Vector3(9500, 9800, 3600), boxes = [[Vector3(.9, .9, 2.4), Vector3(0, 1.2, 1.1)], [Vector3(1.5, 1.6, 1.6), Vector3(0, 1.95, -.4)], [Vector3(2.2, .5, 1.2), Vector3(0, 1.5, -.85)]], wheels = [[.74, 1.45, .58, 1, 1, .05, "agfront"], [-.74, 1.45, .58, 1, 1, .05, "agfront"], [.98, -.85, .86, 0, 1, .05, "agrear"], [-.98, -.85, .86, 0, 1, .05, "agrear"]], power = 98e3, pull = 42000.0, top = 11.2, brake = 7.0, steer = .66, tight = .30, gears = [2.6, 5.0, 8.0, 11.5], arb = 60000.0, cam = [8.6, 2.6], seat = 1.7, hitch = Vector3(0, .54, -1.86), eye = Vector3(0, 2.3, -.45), tank = 36.0, burn = .042},
	combine = {label = "Harvester", mesh = "combine2", mass = 11500.0, com = Vector3(0, 1.35, -.35), inertia = Vector3(42000, 46000, 17000), boxes = [[Vector3(2.8, 2.0, 4.6), Vector3(0, 2.55, -1.3)], [Vector3(1.9, 1.7, 1.7), Vector3(0, 2.9, 1.7)]], wheels = [[1.42, .55, .95, 0, 1, .06, "agbig"], [-1.42, .55, .95, 0, 1, .06, "agbig"], [1.2, -2.55, .52, -1, 0, .06, "agsmall"], [-1.2, -2.55, .52, -1, 0, .06, "agsmall"]], power = 170e3, pull = 62000.0, top = 7.2, brake = 6.0, steer = .62, tight = .40, gears = [2.5, 4.6, 7.4], arb = 160000.0, cam = [13.5, 4.2], seat = 2.4, hitch = Vector3(0, .5, -4.2), eye = Vector3(0, 3.35, 1.55), tank = 70.0, burn = .055},
	atv = {label = "ATV", mesh = "o-quad", mass = 420.0, com = Vector3(0, .52, 0), inertia = Vector3(150, 170, 70), boxes = [[Vector3(.9, .5, 1.8), Vector3(0, .75, 0)]], wheels = [[.408, .62, .312, 1, 1, .09, "o-quadf"], [-.408, .62, .312, 1, 1, .09, "o-quadf"], [.408, -.63, .312, 0, 1, .09, "o-quadr"], [-.408, -.63, .312, 0, 1, .09, "o-quadr"]], power = 32e3, pull = 2600.0, top = 21.0, brake = 8.0, steer = .62, tight = .14, gears = [6.0, 11.0, 16.0, 22.0], arb = 2600.0, cam = [4.8, 1.5], seat = .9, hitch = Vector3(0, .4, -1.2), eye = Vector3(0, 1.62, -.2), tank = 4.0, burn = .008},
	boxtruck = {label = "Box truck", mesh = "boxtruck", wheel = "wheel", ws = 1.1, mass = 4200.0, com = Vector3(0, .92, .05), inertia = Vector3(15000, 15800, 5200), boxes = [[Vector3(1.95, .62, 1.72), Vector3(0, 1.28, 2.13)], [Vector3(1.7, .72, 1.4), Vector3(0, 1.92, 1.98)], [Vector3(2.2, .16, 4.74), Vector3(0, .96, -1.22)], [Vector3(.07, 2.05, 4.74), Vector3(1.11, 2.05, -1.22)], [Vector3(.07, 2.05, 4.74), Vector3(-1.11, 2.05, -1.22)], [Vector3(2.2, .08, 4.74), Vector3(0, 3.08, -1.22)], [Vector3(2.2, 2.05, .09), Vector3(0, 2.05, 1.12)]], wheels = [[.86, 2.05, .44, 1, 0, .11], [-.86, 2.05, .44, 1, 0, .11], [.90, -2.05, .44, 0, 1, .11], [-.90, -2.05, .44, 0, 1, .11]], power = 150e3, pull = 15000.0, top = 24.0, brake = 7.5, steer = .62, tight = .10, gears = [5.0, 9.5, 16.0, 25.0], arb = 17000.0, cam = [10.8, 3.0], seat = 2.2, hitch = Vector3(0, .5, -3.9), eye = Vector3(.36, 1.90, 2.02), tank = 35.0, burn = .044},
	stocktrailer = {label = "Stock trailer", mesh = "stocktrailer", wheel = "wheel", ws = .95, mz = 3.7, mass = 980.0, com = Vector3(0, .85, .15), inertia = Vector3(2300, 2500, 800), boxes = [[Vector3(2.1, 1.9, 4.0), Vector3(0, 1.35, 0)], [Vector3(.3, .2, 1.4), Vector3(0, .6, 2.6)]], wheels = [[1.1, 0.0, .38, 0, 0, .08], [-1.1, 0.0, .38, 0, 0, .08], [0.0, 3.1, .12, 0, 0, .04, ""]], power = 0.0, pull = 0.0, top = 30.0, brake = 7.0, steer = 0.0, tight = 0.0, gears = [30.0], arb = 9000.0, cam = [8.0, 2.2], seat = 1.8, eyelet = Vector3(0, .5, 3.7)},
	trailer = {label = "Grain trailer", mesh = "graintrailer", mass = 2400.0, com = Vector3(0, .95, .12), inertia = Vector3(6200, 6800, 1900), boxes = [[Vector3(2.4, 1.5, 5.2), Vector3(0, 1.65, 0)], [Vector3(.3, .2, 1.6), Vector3(0, .62, 3.2)]], wheels = [[1.0, .66, .52, 0, 0, .06, "agsmall"], [-1.0, .66, .52, 0, 0, .06, "agsmall"], [1.0, -.66, .52, 0, 0, .06, "agsmall"], [-1.0, -.66, .52, 0, 0, .06, "agsmall"], [0.0, 3.2, .12, 0, 0, .04, ""]], power = 0.0, pull = 0.0, top = 30.0, brake = 7.0, steer = 0.0, tight = 0.0, gears = [30.0], arb = 30000.0, cam = [9.0, 2.6], seat = 2.0, eyelet = Vector3(0, .54, 4.06)}}
const UP := 0.5
var main: Node3D; var kind := ""; var s: Dictionary; var throttle := 0.0; var steer := 0.0; var hand := false; var driven := false; var st := 0.0; var wheels: Array[Node3D] = []; var comp: Array[float] = []; var spin: Array[float] = []; var surf: Array[float] = []; var share: Array[float] = []; var load_on: Array[float] = []
var slip := 0.0; var ground := 0; var speed := 0.0; var before := Vector3.ZERO; var still := 0.0; var gear := 0; var rpm := 0.0; var shift := 0.0; var body: MeshInstance3D; var dust: Array = []; var cargo := 0.0; var room := 0.0; var towing: Vehicle = null; var tower: Vehicle = null; var joint: PinJoint3D; var brakes := false; var limit := 1.0; var fuel := 0.0; var mired := 0.0
func dry() -> bool: return s.has("tank") and fuel <= 0.0 # gallons; burn is gallons a second at full power
func _init(m: Node3D, k: String) -> void:
	if SPEC[k].mesh.begins_with("o-"): m.skin(SPEC[k].mesh.substr(2))
	main = m; kind = k; s = SPEC[k]; fuel = s.get("tank", 0.0); mass = s.mass; center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = s.com; inertia = s.inertia; can_sleep = false; contact_monitor = true; max_contacts_reported = 6; linear_damp = 0.01; angular_damp = 0.3
	for q: Array in s.boxes: var c := CollisionShape3D.new(); c.shape = main.box(q[0]); c.position = q[1]; add_child(c)
	var pm := PhysicsMaterial.new(); pm.friction = 0.35; pm.bounce = 0.05; physics_material_override = pm; body = main.inst(s.mesh); body.position = Vector3(0, s.get("my", 0.0), s.get("mz", 0.0)); add_child(body); weigh()
	for w: Array in s.wheels:
		var n := Node3D.new(); var g: Node3D = main.inst(w[6] if w.size() > 6 else s.wheel) if w.size() < 7 or w[6] != "" else Node3D.new(); g.rotation.y = 0.0 if w[0] > 0 else PI; g.scale = Vector3.ONE * s.get("ws", 1.0); n.add_child(g); add_child(n); wheels.append(n); n.position = Vector3(w[0], w[2], w[1]); comp.append(0.0); spin.append(randf() * TAU); surf.append(0.0); load_on.append(0.0)
func weigh() -> void: # shares the static weight between axles from where the centre of mass is
	mass = s.mass + cargo; var f := 0.0; var r := 0.0; var nf := 0; var nr := 0; var free := tower == null
	for w: Array in s.wheels:
		if w[2] < .2 and not free: continue
		if w[1] > s.com.z: f += w[1]; nf += 1
		else: r += w[1]; nr += 1
	f /= maxi(nf, 1); r /= maxi(nr, 1); var a := clampf((s.com.z - r) / maxf(f - r, .1), .05, .95); share.clear()
	for w: Array in s.wheels: share.append(0.0 if w[2] < .2 and not free else (a / nf if w[1] > s.com.z else (1.0 - a) / nr))
	if kind == "trailer": share.clear(); share.append_array([.25, .25, .25, .25, .0 if tower else .10])
	elif kind == "stocktrailer": share.clear(); share.append_array([.5, .5, .0 if tower else .10])
func hook(t: Vehicle) -> void:
	var B := global_transform; var at: Vector3 = B * Vector3(s.hitch); var tb := t.global_basis; t.global_position = at - tb * Vector3(t.s.eyelet); t.linear_velocity = linear_velocity; t.reset_physics_interpolation(); joint = PinJoint3D.new(); joint.exclude_nodes_from_collision = true; main.add_child(joint); joint.global_position = at; joint.node_a = joint.get_path_to(self); joint.node_b = joint.get_path_to(t); towing = t; t.tower = self; t.weigh()
func unhook() -> void:
	if towing: joint.queue_free(); towing.tower = null; towing.weigh(); towing = null
func _physics_process(dt: float) -> void:
	var B := global_basis; var fwd := B.z; speed = linear_velocity.dot(fwd); before = linear_velocity if linear_velocity.length() > before.length() * .8 else before * .8; ground = 0; slip = 0.0; var free := tower == null
	if sleeping and not driven and free: return
	st = lerpf(st, steer * lerpf(s.steer, s.tight, clampf(absf(speed) / s.top, 0, 1)), 1.0 - exp(-dt * 6.5)); var on: bool = driven and absf(throttle) > 0.05 and not dry(); if towing: towing.brakes = driven and throttle * speed < -.4
	if on or (driven and absf(steer) > .1): sleeping = false
	# engine: full pull until the power runs out, a short gap at each gear change
	shift = maxf(0.0, shift - dt); var gs: Array = s.gears; var v := absf(speed)
	if gear < gs.size() - 1 and v > gs[gear] * .96: gear += 1; shift = .28
	elif gear > 0 and v < gs[gear - 1] * .72: gear -= 1; shift = .18
	rpm = lerpf(rpm, clampf(v / gs[gear], .12, 1.05) if driven and not dry() else 0.0, dt * 7.0)
	var drive := 0.0; var braking := driven and throttle * speed < -.6; if on and not braking: drive = throttle * minf(s.pull, s.power / maxf(v, 1.0)) * (0.15 if shift > 0 else 1.0) * clampf((s.top * limit * (1.0 if throttle > 0 else .38) - v) * .8, 0.0, 1.0)
	if driven and fuel > 0: fuel = maxf(0.0, fuel - s.burn * dt * (.08 + .92 * absf(drive) * maxf(v, 1.0) / s.power + (.25 if kind == "combine" and main.farm and main.farm.thresh else 0.0)))
	if v > 1.5: mired = 0.0
	elif drive != 0.0 and v < .4 and not hand: mired += dt
	var driving := 0; for w: Array in s.wheels: driving += w[4]
	var sp := get_world_3d().direct_space_state; var hits := []; var n := wheels.size()
	for i in n: # springs first, so the anti-roll bar can compare both sides
		var w: Array = s.wheels[i]; var R: float = w[2]; var top := to_global(Vector3(w[0], R + UP, w[1])); var L: float = R + UP + w[5]; var q := PhysicsRayQueryParameters3D.create(top, top - B.y * L, 1, [get_rid()]); var h := sp.intersect_ray(q) if share[i] > 0.0 else {}; hits.append(h); comp[i] = L - top.distance_to(h.position) if h else 0.0
	for i in n:
		var w: Array = s.wheels[i]; var R: float = w[2]; var h: Dictionary = hits[i]; var wn := wheels[i]; var sa: float = st * w[3]; var turn := Basis(Vector3.UP, sa)
		if h.is_empty(): wn.position.y = lerpf(wn.position.y, R - w[5] * .9, dt * 12.0); spin[i] += speed / R * dt; surf[i] = 0.0; load_on[i] = 0.0; wn.basis = turn * Basis(Vector3.RIGHT, spin[i]); continue
		ground += 1; var x := comp[i]; var m := mass * share[i]; var k: float = m * 9.8 / w[5]; var c := 2.0 * sqrt(k * m); var r: Vector3 = h.position - global_position; var vp := linear_velocity + angular_velocity.cross(r - B * center_of_mass); var vn := vp.dot(h.normal); var pair := i ^ 1; var N := k * x * (1.0 + maxf(0.0, x / w[5] - 1.8) * 1.6) - c * vn * (0.26 if vn < 0 else 0.40)
		if pair < n and s.wheels[pair][0] != 0.0: N += (x - comp[pair]) * s.arb * m / 480.0 * .25
		N = clampf(N, 0.0, m * 40.0); load_on[i] = N; var d := fwd.rotated(B.y, sa); d = (d - h.normal * d.dot(h.normal)).normalized(); var side: Vector3 = h.normal.cross(d); var vl := vp.dot(d); var vs := vp.dot(side); surf[i] = main.soil(h.position.x, h.position.z); var mu := lerpf(0.95, 0.80, surf[i])
		var fx: float = drive * w[4] / maxi(driving, 1); var hold := clampf(vl * m / dt * 0.4, -m * s.brake, m * s.brake)
		if braking or brakes: fx = -hold * absf(throttle if driven else .8)
		elif hand and w[3] == 0: fx = -hold; mu *= .6
		elif not driven and free: fx = -hold * .7 # parked
		else: fx -= clampf(vl * m / dt * .5, -1.0, 1.0) * m * (.13 + .25 * surf[i]) # rolling drag, worse on soft ground
		var F := Vector2(fx, -vs * m / dt * 0.30); var lim := N * mu
		if F.length() > lim: slip = maxf(slip, clampf(F.length() / maxf(lim, 1.0) - 1.0, 0, 1) * clampf(absf(vs) * .5 + v * .06, 0, 1)); F = F.normalized() * lim
		apply_force(h.normal * N, r); apply_force(d * F.x + side * F.y, r + B.y * R * .2); spin[i] += vl / R * dt; wn.position.y = R + x - w[5]; wn.basis = turn * Basis(Vector3.RIGHT, spin[i])
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.9)
	still = still + dt if not driven and free and ground >= mini(4, wheels.size()) and linear_velocity.length() < 0.05 and angular_velocity.length() < 0.04 else 0.0 # a bounce also stops for an instant
	if still > 0.6: sleeping = true
