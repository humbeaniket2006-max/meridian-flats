class_name Tutor extends RefCounted
## The first half hour: Wade shows how things are done, one at a time. After the last step nothing tells the player what to do again.
const W := Ranch.WADE
var main: Node3D; var K: Ranch; var was := 0.0; var from := Vector3.ZERO
func _init(k: Ranch) -> void: K = k; main = k.main
func on() -> bool: return K.S.free and K.S.tut >= 0
func begin() -> void: K.S.tut = 0; enter()
func stop(done := false) -> void:
	K.S.tut = -1; K.queue = []; K.line = []; K.pin = {}; main.goalt = -9.0; main.rt = -9.0
	if done: K.radio([[W, "That's all I've got to teach. From here on it's your ranch. Nobody is going to tell you what to do, me included."]])
	else: K.say("The ranch is yours")
	K.save_game()
const SAYS := [
	[],
	["Morning, boss. So you bought Meridian Flats. First thing to know: everything out here eats and drinks, and it's you who sees to it.", "Go and stand by one of the cows. Three bars come up over her: health, then food, then water."],
	["When food or water runs out, the health bar starts to drop. A day or two and she's poorly. Leave it longer and she dies. Hay first: take a bale from the barn and put it in a feed bunk."],
	["Good. Hogs next. Their feed comes in sacks, by the hog pen. Carry one to the trough."],
	["Now their water. Stand at the other trough and hold the key until it's full. The cattle, the sheep and the hens have theirs, and it's the same job."],
	["That's the animals. Now the pickup. Get in and take it for a turn."],
	["She runs. Everything you buy and sell goes through the market. Have a look."],
	["And when you lose track, the ranch book says how everything stands. It doesn't give orders. Open it once."]]
func enter() -> void:
	K.queue = []; K.line = []; main.goalt = -9.0; main.rt = -9.0
	match K.S.tut:
		2: was = K.S.hay
		3: K.S.lv.pigfeed = minf(K.S.lv.pigfeed, 20.0); if K.W.have("feed") < 1: K.W.pile("feed", 1, Ranch.FEED)
		4: K.S.lv.pigwater = minf(K.S.lv.pigwater, 30.0)
		5: from = main.truck.global_position
	var l: Array = SAYS[K.S.tut].map(func(s: String) -> Array: return [W, s]); if l: K.radio(l)
func next() -> void:
	K.snd("chime"); K.S.tut += 1
	if K.S.tut >= SAYS.size(): stop(true); return
	enter(); K.save_game()
func finished() -> bool:
	match K.S.tut:
		1: return K.looked().has("hunger")
		2: return K.S.hay >= was + .9
		3: return K.S.lv.pigfeed > 60
		4: return K.S.lv.pigwater > 60
		5: return main.mode == "drive" and main.truck.global_position.distance_to(from) > 25
		6: return main.hud.panel == "market"
		7: return main.hud.panel == "book"
	return false
func step() -> void: if on() and finished(): next()
func goal() -> Dictionary: # what to do now, and where
	var touch: bool = main.hud.touching
	match K.S.tut:
		0: return K.g("Talk to Wade" if touch else "Walk to Wade with W A S D, then press E", "Wade", K.wade.position)
		1: var c := K.nearest(K.cows, func(q: Dictionary) -> bool: return not q.stray); return K.g("Walk up to a cow and look at her bars", "Cow", c.r.position if c else Vector3(62, 0, 72))
		2: return K.g("Carry the bale to a feed bunk", "Feed bunk", K.bunks[0]) if K.held else K.g("Pick up a bale in the barn", "Hay in the barn", Vector3(48, 0, -5))
		3:
			var s: bool = K.W.holds("feed"); var l: Array = K.W.lot("feed"); return K.g("Carry the sack to the hog trough", "Hog trough", at("pigfeed")) if s or l.is_empty() else K.g("Pick up a feed sack", "Feed sack", l[0].global_position)
		4: return K.g("Fill the hogs' water" + ("" if touch else ", hold E"), "Hogs' water", at("pigwater"))
		5: return K.g("Take a short drive", "", main.focus()) if main.mode == "drive" else K.g("Get in the pickup", "Pickup", main.truck.global_position)
		6: return K.g("Open the market" + ("" if touch else " with B"), "", main.focus())
		7: return K.g("Open the ranch book" + ("" if touch else " with J"), "", main.focus())
	return K.g("", "", main.focus())
func at(id: String) -> Vector3: return Vector3(Ranch.POINT[id][2], 0, Ranch.POINT[id][3])
