class_name Rig extends Node3D
## One skinned animal or person. A boot that is down stays where it was put, and the hip, knee and ankle follow; hands go to the thing they hold. Jolt moves bodies, this moves limbs.
var sk: Skeleton3D; var b := {}; var rest := {}; var ph := 0.0; var graze := 0.0; var look := 0.0; var t := randf() * 9.0; var mesh: MeshInstance3D; var tw := 0.0
var suit: Node
var soft := 0.0; var ease_ := 1.0; var low := 0.0; var dip := 0.0; var air := 0.0; var lean := 0.0; var gaze := Vector2.ZERO; var foot := PackedFloat32Array([0.0, 0.0]) # only the player: how fast poses blend, crouch, landing, jump, leaning into a turn, where the eyes go, ground under each boot
var legs: Array = []; var going := false; var sink := 0.0; var hop := 0.0; var side := 0.0; var since := 9.0; var last := "" # boots on the ground, and how far the hips come down so that both can reach it
var ground := Callable() # height of the ground at a spot in the world; without one it is flat at the feet
var hold := {} # what the hands are on: two palm spots with the way the fingers and the palm point, in the world; w: how firmly
var bow := 0.0 # bending down to something on the ground
func _init(scene: PackedScene, mat: Material) -> void: wear(scene, mat)
func wear(scene: PackedScene, mat: Material) -> void: # called again when a young one grows up
	if suit: suit.free()
	suit = scene.instantiate(); add_child(suit); b.clear(); rest.clear(); sk = suit.find_children("*", "Skeleton3D", true, false)[0]; mesh = suit.find_children("*", "MeshInstance3D", true, false)[0]; mesh.set_surface_override_material(0, mat)
	for i in sk.get_bone_count(): b[sk.get_bone_name(i)] = i; rest[sk.get_bone_name(i)] = sk.get_bone_rest(i).origin
	legs.clear(); if b.has("ftL"): for n: String in ["L", "R"]: legs.append({n = n, at = Vector3.INF, yaw = 0.0, up = false, u = 0.0, from = Vector3.ZERO, fy = 0.0, tip = 0.0, ft = 0.0, rise = .06, to = Vector3.ZERO})
func rot(n: String, x: float, y := 0.0, z := 0.0) -> void:
	if not b.has(n): return
	var q := Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ).get_rotation_quaternion(); sk.set_bone_pose_rotation(b[n], q if ease_ >= 1.0 else sk.get_bone_pose_rotation(b[n]).slerp(q, ease_))
func lift(y: float) -> void: var p: Vector3 = rest.body + Vector3(0, y, 0); sk.set_bone_pose_position(b.body, p if ease_ >= 1.0 else sk.get_bone_pose_position(b.body).lerp(p, ease_))
## Four legs: walk is four beats, trot moves diagonal pairs, canter rolls in three beats with the back rocking.
func quad(v: float, dt: float, k := 1.0, turn := 0.0) -> void:
	t += dt; var tr := smoothstep(1.7, 2.6, v / k); var ca := smoothstep(5.2, 7.5, v / k); var w := v / k
	ph += TAU * w / (1.75 + w * 0.40) * dt if v > 0.03 else 0.0
	var amp := clampf(w / 1.2, 0, 1) * 0.36 + clampf((w - 1.8) / 9.0, 0, 1) * 0.40
	var off := {"buL": 0.0, "fuL": lerpf(lerpf(1.571, PI, tr), 3.9, ca), "buR": lerpf(PI, 0.9, ca), "fuR": lerpf(lerpf(4.712, TAU, tr), 2.7, ca)}
	for n: String in off:
		var a: float = ph + off[n]; var s := sin(a); var sw := maxf(0.0, -cos(a)); var fore := n[0] == "f"
		rot(n, s * amp - (sw * amp * 0.35 if fore else 0.0)); rot(("fl" if fore else "bl") + n[2], sw * amp * (1.9 if fore else 0.9) + (0.0 if fore else -maxf(0.0, s) * amp * 0.35))
	lift(absf(sin(ph + 0.4)) * amp * lerpf(0.05, 0.12, tr)); rot("body", sin(ph + 0.6) * 0.085 * ca, 0, -turn * 0.12 * clampf(w / 6.0, 0, 1))
	look = lerpf(look, turn, minf(1.0, dt * 3.0)); rot("neck", graze * 0.98 + sin(ph * (1.0 if ca > 0.5 else 2.0) + 0.8) * amp * 0.12 + ca * 0.16, look * 0.45); rot("head", graze * (0.40 + 0.05 * sin(t * 5.0)) - 0.05 - ca * 0.08, look * 0.35)
	rot("tail", -0.25 * clampf(w / 8.0, 0, 1), 0, sin(t * 1.7) * 0.18 * (1.6 if sin(t * 0.31) > 0.0 else 0.35))
