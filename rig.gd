class_name Rig extends Node3D
## One skinned animal or person. A boot that is down stays where it was put, and the hip, knee and ankle follow; hands go to the thing they hold. Jolt moves bodies, this moves limbs.
var sk: Skeleton3D; var b := {}; var rest := {}; var ph := 0.0; var graze := 0.0; var look := 0.0; var t := randf() * 9.0; var mesh: MeshInstance3D; var tw := 0.0
var suit: Node
var soft := 0.0; var ease_ := 1.0; var low := 0.0; var dip := 0.0; var air := 0.0; var lean := 0.0; var gaze := Vector2.ZERO; var foot := PackedFloat32Array([0.0, 0.0]) # only the player: how fast poses blend, crouch, landing, jump, leaning into a turn, where the eyes go, ground under each boot
var legs: Array = []; var going := false; var sink := 0.0; var hop := 0.0; var side := 0.0; var since := 9.0; var last := "" # boots on the ground, and how far the hips come down so that both can reach it
var ground := Callable() # height of the ground at a spot in the world; without one it is flat at the feet
var hold := {} # what the hands are on: two palm spots with the way the fingers and the palm point, in the world; w: how firmly
var bow := 0.0 # bending down to something on the ground
var paws: Array = []; var tall := 1.0; var fore_ := 0.0; var hind_ := 0.0; var yaw_ := INF; var spin := 0.0; var base := [9.0, 9.0]; var over_ := 0.0; var calm := 0; var stood := Vector3.INF; var tilt := 0.0; var fine := true; var was_fine := false # four legs: hind left, fore left, hind right, fore right; how far shoulders and hips are down; fine: near enough for hooves that hold the ground
static var land := Callable() # height of the open ground, for every animal
func _init(scene: PackedScene, mat: Material) -> void: wear(scene, mat)
func wear(scene: PackedScene, mat: Material) -> void: # called again when a young one grows up
	if suit: suit.free()
	suit = scene.instantiate(); add_child(suit); b.clear(); rest.clear(); sk = suit.find_children("*", "Skeleton3D", true, false)[0]; mesh = suit.find_children("*", "MeshInstance3D", true, false)[0]; mesh.set_surface_override_material(0, mat)
	for i in sk.get_bone_count(): b[sk.get_bone_name(i)] = i; rest[sk.get_bone_name(i)] = sk.get_bone_rest(i).origin
	paws.clear(); if b.has("loin"):
		for n: String in ["bL", "fL", "bR", "fR"]:
			var u := n[0] + "u" + n[1]; var l := n[0] + "l" + n[1]; var o: String = ("fo" if n[0] == "f" else "ho") + n[1]; var root: Vector3 = rest.body + rest[u] + (rest.loin if n[0] == "b" else Vector3.ZERO); var j: Vector3 = root + rest[l] + rest[o]
			paws.append({u = u, l = l, o = o, fore = n[0] == "f", root = root, home = Vector3(j.x, 0, j.z), jy = j.y, long = ((rest[l] as Vector3).length() + (rest[o] as Vector3).length()) * .996, at = Vector3.INF, yaw = 0.0, up = false, free = false, u_ = 0.0, q0 = 0.0, from = Vector3.ZERO, p = Vector3.ZERO, tip = 0.0, ft = 0.0, fy = 0.0, gap = 9.0, to = Vector3.ZERO})
		tall = (paws[0].root.y + paws[1].root.y) * .5; bow_neck(); fore_ = 0.0; hind_ = 0.0
	legs.clear(); if b.has("ftL"): for n: String in ["L", "R"]: legs.append({n = n, at = Vector3.INF, yaw = 0.0, up = false, u = 0.0, from = Vector3.ZERO, fy = 0.0, tip = 0.0, ft = 0.0, rise = .06, to = Vector3.ZERO})
