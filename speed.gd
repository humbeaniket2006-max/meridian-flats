class_name Speed extends Node
## Speed test, started from Settings: three views, then more and more loose boxes. The graphics level is held still while it runs.
const VIEWS := [["Yard", Vector3(6, 1.7, 40), Vector3(40, 2.4, 0)], ["Pasture", Vector3(36, 1.7, 60), Vector3(80, 1.5, 100)], ["Woods", Vector3(70, 1.8, 262), Vector3(95, 3.0, 330)]]; const LOADS := [50, 150, 300]; static var on := false; static var out: Array = []; static var note := ""
var main: Node3D; var took: Array = []; var bodies: Array = []; var last := 0; var fast := 1.0
func _init(m: Node3D) -> void: main = m
func _process(_dt: float) -> void:
	var t := Time.get_ticks_usec(); if last: took.append((t - last) / 1000.0)
	last = t; if on: main.ground(); main.reflect()
func view(q: Array) -> void: var p: Vector3 = q[1]; var a: Vector3 = q[2]; p.y += main.height(p.x, p.z); a.y += main.height(a.x, a.z); main.cam.global_position = p; main.cam.look_at(a); main.cam.fov = 62
func measure(n: String, secs: float) -> void:
	note = n; await get_tree().create_timer(1.4 * fast).timeout; took.clear(); var ph := 0.0; var gpu := 0.0; var k := 0; var t0 := Time.get_ticks_msec(); var id := get_window().get_viewport_rid()
	while Time.get_ticks_msec() - t0 < secs * 1000.0 * fast or took.size() < 4: await get_tree().process_frame; ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0; gpu += RenderingServer.viewport_get_measured_render_time_gpu(id); k += 1
	var s := took.duplicate(); s.sort(); var sum := 0.0; for v: float in s: sum += v
	out.append([n, 1000.0 * s.size() / sum, 1000.0 / s[mini(s.size() - 1, int(s.size() * .98))], gpu / k, ph / k])
func run() -> void:
	on = true; out = []; main.hud.panel = "speed"; main.args["free"] = "1"; var tree := get_tree(); var fps := Engine.max_fps; var vs := DisplayServer.window_get_vsync_mode(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; var r0: float = main.res
	for q: Array in VIEWS: view(q); await measure(q[0], 4.0)
	view(VIEWS[0]); var c := Vector3(20, 0, 24); c.y = main.height(c.x, c.z)
	for n: int in LOADS:
		note = "%d boxes" % n
		while bodies.size() < n: var i := bodies.size(); bodies.append(main.rbody("crate", main.box(Wood.ITEM.crate.size), Vector3.ZERO, Transform3D(Basis(Vector3.UP, i * .7), c + Vector3((i % 5) * .62 - 1.2, 1.2 + (i / 25) * .42, (i / 5 % 5) * .62 - 1.2)), 14)); if i % 25 == 24: await tree.physics_frame
		await measure("%d loose boxes" % n, 5.0)
	for b: RigidBody3D in bodies: b.queue_free()
	DisplayServer.window_set_vsync_mode(vs); Engine.max_fps = fps; main.args.erase("free"); main.snap = true; main.late = 0; main.easy = 0; on = false; note = ""; DisplayServer.clipboard_set(report(r0)); print(report(r0)); queue_free()
func report(res := 1.0) -> String:
	var w := main.get_window() as Window; var l := ["Meridian Flats speed test, version %s" % main.VERSION, "%s, %s" % [OS.get_name(), RenderingServer.get_video_adapter_name()], "%s renderer, %s graphics, %dx%d, drawing at %d%%" % ["Fast" if main.lite else "Full", ["Low", "Medium", "High"][main.tier], w.size.x, w.size.y, roundi(res * 100)]]
	for r: Array in out: l.append("%s: %d fps, low %d, graphics %.1f ms, physics %.1f ms" % r)
	return "\n".join(l)