func walk(v: float, dt: float, pose := "") -> void:
	t += dt; if legs.is_empty(): ph += TAU * v / (1.25 + v * 0.36) * dt if v > 0.03 else 0.0
	var a := clampf(v / 1.6, 0, 1) * 0.42 + clampf((v - 2.0) / 5.0, 0, 1) * 0.42; var run := smoothstep(2.6, 4.5, v)
	ease_ = 1.0 - exp(-dt * soft) if soft > 0.0 else 1.0; if soft > 0.0: rot("head", gaze.y, gaze.x)
	if legs and pose != last:
		if pose in ["sit", "bars", "kneel", "ride", "vault"]: for n: String in ["ftL", "ftR", "haL", "haR", "chest"]: sk.set_bone_pose_rotation(b[n], Quaternion.IDENTITY)
		elif last in ["sit", "bars", "kneel", "ride", "vault"]: for L: Dictionary in legs: L.at = Vector3.INF
		last = pose
	if pose == "sit":
		lift(0); rot("body", 0.02 + sin(t * 1.4) * .006)
		for n: String in ["L", "R"]:
			var s := 1.0 if n == "L" else -1.0; rot("bu" + n, -1.42, 0, s * 0.16); rot("bl" + n, 1.25); rot("fu" + n, -0.80, 0, s * 0.02); rot("fl" + n, -0.62)
		return
	if pose == "bars": # on the quad: feet on the boards, hands on the grips; found by src/bars.py
		lift(0); rot("body", .13)
		for n: String in ["L", "R"]: var s := 1.0 if n == "L" else -1.0; rot("bu" + n, -1.35, 0, s * .40); rot("bl" + n, 1.45); rot("fu" + n, -.40, 0, s * .19); rot("fl" + n, -.83)
		return
	if pose == "kneel": # one knee down beside the cow, hands working in turn
		lift(-.40); rot("body", .42)
		for n: String in ["L", "R"]: var s := 1.0 if n == "L" else -1.0; rot("bu" + n, -1.75 if n == "L" else -.35, 0, s * .16); rot("bl" + n, 1.75 if n == "L" else 1.9); rot("fu" + n, -1.05 + sin(t * 9.0 + (0.0 if n == "L" else PI)) * .10, 0, s * -.10); rot("fl" + n, -.35)
		return
	if pose == "ride":
		lift(0); rot("body", 0.05 + clampf(v / 11.0, 0, 1) * 0.22 + sin(tw + 0.9) * 0.05 * clampf(v / 7.0, 0, 1))
		for n: String in ["L", "R"]:
			var s := 1.0 if n == "L" else -1.0; rot("bu" + n, -1.15, 0, s * 0.52); rot("bl" + n, 1.2); rot("fu" + n, -0.38 + sin(tw) * 0.10 * clampf(v / 7.0, 0, 1), 0, s * 0.08); rot("fl" + n, -0.95)
		return
	if pose == "vault": # one hand on the rail, legs drawn up and swung over
		var k := sin(clampf(tw, 0, 1) * PI); lift(-.04 * k); rot("body", .12 + .42 * k, 0, -.20 * k)
		for n: String in ["L", "R"]: var s := 1.0 if n == "L" else -1.0; rot("bu" + n, -.15 - (1.45 if n == "L" else 1.15) * k, 0, s * .10 + .25 * k); rot("bl" + n, .15 + 1.55 * k); rot("fu" + n, -.55 * k if n == "R" else -.9 * k, 0, s * (.12 + .45 * k)); rot("fl" + n, -.15 - (.10 if n == "R" else .8) * k)
		return
	var c := maxf(maxf(low, dip * .6), bow); var idle := (1.0 - smoothstep(.1, .8, v)) * float(soft > 0.0)
	if legs: torso(v, a, run, c, idle); stride(v, dt, run, c)
	else: stroll(v, a, run, c, idle)
	for n: String in ["L", "R"]:
		var s := 1.0 if n == "L" else -1.0; var q := ph + (0.0 if n == "L" else PI); var w := sin(q)
		if legs: w = -cos(ph - .35 + (0.0 if n == "L" else PI)) # arm and leg of one side go opposite ways
		if pose == "carry" and not legs: rot("fu" + n, -.75, 0, s * .1); rot("fl" + n, -.95); continue
		if pose == "basket" and n == "R": rot("fu" + n, -.35, 0, -.05); rot("fl" + n, -.95); continue
		if pose == "chop": var up := sin(clampf(tw * 1.5, 0, 1) * PI * .5) * (1.0 - smoothstep(.82, 1.0, tw)); rot("fu" + n, -.75 - up * 1.75, 0, -s * .38); rot("fl" + n, -.45 - up * .5); rot("chest" if legs else "body", .16 - up * .22, (.35 * up)); continue
		if pose == "work": rot("fu" + n, -.95 + sin(t * 3.0 + (0.0 if n == "L" else 1.2)) * .16, 0, s * -.12); rot("fl" + n, -.70); continue
		if pose == "rifle": rot("fu" + n, -.7 if n == "R" else -1.0, 0, -s * .28); rot("fl" + n, -.95); continue
		rot("fu" + n, -w * a * 0.8 * (1.0 - air) - c * .35 - air * .35, 0, s * (0.05 + 0.02 * sin(t * 1.6) + air * .42)); rot("fl" + n, -0.16 - a * 0.35 - run * 0.95 - c * .5 - air * .4)