func rot(n: String, x: float, y := 0.0, z := 0.0) -> void:
	if not b.has(n): return
	var q := Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ).get_rotation_quaternion(); sk.set_bone_pose_rotation(b[n], q if ease_ >= 1.0 else sk.get_bone_pose_rotation(b[n]).slerp(q, ease_))
func lift(y: float) -> void: var p: Vector3 = rest.body + Vector3(0, y, 0); sk.set_bone_pose_position(b.body, p if ease_ >= 1.0 else sk.get_bone_pose_position(b.body).lerp(p, ease_))
## Four legs: walk is four beats, trot moves diagonal pairs, canter rolls in three beats with the back rocking.
func quad(v: float, dt: float, k := 1.0, turn := 0.0) -> void:
	if paws:
		if fine and is_inside_tree(): was_fine = true; hooves(v, dt, turn); return
		if was_fine: was_fine = false; yaw_ = INF; sk.reset_bone_poses(); for L: Dictionary in paws: L.at = Vector3.INF
	t += dt; var tr := smoothstep(1.7, 2.6, v / k); var ca := smoothstep(5.2, 7.5, v / k); var w := v / k
	ph += TAU * w / (1.75 + w * 0.40) * dt if v > 0.03 else 0.0
	var amp := clampf(w / 1.2, 0, 1) * 0.36 + clampf((w - 1.8) / 9.0, 0, 1) * 0.40
	var off := {"buL": 0.0, "fuL": lerpf(lerpf(1.571, PI, tr), 3.9, ca), "buR": lerpf(PI, 0.9, ca), "fuR": lerpf(lerpf(4.712, TAU, tr), 2.7, ca)}
	for n: String in off:
		var a: float = ph + off[n]; var s := sin(a); var sw := maxf(0.0, -cos(a)); var fore := n[0] == "f"
		rot(n, s * amp - (sw * amp * 0.35 if fore else 0.0)); rot(("fl" if fore else "bl") + n[2], sw * amp * (1.9 if fore else 0.9) + (0.0 if fore else -maxf(0.0, s) * amp * 0.35))
	lift(absf(sin(ph + 0.4)) * amp * lerpf(0.05, 0.12, tr)); rot("body", sin(ph + 0.6) * 0.085 * ca, 0, -turn * 0.12 * clampf(w / 6.0, 0, 1))
	look = lerpf(look, turn, minf(1.0, dt * 3.0)); neck_(sin(ph * (1.0 if ca > 0.5 else 2.0) + 0.8) * amp * 0.12 + ca * 0.16, -ca * 0.08)
	rot("tail", -0.25 * clampf(w / 8.0, 0, 1), 0, sin(t * 1.7) * 0.18 * (1.6 if sin(t * 0.31) > 0.0 else 0.35))
