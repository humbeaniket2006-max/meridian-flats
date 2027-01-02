extends SceneTree
## Turns recorded clips from Mixamo into models/moves.res: turns of our own bones only, no mesh and no legs.
## godot --headless --path . -s src/moves.gd -- <folder with tpose.fbx and the clips>. Neither the folder nor the result may go into this public repo.
const CLIPS := ["idle", "look", "talk1", "talk2", "nod", "wave"]; const FPS := 15.0
const MAP := [["body", "Hips", ""], ["chest", "Spine2", "body"], ["head", "Head", "chest"], ["fuL", "LeftArm", "chest"], ["flL", "LeftForeArm", "fuL"], ["haL", "LeftHand", "flL"], ["fuR", "RightArm", "chest"], ["flR", "RightForeArm", "fuR"], ["haR", "RightHand", "flR"]]
func open(f: String) -> Node: var d := FBXDocument.new(); var s := FBXState.new(); var e := d.append_from_file(f, s); return d.generate_scene(s, 30.0) if e == OK else null
func _init() -> void:
	var dir: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args() else ""; var T: Node = open(dir + "/tpose.fbx")
	if not T: printerr("No tpose.fbx in ", dir); quit(1); return
	var K: Skeleton3D = T.find_children("*", "Skeleton3D", true, false)[0]; var tp := {}; for m: Array in MAP: tp[m[0]] = K.get_bone_global_rest(K.find_bone("mixamorig_" + m[1])).basis.orthonormalized()
	# our arms hang, theirs point sideways: the turn that takes one to the other
	var hand: Node = (load("res://models/hand.glb") as PackedScene).instantiate(); var H: Skeleton3D = hand.find_children("*", "Skeleton3D", true, false)[0]; var off := {}
	for m: Array in MAP: off[m[0]] = Basis()
	for s: String in ["L", "R"]:
		var side := Vector3(1 if s == "L" else -1, 0, 0); var up_ := H.get_bone_rest(H.find_bone("fl" + s)).origin.normalized(); var lo := H.get_bone_rest(H.find_bone("ha" + s)).origin.normalized(); var q := Basis(Vector3.BACK, PI * .5 * side.x)
		off["fu" + s] = Basis(Quaternion(q * up_, side)) * q; off["fl" + s] = Basis(Quaternion(q * lo, side)) * q; off["ha" + s] = off["fl" + s]
	var out := {}
	for c: String in CLIPS:
		var R: Node = open(dir + "/" + c + ".fbx"); if not R: print(c, " is missing"); continue
		var S: Skeleton3D = R.find_children("*", "Skeleton3D", true, false)[0]; var P: AnimationPlayer = R.find_children("*", "AnimationPlayer", true, false)[0]; var A := P.get_animation("mixamo_com"); var n := maxi(2, roundi(A.length * FPS) + 1); var G: Array = []; var yaw := Vector2.ZERO
		for i in n:
			var t := minf(A.length, i / FPS); var g := {}; var glob := []; glob.resize(S.get_bone_count())
			for b in S.get_bone_count():
				var k := A.find_track(NodePath("Skeleton3D:" + S.get_bone_name(b)), Animation.TYPE_ROTATION_3D); var loc := Basis(A.rotation_track_interpolate(k, t) if k >= 0 else S.get_bone_rest(b).basis.get_rotation_quaternion()); var p := S.get_bone_parent(b); glob[b] = loc if p < 0 else glob[p] * loc
			for m: Array in MAP: g[m[0]] = glob[S.find_bone("mixamorig_" + m[1])] * (tp[m[0]] as Basis).inverse() * (off[m[0]] as Basis)
			for s: String in ["L", "R"]: # X Bot carries his arms further out than a man in a jacket does: bring hanging arms in
				var d_ := ((g["fu" + s] as Basis) * Vector3.DOWN); var in_ := Basis(Vector3.BACK, (-1.0 if s == "L" else 1.0) * .085 * smoothstep(.55, .95, -d_.y)); for k: String in ["fu", "fl", "ha"]: g[k + s] = in_ * (g[k + s] as Basis)
			G.append(g); yaw += Vector2((g.chest as Basis).z.x, (g.chest as Basis).z.z)
		var back := Basis(Vector3.UP, -atan2(yaw.x, yaw.y)); var q := PackedFloat32Array() # he faces where the game turns him
		for g: Dictionary in G:
			for m: Array in MAP:
				var w: Basis = back * (g[m[0]] as Basis); var l: Quaternion = (w if m[2] == "" else (back * (g[m[2]] as Basis)).inverse() * w).get_rotation_quaternion(); if c == "talk1" and (m[0] as String).begins_with("fu"): l = Quaternion.IDENTITY.slerp(l, .66)
				if c == "look" and m[0] in ["body", "chest"]: l = Quaternion.IDENTITY.slerp(l, .45 if m[0] == "body" else .75) # his boots stay where they are, so the rest turns less
				q.append_array([l.x, l.y, l.z, l.w])
		out[c] = {n = n, q = q}; print(c, " ", n, " frames, turned back by ", snappedf(rad_to_deg(atan2(yaw.x, yaw.y)), .1), " degrees"); R.free()
	var r := Resource.new(); r.set_meta("fps", FPS); r.set_meta("clips", out); print("saved ", error_string(ResourceSaver.save(r, "res://models/moves.res", ResourceSaver.FLAG_COMPRESS)))
	T.free(); hand.free(); quit()
