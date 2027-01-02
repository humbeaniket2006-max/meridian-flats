class_name Walker extends RefCounted
## The player on foot: gathering and losing speed, steps, jumping, climbing over fences, crouching.
const TALL := 1.78; const SHORT := 1.15; const STEP := .38
var m: Node3D; var hero: CharacterBody3D; var cap: CapsuleShape3D
var low := 0.0 # 1 while crouched
var ups := 0.0 # how far the drawn body still lags behind after a step up
var dip := 0.0 # knees giving way after a landing
var ask := 9.0; var off := 0.0 # seconds since jump was pressed, and since the ground was left
var over := {}; var lean := 0.0; var fall := 0.0; var pace := 0.0
func _init(main: Node3D) -> void: m = main; m.man.ground = under; hero = m.hero; cap = (hero.get_child(0) as CollisionShape3D).shape
func still() -> void: over = {}; ask = 9.0; ups = 0.0; dip = 0.0; fall = 0.0; hero.velocity = Vector3.ZERO
func ray(a: Vector3, b: Vector3) -> Dictionary: return m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1, [hero.get_rid()]))
func under(p: Vector3) -> float: # ground below a boot; kept within a step of where he stands, so that a ledge does not pull a leg down
	var y: float = hero.global_position.y; var h := ray(Vector3(p.x, y + .45, p.z), Vector3(p.x, y - .45, p.z)); return h.position.y if h else y
func stand(l: float) -> void: # the capsule shrinks from the top
	low = l; var h := lerpf(TALL, SHORT, l); if absf(cap.height - h) > .001: cap.height = h; (hero.get_child(0) as Node3D).position.y = h * .5
func go(dt: float, dir: Vector3) -> void:
	var K: Ranch = m.ranch
	if over.size(): climb(dt); return
	var roof: bool = low > .02 and not m.duck and hero.test_move(hero.global_transform, Vector3(0, lerpf(0.0, TALL - SHORT, low), 0)) # no room to stand up
	stand(move_toward(low, 1.0 if m.duck or roof else 0.0, dt * 5.0))
	var floor_ := hero.is_on_floor(); off = 0.0 if floor_ else off + dt; ask += dt
	var top := lerpf(6.2 if m.run and not K.held else 2.6, 1.35, low); if K.held: top *= lerpf(1.0, .74, clampf(K.held.mass / 40.0, 0, 1))
	var want := dir.limit_length(1.0) * (top if K.hold <= 0 else 0.0); var flat := Vector3(hero.velocity.x, 0, hero.velocity.z)
	if floor_: want *= 1.0 - .55 * clampf(-hero.get_floor_normal().dot(want.normalized()) - .08, 0, .6) # uphill is slower
	var rate := 3.5 if not floor_ else (19.0 if want.length() < flat.length() - .1 else 12.5); if floor_ and flat.length() > .5 and want.length() > .5: rate += 14.0 * clampf(1.0 - flat.normalized().dot(want.normalized()), 0, 1)
	flat = flat.move_toward(want, rate * dt)
	hero.velocity = Vector3(flat.x, hero.velocity.y - (18.0 if hero.velocity.y > 0 else 23.0) * dt, flat.z)
	if ask < .14 and off < .12:
		ask = 9.0
		if want.length() > .3 and not K.held and mount(want.normalized()): return
		hero.velocity.y = 6.0; off = 1.0; floor_ = false
	if floor_ and flat.length() > .1: ledge(flat, dt)
	fall = minf(fall, hero.velocity.y); hero.move_and_slide()
	if hero.is_on_floor():
		if off > .15 and fall < -3.0: dip = clampf(-fall / 11.0, .15, 1.0); m.au.boot.volume_db = -14.0 + dip * 8.0; m.au.boot.pitch_scale = .8; m.au.boot.play()
		fall = 0.0
	for i in hero.get_slide_collision_count():
		var q := hero.get_slide_collision(i)
		if q.get_collider() is RigidBody3D and not q.get_collider() is Vehicle: q.get_collider().apply_impulse(-q.get_normal() * 90.0 * dt, q.get_position() - q.get_collider().global_position)
	var got := hero.get_real_velocity(); pace = Vector2(got.x, got.z).length(); var before: float = m.face
	if want.length() > .2: m.face = lerp_angle(m.face, atan2(want.x, want.z), 1.0 - exp(-dt * lerpf(12.0, 8.0, clampf(pace / 6.0, 0, 1))))
	lean = lerpf(lean, clampf(wrapf(m.face - before, -PI, PI) / dt * pace * .012, -.22, .22), 1.0 - exp(-dt * 7.0)); show(dt)
func ledge(flat: Vector3, dt: float) -> void: # walk up anything lower than a knee instead of stopping at it
	var x := hero.global_transform; var c := KinematicCollision3D.new(); var f := flat.normalized() * maxf(flat.length() * dt, .05)
	if not hero.test_move(x, f, c) or c.get_normal().y > .6: return
	var o := c.get_collider(); if o is RigidBody3D and not (o as RigidBody3D).freeze: return
	var up := x.translated(Vector3(0, STEP, 0)); if hero.test_move(x, Vector3(0, STEP, 0)) or hero.test_move(up, flat.normalized() * .16): return
	if not hero.test_move(up.translated(flat.normalized() * .16), Vector3(0, -STEP, 0), c) or c.get_normal().y < .68: return
	var rise := STEP - c.get_travel().length(); if rise > .02: hero.global_position.y += rise + .004; ups -= rise