## Near the camera every hoof that is down stays on its spot. Walk: four beats, hind then fore on one side; trot: diagonal pairs; canter: three beats. All sizes go by the length of the leg.
func hooves(v: float, dt: float, turn: float) -> void:
	t += dt; var G := global_transform; var I := G.affine_inverse(); var s := maxf(.01, G.basis.y.length()); var w := v / s; var yaw := atan2(G.basis.z.x, G.basis.z.z)
	if yaw_ == INF: yaw_ = yaw
	spin = lerpf(spin, clampf(wrapf(yaw - yaw_, -PI, PI) / maxf(dt, .001), -3.0, 3.0), 1.0 - exp(-dt * 10.0)); yaw_ = yaw
	var H := tall; var eff := maxf(w, absf(spin) * H * .55); var n := eff / sqrt(9.8 * H); var tr := smoothstep(.62, .85, n); var ca := smoothstep(1.35, 1.75, n); var S := H * maxf(.42, 2.3 * pow(n, .6)); var d := minf(lerpf(lerpf(lerpf(.72, .62, n / .6), .46, tr), .34, ca), .90 * H / S); var moving := eff > .035 * sqrt(H) * 3.1
	var off: Array[float] = [0.0, lerpf(lerpf(.75, .5, tr), .70, ca), lerpf(.5, .30, ca), lerpf(lerpf(.25, 0.0, tr), 0.0, ca)]
	if moving and not going: ph = TAU * (d + .001)
	going = moving; if moving: ph += TAU * eff / S * dt
	calm = calm + 1 if not moving and absf(spin) < .01 and G.origin.distance_squared_to(stood) < 1e-6 else 0; stood = G.origin
	if calm > 90 and not paws.any(func(L: Dictionary) -> bool: return L.up): heads(0.0, turn, 0.0, 0.0, 0.0, dt); return # standing still: only the head and the tail have anything to do
	var T := S * d / maxf(eff, .01); var rise := H * (.075 + .05 * tr + .07 * ca); var toe := H * .075; var busy := false
	for L: Dictionary in paws: busy = busy or L.up
	for i in 4:
		var L: Dictionary = paws[i]; var home: Vector3 = L.home; var q := fposmod(ph / TAU + off[i], 1.0)
		var away := INF if L.at == Vector3.INF else Vector2((I * (L.at as Vector3)).x - home.x, (I * (L.at as Vector3)).z - home.z).length()
		if away > H * 1.5: L.at = spot(G * home); L.yaw = yaw; L.up = false; L.free = false; L.tip = 0.0; away = 0.0
		var to := Basis(Vector3.UP, clampf(spin * T * .5, -.6, .6)) * home + Vector3(0, 0, minf(w * T * .5, H * .46)) if moving else home
		if moving: # only as far as the leg can reach from where the hip is now
			var root: Vector3 = L.root; var down_: float = fore_ if L.fore else hind_; var tall_: float = root.y + down_ - L.jy - (I * spot(G * to)).y; var r_ := sqrt(maxf(L.long * L.long - tall_ * tall_, H * H * .01)) + H * (.09 if L.fore else .06); var o_ := Vector2(to.x - root.x, to.z - root.z); o_ = o_.limit_length(r_ * (1.0 - .16 * ca)); to = Vector3(root.x + o_.x, 0, root.z + o_.y)
		L.to = to
		if not L.up:
			var far: bool = away > H * .66
			if moving and not far: # lifts before the leg runs out of length
				var h_: Vector3 = I * (L.at as Vector3) + Vector3(0, 0, toe) + Basis(Vector3.RIGHT, L.tip) * Vector3(0, L.jy, -toe); var ro: Vector3 = L.root; var z_: float = ro.z + (clampf((h_.z - home.z) / (H * .45), -1, 1) * H * (.10 if L.fore else .07)); var hi: float = ro.y + (fore_ if L.fore else hind_) - h_.y; var full: float = L.long / .996 - .001
				var gap := Vector2(h_.x - ro.x, h_.z - z_).length(); far = gap > L.gap and (gap + (gap - L.gap) * 1.5 > sqrt(maxf(full * full - hi * hi, 0.0)) or gap > H * .30); L.gap = gap
			var go_ := moving and q >= d and (q - d) / (1.0 - d) < .5
			if not moving and not busy and away > H * .17: far = true; busy = true
			if far or go_: L.up = true; L.free = not go_ and (not moving or q < d * .5); L.q0 = q; L.u_ = 0.0; L.from = I * (L.at as Vector3); L.fy = wrapf(L.yaw - yaw, -PI, PI); L.ft = L.tip
			elif moving: L.tip = .85 * pow(smoothstep(.60, 1.0, clampf(q / d, 0, 1)), 1.4) * clampf(n / .25, .3, 1.0) if q < d else L.tip
			else: L.tip = lerpf(L.tip, 0.0, 1.0 - exp(-dt * 10.0))
		if L.up:
			if moving and not L.free: L.u_ = 1.0 if q < L.q0 - .02 else maxf(L.u_, (q - L.q0) / maxf(.05, 1.0 - L.q0))
			else: L.free = true; L.u_ += dt / lerpf(.42, .22, tr)
			if L.u_ >= 1.0: L.up = false; L.free = false; L.gap = 9.0; L.at = spot(G * (to if L.u_ < 1.2 else L.p)); L.yaw = yaw + clampf(spin * T * .5, -.5, .5) * float(moving); L.tip = 0.0
			else:
				var u: float = L.u_; var e := u * u * (3.0 - 2.0 * u); var p: Vector3 = (L.from as Vector3).lerp(to, lerpf(e, u, .2)); var gy: float = (I * spot(G * Vector3(p.x, 0, p.z))).y; p.y = maxf(lerpf((L.from as Vector3).y, gy, e), gy) + rise * (1.0 if L.fore else .8) * pow(sin(PI * pow(u, .8)), 1.2); L.p = p
	# back and hips first, then how low shoulders and hips have to come so that every leg on the ground can reach
	var q1 := ph; var amp := clampf(n / .35, 0, 1) * float(moving); var lo := Basis.from_euler(Vector3(sin(ph + .9) * .09 * ca, sin(q1 + .4) * .045 * amp * (1.0 - ca) + clampf(-spin * .10, -.16, .16), sin(q1 - .6) * .035 * amp * (1.0 - ca))); sk.set_bone_pose_rotation(b.loin, lo.get_rotation_quaternion())
	var zf: float = paws[1].root.z; var zb: float = paws[0].root.z; var reach := clampf(minf(w * T * .5, H * .45) - H * .08, 0.0, H * .27); var had := [fore_, hind_]; var goal: Array = []; var roots: Array = []
	for k in 2: # shoulders and hips ride over the leg that stands: high when it is upright, lowest when the pair changes over; a trot bounces instead, a gallop rocks
		var L: Dictionary = paws[1 - k]; var g: float = (I * spot(G * Vector3(0, 0, zf if k == 0 else zb))).y; var th := ph + TAU * (off[1 - k] - maxf(0.0, d - .5) * .5); var sag: float = L.long - sqrt(L.long * L.long - reach * reach)
		var beat := -sag * minf(1.0, .72 + .62 * cos(2.0 * th)) * (1.0 - tr) + (-.022 - .014 * cos(2.0 * (ph + TAU * (off[1 - k] - d * .5)))) * H * tr * (1.0 - ca) + (sin(ph + (.4 if k == 0 else 3.3)) * .030 - .012) * H * ca
		var aim: float = g + minf(0.0, L.long - (L.root.y - L.jy)); base[k] = aim if absf(base[k] - aim) > H * .6 else lerpf(base[k], aim, 1.0 - exp(-dt * 12.0)); had[k] = base[k] + beat
	for i in 4:
		var L: Dictionary = paws[i]; var p: Vector3 = L.p if L.up else I * (L.at as Vector3); var tip: float = L.tip; var ya: float = wrapf(L.yaw - yaw, -PI, PI)
		if L.up: tip = L.ft * (1.0 - smoothstep(0.0, .5, L.u_)); ya = lerp_angle(L.fy, 0.0, smoothstep(0, 1, L.u_))
		var F := Basis(Vector3.UP, ya); var an := p + F * (Vector3(0, 0, toe) + Basis(Vector3.RIGHT, tip) * Vector3(0, L.jy, -toe)); goal.append([an, F * Basis(Vector3.RIGHT, tip)])
		var slide := clampf((an.z - L.home.z) / (H * .45), -1, 1) * H * (.10 if L.fore else .07); roots.append([Vector3.ZERO, slide])
	fore_ = had[0]; hind_ = had[1]; var pitch := -atan2(fore_ - hind_, zf - zb); var lift_ := lerpf(hind_, fore_, (0.0 - zb) / (zf - zb)); var bz: float = sin(t * 1.3) * H * .0015
	var lean_ := clampf(-spin * w * .05, -.14, .14) + sin(q1 - .9) * .018 * amp * (1.0 - tr); var qb := Quaternion.from_euler(Vector3(pitch, 0, lean_)); sk.set_bone_pose_rotation(b.body, qb); var pos: Vector3 = rest.body + Vector3(cos(q1 - 1.1) * H * .010 * amp * (1.0 - tr), lift_ - bz, 0); sk.set_bone_pose_position(b.body, pos)
	var over := 0.0
	for i in 4: # a leg that is short of length brings the body down that little bit, and one about to land does so in time
		var L: Dictionary = paws[i]; var k := smoothstep(.45, .97, L.u_) if L.up else 1.0; if k < .01: continue
		var an: Vector3 = goal[i][0] if not L.up else Vector3(L.to.x, (I * spot(G * (L.to as Vector3))).y + L.jy, L.to.z); var sl := Vector3(0, 0, roots[i][1] if not L.up else clampf((L.to.z - L.home.z) / (H * .45), -1, 1) * H * (.10 if L.fore else .07))
		var at_: Vector3 = pos + qb * ((rest[L.u] as Vector3) + sl if L.fore else (rest.loin as Vector3) + lo * ((rest[L.u] as Vector3) + sl)); var full: float = L.long / .996 - .001; over = maxf(over, (at_.y - an.y - sqrt(maxf(full * full - Vector2(an.x - at_.x, an.z - at_.z).length_squared(), H * H * .04))) * k)
	over_ = maxf(over, over_ * exp(-dt * 9.0)); pos.y -= over_; sk.set_bone_pose_position(b.body, pos)
	var B := Transform3D(Basis(qb), pos); var J := B.affine_inverse(); var ql := lo.get_rotation_quaternion(); var JL := (B * Transform3D(lo, rest.loin)).affine_inverse()
	for i in 4:
		var L: Dictionary = paws[i]; var fore: bool = L.fore; var root: Vector3 = rest[L.u] + Vector3(0, 0, roots[i][1]); sk.set_bone_pose_position(b[L.u], root)
		var qp := qb if fore else qb * ql; var r := bend(L.u, L.l, L.o, root, (J if fore else JL) * (goal[i][0] as Vector3), qp.inverse() * Vector3(0, 0, 1.0 if fore else -1.0), 1.0 if fore else -1.0)
		sk.set_bone_pose_rotation(b[L.u], r[0]); sk.set_bone_pose_rotation(b[L.l], r[1]); var hq_: Quaternion = (qp * r[0] * r[1]).inverse() * (goal[i][1] as Basis).get_rotation_quaternion()
		if L.up: hq_ = hq_.slerp(Quaternion(Vector3.RIGHT, .75 if fore else .5), pow(sin(PI * clampf(L.u_, 0, 1)), .8) * (1.0 - .9 * smoothstep(.6, 1.0, L.u_)))
		sk.set_bone_pose_rotation(b[L.o], hq_)
	heads(w, turn, amp, tr, ca, dt); tilt = pitch