func stroll(v: float, a: float, run: float, c: float, idle: float) -> void: # people without ankles: the older swing
	var th := c * .95; var kn := c * 1.65; var down := .44 * (1.0 - cos(th)) + .43 * (1.0 - cos(kn - th)); var base := minf(foot[0], foot[1])
	lift(-absf(cos(ph)) * a * 0.05 + sin(t * 1.6) * 0.004 - down + minf(base, 0.0)); rot("body", clampf(v / 7.0, 0, 1) * 0.13 + run * .07 + c * .42, sin(ph) * a * 0.12, -lean + sin(t * .55) * .018 * idle)
	for n: String in ["L", "R"]:
		var s := 1.0 if n == "L" else -1.0; var q := ph + (0.0 if n == "L" else PI); var w := sin(q); var sw := maxf(0.0, -cos(q)); rot("bu" + n, w * a - sw * a * 0.3 - th, 0, lean * .6 + s * c * .10); rot("bl" + n, sw * a * 1.75 + maxf(0.0, w) * a * 0.25 + 0.03 + kn)
# ---- people with ankles and wrists
const LEG := .858 # hip to ankle with the knee not quite straight
const SPREAD := .105 # how far each boot stands from the middle
static func new_cycle(v: float) -> float: return (.80 + .36 * v) / v # seconds
func span(v: float) -> float: return .80 + .36 * v # metres in one full cycle of two steps
func duty(v: float) -> float: return lerpf(.62, .28, smoothstep(1.2, 5.0, v)) # the part of it each boot is on the ground
func torso(v: float, a: float, run: float, c: float, idle: float) -> void: # hips and shoulders turn against each other, weight goes over the boot that stands
	var k := clampf(v / 1.4, 0, 1); var s := cos(ph - PI * .25); var load_ := clampf(float(hold.get("mass", 0.0)) / 30.0, 0, 1)
	rot("body", clampf(v / 7.0, 0, 1) * .07 + run * .10 + c * .34, -s * k * lerpf(.09, .14, run), -lean - sin(ph - PI * .25) * k * .022 + sin(t * .55) * .014 * idle)
	rot("chest", c * .30 - load_ * .07 * (1.0 - c) + sin(t * 1.5) * .006, s * k * lerpf(.17, .30, run) * (1.0 - load_ * .7), sin(ph - PI * .25) * k * .018)
