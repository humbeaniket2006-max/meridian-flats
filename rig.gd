class_name Rig extends Node3D
## One skinned animal or person: bones are driven by ground speed, so feet match the ground at any pace.
var sk: Skeleton3D; var b := {}; var rest := {}; var ph := 0.0; var graze := 0.0; var look := 0.0; var t := randf() * 9.0; var mesh: MeshInstance3D; var tw := 0.0
var suit: Node
func _init(scene: PackedScene, mat: Material) -> void: wear(scene, mat)
func wear(scene: PackedScene, mat: Material) -> void: # called again when a young one grows up
	if suit: suit.free()
	suit = scene.instantiate(); add_child(suit); b.clear(); rest.clear(); sk = suit.find_children("*", "Skeleton3D", true, false)[0]; mesh = suit.find_children("*", "MeshInstance3D", true, false)[0]; mesh.set_surface_override_material(0, mat)
	for i in sk.get_bone_count(): b[sk.get_bone_name(i)] = i; rest[sk.get_bone_name(i)] = sk.get_bone_rest(i).origin
func rot(n: String, x: float, y := 0.0, z := 0.0) -> void: if b.has(n): sk.set_bone_pose_rotation(b[n], Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ).get_rotation_quaternion())
func lift(y: float) -> void: sk.set_bone_pose_position(b.body, rest.body + Vector3(0, y, 0))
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
	t += dt; ph += TAU * v / (1.25 + v * 0.36) * dt if v > 0.03 else 0.0; var a := clampf(v / 1.6, 0, 1) * 0.42 + clampf((v - 2.0) / 5.0, 0, 1) * 0.42; var run := smoothstep(2.6, 4.5, v)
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
	lift(-absf(cos(ph)) * a * 0.05 + sin(t * 1.6) * 0.004); rot("body", clampf(v / 7.0, 0, 1) * 0.13, sin(ph) * a * 0.12)
	for n: String in ["L", "R"]:
		var s := 1.0 if n == "L" else -1.0; var q := ph + (0.0 if n == "L" else PI); var w := sin(q); var sw := maxf(0.0, -cos(q))
		rot("bu" + n, w * a - sw * a * 0.3); rot("bl" + n, sw * a * 1.75 + 0.03 + maxf(0.0, w) * a * 0.25)
		if pose == "carry": rot("fu" + n, -.75, 0, s * .1); rot("fl" + n, -.95); continue
		if pose == "basket" and n == "R": rot("fu" + n, -.35, 0, -.05); rot("fl" + n, -.95); continue
		if pose == "chop": var up := sin(clampf(tw * 1.5, 0, 1) * PI * .5) * (1.0 - smoothstep(.82, 1.0, tw)); rot("fu" + n, -.75 - up * 1.75, 0, -s * .38); rot("fl" + n, -.45 - up * .5); rot("body", .16 - up * .22, (.35 * up)); continue
		if pose == "work": rot("fu" + n, -.95 + sin(t * 3.0 + (0.0 if n == "L" else 1.2)) * .16, 0, s * -.12); rot("fl" + n, -.70); continue
		if pose == "rifle": rot("fu" + n, -.7 if n == "R" else -1.0, 0, -s * .28); rot("fl" + n, -.95); continue
		rot("fu" + n, -w * a * 0.8, 0, s * (0.05 + 0.02 * sin(t * 1.6))); rot("fl" + n, -0.16 - a * 0.35 - run * 0.95)