func mount(f: Vector3) -> bool: # over a fence, or up onto a crate or a low wall
	var p := hero.global_position; var h := {}
	for y: float in [.5, .95, 1.25]: if h.is_empty(): h = ray(p + Vector3(0, y, 0), p + Vector3(0, y, 0) + f * 1.15)
	if h.is_empty() or h.normal.y > .5 or f.dot(h.normal) > -.35 or h.collider is Vehicle or h.collider is RigidBody3D and not h.collider.freeze: return false
	var at := Vector3(h.position.x, p.y, h.position.z); var t := ray(at + f * .06 + Vector3(0, 2.3, 0), at + f * .06 + Vector3(0, .3, 0)); if t.is_empty(): return false
	var top: float = t.position.y - p.y; if top < .42 or top > 1.55: return false
	for s: float in [.55, .8, 1.1, 1.5]:
		var a := at + f * s; var d := ray(a + Vector3(0, top + .35, 0), a + Vector3(0, -1.6, 0)); if d.is_empty(): continue
		var on: bool = d.position.y - p.y > top - .15; if on and s < .8: continue
		if on and top > 1.2 or hero.test_move(Transform3D(hero.global_basis, d.position + Vector3(0, .06, 0)), Vector3(0, .02, 0)): continue
		over = {a = p, b = d.position + Vector3(0, .03, 0), top = p.y + top, t = 0.0, d = .42 + top * .22, f = f, v = clampf(pace, 1.2, 4.5)}; m.face = atan2(f.x, f.z); lean = 0.0; m.ranch.snd("boot"); return true
	return false
func climb(dt: float) -> void:
	over.t += dt / over.d; var k := clampf(over.t, 0, 1); var p: Vector3 = (over.a as Vector3).lerp(over.b, smoothstep(0.0, 1.0, k) * .4 + k * .6); var mid: float = (over.a.y + over.b.y) * .5
	p.y = lerpf(over.a.y, over.b.y, k) + sin(k * PI) * maxf(over.top - mid - .26, .1); hero.global_position = p; stand(0.0); pace = over.v
	if k >= 1.0: hero.velocity = over.f * over.v + Vector3(0, -1, 0); over = {}; dip = .35; off = 0.0; fall = 0.0
	show(dt)
func feet(dt: float) -> void: # standing on a slope or a step: each boot finds its own height
	var g: PackedFloat32Array = m.man.foot; var B := Basis(Vector3.UP, m.face)
	for i in 2:
		var w := 0.0
		if pace < .15 and hero.is_on_floor():
			var o: Vector3 = hero.global_position + B * Vector3(.115 if i == 0 else -.115, 0, .03); var h := ray(o + Vector3(0, .45, 0), o - Vector3(0, .45, 0)); if h: w = clampf(h.position.y - hero.global_position.y, -.28, .34)
		g[i] = lerpf(g[i], w, 1.0 - exp(-dt * 12.0))
	m.man.foot = g
var rest_ := 0.0 # how long he has stood still with empty hands
func show(dt: float) -> void: # hand the state over to the drawn body
	var r: Rig = m.man; var K: Ranch = m.ranch; ups = lerpf(ups, 0.0, 1.0 - exp(-dt * 13.0)); dip = maxf(0.0, dip - dt * 2.6); feet(dt)
	r.rotation.y = m.face; r.position = Vector3(0, ups, 0); r.soft = 20.0; r.low = low; r.dip = sin(clampf(dip, 0, 1) * PI * .5); r.lean = lean; r.air = lerpf(r.air, 1.0 if off > .10 and over.is_empty() else 0.0, 1.0 - exp(-dt * 14.0))
	var d := wrapf(m.cyaw - m.face, -PI, PI); r.gaze = r.gaze.lerp(Vector2(clampf(d, -.95, .95) * (1.0 - smoothstep(1.7, 2.4, absf(d))), clampf(-m.pitch * .55, -.3, .35)), 1.0 - exp(-dt * 6.0))
	if over.size(): r.tw = over.t; r.walk(pace, dt, "vault"); return
	r.tw = K.hold if K.W.tool in [1, 3] else r.tw; if not K.held: r.hold = {}
	rest_ = rest_ + dt if pace < .05 and m.stick == Vector2.ZERO and not K.held and K.W.tool == 0 and K.hold <= 0 and K.started else 0.0; r.play("idle" if rest_ > 4.0 else "")
	r.bow = K.W.stoop()
	r.walk(minf(pace, 7.0), dt, "carry" if K.held else ("rifle" if K.rifle else ("kneel" if K.pail.visible else (("chop" if K.W.tool in [1, 3] else "work") if K.hold > 0 else ("basket" if K.basket.visible else "")))))
func eye() -> float: # head height over the ground for the first-person view, with a light step in it
	var a := clampf(pace / 6.0, 0, 1) * (1.0 - low) * (1.0 if hero.is_on_floor() else 0.0); return 1.68 - .56 * low + ups - dip * .10 - absf(sin(m.man.ph)) * a * .045