func stride(v: float, dt: float, run: float, c: float) -> void:
	var G := Transform3D(global_basis.orthonormalized(), global_position); var I := G.affine_inverse(); var yaw := atan2(G.basis.z.x, G.basis.z.z); var S := span(v); var d := duty(v); var moving := v > .12 and air < .5; since += dt
	if moving and not going: ph = TAU * d + .01; since = 0.0 # the left boot leaves first
	if going and not moving: since = 0.0
	going = moving; ph += TAU * v / S * dt if moving else 0.0
	for i in 2:
		var L: Dictionary = legs[i]; var s := 1.0 if i == 0 else -1.0; var home := Vector3(s * (SPREAD - .025 * run), 0, .01)
		if L.at == Vector3.INF or not L.up and (I * (L.at as Vector3)).distance_to(home) > 1.15 or air > .5: L.at = floor_at(G * home); L.yaw = yaw; L.up = false; L.tip = 0.0
		var q := fposmod(ph / TAU + i * .5, 1.0)
		if moving:
			var reach := S * d * .46 # lands this far in front of the hips, leaves a little further behind them
			if q < d:
				if L.up: L.up = false; L.at = floor_at(G * Vector3(home.x, 0, reach)); L.yaw = yaw + s * .09
				var r := q / d; L.tip = -lerpf(.30, .06, run) * (1.0 - smoothstep(0.0, .20, r)) + lerpf(.62, .85, run) * pow(smoothstep(.50, 1.0, r), 1.5) * clampf(v / 1.2, .3, 1)
			else:
				if not L.up: L.up = true; L.from = I * (L.at as Vector3); L.fy = wrapf(L.yaw - yaw, -PI, PI); L.ft = L.tip; L.u = 0.0
				L.u = (q - d) / (1.0 - d); L.rise = lerpf(.045 + .02 * v, .30, run); L.to = Vector3(home.x, 0, reach)
		else:
			L.tip = lerpf(L.tip, 0.0, 1.0 - exp(-dt * 12.0)) if not L.up else L.tip
			if L.up: L.u += dt / .30; L.to = home; L.rise = .05
			elif not legs[1 - i].up: # one boot at a time comes back under him, also when he turns on the spot
				var off := I * (L.at as Vector3) - home; off.y = 0; if off.length() > .075 or absf(wrapf(L.yaw - yaw - s * .09, -PI, PI)) > .55: L.up = true; L.u = 0.0; L.to = home; L.from = I * (L.at as Vector3); L.fy = wrapf(L.yaw - yaw, -PI, PI); L.ft = L.tip
			if L.up and L.u >= 1.0: L.up = false; L.at = floor_at(G * home); L.yaw = yaw + s * .09; L.tip = 0.0
	# where each ankle has to be
	var goal: Array = []; var drop := 9.0; var next_ := 0.0
	for i in 2:
		var L: Dictionary = legs[i]; var p: Vector3; var tip: float = L.tip; var ya: float = wrapf(L.yaw - yaw, -PI, PI)
		if L.up:
			var u: float = clampf(L.u, 0, 1); var e := u * u * (3.0 - 2.0 * u); p = (L.from as Vector3).lerp(L.to, lerpf(e, u, .25)); var gy: float = (I * floor_at(G * Vector3(p.x, 0, p.z))).y; p.y = maxf(lerpf((L.from as Vector3).y, gy, e), gy) + L.rise * pow(sin(PI * pow(u, .75)), 1.3)
			tip = lerpf(L.ft, -lerpf(.30, .06, run) if going else 0.0, smoothstep(.15, .9, u)); ya = lerp_angle(L.fy, (1.0 if i == 0 else -1.0) * .09, e)
		else: p = I * (L.at as Vector3)
		var hz := -.085 if tip < 0 else .135; var F := Basis(Vector3.UP, ya); var an: Vector3 = p + F * (Vector3(0, 0, hz) + Basis(Vector3.RIGHT, tip) * Vector3(0, .10, -hz)); goal.append([an, F * Basis(Vector3.RIGHT, tip)])
		if not L.up or not going: var hx := Vector2(an.x - (.1 if i == 0 else -.1), an.z + .01).length(); drop = minf(drop, an.y + sqrt(maxf(LEG * LEG - hx * hx, .05)) - rest.buL.y - rest.body.y)
		elif L.u > .4: # the boot that is about to land: the hips begin to come down for it
			var z: Vector3 = L.to; var hx := Vector2(z.x - (.1 if i == 0 else -.1), z.z - .04).length(); next_ = minf(0.0, .11 + sqrt(maxf(LEG * LEG - hx * hx, .05)) - rest.buL.y - rest.body.y) * smoothstep(.4, 1.0, L.u)
	var fold := .44 * (1.0 - cos(c * .95)) + .43 * (1.0 - cos(c * .7)); var down_ := drop < 8.0; drop = (minf(drop, 0.0) - fold) if down_ else sink; sink = lerpf(sink, minf(drop, next_ - fold), 1.0 - exp(-dt * (26.0 if minf(drop, next_ - fold) < sink else 9.0))); hop = lerpf(hop, 0.0 if down_ else .07 * run, 1.0 - exp(-dt * 16.0))
	var over: float = clampf(-sin(ph - PI * .25) * .5 + .5, 0, 1); side = lerpf(side, (over - .5) * -.05 * clampf(v / 1.0, 0, 1) * (1.0 - run * .5), 1.0 - exp(-dt * 12.0))
	sk.set_bone_pose_position(b.body, rest.body + Vector3(side, (minf(sink + hop, drop) if down_ else sink + hop) + (sin(t * 1.5) - 1.0) * .003, -c * .16))
	var Bo := sk.get_bone_pose(b.body); var J := Bo.affine_inverse(); var qb := Bo.basis.get_rotation_quaternion()
	for i in 2:
		var n: String = legs[i].n; var s := 1.0 if i == 0 else -1.0; var q := bend("bu" + n, "bl" + n, "ft" + n, rest["bu" + n], J * (goal[i][0] as Vector3), qb.inverse() * Vector3(s * (.10 + c * .5), .1, 1.0), 1.0)
		if air > .01: # drawn up in a jump
			var ar := air * (1.0 if i == 0 else .55); q[0] = q[0].slerp(Quaternion(Vector3.RIGHT, -ar * .75), air); q[1] = q[1].slerp(Quaternion(Vector3.RIGHT, .1 + ar * 1.15), air)
		sk.set_bone_pose_rotation(b["bu" + n], q[0]); sk.set_bone_pose_rotation(b["bl" + n], q[1]); var want := (goal[i][1] as Basis).get_rotation_quaternion(); sk.set_bone_pose_rotation(b["ft" + n], ((qb * q[0] * q[1]).inverse() * want).slerp(Quaternion(Vector3.RIGHT, .35), air))