var down_n := .98; var down_h := .4; var sink_n := 0.0; var askew := 0.0 # how far the neck turns, how the head turns against it, how far the shoulders let the neck down, so that the mouth meets the grass
func bow_neck() -> void:
	if not b.has("nape"): return
	var H := tall; var face_: Vector3 = rest.nose; askew = atan2(face_.x, face_.z); if absf(askew) < .25: askew = 0.0
	var best := 1e9; var root: Vector3 = (rest.body as Vector3) + (rest.neck as Vector3) # tries how far to bend: mouth in the grass first, then the less crooked pose
	for s_: float in [.08, .12, .17]: for steep: float in [.80, 1.0, 1.2]: for i in 55:
		var a := .5 + i * .03; var n1 := Basis(Vector3.RIGHT, a * .55); var n2 := Basis(Vector3.RIGHT, a); var dir := n2 * (rest.head as Vector3).normalized(); if dir.z < .04 or dir.y > .2: continue
		var p: Vector3 = root - Vector3(0, H * s_, 0) + n1 * (rest.nape as Vector3) + n2 * (rest.head as Vector3) + Basis(Vector3.RIGHT, steep) * face_
		var bad := absf(p.y - H * .12) + H * (.10 * (steep - .80) + .5 * (s_ - .08) + .25 * maxf(0.0, .34 - dir.z)); if bad < best: best = bad; down_n = a; down_h = steep - a; sink_n = H * s_
