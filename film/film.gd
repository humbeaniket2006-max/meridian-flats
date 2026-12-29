extends "res://test.gd"
## Films the launch video: every clip is a list of pictures in <out>/<clip>/. Run by .github/workflows/film.yml on a Mac.
## godot --path . --fixed-fps 30 --disable-vsync --audio-driver Dummy -- shot=film film=$PWD/film/film.gd out=/tmp/film [only=dawn,herd] [every=15]
var K: Ranch; var S: Dictionary; var out := "/tmp/film"; var every := 1; var eye := Callable(); var t := 0.0; var jobs: Array[int] = []
func _ready() -> void:
	m = get_parent(); K = m.ranch; S = K.S; out = m.args.get("out", out); every = int(m.args.get("every", "1")); process_priority = 100
	var w := get_window(); w.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT; w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP; var z: PackedStringArray = (m.args.get("size", "1920x1080") as String).split("x"); w.content_scale_size = Vector2i(int(z[0]), int(z[1]))
	await get_tree().create_timer(.2).timeout; m.apply(); m.env.volumetric_fog_temporal_reprojection_enabled = true
	K.started = true; K.style(true); K.line.clear(); K.queue.clear(); S.storm = 0.0; S.front = 0.0; S.day = 2; K.outline = null; m.hud.visible = false; m.time = 90.0; await step(60)
	var only: PackedStringArray = (m.args.get("only", "") as String).split(",", false)
	for q: MethodInfo_ in clips():
		if only.is_empty() or q.n in only: var t0 := Time.get_ticks_msec(); await q.f.call(); eye = Callable(); print("film ", q.n, " ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
	print("film done"); get_tree().quit()
class MethodInfo_: var n: String; var f: Callable
func clips() -> Array: var l := []; for n: String in ["dawn"]: var q := MethodInfo_.new(); q.n = n; q.f = Callable(self, "c_" + n); l.append(q)
	return l
func _process(_dt: float) -> void: if eye.is_valid(): eye.call(t)
func at(x: float, y: float, z: float) -> Vector3: return Vector3(x, m.height(x, z) + y, z)
func hour(h: float) -> void: S.hour = h; K.lit = -9.0; await step(3)
func dolly(a: Vector3, b: Vector3, ta: Vector3, tb: Vector3, fov: float, sec: float) -> Callable: return func(x: float) -> void: var u := clampf(x / sec, 0, 1.2); look(a.lerp(b, u), ta.lerp(tb, u), fov)
func roll_(n: String, sec: float, cam: Callable, each := Callable(), warm := 6) -> void: # films sec seconds; cam gets the time and sets the camera, each runs once a frame
	RenderingServer.render_loop_enabled = true; get_tree().root.disable_3d = false; DirAccess.make_dir_recursive_absolute(out + "/" + n); t = 0.0; eye = cam
	for i in warm: await RenderingServer.frame_post_draw
	for i in int(sec * 30):
		t = i / 30.0
		if each.is_valid(): each.call(t)
		await RenderingServer.frame_post_draw
		if i % every == 0: var im := get_viewport().get_texture().get_image(); var p := "%s/%s/%04d.jpg" % [out, n, i]; jobs.append(WorkerThreadPool.add_task(func() -> void: im.save_jpg(p, .95)))
func c_dawn() -> void: await hour(6.7); await roll_("dawn", 3.4, dolly(at(314, 1.9, 74), at(318, 2.3, 69), at(370, -.5, 14), at(372, -1.5, 10), 58, 3.4))