func floor_at(p: Vector3) -> Vector3: return Vector3(p.x, ground.call(p) if ground.is_valid() else global_position.y, p.z)
func frame_(y: Vector3, front: Vector3) -> Basis: var x := y.cross(front).normalized(); return Basis(x, y, x.cross(y)) # y along the limb, towards its root; z to the side the joint opens away from
func bend(up_: String, lo: String, end: String, root: Vector3, aim: Vector3, pole: Vector3, way: float) -> Array: # two bones that reach for a spot: the knee or the elbow goes towards the pole
	var a: Vector3 = rest[lo]; var z: Vector3 = rest[end]; var l1 := a.length(); var l2 := z.length(); var d := aim - root; var far := clampf(d.length(), absf(l1 - l2) + .02, l1 + l2 - .0015); var u := d.normalized(); var side_ := (pole - u * pole.dot(u)).normalized(); var k := acos(clampf((l1 * l1 + far * far - l2 * l2) / (2.0 * l1 * far), -1, 1))
	var v1 := u * cos(k) + side_ * sin(k); var v2 := (u * far - v1 * l1).normalized(); var q1 := (frame_(-v1, side_ * way) * frame_(-a.normalized(), Vector3.BACK).inverse()).get_rotation_quaternion(); var q2 := (frame_(-v2, side_ * way) * frame_(-z.normalized(), Vector3.BACK).inverse()).get_rotation_quaternion(); return [q1, q1.inverse() * q2]
func grip() -> void: # both palms on the thing in his arms
	var G := Transform3D(global_basis.orthonormalized(), global_position); var I := G.affine_inverse(); var Bo := sk.get_bone_pose(b.body) * sk.get_bone_pose(b.chest); var J := Bo.affine_inverse(); var qc := Bo.basis.get_rotation_quaternion(); var w: float = hold.get("w", 1.0)
	for i in 2:
		var h: Array = hold.hands[i]; if h.is_empty(): continue
		var n := "L" if i == 0 else "R"; var s := 1.0 if i == 0 else -1.0; var fi: Vector3 = (I.basis * (h[1] as Vector3)).normalized(); var pa: Vector3 = (I.basis * (h[2] as Vector3)).normalized(); var wrist: Vector3 = I * (h[0] as Vector3) - fi * .085 - pa * .022
		var q := bend("fu" + n, "fl" + n, "ha" + n, rest["fu" + n], J * wrist, qc.inverse() * Vector3(s * .55, -.75, -.55), -1.0)
		var D := Basis(-fi, pa, (-fi).cross(pa)) * Basis(Vector3.UP, Vector3(-s, 0, 0), Vector3.UP.cross(Vector3(-s, 0, 0))).inverse(); var qh: Quaternion = (qc * q[0] * q[1]).inverse() * D.get_rotation_quaternion()
		for z: Array in [["fu" + n, q[0]], ["fl" + n, q[1]], ["ha" + n, qh]]: sk.set_bone_pose_rotation(b[z[0]], sk.get_bone_pose_rotation(b[z[0]]).slerp(z[1], w))
func palm(i: int) -> Vector3: var n: String = "haL" if i == 0 else "haR"; return sk.global_transform * (sk.get_bone_global_pose(b[n]) * (Vector3(0, -.085, 0) + Vector3(-.022 if i == 0 else .022, 0, 0))) # for the checks
func sole(i: int) -> Vector3: var n: String = "ftL" if i == 0 else "ftR"; return sk.global_transform * (sk.get_bone_global_pose(b[n]) * Vector3(0, -.10, .135 if legs[i].tip > 0 else -.085)) # the part that is down: ball or heel