func neck_(add: float, tip: float) -> void:
	if not b.has("nape"): rot("neck", graze * .98 + add, look * .45); rot("head", graze * (.40 + .05 * sin(t * 5.0)) - .05 + tip, look * .35); return
	var g := minf(graze, 1.05); rot("neck", g * down_n * .55 + add * .6, look * .25); rot("nape", g * down_n * .45 + add * .4, look * .25); rot("head", g * (down_h + .05 * sin(t * 5.0)) - .05 * (1.0 - g) + tip, look * .30 - askew * (.5 + .5 * minf(1.0, g))); sk.set_bone_pose_position(b.neck, (rest.neck as Vector3) - Vector3(0, sink_n * g, 0))
func heads(w: float, turn: float, amp: float, tr: float, ca: float, dt: float) -> void:
	look = lerpf(look, turn, minf(1.0, dt * 3.0)); var nod := cos(2.0 * ph - 4.1) * .055 * amp * (1.0 - tr) + sin(ph + 1.9) * .10 * ca
	neck_(nod + ca * .16 - tilt * .6, -nod * .5 - ca * .08); rot("tail", -.25 * clampf(w / 8.0, 0, 1), 0, sin(t * 1.7) * .18 * (1.6 if sin(t * .31) > 0.0 else .35) + sin(ph) * .05 * amp)
func spot(p: Vector3) -> Vector3: return Vector3(p.x, ground.call(p) if ground.is_valid() else (land.call(p.x, p.z) if land.is_valid() else global_position.y), p.z)
func saddle() -> float: return (sk.get_bone_global_pose(b.body) * Vector3(0, .3, -.1)).y - rest.body.y - .3 if paws else 0.0 # how far the back has risen or sunk
func hoof(i: int) -> Vector3: var L: Dictionary = paws[i]; return sk.global_transform * (sk.get_bone_global_pose(b[L.o]) * Vector3(0, -L.jy, tall * .075)) # the tip of the hoof, for the checks
func walk(v: float, dt: float, pose := "") -> void:
	t += dt; if legs.is_empty(): ph += TAU * v / (1.25 + v * 0.36) * dt if v > 0.03 else 0.0
	var a := clampf(v / 1.6, 0, 1) * 0.42 + clampf((v - 2.0) / 5.0, 0, 1) * 0.42; var run := smoothstep(2.6, 4.5, v)
	ease_ = 1.0 - exp(-dt * soft) if soft > 0.0 else 1.0; if soft > 0.0 or legs: rot("head", gaze.y, gaze.x)
	if legs and pose != last:
		if pose in ["sit", "bars", "kneel", "ride", "vault"]: act = ""; act_w = 0.0; now_.clear()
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
	if legs: torso(v, a, run, c, idle); acting(dt, pose == "" and v < .1 and c < .05 and air < .05 and hold.is_empty()); mix_in(0, 3); stride(v, dt, run, c)
	else: stroll(v, a, run, c, idle)
	for n: String in ["L", "R"]:
		var s := 1.0 if n == "L" else -1.0; var q := ph + (0.0 if n == "L" else PI); var w := sin(q)
		if legs: rot("ha" + n, 0.0); w = -cos(ph - .35 + (0.0 if n == "L" else PI)) # arm and leg of one side go opposite ways
		if pose == "carry" and not legs: rot("fu" + n, -.75, 0, s * .1); rot("fl" + n, -.95); continue
		if pose == "basket" and n == "R": rot("fu" + n, -.35, 0, -.05); rot("fl" + n, -.95); continue
		if pose == "chop": var up := sin(clampf(tw * 1.5, 0, 1) * PI * .5) * (1.0 - smoothstep(.82, 1.0, tw)); rot("fu" + n, -.75 - up * 1.75, 0, -s * .38); rot("fl" + n, -.45 - up * .5); rot("chest" if legs else "body", .16 - up * .22, (.35 * up)); continue
		if pose == "work": rot("fu" + n, -.95 + sin(t * 3.0 + (0.0 if n == "L" else 1.2)) * .16, 0, s * -.12); rot("fl" + n, -.70); continue
		if pose == "rifle": rot("fu" + n, -.7 if n == "R" else -1.0, 0, -s * .28); rot("fl" + n, -.95); continue
		rot("fu" + n, -w * a * 0.8 * (1.0 - air) - c * .35 - air * .35, 0, s * (0.05 + 0.02 * sin(t * 1.6) + air * .42)); rot("fl" + n, -0.16 - a * 0.35 - run * 0.95 - c * .5 - air * .4)
	if legs: mix_in(3, 9)
# ---- recorded motion, if models/moves.res is there: body, chest, head and arms only, the boots stay with stride()
static var clips := {}; static var clip_fps := 15.0; static var asked := false
const PART := ["body", "chest", "head", "fuL", "flL", "haL", "fuR", "flR", "haR"]
var act := ""; var act_t := 0.0; var act_left := 0.0; var act_w := 0.0; var fade := 1.0; var now_: Array[Quaternion] = []; var was_: Array[Quaternion] = []
func can(n: String) -> bool:
	if not asked: asked = true; var f := "res://models/moves.res"; var r: Resource = load(f) if ResourceLoader.exists(f) else null; if r: clips = r.get_meta("clips"); clip_fps = r.get_meta("fps")
	return clips.has(n)
func play(n: String, times := 0) -> void: # times 0: until something else comes
	if n == act or (n != "" and not can(n)): return
	if n != "": was_ = now_.duplicate(); fade = 0.0 if was_ and act_w > .01 else 1.0; act_t = 0.0; act_left = clips[n].n / clip_fps * times if times else INF
	act = n
func acting(dt: float, free: bool) -> void: # picks the pose of this moment; any other work ends it
	if not free: act = ""
	act_w = move_toward(act_w, 1.0 if act != "" else 0.0, dt / (.3 if free else .15)); if act == "": return
	act_t += dt; act_left -= dt; fade = minf(1.0, fade + dt / .3); var c: Dictionary = clips[act]; var q: PackedFloat32Array = c.q; var x := fmod(act_t * clip_fps, float(c.n)); var i := int(x); var j: int = (i + 1) % int(c.n); var f := smoothstep(0.0, 1.0, fade); now_.resize(9)
	for k in 9:
		var o := (i * 9 + k) * 4; var p := (j * 9 + k) * 4; var z := Quaternion(q[o], q[o + 1], q[o + 2], q[o + 3]).slerp(Quaternion(q[p], q[p + 1], q[p + 2], q[p + 3]), x - i); now_[k] = was_[k].slerp(z, f) if f < 1.0 and was_.size() == 9 else z
	if act_left < .3: act = ""
func mix_in(from: int, to: int) -> void:
	if act_w <= 0.0 or now_.is_empty(): return
	var w := smoothstep(0.0, 1.0, act_w)
	for k in range(from, to): var n: String = PART[k]; var q: Quaternion = now_[k] * Quaternion.from_euler(Vector3(gaze.y, gaze.x, 0)) if k == 2 else now_[k]; sk.set_bone_pose_rotation(b[n], sk.get_bone_pose_rotation(b[n]).slerp(q, w))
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
