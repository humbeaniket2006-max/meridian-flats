class_name Ranch extends Node3D
## The ranch itself: money and time, the story, the herd, pens and chores, dairy, market, café, building, night, storm, coyotes and hunting.
## Rules and prices are the ones from the web game, so progress feels the same.
static var again := false; static var open_ := 1.0
var HOUR := 40.0; const SAVE := "user://ranch.json"; const PAST := Rect2(24, 36, 160, 128); const FOREST := Rect2(-60, 250, 350, 240)
const PEN := {pig = Rect2(78, -14, 20, 16), hen = Rect2(78, 10, 16, 12), fold = Rect2(104, -14, 28, 28), cow = Rect2(70, 60, 106, 94)}
const KIND := {pig = {home = "pig", sp = .7, k = .5, r = .45, name = "hog", slots = 1.0}, hen = {home = "hen", sp = .45, k = .22, r = .18, name = "hen", slots = .25}, rooster = {home = "hen", sp = .5, k = .22, r = .2, name = "rooster", slots = .25}, sheep = {home = "fold", sp = .6, k = .6, r = .42, name = "ewe", slots = 1.0}, goat = {home = "fold", sp = .85, k = .55, r = .34, name = "nanny goat", slots = 1.0}, bull = {home = "cow", sp = .6, k = 1.0, r = .8, name = "bull", slots = 0.0}, boar = {home = "pig", sp = .7, k = .55, r = .5, name = "boar", slots = 1.0}, ram = {home = "fold", sp = .6, k = .62, r = .45, name = "ram", slots = 1.0}, billy = {home = "fold", sp = .8, k = .6, r = .42, name = "billy goat", slots = 1.0}, cat = {home = "", pet = 1, sp = .9, k = .3, r = .15, name = "barn cat", slots = .25}, deer = {home = "", wild = 1, sp = .9, run = 10.5, k = .85, r = .3, hear = 1.0, h = .95, body = .42, lb = 65, name = "deer", tag = "deerTag"}, moose = {home = "", wild = 1, sp = .8, run = 8.5, k = 1.3, r = .5, hear = .8, h = 1.45, body = .72, lb = 380, name = "moose", tag = "mooseTag"}, bear = {home = "", wild = 1, deep = 1, sp = .7, run = 9.5, k = .8, r = .5, hear = .8, h = .65, body = .55, lb = 150, name = "black bear", tag = "bearTag"}, wolf = {home = "", wild = 1, deep = 1, sp = 1.1, run = 11.5, k = .75, r = .35, hear = 1.3, h = .7, body = .45, lb = 40, name = "wolf", tag = "wolfTag"}, fox = {home = "", wild = 1, sp = 1.0, run = 10.0, k = .5, r = .2, hear = 1.2, h = .34, body = .28, lb = 6, name = "fox", tag = "foxTag"}, turkey = {home = "", wild = 1, sp = .7, run = 7.0, k = .3, r = .25, hear = .9, h = .55, body = .3, lb = 14, name = "turkey", tag = "turkeyTag"}}
const PACK := {wolf = 4.0, turkey = 1.8} # these keep this close to their leader
const SIRE := {cow = "bull", pig = "boar", sheep = "ram", goat = "billy"} # one male of a kind brings its young sooner; ewes and nannies have none without him
const POINT := {pigfeed = ["pig", "feed", 80.5, -4.5, "hog trough"], pigwater = ["pig", "water", 80.5, -10.5, "hog water"], henfeed = ["hen", "feed", 80.5, 12.0, "hen feeder"], henwater = ["hen", "water", 80.5, 20.0, "hens' water"], cowwater = ["cow", "water", 62.0, 72.0, "stock tank"], foldwater = ["fold", "water", 106.5, 4.0, "fold trough"]}
const BUILD := [["fence", "Fence panel", 15, "Four metres of board rail"], ["bunk", "Feed bunk", 160, "Another place to put hay"], ["tank", "Stock tank", 600, "Extra water for the cattle"], ["light", "Yard light", 350, "Comes on at dusk"], ["shelter", "Pole shelter", 2900, "Room for eight more cattle"], ["coop", "Hen house", 780, "Room for ten more hens"], ["hoghut", "Hog hut", 1200, "Room for six more hogs"], ["windpump", "Windpump", 4200, "Fills the stock tank by itself"], ["grainbin", "Grain bin", 6500, "Stores 1,500 more bushels"], ["o-planter", "Garden bed", 95, "Room for one more crop of vegetables"]]
const SKINS := {cow = 4, calf = 4, pig = 2, piglet = 2, goat = 2, hen = 2, bull = 2, boar = 2, kid = 2} # painted coats each kind has; the rest have one
const NAMES := ["Daisy", "Clover", "Juniper", "Maple", "Hazel", "Biscuit", "Prairie", "Willa", "Pepper", "Georgia", "Nell", "Sage", "Birdie", "Opal", "Ruby", "Tansy", "Marnie", "Fern"]
const BASE := {eggs = 1.5, milk = 24.0, goatmilk = 31.0, cheese = 95.0, wool = 46.0, game = 4.5, muck = 7.0, feed = 12.0, veg = 34.0, corn = 4.4, sunflower = 9.0}
const WADE := "Wade Tolliver, foreman"; const WALT := "Walt Becker, next ranch over"; const JUNE := "June Arroyo, co-op elevator"; const RUTH := "Ruth Pell, Harlan County Bank"
const TOWN := [["keeper", Vector3(168.2, .16, -123.4), 0.0], ["neighbour", Vector3(193.2, .30, -112.9), .5], ["june", Vector3(174.9, .16, -112.7), -.2], ["ruth", Vector3(164.9, .16, -112.7), .3], ["cook", Vector3(194.8, .30, -120.75), .1], ["auctioneer", Vector3(159.4, 0, -111.8), .4], ["hired", Vector3(146.9, 0, -104.0), 1.1]] # who, where, and which way they face
const TALK := {june = ["June", JUNE, ["Wheat, corn, sunflower. Bring me whichever one everybody else is tired of.", "Every load you tip pulls the price down a little. Two trips on two days beats one big one.", "Compost before you sow. Folks laugh until they see the scale ticket."]], ruth = ["Ruth", RUTH, ["I lend against cattle, grain and good sense. You'd be surprised which one runs out first.", "Pay early if you can. It costs you nothing and it lets me sleep.", "Your county file says two hundred and fifty acres. It doesn't say what you're going to do with them."]], cook = ["Dale", "Dale Larkin, Bluestem Café", ["Boxed cheese, whole eggs, cold milk. Bring those and I'll keep writing your name on the board.", "Orders are good for three days. After that I buy from the city and nobody is happy.", "Walt has been on that porch since the pie came out. The pie came out Tuesday."]], auctioneer = ["Burl", "Burl Mabry, sale barn", ["Hogs go by the pound, so feed them first. Ewes and nannies go by the head.", "Put a ram in with your ewes and there'll be lambs. Same with a billy and your nannies. No mystery to it.", "A bull of your own and the calves come nearly twice as quick. He rides in the trailer, not on your lap."]], hired = ["Cody", "Cody Reyes, Dry Gulch Machines", ["Box truck hauls twelve bundles of planks. Your pickup hauls four hogs and an opinion.", "Any colour you like, and I'll touch up the rust for nothing.", "Fuel her before the needle hits the peg. Walking home with a can builds character."]]} # what the others in town have to say
const GOSSIP := ["You're the one on Meridian Flats. My cattle have been watching your cattle for years. Never bought them a drink.", "Saw wolf tracks up past the timber. Three of them. They want nothing to do with you, same as me before coffee.", "There's a black bear in those trees. Talk while you walk and he'll be gone before you see him.", "Grow a calf out past eleven hundred pounds before you sell it. Everybody's in a hurry but the cow.", "Two hogs and a full trough is how you end up with nine hogs.", "June pays better for wheat the week nobody else brings any. Funny how that works."]
const WISDOM := ["Hay before dark, water before hay, coffee before either.", "Wind's out of the west. It usually is. It's the days it isn't that worry me.", "You can see your dog run away for three days out here. That's why I don't have a dog.", "Fat cattle and dry wheat. Everything else is conversation."]
const STORY := [
	["First light", []],
	["Feed", [[WADE, "Morning, boss. So you're the one who bought Meridian Flats off the county. Two hundred and fifty acres, twelve head, a wheat field and a bank note. I've worked for worse odds."], [WADE, "Cattle first. Bales are stacked in the barn. Carry three over the cattle guard to the bunks in the pasture."]]],
	["Strays", [[WADE, "They're eating. Now count them. You're three short."], [WADE, "East fence is down and three heifers walked through it. Don't chase. Get on the far side of them and walk slow. A cow moves away from you, so stand where you don't want her to go."]]],
	["Mend the fence", [[WADE, "That's stockmanship. Now fix the hole or you'll do it again tomorrow. Forty dollars a panel in lumber."]]],
	["Morning milk", [[WADE, "Couple of those cows need milking. Walk, don't run, and they'll stand for you."], [WADE, "There's a dairy bench in the barn. Two cans of milk makes a wheel of cheese by afternoon, and a wheel sells for more than the milk did."]]],
	["Harvest", [[JUNE, "Meridian Flats, this is June at the elevator. Your wheat's down to twelve percent moisture. That's ready, and there's weather coming late in the week."], [WADE, "Harvester's parked by the field. Header down, thresher on, and you do the steering. Fill the grain trailer from the pipe, then haul it to the bins with the tractor."]]],
	["The board price", [[JUNE, "Good clean wheat. Open the board when you want to sell. The price drops a little every time you dump a load, and it moves overnight, so nobody will blame you for waiting."]]],
	["Town run", [[JUNE, "My cousin runs the general store on the county road. Stock, feed, tools, a cat if you want one. Bring the pickup, because she won't deliver anything that's breathing."]]],
	["Chores", [[WADE, "Hens are easy. Feed, water, a clean yard and they'll pay rent every morning. Skip any of the three and they quit on you."], [WADE, "Shovel's by the hen house. Compost sells, so don't look at me like that."]]],
	["First delivery", [[JUNE, "The Bluestem Café wants a box of your cheese by the end of the week. Box it, put it on the pickup and take it to their door. They pay better than the board."]]],
	["A cow of your own", [[WADE, "That beef herd gives a can each on a good day. A real dairy cow gives two. The store has one worth buying, if you bring the stock trailer."]]],
	["Eyes in the grass", [[WADE, "Tracks by the creek. Four coyotes, and they've been looking at our calves."], [WADE, "No need for a gun. Get close, make noise, lean on the horn. They want an easy night. Don't give them one."]]],
	["Weather coming", [[JUNE, "Wall cloud west of town, and it's headed for you. If your cattle have no roof, now is the time."], [WADE, "The roofing and iron for a pole shelter run twenty-nine hundred, and you'll nail up four bundles of planks. Sell something if you're short. It costs less than a dead calf."]]],
	["Ride it out", [[WADE, "Here it comes. Nothing to do now but listen to it on the roof."]]],
	["The timber", [[WADE, "Freezer's empty and the timber's full of deer. Moose too, some years."], [WADE, "Get a tag first. The warden is not a man who laughs. Then go slow. They'll hear you run from sixty yards off."]]],
	["The note", [[RUTH, "Ruth Pell, Harlan County Bank. I drove past after the storm. Your fences are standing, which is more than I can say for your neighbours."], [RUTH, "Valley Development Group has offered to buy your note from us. If you pay it first, there's nothing for them to buy. I know which of those I'd prefer."]]],
	["Yours", [[RUTH, "Paid in full. I'll send the deed out with the mail, and I'll tell Valley Development Group they can stop calling."], [WADE, "Well. You own the ground, the grass and every problem on it. Same time tomorrow, boss?"]]]]
var pin := {}
var tutor: Tutor; var bodies: Array = []; var lost: Array = [] # animals that have died: the body on the ground, and what there is to say about it
var S := {cut = [], frames = [], tut = -2, mortal = 1, free = 0, job = 0, front = 0.0, money = 6500.0, day = 1, hour = 8.0, chapter = 0, step = 0, grain = 0.0, bins = 3, priceG = 6.2, priceC = 2.35, hay = 0.0, note = 25000.0, due = 10, built = [], fence = 0, scared = 0, sold = 0.0, storm = 0.0, inv = {milk = 0, cheese = 0, eggs = 0, feed = 2, muck = 0, game = 0, wool = 0, goatmilk = 0, ammo = 0, deerTag = 0, mooseTag = 0, turkeyTag = 0, tonic = 0, packets = 2}, rifle = 0, lv = {cowwater = 70.0, pigfeed = 0.0, pigwater = 40.0, henfeed = 0.0, henwater = 40.0, foldwater = 60.0}, eggs = 0.0, vat = 0.0, pour = 0, muck = [], cargo = [], own = [], coops = 1, huts = 1, wild = 0.0, did = {}, grow = 1.0, plots = [1.0, 1.0, 1.0, 1.0], crops = ["wheat", "wheat", "wheat", "wheat"], seeds = {wheat = 0.0, corn = 0.0, sunflower = 0.0}, bin = {corn = 0.0, sunflower = 0.0}, calf = 40.0, hatch = 40.0, paint = {}, radio = 0, litter = 72.0, help = 0.0, helpv = "", rep = 0, orders = [], special = [], mul = {}, was = {}, lamb = 72.0, kid = 72.0, foal = 0, pack = 0, named = -1, mended = [], rich = [0.0, 0.0, 0.0, 0.0], load = 0.0, loan = 0.0, cans = 0, coat = {}, tower = -1.0, beds = [[0, .82, 70.0], [1, 1.0, 60.0], [2, .55, 60.0], [3, .35, 60.0], [4, .70, 60.0], [5, .15, 60.0]]}
var main: Node3D; var W: Wood; var cows: Array = []; var stock: Array = []; var coyotes: Array = []; var wade: Rig; var townsfolk: Array = []; var colt: Rig; var fuel: Fuel; var garden: Garden; var dealer: Dealer; var gossip := -1; var broken: Array = []; var bunks: Array = [Vector3(48, 0, 46), Vector3(54, 0, 46)];  var hold := 0.0; var holding := ""; var queue: Array = []; var line: Array = []; var linet := 0.0; var fills := {}; var mucks: MultiMesh; var eggs: Array = []; var riders: Array = []; var ghost: Node3D; var ghosti := -1; var ghostry := 0.0; var ghostok := false; var rifle := false; var aim := false; var gun: Node3D; var reload := 0.0; var recoil := 0.0; var milking: Dictionary = {}; var fast := false; var started := false; var rng := RandomNumberGenerator.new(); var rain: GPUParticles3D; var flash := 0.0; var night := 0.0; var nest: MeshInstance3D; var board: Label3D; var dice := RandomNumberGenerator.new(); var nestopen := false; var slide := 0.0; var basket: MeshInstance3D; var basketed := 0; var bshow := 0.0; var fly := []; var flyer: MeshInstance3D; var inbasket: Array = []; var set_ := {}; var pail: MeshInstance3D; var pailmilk: MeshInstance3D; var jets: Array = []; var aimed: Variant = null; var outline: ShaderMaterial; var damp := 0.0; var lampsn: Array = []; var savet := 20.0; var lit := -9.0; var calm := 0.0; var trees: PackedVector2Array
func rf(a: float, b: float) -> float: return rng.randf_range(a, b)
func h(x: float, z: float) -> float: return main.height(x, z)
func at3(x: float, z: float) -> Vector3: return Vector3(x, h(x, z), z)
func say(s: String) -> void: main.hud.say(s)
func snd(n: String) -> void: if main.au.has(n): main.au[n].play()
func _init(m: Node3D) -> void: main = m; Rig.land = m.height; rng.seed = 11; tutor = Tutor.new(self)
func _ready() -> void:
	for n: String in ["oak", "cotton", "elm", "fir", "fir2"]: for a: Array in main.L.inst[n]: if a[2] > 200: trees.append(Vector2(a[0], a[2]))
	for z: float in [94.0, 98.0, 102.0]: var g: MeshInstance3D = main.inst("broken"); g.transform = Transform3D(Basis(Vector3.UP, PI / 2), at3(184, z)); add_child(g); broken.append({z = z, g = g, fixed = false})
	wade = Rig.new(load("res://models/hand.glb"), main.M.hand0); wade.position = at3(16, 5); wade.rotation.y = -1.9; add_child(wade); main.fixed(main.box(Vector3(.5, 1.8, .5)), Transform3D(Basis(), wade.position + Vector3(0, .9, 0))); main.blob(wade, 1.0, 1.0, .5)
	for q: Array in TOWN: var r := Rig.new(load("res://models/" + q[0] + ".glb"), main.M[q[0] + "0"]); r.position = at3(q[1].x, q[1].z) + Vector3(0, q[1].y, 0); r.rotation.y = q[2]; r.set_meta("yaw", q[2]); add_child(r); townsfolk.append(r); main.fixed(main.box(Vector3(.5, 1.8, .5)), Transform3D(Basis(), r.position + Vector3(0, .9, 0))); main.blob(r, 1.0, 1.0, .5)
	for id: String in POINT:
		var q: Array = POINT[id]; var mi := MeshInstance3D.new(); var cow: bool = q[0] == "cow"
		if cow: var c := CylinderMesh.new(); c.top_radius = 1.44; c.bottom_radius = 1.44; c.height = .02; mi.mesh = c
		else: var b := BoxMesh.new(); b.size = Vector3(.36, .02, 1.94); mi.mesh = b
		mi.material_override = main.M.water if q[1] == "water" else main.M.grain; mi.position = at3(q[2], q[3]); add_child(mi); fills[id] = mi
	mucks = MultiMesh.new(); mucks.transform_format = MultiMesh.TRANSFORM_3D; mucks.mesh = main.mesh("muck"); mucks.instance_count = 40; mucks.visible_instance_count = 0; var mm := MultiMeshInstance3D.new(); mm.multimesh = mucks; mm.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 100, 1200)); add_child(mm)
	props(); W = Wood.new(self); add_child(W); fuel = Fuel.new(self); add_child(fuel); garden = Garden.new(self); add_child(garden); dealer = Dealer.new(self); add_child(dealer); dealer.radio = Radio.new(self); add_child(dealer.radio)
	gun = main.inst("rifle"); gun.position = Vector3(.16, -.17, -.42); gun.rotation = Vector3(0, PI, 0); gun.visible = false; main.cam.add_child(gun); weather(); signs(); market(true); orders()
	if main.args.get("test", "load") == "load" and not main.args.has("shot") and FileAccess.file_exists(SAVE) and load_game(): pass
	else: fresh()
func _notification(w: int) -> void: if (w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] or main.web and w == NOTIFICATION_APPLICATION_FOCUS_OUT) and started and not main.args.has("test"): save_game()
func prop(n: String, p: Node3D, at: Vector3, sc := 1.0) -> MeshInstance3D: var m: MeshInstance3D = main.inst(n); p.add_child(m); m.position = at; m.scale = Vector3.ONE * sc; return m
func white(p: Node3D, r0: float, hh: float, at: Vector3) -> MeshInstance3D: # milk: a flat disc or a thin stream
	var c := CylinderMesh.new(); c.top_radius = r0; c.bottom_radius = r0; c.height = hh; c.radial_segments = 24 if r0 > .05 else 6; c.rings = 0; var m := MeshInstance3D.new(); m.mesh = c; m.material_override = main.M.milk; p.add_child(m); m.position = at; return m
func props() -> void:
	main.M.milk = StandardMaterial3D.new(); main.M.milk.albedo_color = Color(.93, .92, .87); main.M.milk.roughness = .12; outline = main.sh("outline", {})
	var co := Node3D.new(); co.position = Vector3(89, h(89, 13.2), 13.2); add_child(co); nest = prop("nest", co, Vector3(1.34, .72, 0)); var g := RandomNumberGenerator.new(); g.seed = 6
	for i in 14: var e := prop("egg", nest, Vector3(g.randf_range(-.20, .20), .045, -.5 + (i % 7) * .165 + g.randf_range(-.03, .03))); e.rotation = Vector3(g.randf_range(-1.3, 1.3), g.randf() * 6.0, 0); e.visible = false; eggs.append(e)
	basket = prop("basket", self, Vector3.ZERO); basket.visible = false; flyer = prop("egg", self, Vector3.ZERO); flyer.visible = false
	for i in 18: var q := i % 9; var e := prop("egg", basket, Vector3((q % 3 - 1) * .075 + (i / 9) * .03, .035 + (i / 9) * .045, (q / 3 - 1) * .058 + g.randf_range(-.006, .006))); e.rotation = Vector3(g.randf_range(-1.4, 1.4), g.randf() * 6.0, 0); e.visible = false; inbasket.append(e)
	var d := Node3D.new(); d.position = Vector3(DAIRY.x, h(DAIRY.x, DAIRY.z), DAIRY.z); d.rotation.y = -PI / 2; add_child(d); set_.vat = white(d, .385, .012, Vector3(-.55, .97, 0)); prop(main.skin("milker"), d, Vector3(1.25, .02, .35)).rotation.y = .5; set_.can = prop(main.skin("milkcan"), d, Vector3(-1.02, .90, -.22)); set_.jet = white(d, .022, 1.0, Vector3(-.68, 1.4, 0)); set_.curd = prop("curd", d, Vector3(-.55, 1.2, 0)); set_.paddle = prop("paddle", d, Vector3(-.55, .98, 0)); set_.mould = prop("mould", d, Vector3(.10, .90, .13)); set_.press = prop("press", set_.mould, Vector3(0, .17, 0)); set_.wheel = prop("wheelc", d, Vector3(.10, .905, .13)); set_.pack = prop("curd", set_.mould, Vector3(0, .1, 0), .40)
	pail = prop(main.skin("bucket"), self, Vector3.ZERO); pail.visible = false; pailmilk = white(pail, .12, .006, Vector3(0, .06, 0)); for i in 2: jets.append(white(self, .004, 1.0, Vector3.ZERO))
var close := Vector3.ZERO; var stay := 0.0 # what the camera leans in to look at while both hands are busy
func lean(dt: float) -> void:
	var at := Vector3.ZERO; stay = maxf(0, stay - dt)
	if main.mode == "walk" and nestopen: at = nest.global_position + Vector3(.1, .02, 0)
	elif main.mode == "walk" and near(DAIRY, 5) and hold > 0 and ("pour" in holding or "stir" in holding or "press" in holding): at = set_.vat.global_position.lerp(set_.mould.global_position, .9 if "press" in holding else .1) + Vector3(0, .16, 0); stay = 1.6
	elif stay > 0 and main.stick.length() < .2: at = close
	close = at
	if close != Vector3.ZERO: main.face = lerp_angle(main.face, atan2(close.x - main.hero.position.x, close.z - main.hero.position.z), minf(1, dt * 9)); main.cyaw = lerp_angle(main.cyaw, main.face, minf(1, dt * 7))
func show_props(dt: float, act: Dictionary) -> void: # everything here is only for show; the rules live in the actions
	lean(dt)
	slide = move_toward(slide, 1.0 if nestopen else 0.0, dt * 2.2); nest.position.x = 1.34 + slide * .44; if nestopen and not near(NEST, 4.5): shut_nest()
	for i in eggs.size(): eggs[i].visible = i < int(S.eggs)
	bshow = 3.0 if nestopen or not fly.is_empty() else maxf(0, bshow - dt); basket.visible = bshow > 0 and main.mode == "walk" and not held; for i in inbasket.size(): inbasket[i].visible = i < basketed
	if basket.visible and close != Vector3.ZERO: var C: Transform3D = main.cam.global_transform; basket.global_transform = C * Transform3D((Basis(Vector3.RIGHT, .55) * Basis(Vector3.UP, .35)).scaled(Vector3.ONE * .72), Vector3(-.17, -.235 + sin(main.time * 1.6) * .006, -.42))
	elif basket.visible: var f := Vector3(sin(main.face), 0, cos(main.face)); var sd := Vector3(f.z, 0, -f.x); basket.global_transform = Transform3D(Basis(Vector3.UP, main.face), main.hero.global_position + f * .34 + sd * -.24 + Vector3(0, .74 + sin(main.man.ph) * .015, 0))
	if fly.size(): fly[1] += dt * 3.2; var k: float = fly[1]; var to := basket.global_position + Vector3(0, .1, 0); flyer.visible = k < 1.0; flyer.global_position = (fly[0] as Vector3).lerp(to, k) + Vector3(0, sin(k * PI) * .22, 0); if k >= 1.0: fly = []
	var hp: float = hold if act and near(DAIRY, 5) and holding == act.get("label", "") else 0.0; var lab: String = act.get("label", ""); var pouring := hp > 0 and "pour" in lab; var stirring := hp > 0 and "stir" in lab; var pressing_ := hp > 0 and "press" in lab; var lv: float = S.pour + (hp if pouring else 0.0); if S.pour >= 2: lv = 2.0
	set_.vat.visible = lv > .02 and S.pour < 3; set_.vat.position.y = .96 + lv * .145; set_.can.visible = pouring; if held: held.visible = not pouring
	var tip := smoothstep(0.0, .25, hp) * smoothstep(1.0, .85, hp) if pouring else 0.0; set_.can.position = Vector3(-1.02, .90, -.22).lerp(Vector3(-1.06, 1.50, 0), tip); set_.can.rotation.z = -tip * 1.95; var top := 1.25; var bot: float = set_.vat.position.y; set_.jet.visible = pouring and tip > .85; set_.jet.scale.y = maxf(.01, top - bot); set_.jet.position = Vector3(-.43, (top + bot) / 2, 0)
	set_.paddle.visible = S.pour == 2; var an: float = main.time * 3.0 if stirring else .6; set_.paddle.position = Vector3(-.55 + cos(an) * .17, .98, sin(an) * .17); set_.paddle.rotation = Vector3(sin(an) * .22, -an, -cos(an) * .22); set_.curd.visible = (stirring and hp > .35) or (S.pour >= 3 and not (pressing_ and hp > .45)); set_.curd.position.y = lerpf(1.17, 1.272, clampf((hp - .35) / .65, 0, 1)) if stirring else 1.16
	var inp: bool = S.vat > 0; set_.mould.visible = S.vat >= 0; set_.pack.visible = inp or (pressing_ and hp > .45); set_.press.visible = inp or (pressing_ and hp > .55); set_.press.position.y = lerpf(.30, .135, clampf((hp - .55) / .4, 0, 1)) if not inp else .135; set_.wheel.visible = S.vat < 0
	var m: bool = (hold > 0 or seat != "") and not milking.is_empty() and holding.begins_with("Hold to milk") and not "goat" in holding and cows.has(milking); pail.visible = m; for j: MeshInstance3D in jets: j.visible = false
	if m: # pail under the udder, two thin streams, and the pail fills as you go
		var c: Rig = milking.r; var X := c.global_transform; var ud := X * Vector3(0, .56, -.42); pail.global_position = Vector3(ud.x, h(ud.x, ud.z) + .01, ud.z); pailmilk.position.y = .03 + hold * .15; pailmilk.scale = Vector3(.92 + hold * .15, 1, .92 + hold * .15); main.face = lerp_angle(main.face, atan2(ud.x - main.hero.position.x, ud.z - main.hero.position.z), dt * 8)
		for i in 2: var on := sin(main.time * 9.0 + i * PI) > -.1; var t0 := X * Vector3(-.05 + i * .10, .56, -.40); var t1 := pail.global_position + Vector3(0, .05 + hold * .15, 0); jets[i].visible = on if seat == "" or main.hud.pressing() else (squirt > 0 and i == side); jets[i].global_position = (t0 + t1) / 2; jets[i].scale.y = t0.distance_to(t1)
	var tg: Variant = act.get("node") if act and main.mode == "walk" and not rifle else null
	if tg != aimed or not is_instance_valid(aimed):
		if is_instance_valid(aimed): aimed.material_overlay = null
		aimed = tg
		if tg: tg.material_overlay = outline
func signs() -> void:
	for q: Array in [["ARROYO & PELL GENERAL", Vector3(170, h(170, -120) + 5.42, -113.78), 1.5, Color(.95, .92, .82)], ["BLUESTEM CAFÉ", Vector3(197, h(197, -119) + 3.75, -115.36), .72, Color(.95, .92, .82)]]: var l := Label3D.new(); l.text = q[0]; l.font = load("res://fonts/b7.woff2"); l.font_size = 128; l.pixel_size = q[2] / 128.0; l.position = q[1]; l.modulate = q[3]; l.outline_size = 10; l.shaded = true; add_child(l)
	var at := Vector3(197, -.496, -119); chalk("BREAKFAST\nTwo eggs, bacon\nPancake stack\nBiscuit and gravy\nToast and jam\nCoffee, refilled", "\n6\n5\n5\n2\n1", Transform3D(Basis(), at + Vector3(.62, 2.42, -3.340)), .84, .085)
	chalk("DINNER\nBurger and fries\nBeef chili\nGrilled cheese\nCherry pie\nMilkshake", "\n8\n6\n5\n4\n4", Transform3D(Basis(), at + Vector3(1.62, 2.42, -3.340)), .84, .085)
	var b := Basis(Vector3.UP, .25); board = chalk("TODAY", "", Transform3D(b * Basis(Vector3.RIGHT, -.217), at + Vector3(-.75, .5, 6.05) + b * Vector3(0, .57, .148)), .36, .078)
func chalk(l: String, r: String, x: Transform3D, w: float, line: float) -> Label3D: # chalk writing on a board: names on the left, prices on the right
	var t: Label3D
	for i in 2:
		if [l, r][i] == "": continue
		t = Label3D.new(); t.text = [l, r][i]; t.font = load("res://fonts/b6.woff2"); t.font_size = 64; t.pixel_size = line / 78.0; t.outline_size = 0; t.modulate = Color(.86, .85, .78); t.shaded = true; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if r == "" else [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_RIGHT][i]; t.transform = x * Transform3D(Basis(), Vector3(0.0 if r == "" else w * (.5 if i else -.5), 0, 0)); t.visibility_range_end = 25.0; add_child(t)
	return t
func fresh() -> void:
	for i in 9: add_cow({x = 40 + (i % 3) * 7 + rf(-2, 2), z = 50 + (i / 3) * 8 + rf(-2, 2), v = [0, 1, 0, 2, 1, 0, 2, 1, 0][i]})
	for i in 3: add_cow({x = 206 + i * 5.0, z = 92 + i * 7.0, v = i % 3, s = true})
	W.starter(); unbox(); stack(16); add_stock("pig"); add_stock("pig"); add_stock("sheep", {w = .9}); add_stock("sheep", {w = .5}); add_stock("goat", {w = .8}); wildlife()
func wildlife() -> void:
	while many("deer") < 7: add_stock("deer", {v = 1 if many("deer") % 3 == 0 else 0})
	while many("moose") < 2: add_stock("moose")
	if many("bear") < 1: add_stock("bear")
	while many("fox") < 2: add_stock("fox")
	var fx := rf(0, 220); while many("turkey") < 5: add_stock("turkey", {x = fx + rf(-3, 3), z = 285 + rf(-3, 3)})
	var x := rf(20, 200); var z := rf(400, 460); while many("wolf") < 3: add_stock("wolf", {x = x + rf(-5, 5), z = z + rf(-5, 5)})
func stack(n: int) -> void: # hay in the barn
	for i in n: main.bale(Vector3(46.6 + (i % 4) * 1.02, h(50, -8) + .24 + (i / 8) * .43, -5.4 + (.56 if i % 8 > 3 else 0.0)))
# ---- saving
func save_game() -> void:
	if main.args.has("test") or main.args.has("shot"): return
	var f: Farm = main.farm; var o := S.duplicate(true); o.cows = cows.map(func(c: Dictionary) -> Dictionary: return {w = c.w, h = c.hunger, v = c.v, x = c.r.position.x, z = c.r.position.z, s = c.stray, m = c.milk, n = c.name, p = hp(c)}); o.stock = stock.filter(func(a: Dictionary) -> bool: return not KIND[a.kind].has("wild")).map(func(a: Dictionary) -> Dictionary: return {k = a.kind, w = a.w, v = a.v, p = hp(a)})
	o.tank = f.tank; o.box = f.box; o.sorts = [f.kind, f.bkind]; o.crop = Marshalls.raw_to_base64(f.img.save_png_to_buffer()); o.fleet = {}; for v: Vehicle in main.fleet: o.fleet[v.kind] = [v.position.x, v.position.z, v.rotation.y, v.tower.kind if v.tower else "", v.fuel]
	var p: Vector3 = main.focus(); o.me = [p.x, p.z]; o.wood = W.pack(); var file := FileAccess.open(SAVE, FileAccess.WRITE); if file: file.store_string(JSON.stringify(o))
func load_game() -> bool:
	var o: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE)); if not o is Dictionary or not o.has("cows"): return false
	for k: String in S: if o.has(k): S[k] = (S[k] as Dictionary).merged(o[k], true) if S[k] is Dictionary and o[k] is Dictionary else o[k]
	for k: String in BASE: if not S.mul.has(k): S.mul[k] = 1.0 # goods that came after this save was made
	write_board()
	if not o.has("plots"): S.plots = [S.grow, S.grow, S.grow, S.grow] # one field, one age, before 0.8.1
	HOUR = 120.0 if S.free else 40.0
	for k: String in ["free", "cans", "job", "day", "chapter", "step", "bins", "due", "fence", "scared", "rifle", "coops", "huts", "rep", "pack", "named", "pour", "radio", "foal", "tut"]: S[k] = int(S[k])
	if not o.has("tut"): S.tut = -1 # begun before there was a tutorial
	for c: Dictionary in o.cows: add_cow({w = c.w, h = c.h, v = int(c.v), x = c.x, z = c.z, s = c.s, m = c.m, n = c.n}).hp = maxf(float(c.get("p", 1.0)), 0.0 if o.has("mortal") else .5)
	for a: Dictionary in o.stock: add_stock(a.k, {w = a.w, v = int(a.v)}); stock[-1].hp = maxf(float(a.get("p", 1.0)), 0.0 if o.has("mortal") else .5) # before 0.9.5 nothing could die, so nobody was warned
	for b: Dictionary in broken: if not b.fixed and S.mended.has(b.z): panel(b)
	for b: Array in S.built: construct(b[0], b[1], b[2], b[3])
	for k: String in S.own: if Dealer.SALE.has(k): dealer.equip(main.add_vehicle(k, 24, 30, 0))
	dealer.coat(main.truck)
	var f: Farm = main.farm; f.tank = o.tank; f.box = o.box; if o.has("sorts"): f.kind = o.sorts[0]; f.bkind = o.sorts[1]
	f.set_load(main.combine, f.tank); f.set_load(main.trailer, f.box); if f.img.load_png_from_buffer(Marshalls.base64_to_raw(o.crop)) == OK: f.img.convert(Image.FORMAT_RGBA8); f.tex.update(f.img); f.recount()
	main.restore(o.fleet, o.me); stack(12); if o.has("wood"): W.unpack(o.wood)
	else: W.starter()
	unbox(); var boxes: int = S.cargo.size(); S.cargo = S.cargo.filter(func(c: Dictionary) -> bool: return c.k != "crate"); for i in boxes - S.cargo.size(): W.sold("crate")
	wildlife(); draw_muck(); draw_cargo(); foal(); return true
const FEED := Vector3(83.0, 0, 5.4); const PAD := Vector3(162.6, 0, -110.6); const COOL := Vector3(50.0, 0, -10.4) # where sacks wait at home, outside the store, and where cans stand in the barn
func unbox() -> void: # feed, milk and eggs were only numbers before 0.7.1
	for k: String in ["feed", "milk", "goatmilk"]: W.pile(k, int(S.inv.get(k, 0)), FEED if k == "feed" else COOL); S.inv[k] = 0
	if S.inv.get("eggs", 0) > 0: W.item("eggs", Transform3D(Basis(), at3(NEST.x - 2.2, NEST.z + 1.6) + Vector3(0, .15, 0)), int(S.inv.eggs)); S.inv.eggs = 0
func erase() -> void: DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE)); get_tree().reload_current_scene()
func pay(n: float) -> void: S.money += n; main.hud.flash_cash(n); snd("cash")
func chapter(n: int) -> void:
	S.chapter = n; S.step = 0; queue = STORY[n][1].duplicate(); line = []; next_line(); snd("chime"); main.hud.banner = 4.0
	match n:
		4: for i in mini(5, cows.size()): cows[i].milk = maxf(cows[i].milk, 1.0)
		8:
			S.eggs = maxf(S.eggs, 4); S.lv.henwater = minf(S.lv.henwater, 30); if W.have("feed") < 1: W.pile("feed", 1, FEED)
			while S.muck.size() < 3: add_muck(rf(82, 90), rf(17, 20))
		9:
			S.orders = S.orders.filter(func(o: Dictionary) -> bool: return o.k != "cheese"); S.orders.push_front({k = "cheese", n = 1, due = S.day + 3, pay = 210}); if S.vat > 1: S.vat = .4
		11:
			S.scared = 0; S.pack = 0; if S.hour < 18.6 and S.hour > 2.5: S.hour = 18.6
		13: S.storm = 70.0
	save_game()
func next_line() -> void: line = queue.pop_front() if queue.size() else []; linet = 3.6 + line[1].length() * .055 if line else 0.0; if line: snd("radio")
func radio(l: Array) -> void: queue.append_array(l); if line.is_empty(): next_line()
func strays() -> int: return cows.filter(func(c: Dictionary) -> bool: return c.stray).size()
func milky(c: Dictionary) -> bool: return c.milk >= 1.0 and c.w > 850 and not c.stray
func has_cargo(k: String, sell := false) -> bool: return S.cargo.any(func(c: Dictionary) -> bool: return c.k == k and c.has("sell") == sell)
func nearest(l: Array, f: Callable) -> Dictionary: # closest entry that passes the test
	var p: Vector3 = main.focus(); var best := {}; var bd := 1e9
	for c: Dictionary in l:
		var d: float = Vector2(c.r.position.x - p.x, c.r.position.z - p.z).length_squared()
		if d < bd and f.call(c): bd = d; best = c
	return best
const STORE := Vector3(170, 0, -120); const COUNTER := Vector3(166.4, 0, -122.2); const CAFE := Vector3(195.1, 0, -114.4); const BED := Vector3(-38.28, 0, -13.12); const TILL := Vector3(199.15, 0, -119.2); const DAIRY := Vector3(52.4, 0, -12); const NEST := Vector3(91.3, 0, 13.3)
func finished() -> bool:
	match S.chapter:
		0: return S.step > 0
		1: return S.step >= 3
		2: return strays() == 0
		3: return S.fence >= 3
		4: return S.did.has("vat")
		5: return S.grain >= 500 or S.sold > 0
		6: return S.sold >= 500
		7: return S.did.has("hens")
		8: return S.lv.henfeed > 5 and S.lv.henwater > 60 and S.did.has("eggs") and S.did.has("muck")
		9: return S.did.has("order")
		10: return S.did.has("cow")
		11: return S.scared >= 4
		12: return S.built.any(func(b: Array) -> bool: return b[0] == "shelter")
		13: return S.storm <= 0
		14: return S.did.has("game")
		15: return S.note <= 0
	return false
# ---- open ranch: no orders. The clock, the animals and the ranch book say what is due, and the player decides
func on() -> bool: return not S.free or S.job > 0 # story rules apply: always in the story, and in the open ranch only while a job from Wade is running
func style(f: bool) -> void: # open ranch or story, changeable at any time
	S.free = int(f); S.job = 0; if S.tut >= 0: S.tut = -1
	HOUR = 120.0 if f else 40.0; queue = []; line = []; pin = {}
	if started and not f: chapter(S.chapter)
func accept() -> void: # take the next job, skipping any you have already done on your own
	S.job = 1; S.chapter = maxi(1, S.chapter); S.step = 0; if wade.position.distance_to(main.focus()) < 14.0: wade.play("nod", 1)
	while S.chapter < STORY.size() - 1 and finished(): S.chapter += 1
	if S.chapter < STORY.size() - 1: chapter(S.chapter)
	else: S.job = 0; say("Nothing left on Wade's list. The ranch is yours")
var fidget := 18.0; var said := ""; var chat_ := 0
func greet(dt: float) -> void: # what Wade does with his hands and head: recorded motion, if it is there
	var d := wade.position.distance_to(main.focus()); if d > 40.0 or not started: wade.play(""); return
	fidget -= dt; var busy: bool = wade.act in ["nod", "wave", "look"]; var talks: bool = line and line[0] == WADE and d < 14.0
	if int(S.get("waved", 0)) != int(S.day) and d < 10.0 and not busy: S.waved = S.day; wade.play("wave", 4); return
	if busy and not (talks and wade.act == "look"): return
	if talks: if said != line[1]: said = line[1]; chat_ = 1 - chat_; wade.play("talk%d" % (1 + chat_))
	elif fidget < 0.0: fidget = rf(15, 30); wade.play("look", 1)
	else: wade.play("idle")
func drop_job() -> void: S.job = 0; queue = []; line = []; main.hud.banner = 0.0
func clock(hr: float) -> String: var n := int(fposmod(hr, 24)); return "%d %s" % [(n + 11) % 12 + 1, "am" if n < 12 else "pm"]
func lay() -> float: return 3.4 if S.hour >= 5 and S.hour < 12 else .08 # hens lay in the morning
func tracks() -> bool: return S.day >= 3 and not S.pack
func book() -> Array: # the day in order: when, what, how it stands now, where, and whether it needs you
	var L: Dictionary = S.lv; var l: Array = []; var row := func(w: String, n: String, s: String, p: Vector3, hot: bool) -> void: l.append({when = w, name = n, state = s, at = p, hot = hot})
	var full := cows.filter(milky); var m := nearest(cows, milky); var soon := 99.0; for c: Dictionary in cows: if not c.stray and c.w > 850 and c.milk < 1.0: soon = minf(soon, (1.0 - c.milk) * 20.0)
	row.call("Morning", "Milk the cows", "%d ready" % full.size() if m else ("Next about %s" % clock(S.hour + soon) if soon < 90 else "None in milk"), m.r.position if m else Vector3(60, 0, 60), not m.is_empty())
	row.call("Morning", "Gather eggs", "%d in the nest box" % int(S.eggs) if S.eggs >= 1 else ("Hens lay before noon" if L.henfeed > 0 and L.henwater > 0 else "Hens need feed and water"), NEST, S.eggs >= 1)
	var hungry := cows.filter(func(c: Dictionary) -> bool: return c.hunger > .6 and not c.stray).size(); row.call("Morning, evening", "Hay for the cattle", "%d%% in the bunks%s" % [mini(100, int(S.hay)), ", %d hungry" % hungry if hungry else ""], bunks[0], S.hay < 5 and hungry > 0)
	for q: Array in [["Hogs", "pig", many("pig"), "pigfeed", "pigwater"], ["Hens", "hen", many("hen"), "henfeed", "henwater"]]: if q[2]: row.call("Once a day", "Feed and water the %s" % q[0].to_lower(), "Feed %d%%, water %d%%" % [L[q[3]], L[q[4]]], Vector3(POINT[q[3]][2], 0, POINT[q[3]][3]) if L[q[3]] < L[q[4]] else Vector3(POINT[q[4]][2], 0, POINT[q[4]][3]), minf(L[q[3]], L[q[4]]) < 25)
	var w := "cowwater" if L.cowwater < L.foldwater else "foldwater"; row.call("Once a day", "Fill the tanks", "Cattle %d%%, sheep and goats %d%%" % [L.cowwater, L.foldwater], Vector3(POINT[w][2], 0, POINT[w][3]), L[w] < 25)
	var sick := poorly(); if sick: row.call("Any time", "Look after the poorly", "%d animal%s" % [sick.size(), "" if sick.size() == 1 else "s"], sick[0].r.position, true)
	row.call("When it builds up", "Shovel the pens", "%d to clear" % S.muck.size() if S.muck.size() else "Clean", Vector3(S.muck[0][0], 0, S.muck[0][1]) if S.muck.size() else Vector3(86, 0, 18), S.muck.size() > 6)
	row.call("Midday", "Make cheese", "Ready to take" if S.vat < 0 else ("Pressing, ready about %s" % clock(S.hour + S.vat) if S.vat > 0 else "%d of 2 cans of milk" % mini(2, W.have("milk") + S.pour)), DAIRY, S.vat < 0 or S.vat == 0 and W.have("milk") + S.pour >= 2)
	row.call("Dry daylight", "The field", ", ".join(range(4).map(func(i: int) -> String: var k: String = main.farm.planted(i); return "bare" if k == "" else ("%s ripe" % k if S.plots[i] >= .85 else "%s %d%%" % [k, roundi(S.plots[i] * 100)]) + (" with compost" if S.rich[i] > .5 else ""))), main.combine.global_position, false)
	var gr := garden.row(); row.call("Every other day", "The garden", gr[0], gr[1], gr[2])
	var ex := ", ".join(S.special.filter(func(q: Array) -> bool: return q[2] > 0).map(func(q: Array) -> String: return WANTS[q[0]][0].to_lower()))
	if S.orders.size(): var o: Dictionary = S.orders[0]; row.call("By day %d" % o.due, "Bluestem Café wants", "%d %s for %s" % [o.n, {"cheese": "cheese", "eggs": "eggs", "milk": "cans of milk"}[o.k], usd(o.pay)] + (". Extra: " + ex if ex else ""), CAFE, false)
	elif ex: row.call("Today", "Bluestem Café wants", "Pays extra for " + ex, CAFE, false)
	var lo := fuel.low(); if lo: row.call("When it runs low", "Fuel the %s" % fuel.name_(lo[0]), "%d gallons left" % int(lo[0].fuel), Fuel.PUMP, true)
	row.call("After dark", "Sleep at the house", "Until %s" % clock(7.0), Vector3(-27.2, 0, -10.9), false)
	if strays() or S.fence < 3: row.call("Before dark", "East fence", ("%d cattle out" % strays() if strays() else "") + (", " if strays() and S.fence < 3 else "") + ("%d panels down" % (3 - S.fence) if S.fence < 3 else ""), Vector3(184, 0, 98), strays() > 0)
	row.call("Night", "Coyotes", "Around tonight. Noise drives them off" if coyotes.size() or (S.free and tracks() or not S.free and S.chapter >= 11) else "None about", Vector3(174, 0, 98), coyotes.size() > 0)
	return l
func forecast() -> String: return "Storm overhead" if S.storm > 0 else ("Storm about %s" % clock(S.front) if S.front > 0 else "Clear today")
func needs(q: Dictionary) -> Dictionary: # shown over the animal you are looking at
	if q.has("hunger"): return {name = q.name, food = 1.0 - q.hunger, water = S.lv.cowwater / 100.0, note = "Strayed" if q.stray else (("Dying" if hp(q) < .15 else "Poorly") if not well(q) else ("Milk ready" if milky(q) else "%d lb" % roundi(q.w)))}
	var k: Dictionary = KIND[q.kind]; var o := {name = (k.name as String).capitalize(), food = 1.0, water = 1.0, note = ""}
	match k.home:
		"pig": o.food = S.lv.pigfeed / 100.0; o.water = S.lv.pigwater / 100.0; o.note = "%d lb" % roundi(q.w)
		"hen": o.food = S.lv.henfeed / 100.0; o.water = S.lv.henwater / 100.0; o.note = "%d eggs in the nest" % int(S.eggs) if S.eggs >= 1 else ""
		"fold": o.water = S.lv.foldwater / 100.0; o.note = ("Wool ready" if q.kind == "sheep" else "Milk ready") if q.w >= 1.0 and q.kind in ["sheep", "goat"] else ("Still young" if q.w < 0 else "")
		"cow": o.water = S.lv.cowwater / 100.0
		_: return {}
	if not well(q): o.note = "Dying" if hp(q) < .15 else "Poorly"
	return o
func looked() -> Dictionary: # nearest animal in front, close enough to read
	if main.mode != "walk" or rifle: return {}
	var b := {}; var bd := 7.5
	for q: Dictionary in cows + stock: var d: float = q.r.position.distance_to(main.hero.global_position); if d < bd and (d < 1.5 or ahead(q.r.position) > .75) and not q.get("dead", 0): bd = d; b = q
	return b
func job() -> Dictionary: # what to do now, and where
	if pin and near(pin.at, 5.0): pin = {}
	if pin: return g("", pin.name, pin.at)
	if tutor.on(): return tutor.goal()
	if not on(): return g("", "", main.focus())
	var f: Farm = main.farm; var driving: bool = main.mode == "drive"; var town := Vector3(COUNTER.x, 0, COUNTER.z); var home := Vector3(26, 0, 8); var truck: Vector3 = main.truck.global_position; var here: bool = near(Vector3(170, 0, -120), 40)
	match S.chapter:
		0: return g("Talk to Wade in the yard", "Wade", wade.position)
		1: return g("Put hay in the feed bunks (%d/3)" % mini(3, S.step), "Feed bunks" if held else "Hay in the barn", bunks[0] if held else Vector3(48, 0, -5))
		2: var c := nearest(cows, func(q: Dictionary) -> bool: return q.stray); return g("Push the strays back through the east gap (%d/3)" % (3 - strays()), c.name if c else "Strays", c.r.position if c else Vector3(184, 0, 98))
		3: for b: Dictionary in broken: if not b.fixed: return g("Repair the broken panels (%d/3)" % S.fence, "Broken fence", Vector3(184, 0, b.z))
		4:
			return dairy_job("Milk two cows (%d/2). Walk up slowly")
		5:
			var got: int = int(S.grain + f.box + f.tank)
			if f.box >= 150 or (f.box > 5 and (f.tipping or got >= 500 and f.tank < 5)): return g("Haul the grain to the bins (%d/500 bu in)" % int(S.grain), "Grain bins" if main.veh.towing == main.trailer and driving else "Tractor", Vector3(80, 0, -31) if main.veh.towing == main.trailer and driving else main.tractor.global_position)
			if f.tank >= f.TANK * .8 or got >= 500: return g("Unload the harvester into the trailer", "Trailer" if main.veh == main.combine and driving else "Harvester", main.trailer.global_position if main.veh == main.combine and driving else main.combine.global_position)
			if driving and main.veh == main.combine: var p := truck if false else main.focus() as Vector3; return g("Cut 500 bushels of wheat (%d/500)" % got, "Wheat", Vector3(clampf(p.x, -370, -130), 0, clampf(p.z, 46, 276)))
			return g("Cut 500 bushels of wheat (%d/500)" % got, "Harvester", main.combine.global_position)
		6: return g("Sell 500 bushels in the Market", "Market", main.focus())
		7:
			if has_cargo("hen"): return g("Drive home and unload the hens", "Yard", home)
			return g("Drive the pickup to the general store and buy two hens", "General store" if driving or here else "Pickup", town if driving or here else truck)
		8:
			if S.lv.henfeed <= 5 and not W.holds("feed"): var l := W.lot("feed"); return g("Pick up a sack of feed", "Feed sack", l[0].global_position) if l else g("Buy a sack of feed", "Market", main.focus())
			if S.lv.henfeed <= 5: return g("Fill the hen feeder with a sack of feed", "Hen feeder", Vector3(80.5, 0, 12))
			if S.lv.henwater <= 60: return g("Fill the hens' water", "Hens' water", Vector3(80.5, 0, 20))
			if not S.did.has("eggs"): return g("Gather the eggs from the nest box", "Nest box", NEST)
			var m: Array = S.muck; return g("Shovel out the muck", "Muck", Vector3(m[0][0], 0, m[0][1]) if m.size() else Vector3(86, 0, 18))
		9:
			var box := W.lot("crate"); if box: var b: RigidBody3D = box[0]; return g("Take the cheese to the Bluestem Café, next to the store", "Bluestem Café", CAFE) if b.has_meta("on") or W.in_town(b) else (g("Load the box on the pickup", "Pickup", truck) if held == b else g("Pick up the box and load it", "Box", b.global_position))
			if S.inv.cheese > 0: return g("Box the cheese at the dairy bench", "Dairy bench", DAIRY)
			if S.vat < 0: return g("Take the cheese off the dairy bench", "Dairy bench", DAIRY)
			if S.vat > 0: return g("Cheese ready in %d h" % ceili(S.vat), "Dairy bench", DAIRY)
			return dairy_job("Milk the cows for another cheese (%d/2)")
		10:
			if has_cargo("cow"): return g("Bring her home and unload in the yard", "Yard", home)
			if S.money < 1600: return g("Raise $1,600 for a dairy cow. Sell wheat or stock", "Market", main.focus())
			if main.truck.towing != main.stocktrailer: return g("Hitch the stock trailer to the pickup", "Stock trailer", main.stocktrailer.global_position)
			return g("Buy a dairy cow at the general store", "General store", town)
		11:
			if S.hour > 20.4 or S.hour < 5: var c := nearest(coyotes, func(q: Dictionary) -> bool: return q.mode == "stalk"); return g("Run off the coyotes (%d/4)" % mini(4, S.scared), "Coyote" if c else "East pasture", c.r.position if c else Vector3(174, 0, 98))
			return g("Be in the east pasture by dark, or sleep at the house", "East pasture", Vector3(174, 0, 98))
		12: return g("Build a pole shelter in or near the pasture", "Pasture", Vector3(100, 0, 70))
		13: return g("Wait out the storm", "Home", main.focus())
		14:
			var dead := nearest(stock, func(q: Dictionary) -> bool: return q.dead > 0); if dead: return g("Dress the %s" % KIND[dead.kind].name, "Your %s" % KIND[dead.kind].name, dead.r.position)
			if not S.rifle: return g("Buy a rifle and a deer tag at the store", "General store", town)
			if S.inv.deerTag < 1 and S.inv.mooseTag < 1: return g("Buy a deer tag at the store", "General store", town)
			if S.inv.ammo < 1: return g("Buy shells at the store", "General store", town)
			return g("Hunt a deer in the timber to the south. Go slow and quiet", "Timber", Vector3(60, 0, 270))
		15: return g("Pay the bank %s by the end of day %d" % [usd(S.note), S.due], "Market", main.focus())
	return g("The ranch is yours. Grow it", "Home", main.focus())
func dairy_job(milk_: String) -> Dictionary: # milk, carry, pour, stir, press
	var l := W.lot("milk"); if S.pour >= 2: return g(["Warm the milk and stir it", "Press the curd into the mould"][S.pour - 2], "Dairy bench", DAIRY)
	if W.holds("milk"): return g("Pour the milk into the vat in the barn" if S.pour == 0 else "Pour the second can", "Dairy bench", DAIRY)
	if l.size() + S.pour >= 2: return g("Carry the milk to the dairy bench in the barn", "Milk can", l[0].global_position)
	var c := nearest(cows, milky); return g(milk_ % (l.size() + S.pour), c.name if c else "Herd", c.r.position if c else Vector3(60, 0, 60))
func g(t: String, n: String, p: Vector3) -> Dictionary: return {text = t + (". Open 7 am to 8 pm" if n in ["General store", "Bluestem Café"] and not is_open() else ""), name = n, at = Vector3(p.x, h(p.x, p.z), p.z)}
func usd(n: float) -> String: return "$" + main.hud.commas(roundi(n))
func near(p: Vector3, r: float) -> bool: var q: Vector3 = main.focus(); return Vector2(p.x - q.x, p.z - q.z).length() < r
# ---- what the action button does right now
func a(label: String, act: Callable, sec := 0.0, icon := "hand") -> Dictionary: return {label = label, act = act, sec = sec, icon = icon}
func none() -> void: pass
func action() -> Dictionary:
	var f: Farm = main.farm; var T: Vehicle = main.truck
	if ghost: return a("Place %s, %s" % [BUILD[ghosti][1].to_lower(), usd(BUILD[ghosti][2])], place_ghost)
	if main.mode == "drive":
		if main.veh == T and S.cargo.any(live) and near(Vector3(26, 0, 8), 48): return a("Unload the animals", unload, 0, "tip")
		if main.veh == main.combine and f.tank > 1 and near(Vector3(80, 0, -40), 20): return a("Unload %d bu" % int(f.tank), dump, 0, "tip")
		var fu := fuel.pump(); if fu: return fu
		return a("Get out", main.alight_, 0, "exit") if absf(main.veh.speed) < 2.5 else {}
	if main.mode == "ride": return a("Get off", main.dismount, 0, "exit")
	if held:
		if W.holds("milk") and S.vat == 0 and S.pour < 2 and near(DAIRY, 4.5): return a("Hold to pour milk, can %d of 2" % (S.pour + 1), pour_can, 1.5)
		if W.holds("feed"): for id: String in POINT: var q: Array = POINT[id]; if q[1] == "feed" and S.lv[id] < 85 and near(Vector3(q[2], 0, q[3]), 2.6): return a("Hold to fill the %s" % q[4], fill.bind(id), 1.4)
		var ga := garden.holding(); if ga: return ga
		if not held.has_meta("kind"): for b: Vector3 in bunks: if near(b, 3.4): return a("Put hay in the bunk", feed_bunk)
		return W.action()
	if W.tool > 0: var u := W.action(); if u: return u
	if near(wade.position, 3.2): return a("Talk to Wade", talk)
	for b: Dictionary in broken: if not b.fixed and near(Vector3(184, 0, b.z), 3.2): return a("Get the strays in first", none) if strays() else a("Hold to repair, $40", mend.bind(b), 1.8)
	var c := chore(); if c: return c
	if rifle: return {}
	var fa := fuel.fallen(); if fa: return fa
	var best: RigidBody3D = null; var bd := 2.3; var p: Vector3 = main.hero.global_position
	for b: RigidBody3D in main.bales: var d := b.global_position.distance_to(p + Vector3(0, .5, 0) + Vector3(sin(main.face), 0, cos(main.face)) * .5); if d < bd: bd = d; best = b
	if not best or bd > 1.2: var u := W.action(); if u: return u
	if best: return a("Pick up bale", W.take.bind(best)).merged({node = best.get_child(1)})
	if near(Vector3(-27.2, 0, -10.9), 3.8) or near(BED, 2.3): var dusk: bool = S.chapter == 11 and on() and S.hour > 5 and S.hour < 20.4; return a("Rest until dark" if dusk else "Sleep until morning", sleep.bind(dusk), 0, "seat")
	if p.distance_to(main.horse.position) < 2.6: return a("Ride", main.mount, 0, "horse")
	var v: Vehicle = main.nearest(); return a("Drive", main.board.bind(v), 0, "seat").merged({node = v.body}) if v else {}
func chore() -> Dictionary:
	var I: Dictionary = S.inv; var dead := nearest(stock, func(q: Dictionary) -> bool: return q.dead > 0); if dead and near(dead.r.position, 3): return a("Hold to dress the %s" % KIND[dead.kind].name, dress.bind(dead), 2.0)
	if rifle: return {}
	if near(townsfolk[1].position, minf(2.4, Vector2(main.focus().x - CAFE.x, main.focus().z - CAFE.z).length())): return a("Talk to Walt", func() -> void: gossip = (gossip + 1) % GOSSIP.size(); radio([[WALT, GOSSIP[gossip]]]))
	for i in range(2, TOWN.size()): if near(townsfolk[i].position, 2.0): var q: Array = TALK[TOWN[i][0]]; return a("Talk to " + q[0], func() -> void: gossip += 1; radio([[q[1], q[2][gossip % q[2].size()]]]))
	var fu := fuel.pump(); if fu: return fu
	var de := dealer.action(); if de: return de
	if (near(CAFE, 3) or near(TILL, 1.8) or near(COUNTER, 2.8)) and not is_open(): return a("Closed until 7 am. Hold to wait", wait_open, 1.4)
	if near(CAFE, 3) or near(TILL, 1.8): return a("Bluestem Café orders", main.hud.open.bind("cafe"))
	if near(COUNTER, 2.8): return a("Talk to the storekeeper", main.hud.open.bind("shop"))
	if near(DAIRY, 4.5):
		if S.vat < 0: return a("Take the cheese", take_cheese)
		if I.cheese > 0: return a("Hold to box a wheel of cheese", box_cheese, 1.2)
		if S.pour < 2 and W.reach(): return {}
		if S.vat > 0: return a("Cheese ready in %d h" % ceili(S.vat), none)
		if S.pour >= 3: return a("Hold to press the curd", press_curd, 2.2).merged({node = set_.curd})
		if S.pour == 2: return a("Hold to warm and stir", stir, 3.2).merged({node = set_.paddle})
		return a("Bring %s" % ("two cans of milk" if S.pour == 0 else "one more can of milk"), none)
	var gd := garden.action(); if gd: return gd
	if near(NEST, 2.3) and (S.eggs >= 1 or nestopen):
		if not nestopen: return a("Open the nest box", open_nest).merged({node = nest})
		if S.eggs >= 1: return a("Hold to gather eggs, %d left" % int(S.eggs), take_egg, .45).merged({again = 1, node = eggs[mini(int(S.eggs), eggs.size()) - 1]})
	var c: Dictionary = milking if hold > 0 and milking and milky(milking) and near(milking.r.position, 3.6) else nearest(cows, milky); if c and not near(c.r.position, 3.6 if hold > 0 else 2.9): c = {}
	milking = c
	var me: Vector3 = main.focus(); var pile := -1; var pd := 1.9 # muck beside a trough: whichever is nearer comes first
	for i in S.muck.size(): var d := Vector2(S.muck[i][0] - me.x, S.muck[i][1] - me.z).length(); if d < pd: pd = d; pile = i
	for id: String in POINT:
		var q: Array = POINT[id]; var w := Vector3(q[2], 0, q[3]); var tank: bool = q[0] == "cow"; if pile >= 0 and holding != "" and "shovel" in holding or pile >= 0 and holding == "" and pd < Vector2(w.x - me.x, w.z - me.z).length(): continue
		if tank and c and ("milk" in holding or (holding == "" and ahead(c.r.position) > ahead(w))): continue # at the tank, whichever you face
		if near(w, 3.2 if tank else 2.3) and S.lv[id] < 85: return ({} if W.reach() else a("Bring a feed sack" if W.have("feed") else "Out of feed. The store sells sacks", none)) if q[1] == "feed" else a("Hold to fill the %s" % q[4], fill.bind(id), 2.4 if tank else 1.4)
	if S.inv.tonic > 0: var sk := looked(); if sk and not well(sk): return a("Hold to give %s a tonic" % needs(sk).get("name", "it"), treat.bind(sk), 1.6).merged({node = sk.r.mesh})
	if c: return a("Hold to milk %s" % c.name, milk.bind(c), 3.4).merged({node = c.r.mesh})
	var s := nearest(stock, func(q: Dictionary) -> bool: return q.kind in ["sheep", "goat"] and q.w >= 1.0); if s and near(s.r.position, 2.2): return a("Hold to shear the ewe", clip.bind(s), 2.8) if s.kind == "sheep" else a("Hold to milk the goat", clip.bind(s), 2.0)
	if pile >= 0: return a("Hold to shovel", shovel.bind(pile), .8)
	s = nearest(stock, func(q: Dictionary) -> bool: return not KIND[q.kind].has("wild")); if s and near(s.r.position, 2.2):
		if s.kind == "bull": return a("Hitch the stock trailer to move the bull", none) if main.truck.towing != main.stocktrailer else (a("Load the bull to sell", load_animal.bind(s)) if near(main.stocktrailer.global_position, 30) else {})
		if s.kind == "cat": return a("Pet the cat", pet.bind(s)) if near(s.r.position, 1.9) else {}
		if near(main.truck.global_position, 30): return a("Load %s%s to sell" % [KIND[s.kind].name, ", %d lb" % roundi(s.w) if s.kind == "pig" else ""], load_animal.bind(s))
	return {}
func ahead(p: Vector3) -> float: var q: Vector3 = p - main.hero.global_position; return (q.x * sin(main.face) + q.z * cos(main.face)) / maxf(.1, Vector2(q.x, q.z).length())
func people(dt: float) -> void: # the storekeeper and the neighbour breathe, and turn a little towards you
	if colt: colt.graze = lerpf(colt.graze, .7 if sin(main.time * .21 + 2.0) > .2 else 0.0, dt); colt.quad(0.0, dt); if S.foal: colt.scale = Vector3.ONE * lerpf(.82, 1.12, minf(1.0, (S.day - S.foal) / 21.0))
	for r: Rig in townsfolk:
		var d := r.position.distance_to(main.focus()); if d > 40: continue
		var yaw: float = r.get_meta("yaw"); var to: float = wrapf(atan2(main.focus().x - r.position.x, main.focus().z - r.position.z) - yaw, -PI, PI); r.walk(0, dt); r.rotation.y = lerp_angle(r.rotation.y, yaw + (clampf(to, -.7, .7) if d < 6 else 0.0), dt * 2.0)
func talk() -> void:
	if tutor.on() and S.tut == 0: tutor.next(); return
	if S.free: S.step = maxi(1, S.step); main.hud.open("book"); return
	if S.chapter == 0: S.step = 1
	else: radio([[WADE, WISDOM[rng.randi() % WISDOM.size()]]])
var held: RigidBody3D = null: # a held thing stays a real body: it has weight, lags, and bumps into walls. It only weighs nothing to Jolt, because the arms carry it
	set(v):
		if v == held: return
		if held and is_instance_valid(held): held.gravity_scale = 1.0; held.collision_layer = 1; held.collision_mask = 3; held.remove_collision_exception_with(main.hero)
		held = v
		if v: v.freeze = false; v.gravity_scale = 0.0; v.collision_layer = 0; v.collision_mask = 0; v.add_collision_exception_with(main.hero); v.sleeping = false
func lift(b: RigidBody3D) -> void: W.untie(b); held = b; W.grab = 0.0; W.from = b.global_transform; snd("thud")
func drop() -> void:
	if not held: return
	held.freeze = false; held.collision_layer = 1; held.collision_mask = 3; held.visible = true; held.linear_velocity = Vector3.ZERO; held.reset_physics_interpolation(); held = null
func use_up(b: RigidBody3D) -> void: W.untie(b); held = null; main.bales.erase(b); b.queue_free()
func feed_bunk() -> void:
	use_up(held)
	S.hay += 1.0
	if S.chapter == 1: S.step += 1
	snd("thud")
	say("Hay in the bunk")
func mend(b: Dictionary) -> void:
	if S.money < 40: say("Lumber costs $40"); return
	pay(-40)
	panel(b)
	S.fence += 1
	S.mended.append(b.z)
	snd("thud")
func panel(b: Dictionary) -> void: b.fixed = true; b.g.queue_free(); var y0 := h(184, b.z - 2); var y1 := h(184, b.z + 2); var p: RigidBody3D = main.rbody("fence", main.box(Vector3(4.0, 1.35, .14)), Vector3(0, .72, 0), Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, atan2(y0 - y1, 4)), Vector3(184, (y0 + y1) / 2, b.z)), 60, true); p.add_to_group("fence")
func take_cheese() -> void: S.vat = 0.0; S.inv.cheese += 1; say("One wheel of cheese"); snd("chime")
func pour_can() -> void: W.gone(held); S.pour += 1; snd("thud"); say("Now warm it and stir" if S.pour == 2 else "One more can")
func stir() -> void: S.pour = 3; snd("chime"); say("The curd has set. Press it into the mould")
func press_curd() -> void: S.pour = 0; S.vat = 5.0; S.did.vat = 1; snd("thud"); say("In the press. Ready in five hours"); save_game()
func box_cheese() -> void: S.inv.cheese -= 1; W.hand("crate"); say("Carry it to the pickup")
func open_nest() -> void: nestopen = true; snd("thud"); basketed = 0
func take_egg() -> void: # the top egg travels from the straw to the basket
	var n := mini(int(S.eggs), eggs.size()) - 1; fly = [eggs[n].global_position, 0.0]; S.eggs -= 1; basketed += 1; snd("boot"); if S.eggs < 1: S.did.eggs = 1; snd("chime"); shut_nest()
func shut_nest() -> void: # what was gathered stays in the basket in your hands
	nestopen = false; if basketed: say("%d egg%s in the basket" % [basketed, "" if basketed == 1 else "s"]); W.hand("eggs", basketed); basketed = 0
func fill(id: String) -> void:
	S.lv[id] = 100.0
	if POINT[id][1] == "feed": W.gone(held)
	snd("thud" if POINT[id][1] == "feed" else "pour")
func milk(c: Dictionary) -> void:
	var n := 2 if c.v == 3 else 1; c.milk = 0.0; W.hand("milk"); if n > 1: W.hand("milk")
	say("%s gave %s" % [c.name, "two cans" if n > 1 else "one can"]); snd("chime")
func shovel(i: int) -> void: S.muck.remove_at(i); draw_muck(); S.inv.muck += 1; S.did.muck = 1; snd("thud")
func clip(s: Dictionary) -> void:
	s.w = 0.0
	if s.kind == "sheep": S.inv.wool += 1; say("One fleece")
	else: W.hand("goatmilk"); say("One can of goat milk")
	snd("chime")
func foal() -> void: # born beside the horse on the fourth day, full height for a foal after three weeks. It stays in the stable
	if not S.foal: return
	if not colt: colt = Rig.new(load("res://models/foal.glb"), main.M.foal0); colt.position = at3(-1.0, 46.1); colt.rotation.y = PI - .5; add_child(colt); main.blob(colt, .7, 1.5, .5); main.fixed(main.box(Vector3(.5, 1.0, 1.2)), colt.transform * Transform3D(Basis(), Vector3(0, .5, 0)))
	colt.scale = Vector3.ONE * lerpf(.82, 1.12, minf(1.0, (S.day - S.foal) / 21.0))
func pet(s: Dictionary) -> void: s.sp = 0.0; s.t = 3.0; say("Purring"); snd("chime")
func dress(d: Dictionary) -> void: var n: int = KIND[d.kind].lb; S.inv.game += n; S.did.game = 1; S.wild = 20.0; remove_stock(d); say("%d lb of game packed" % n); snd("chime")
func dump() -> void: var f: Farm = main.farm; var n := minf(f.tank, S.bins * 1500.0 - in_bins()); f.tank -= n; store(f.kind, n); f.set_load(main.combine, f.tank); say("%d bushels in the bin" % int(n) if n > 0 else "The bins are full. Sell some wheat"); snd("chime"); save_game()
func wait_open() -> void: pass_night(7.0); say("7 am. The door opens")
func sleep(dusk: bool) -> void:
	main.hud.fade = 1.0
	if dusk: S.hour = 20.7; lit = -9.0; save_game()
	else: pass_night(7.0 if S.free else 6.2)
func pass_night(wake: float) -> void:
	main.hud.fade = 1.0; var h0: float = S.hour; var hrs := fposmod(wake - h0, 24.0); var n := maxi(1, ceili(hrs))
	for i in n: S.hour = fposmod(h0 + hrs * i / n, 24.0); tick(hrs / n * HOUR) # hour by hour, so what depends on the time of day still happens
	if S.free: for c: Dictionary in cows: c.hunger = minf(1.0, c.hunger + hrs / 30.0); if S.hay > 1 and not c.stray: c.hunger = maxf(.25, c.hunger - .4); S.hay -= 1.0
	for b: Dictionary in bodies.duplicate(): bury(b)
	if h0 > wake - .2: new_day()
	S.hour = wake; tell()
	lit = -9.0; save_game()
func new_day() -> void:
	S.day += 1; S.priceG = clampf(S.priceG * rf(.95, 1.08) + .05, 4.4, 8.4); market(false); S.priceC = clampf(S.priceC * rf(.96, 1.05), 1.9, 2.9); S.pack = 1 if S.free and (S.day < 3 or rf(0, 1) > .4) else 0; S.front = rf(9, 19) if S.free and S.day > 3 and rf(0, 1) < .16 else 0.0; orders()
	instalment(); if S.day == 4 and not S.foal: S.foal = S.day; foal(); radio([[WADE, "Boss, come by the stable when you have a minute. There's one more pair of ears in there than there was last night."]])
	if not S.free and S.note > 0 and S.day > S.due: S.due += 5; S.note = roundf(S.note * 1.05); radio([[RUTH, "That's day ten come and gone. I can give you until day %d, but the bank adds five percent." % S.due]])
	save_game()
# ---- herd
func add_cow(o: Dictionary) -> Dictionary:
	S.named = (S.named + 1) % NAMES.size(); var v: int = o.get("v", rng.randi() % 3); var lb: float = o.get("w", rf(1080, 1240)); var r := body("cow", v, lb); r.position = at3(o.x, o.z); r.rotation.y = rf(0, TAU); add_child(r); var b := AnimatableBody3D.new(); var c := CollisionShape3D.new(); c.shape = main.box(Vector3(.68, 1.1, 1.9)); c.position.y = .95; b.add_child(c); b.sync_to_physics = false; r.add_child(b); main.blob(r, 1.3, 2.9, .5)
	var q := {r = r, w = lb, hunger = o.get("h", rf(.3, .6)), v = v, name = o.get("n", NAMES[S.named]), stray = o.get("s", false), milk = o.get("m", rf(.5, 1.2)), mode = "graze", t = rf(0, 6), go = r.position, sp = 0.0, speed = 0.0, push = 0.0, turn = 0.0}; cows.append(q); return q
func drop_cow(c: Dictionary) -> void: cows.erase(c); main.unblob(c.r); c.r.queue_free()
func send(c: Dictionary, x: float, z: float, sp: float) -> void: c.go = Vector3(x, 0, z); c.sp = sp
func herd(c: Dictionary, dt: float) -> void: # flight zone: pressure moves an animal directly away; strays lean toward the gap
	var r: Rig = c.r; var p := r.position; var driving: bool = main.mode == "drive"; var riding: bool = main.mode == "ride"; var me: Vector3 = main.focus(); var d := Vector2(p.x - me.x, p.z - me.z).length(); c.t -= dt; c.hunger = minf(1.0, c.hunger + dt / (HOUR * 30)); var zone := (13.0 if c.stray else 7.0) if driving else ((10.0 if c.stray else (6.0 if fast else 0.0)) if riding else (7.0 if c.stray else (4.5 if fast else 0.0)))
	if c.stray and p.x < 180: c.stray = false; say("%s is back on the home side" % c.name); snd("chime")
	if (d < zone and c.t < 5.2) or (c.mode == "flee" and d < zone + 3 and c.t < 0):
		var f := Vector3(p.x - me.x, 0, p.z - me.z).normalized()
		if c.stray: f = (f + Vector3(176 - p.x, 0, clampf(p.z, 95, 101) - p.z).normalized() * 1.1).normalized()
		if c.stray and p.x < 198 and absf(p.z - 98) > 4: f = Vector3(.5 if p.x < 187 else 0.0, 0, signf(98 - p.z))
		c.mode = "flee"; c.t = .5; send(c, p.x + f.x * 9, p.z + f.z * 9, 4.2 if driving else 2.7)
	elif not c.stray and not driving and not riding and d < 2.4 and main.stick.length() > .1 and c.push > .7: var f := Vector3(p.x - me.x, 0, p.z - me.z).normalized(); send(c, p.x + f.x * 4 + f.z * 3, p.z + f.z * 4 - f.x * 3, 1.8); c.mode = "flee"; c.t = 1.0; c.push = 0.0
	elif c.mode == "flee" and c.t > 0: pass
	elif not c.stray and not driving and d < (4.0 if hold > 0 and milking == c else 3.2): c.mode = "stand"; c.sp = 0.0; c.t = 1.5
	elif c.t < 0: think(c, p)
	c.push = c.push + dt if d < 2.4 and main.stick.length() > .1 else 0.0; walk_to(c, dt, 1.8)
	for o: Dictionary in cows: var q := Vector2(p.x - o.r.position.x, p.z - o.r.position.z); var l := q.length(); if o != c and l < 1.7 and l > .01: r.position += Vector3(q.x, 0, q.y) / l * (1.7 - l) * minf(1.0, dt * 3.0)
	var n := r.position; var gap: bool = absf(n.z - 98) < 5.4 and not broken.all(func(b: Dictionary) -> bool: return b.fixed); n.z = clampf(n.z, 37.5, 162.5) if n.x < 184 else clampf(n.z, 30, 170)
	if not gap: n.x = clampf(n.x, 25.5, 182.6) if p.x < 184 else clampf(n.x, 185.6, 240)
	else: n.x = clampf(n.x, 25.5, 240)
	for b: Vector3 in bunks: if absf(n.x - b.x) < 2.0 and absf(n.z - b.z) < 1.25: n.z = b.z + signf(n.z - b.z) * 1.25
	var tq := Vector2(n.x - 62, n.z - 72); if tq.length() < 2.3: tq = tq.normalized() * 2.3; n.x = 62 + tq.x; n.z = 72 + tq.y
	n.y = h(n.x, n.z); r.position = n; r.graze = lerpf(r.graze, {"graze": 1.0, "eat": .6, "drink": .6}.get(c.mode, 0.0) if c.speed < .25 else 0.0, dt * 1.6); var s := size("cow", c.w); r.scale = Vector3.ONE * s; var off_ := n.distance_to(main.cam.global_position); r.fine = off_ < near_(); if off_ < 90: r.quad(c.speed, dt, .8 * s, c.turn)
func think(c: Dictionary, p: Vector3) -> void:
	if c.stray and Vector2(p.x - 184, p.z - 98).length() < 13: c.mode = "walk"; c.t = 4.0; send(c, 170, 98 + rf(-6, 6), 1.8)
	elif not c.stray and S.hay > 0 and c.hunger > .25:
		var b: Vector3 = bunks[cows.find(c) % bunks.size()]; var i := cows.find(c)
		if Vector2(p.x - b.x, p.z - b.z).length() < 3.6: c.mode = "eat"; c.t = 1.0; c.sp = 0.0; c.r.rotation.y = lerp_angle(c.r.rotation.y, atan2(b.x - p.x, b.z - p.z), .5); S.hay = maxf(0, S.hay - .03); c.hunger -= .06; c.w += .5
		else: c.mode = "walk"; c.t = 3.0; send(c, b.x + ((i % 5) - 2) * .9, b.z + (1.9 if i % 2 else -1.9), 1.5)
	elif not c.stray and S.lv.cowwater > 0 and c.mode == "thirst" and Vector2(p.x - 62, p.z - 72).length() < 3.4: c.mode = "drink"; c.t = rf(4, 8); c.sp = 0.0; c.r.rotation.y = lerp_angle(c.r.rotation.y, atan2(62 - p.x, 72 - p.z), .7)
	elif not c.stray and S.lv.cowwater > 0 and c.mode != "drink" and rng.randf() < .1: var q := rf(0, TAU); c.mode = "thirst"; c.t = 4 + Vector2(p.x - 62, p.z - 72).length() / 1.1; send(c, 62 + cos(q) * 2.7, 72 + sin(q) * 2.7, 1.1)
	elif not c.stray and young("cow", c.w) and calf_far(c, p): pass
	elif rng.randf() < .55 or c.mode == "walk": c.mode = "graze"; c.t = rf(5, 14); c.sp = 0.0
	else: c.mode = "walk"; c.t = rf(5, 9); var y: float = c.r.rotation.y + rf(-1.2, 1.2); var l := rf(6, 18); send(c, clampf(p.x + sin(y) * l, 192 if c.stray else 29, 235 if c.stray else 179), clampf(p.z + cos(y) * l, 48, 158), .85)
func calf_far(c: Dictionary, p: Vector3) -> bool: # a calf keeps near the closest grown cow
	var m := cows.filter(func(o: Dictionary) -> bool: return o.w > 850 and not o.stray); if m.is_empty(): return false
	m.sort_custom(func(a_: Dictionary, b_: Dictionary) -> bool: return a_.r.position.distance_squared_to(p) < b_.r.position.distance_squared_to(p)); var to: Vector3 = m[0].r.position
	if to.distance_to(p) < 4.5: return false
	c.mode = "walk"; c.t = 2.5; send(c, to.x + rf(-2, 2), to.z + rf(-2, 2), 1.5); return true
func near_() -> float: return 22.0 if main.phone else 36.0 # metres within which hooves hold the ground; further off a simpler step is enough
func walk_to(c: Dictionary, dt: float, turn: float) -> void: # shared by every animal: turn first, then step
	var r: Rig = c.r; var x: float = c.go.x - r.position.x; var z: float = c.go.z - r.position.z; if x * x + z * z < .3: c.sp = 0.0
	c.speed = move_toward(c.speed, c.sp, dt * ((.5 + c.sp * .75) if c.sp > c.speed else (1.0 + c.speed * .9))); c.turn = 0.0; var w := wrapf(atan2(x, z) - r.rotation.y, -PI, PI) if c.speed > .05 else 0.0 # a heavy body takes a moment to get going, and walks through a turn
	c.veer = move_toward(c.get("veer", 0.0), clampf(w * 2.6, -turn, turn) * (1.0 + c.speed * .3), dt * turn * 3.2); if c.speed <= .05 and absf(c.veer) < .01: c.veer = 0.0; return
	c.turn = clampf(w, -1, 1); r.rotation.y += c.veer * dt; var v: float = c.speed * clampf(1.3 - absf(w) * .8, .22, 1.0); r.position += Vector3(sin(r.rotation.y), 0, cos(r.rotation.y)) * v * dt
# ---- pens, cat and wildlife
func soon(k: String) -> float: return 1.8 if many(SIRE[k]) else 1.0
func many(k: String) -> int: return stock.filter(func(q: Dictionary) -> bool: return q.kind == k).size()
func cap(k: String) -> int:
	match k:
		"hen": return S.coops * 10
		"pig": return S.huts * 6
		"sheep": return 10 - many("goat")
		"goat": return 10 - many("sheep")
		"cow", "calf": return 14 + 8 * S.built.filter(func(b: Array) -> bool: return b[0] == "shelter").size()
	return 1
const YOUNG := {cow = ["calf", 500.0], calf = ["calf", 500.0], pig = ["piglet", 60.0], hen = ["chick", .5], sheep = ["lamb", 0.0], goat = ["kid", 0.0]} # its small model, and the weight at which it has grown out of it
func young(k: String, w: float) -> bool: return YOUNG.has(k) and w < YOUNG[k][1] and (w > 0 or YOUNG[k][1] == 0) # lambs and kids count up from -1, since a shorn ewe stands at 0
func size(k: String, w: float) -> float:
	match k:
		"cow", "calf": return pow(w / 1180.0, .333)
		"pig": return pow(w / 230.0, .333)
		"sheep", "goat" when w < 0: return 1.32 + .42 * w
		"sheep": return .9 + .12 * minf(1.0, w)
		"hen": return 1.0 if w <= 0 else (.10 + .62 * w if w < .5 else .24 + .76 * w) # hens carry no weight once grown
	return 1.0
func looks(k: String, v: int, w: float) -> Array: var f: String = YOUNG[k][0] if young(k, w) else {"calf": "cow", "deer": "buck" if v else "doe"}.get(k, k); return [load("res://models/" + f + ".glb"), main.M.get(f + str(v % int(SKINS.get(f, 1))), main.M.hide)]
func grow(q: Dictionary, k: String, was: float) -> void: if young(k, was) and not young(k, q.w): q.r.callv("wear", looks(k, q.v, q.w))
func body(k: String, v: int, w := 0.0) -> Rig: var l := looks(k, v, w); return Rig.new(l[0], l[1])

func add_stock(k: String, o := {}) -> void:
	var K: Dictionary = KIND[k]; var v: int = o.get("v", rng.randi() % 2); var x := 0.0; var z := 0.0
	if K.home != "": var q: Rect2 = PEN[K.home]; x = rf(q.position.x + 2, q.end.x - 2); z = rf(16, 21) if K.home == "hen" else rf(q.position.y + 5, q.end.y - 2)
	elif K.has("wild"): x = rf(-30, 250); z = rf(380 if K.has("deep") else 270, 465)
	else: x = rf(40, 45); z = rf(6, 10)
	var lb: float = o.get("w", rf(90, 125) if k == "pig" else 0.0); if o.has("x"): x = o.x; z = o.z
	var r := body(k, v, lb); r.position = at3(x, z); r.rotation.y = rf(0, TAU); add_child(r); main.blob(r, K.k * 1.1, K.k * 2.2, .45); stock.append({kind = k, r = r, w = lb, v = v, t = rf(0, 4), go = r.position, sp = 0.0, speed = 0.0, turn = 0.0, mode = "", eat = 0, dead = 0.0})
func remove_stock(q: Dictionary) -> void: stock.erase(q); main.unblob(q.r); q.r.queue_free()
func bolt(q: Dictionary, from: Vector3) -> void: q.mode = "bolt"; q.eat = 0; q.t = rf(4, 7); var d := Vector3(q.r.position.x - from.x, 0, q.r.position.z - from.z).normalized().rotated(Vector3.UP, rf(-.5, .5)); q.go = Vector3(clampf(q.r.position.x + d.x * 80, -120, 330), 0, clampf(q.r.position.z + d.z * 80, 200, 495)); q.sp = KIND[q.kind].run
func roam(q: Dictionary, dt: float) -> void:
	var K: Dictionary = KIND[q.kind]; var r: Rig = q.r; var p := r.position
	if q.dead > 0: q.dead += dt; var f := minf(1.0, q.dead / .55); r.rotation.z = f * f * 1.5; r.position.y = h(p.x, p.z) + f * K.body * .5; return
	var far := p.distance_to(main.cam.global_position); r.visible = far < (120.0 if main.phone else 230.0); if far > 260 and K.has("wild"): return
	q.t -= dt; var foe: Vector3 = main.focus(); var d := foe.distance_to(p)
	if K.has("wild"):
		var ear: float = (75.0 if main.mode == "drive" else (58.0 if fast else (30.0 if main.stick.length() > .1 else 17.0) * lerpf(1.0, .55, main.walker.low if main.mode == "walk" else 0.0))) * K.hear
		if d < ear and q.mode != "bolt": bolt(q, foe)
		if q.mode == "bolt" and q.t < 0: q.mode = ""; q.sp = 0.0
	if q.t < 0 and q.mode != "bolt":
		q.t = rf(2, 7 if K.home != "" else 10); q.eat = 0
		var ma := {}; if young(q.kind, q.w) or PACK.has(q.kind): for o: Dictionary in stock: if o.kind == q.kind and not young(o.kind, o.w): ma = {} if o == q else o; break # young ones stay by a grown one, wolves and turkeys by their leader
		if ma and p.distance_to(ma.r.position) > 5.0 or ma and rng.randf() < .45: var gap: float = PACK.get(q.kind, .9); q.go = ma.r.position + Vector3(rf(-gap, gap), 0, rf(-gap, gap)); q.sp = K.sp * 1.4; q.t = rf(1.5, 4)
		elif ma or rng.randf() < .55: q.sp = 0.0; q.eat = 0 if K.has("pet") else 1
		else:
			q.sp = K.sp * rf(.7, 1.2)
			if K.home != "": var a_: Rect2 = PEN[K.home]; q.go = Vector3(a_.position.x + 4.5 if rng.randf() < .3 else rf(a_.position.x + 1.2, a_.end.x - 1.2), 0, rf(15.6, a_.end.y - 1) if K.home == "hen" else rf(a_.position.y + 5, a_.end.y - 1))
			elif q.kind == "cat": q.go = Vector3(rf(43, 57), 0, rf(3, 13))
			else: q.go = Vector3(clampf(p.x + rf(-26, 26), -55, 280), 0, clampf(p.z + rf(-26, 26), 340 if K.has("deep") else 225, 482))
	walk_to(q, dt, 6.0 if q.mode == "bolt" else 3.2); p = r.position
	if K.has("wild") and far < 120: for t: Vector2 in trees: var e := Vector2(p.x, p.z) - t; if e.length_squared() < .81: e = e.normalized() * .9; p.x = t.x + e.x; p.z = t.y + e.y
	if K.home != "":
		for b: Dictionary in stock: var e := Vector2(p.x - b.r.position.x, p.z - b.r.position.z); var l := e.length(); if b != q and b.kind == q.kind and l < K.r * 2 and l > .001: p.x += e.x / l * (K.r * 2 - l) * .5; p.z += e.y / l * (K.r * 2 - l) * .5
		var a_: Rect2 = PEN[K.home]; p.x = clampf(p.x, a_.position.x + .7, a_.end.x - .7); p.z = clampf(p.z, 15.2 if K.home == "hen" else a_.position.y + .7, a_.end.y - .7)
	p.y = maxf(h(p.x, p.z), -4.6); r.position = p; var peck = q.eat and q.speed < .1; r.graze = lerpf(r.graze, (1.1 + .3 * signf(sin(main.time * 9 + r.t)) if K.home == "hen" else (.35 if q.kind == "pig" else .85)) if peck else 0.0, minf(1.0, dt * (14.0 if K.home == "hen" else 2.0))); var s := size(q.kind, q.w); r.scale = Vector3.ONE * s; r.fine = far < near_() * (1.0 if K.k > .3 else .6); if far < 120: r.quad(q.speed, dt, K.k * minf(1.0, s), q.turn)
func add_muck(x: float, z: float) -> void: if S.muck.size() < 36: S.muck.append([snappedf(x, .1), snappedf(z, .1)]); draw_muck()
func draw_muck() -> void:
	for i in S.muck.size(): var m: Array = S.muck[i]; mucks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, m[0] * 7).scaled(Vector3.ONE * (.9 + fposmod(m[1] * 13, 1) * .4)), at3(m[0], m[1])))
	mucks.visible_instance_count = S.muck.size()
# ---- health: without food or water it falls to nothing in about two and a half days, and then the animal dies. Dirty pens only make it poorly. Care brings it back
func hp(q: Dictionary) -> float: return q.get("hp", 1.0)
func well(q: Dictionary) -> bool: return hp(q) >= .4
func ail(q: Dictionary, why: String, foul: bool, hr: float) -> void:
	if not q.has("grit"): q.grit = randf_range(.9, 1.4) # some hold out longer than others
	var was := hp(q); var low := .0 if why != "" and not tutor.on() else minf(was, .2); q.hp = clampf(was + hr * (-1.0 / 60 / q.grit if why != "" else (-1.0 / 160 if foul else 1.0 / 36)), low, 1.0); var n: String = needs(q).get("name", "An animal")
	if was >= .4 and q.hp < .4: say("%s is poorly%s" % [n, "" if why == "" else ". No " + why])
	elif was >= .15 and q.hp < .15: say("%s is dying. No %s" % [n, why])
	if q.hp <= 0: perish(q, n, why)
func perish(q: Dictionary, n: String, why: String) -> void:
	lost.append([n, "thirst" if why == "water" else "hunger"]); var r: Rig = q.r; main.unblob(r); cows.erase(q); stock.erase(q); bodies.append({r = r, t = 0.0, up = .5 if q.has("hunger") else KIND[q.kind].get("body", KIND[q.kind].k * .6) * .5})
	if milking == q: milking = {}
func tell() -> void: # one line for all that died in the same hour, or overnight
	if lost.is_empty(): return
	var n := lost.size(); say("%s died of %s" % [lost[0][0], lost[0][1]] if n == 1 else "%d animals died of %s" % [n, lost[0][1] if lost.all(func(l: Array) -> bool: return l[1] == lost[0][1]) else "hunger and thirst"]); lost = []; snd("thud"); save_game()
func lie(dt: float) -> void: # a body stays where it fell for a while, and is gone by morning
	for b: Dictionary in bodies.duplicate():
		b.t += dt; var f := minf(1.0, b.t / .7); b.r.rotation.z = f * f * 1.5; b.r.position.y = h(b.r.position.x, b.r.position.z) + f * b.up
		if b.t > HOUR * 4: bury(b)
func bury(b: Dictionary) -> void: bodies.erase(b); b.r.queue_free()
func poorly() -> Array: return (cows + stock).filter(func(q: Dictionary) -> bool: return not well(q))
func treat(q: Dictionary) -> void: S.inv.tonic -= 1; q.hp = 1.0; snd("chime"); say("%s will be fine" % needs(q).get("name", "It"))
func clean(k: String) -> float: var q: Rect2 = PEN[k]; return 1.0 if S.muck.filter(func(m: Array) -> bool: return q.has_point(Vector2(m[0], m[1]))).size() < 7 else .45
func tick(dt: float) -> void: # everything that happens per game hour
	var hr := dt / HOUR; garden.tick(hr); var L: Dictionary = S.lv; var pigs := many("pig") + many("boar"); var hens := many("hen"); for i in 4: if main.farm.stand[i] > 0: S.plots[i] = minf(1.0, S.plots[i] + hr / float(Farm.CROPS[S.crops[i]].hours))
	var pumps: float = 1 + S.built.filter(func(b: Array) -> bool: return b[0] == "windpump").size() + S.built.filter(func(b: Array) -> bool: return b[0] == "tank").size() * .5; L.cowwater = clampf(L.cowwater + hr * (1.6 * pumps - cows.size() * .34), 0, 100)
	for c: Dictionary in cows:
		if c.w < 1150 and c.hunger < .8 and well(c): var was: float = c.w; c.w += hr * 2.4; grow(c, "cow", was)
		if not c.stray and c.w > 850 and L.cowwater > 0 and c.hunger < .95 and well(c): c.milk = minf(1.5, c.milk + hr / 20.0)
	if S.free: # the days are long enough for it to matter
		for c: Dictionary in cows.duplicate(): if not c.stray: ail(c, "water" if L.cowwater <= 0 else ("food" if c.hunger > .95 else ""), false, hr) # out on the range they find grass and the creek
		for q: Dictionary in stock.duplicate(): var hm: String = KIND[q.kind].home; if L.has(hm + "water"): ail(q, "water" if L[hm + "water"] <= 0 else ("food" if L.get(hm + "feed", 1.0) <= 0 else ""), clean(hm) < 1.0, hr)
	if cows.size() < cap("cow") and S.hay + L.cowwater > 20: S.calf -= hr * soon("cow"); if S.calf < 0: S.calf = 60.0; var m := cows.filter(func(c: Dictionary) -> bool: return c.w > 900 and not c.stray); if m.size(): var c := add_cow({w = 95.0, h = .3, v = mini(m[0].v, 2), m = 0.0, x = m[0].r.position.x + 1.5, z = m[0].r.position.z}); say("%s had a calf. Say hello to %s" % [m[0].name, c.name]); snd("chime")
	var pig_ok: bool = L.pigfeed > 0 and L.pigwater > 0; var hen_ok: bool = L.henfeed > 0 and L.henwater > 0; var fold: int = many("sheep") + many("goat") + many("ram") + many("billy")
	for q: Dictionary in stock:
		var was: float = q.w
		if q.kind == "pig": q.w = clampf(q.w + hr * (2.1 * clean("pig") if pig_ok and well(q) else (-.5 if not pig_ok else 0.0)), minf(q.w, 70), 290)
		elif q.kind == "hen" and q.w > 0 and hen_ok: q.w = q.w + hr / 48.0 if q.w < 1.0 else 0.0
		elif q.kind in ["sheep", "goat"] and L.foldwater > 0 and well(q): q.w = minf(1.4, q.w + hr / (34.0 if q.kind == "sheep" else 18.0) * clean("fold"))
		grow(q, q.kind, was)
		if not KIND[q.kind].home in ["", "cow"] and rng.randf() < hr * (.16 if q.kind == "pig" else (.05 if KIND[q.kind].home == "fold" else .035)): add_muck(q.r.position.x, q.r.position.z)
	L.pigfeed = maxf(0, L.pigfeed - hr * (2.0 + pigs * .9 if S.free and pigs else pigs * .9)); L.pigwater = maxf(0, L.pigwater - hr * (2.0 + pigs * .8 if S.free and pigs else pigs * .8)); L.henfeed = maxf(0, L.henfeed - hr * (2.0 + hens * .35 if S.free and hens else hens * .35)); L.henwater = maxf(0, L.henwater - hr * (2.0 + hens * .3 if S.free and hens else hens * .3)); L.foldwater = maxf(0, L.foldwater - hr * fold * .5); if hen_ok: var lays := stock.filter(func(q: Dictionary) -> bool: return q.kind == "hen" and q.w <= 0 and well(q)).size(); S.eggs = minf(maxf(S.eggs, lays * 2.0), S.eggs + hr * lays / 20.0 * clean("hen") * (lay() if S.free else 1.0))
	if pig_ok and pigs > 1 and many("pig") < cap("pig"): S.litter -= hr * soon("pig")
	if S.litter < 0:
		S.litter = 96.0; var sow := nearest(stock, func(q: Dictionary) -> bool: return q.kind == "pig" and q.w > 180); var n := mini(2 + rng.randi() % 3, cap("pig") - many("pig"))
		if sow: for i in n: add_stock("pig", {w = rf(11, 14), v = sow.v, x = sow.r.position.x + rf(-.6, .6), z = sow.r.position.z + rf(-.6, .6)})
		if sow: say("%d piglets were born" % n if n > 1 else "A piglet was born"); snd("chime")
	for k: String in ["sheep", "goat"]:
		var y: String = YOUNG[k][0]; if L.foldwater <= 0 or many(SIRE[k]) < 1 or many(k) >= cap(k): continue
		var ma := nearest(stock, func(q: Dictionary) -> bool: return q.kind == k and q.w >= 0 and well(q)); if not ma: continue
		S[y] -= hr; if S[y] < 0: S[y] = 72.0; add_stock(k, {w = -1.0, v = ma.v, x = ma.r.position.x + .5, z = ma.r.position.z + .3}); say("A %s was born. It will stay by its mother" % y); snd("chime")
	if hen_ok and many("rooster") and hens < cap("hen"): S.hatch -= hr; if S.hatch < 0: S.hatch = 40.0; var hen := nearest(stock, func(q: Dictionary) -> bool: return q.kind == "hen" and q.w <= 0); add_stock("hen", {w = .15, x = hen.r.position.x + .4, z = hen.r.position.z + .2} if hen else {w = .15}); say("A chick hatched. It will follow the hens")
	if S.vat > 0: S.vat -= hr; if S.vat <= 0: S.vat = -1.0; if not S.free: say("The cheese is ready in the barn"); snd("chime")
	fuel.tick(hr)
	if S.wild > 0: S.wild -= hr; if S.wild <= 0: wildlife()
	for id: String in fills: var m: MeshInstance3D = fills[id]; m.position.y = h(m.position.x, m.position.z) + (.16 + L[id] * .0048 if id == "cowwater" else .13 + L[id] * .0026); m.visible = L[id] > 1
# ---- coyotes and hunting
func spawn_coyotes(n: int) -> void:
	for i in n: var r := body("coyote", 0); r.position = at3(239 + rf(0, 25), clampf(100 + rf(-63, 63), 45, 155)); r.scale = Vector3.ONE * 1.12; add_child(r); coyotes.append({r = r, mode = "stalk", bite = 0.0, target = cows[rng.randi() % cows.size()]})
	snd("howl")
func scare(c: Dictionary) -> void: if c.mode != "run": c.mode = "run"; S.scared += 1; snd("shout"); say("Coyote run off")
func prowl(c: Dictionary, dt: float) -> void:
	if not cows.has(c.target): c.target = cows[0]
	if S.hour > 5 and S.hour < 18: c.mode = "run"
	var r: Rig = c.r; var p := r.position; var d: float = p.distance_to(main.focus()); var dir: Vector3; var sp := 8.5
	if c.mode == "stalk" and d < (16.0 if main.mode == "drive" else 11.0): scare(c)
	if c.mode == "run":
		dir = Vector3(1, 0, .5 if p.z > 100 else -.5).normalized()
		if p.x > 414: coyotes.erase(c); r.queue_free(); return
	else:
		dir = Vector3(c.target.r.position.x - p.x, 0, c.target.r.position.z - p.z); var l := dir.length(); dir = dir.normalized(); sp = 2.6 if l > 24 else (1.3 if l > 3 else 0.0); if l < 3: c.bite += dt; if c.bite > 7: c.bite = 0.0; c.target.w = maxf(380, c.target.w - 40); say("A coyote ran 40 lb off one of your cattle"); c.target = cows[rng.randi() % cows.size()]
	p += dir * sp * dt; p.y = h(p.x, p.z); r.position = p; r.rotation.y = lerp_angle(r.rotation.y, atan2(dir.x, dir.z), minf(1, dt * 5)); r.graze = .5 if sp > 0 and sp < 2 else 0.0; r.quad(sp, dt, .5)
func noise() -> void: # horn or shout
	snd("horn" if main.mode == "drive" else "shout"); for c: Dictionary in coyotes.duplicate(): if near(c.r.position, 45 if main.mode == "drive" else 22): scare(c)
func draw_rifle() -> void:
	if main.mode != "walk" or held or ghost: return
	if not S.rifle: say("The store sells a rifle"); return
	rifle = not rifle; aim = false; snd("thud")
func shoot() -> void:
	if not rifle or reload > 0: return
	if S.inv.ammo < 1: say("Out of shells"); return
	S.inv.ammo -= 1; reload = 1.1; recoil = 1.0; snd("shot"); var o: Vector3 = main.cam.global_position; var d: Vector3 = -main.cam.global_basis.z; var q := PhysicsRayQueryParameters3D.create(o, o + d * 260, 1, [main.hero.get_rid()]); var w := get_world_3d().direct_space_state.intersect_ray(q); var bt := o.distance_to(w.position) + .4 if w else 260.0; var best := {}
	for s: Dictionary in stock:
		var K: Dictionary = KIND[s.kind]; if not K.has("wild") or s.dead > 0: continue
		var f := Vector3(sin(s.r.rotation.y), 0, cos(s.r.rotation.y))
		for z: Array in [[-.35, 1.0, 1.0], [.3, 1.0, 1.0], [1.45, 1.35, .5]]: var v: Vector3 = s.r.position + f * z[0] * K.body + Vector3(0, K.h * z[1], 0) - o; var t := v.dot(d); if t > 0 and t < bt and (v - d * t).length() < K.body * z[2]: best = s; bt = t
	for s: Dictionary in stock: if KIND[s.kind].has("wild") and s.dead == 0 and s != best and s.r.position.distance_to(o) < 150: bolt(s, o)
	for c: Dictionary in coyotes.duplicate(): if c.r.position.distance_to(o) < 130: scare(c)
	if best:
		var K: Dictionary = KIND[best.kind]
		best.dead = .001
		if S.inv.get(K.tag, 0) > 0: S.inv[K.tag] -= 1; say("Clean shot. One %s tag used" % K.name)
		else: pay(-400); say("No %s tag. The warden fined you $400" % K.name)
# ---- hauling animals and boxes
func live(c: Dictionary) -> bool: return not c.has("sell")
const CELL := [Vector2(-.40, -1.14), Vector2(.40, -1.14), Vector2(-.40, -2.06), Vector2(.40, -2.06)] # the bed holds four hogs, or four hens in place of each
const BIG := ["cow", "bull"] # these ride in the stock trailer
func slots(k: String) -> float: return 2.0 if k == "calf" else (0.0 if k in BIG else KIND[k].slots)
func seats(l: Array) -> Array: # where each animal stands in the bed, or null when there is no room beside the others and the goods
	var use := [0.0, 0.0, 0.0, 0.0]; var out := []; for i in 4: var r := Rect2(CELL[i].x - .34, CELL[i].y - .42, .68, .84); for b: RigidBody3D in W.on_truck(main.truck): var q := W.space_of(b, main.truck); if r.intersects(Rect2(q.position.x, q.position.z, q.size.x, q.size.z)): use[i] = 1.0
	for k: String in l:
		var n := slots(k); var at: Variant = null
		for i in 4:
			if at != null: break
			if n > 1.0 and i < 2 and use[i] == 0.0 and use[i + 2] == 0.0: use[i] = 1.0; use[i + 2] = 1.0; at = Vector2(CELL[i].x, -1.6)
			elif n <= 1.0 and use[i] + n <= 1.0: var j := int(use[i] * 4); at = CELL[i] + (Vector2(-.17 + .34 * (j % 2), .22 - .44 * (j / 2)) if n < 1.0 else Vector2.ZERO); use[i] += n
		out.append(at)
	return out
func aboard() -> Array: return S.cargo.filter(func(c: Dictionary) -> bool: return not c.k in BIG).map(func(c: Dictionary) -> String: return c.k)
func stalls() -> Array: # the space the animals take up, so goods are not put on top of them
	var l := aboard(); var at := seats(l); var o := []; for i in l.size(): if at[i] != null: var w := Vector2(.34, .44) if slots(l[i]) < 1.0 else (Vector2(.68, .84) if slots(l[i]) < 2.0 else Vector2(.68, 1.76)); o.append(AABB(Vector3(at[i].x - w.x / 2, .72, at[i].y - w.y / 2), Vector3(w.x, 1.3, w.y)))
	return o
func room(k: String) -> int:
	if k in BIG: return 4 - S.cargo.filter(func(c: Dictionary) -> bool: return c.k in BIG).size() if main.truck.towing == main.stocktrailer else 0
	var l := aboard(); var n := 0
	while n < 16:
		l.append(k); if seats(l)[-1] == null: return n
		n += 1
	return n
func load_animal(s: Dictionary) -> void:
	if room(s.kind) < 1: say("The pickup is full"); return
	S.cargo.append({k = s.kind, w = s.w, v = s.v, sell = 1})
	remove_stock(s)
	draw_cargo()
	snd("thud")
func draw_cargo() -> void:
	for r: Node in riders: r.queue_free()
	riders.clear(); var big := 0; var on_ := aboard(); var at := seats(on_); var i := 0; var kg: float = on_.reduce(func(t: float, k: String) -> float: return t + slots(k) * 150.0, 0.0)
	for c: Dictionary in S.cargo:
		var r := body(c.k, c.get("v", 0), c.get("w", 0.0))
		if c.k in BIG: r.scale = Vector3.ONE * .92; r.position = Vector3(.48 if big % 2 else -.48, .66, -.7 if big > 1 else .95); big += 1; main.stocktrailer.add_child(r)
		else: var p: Vector2 = at[i] if at[i] != null else Vector2(0, -1.6); i += 1; r.scale = Vector3.ONE * size(c.k, c.get("w", 0.0)); r.position = Vector3(p.x, .73, p.y); main.truck.add_child(r)
		r.quad(0, .01); riders.append(r)
	for b: RigidBody3D in W.props + main.bales: if W.bearer(b) == main.truck: kg += b.mass
	main.truck.cargo = kg; main.truck.weigh(); main.stocktrailer.cargo = big * 540.0; main.stocktrailer.weigh()
func unload() -> void:
	for c: Dictionary in S.cargo.filter(live):
		if c.k in ["cow", "calf"]:
			add_cow({w = c.w, v = int(c.v), m = .6 if c.k == "cow" else 0.0, x = 44 + rf(0, 4), z = 54.0})
			if c.k == "cow": S.did.cow = 1
			continue
		add_stock(c.k, {w = c.get("w", 0.0), v = int(c.get("v", 0))}); if c.k == "hen": S.did.hens = 1
	S.cargo = S.cargo.filter(func(c: Dictionary) -> bool: return not live(c)); draw_cargo(); say("Home safe"); snd("chime"); save_game()
# ---- trade: one catalogue, used by the market and the store counter
func at_store() -> bool: return near(Vector3(170, 0, -120), 26)
func is_open() -> bool: return S.hour >= 7.0 and S.hour < 20.0 # the store and the café; the pump and the phone never close
func shut() -> String: return "" if is_open() else "opens at 7 am"
func full() -> bool: return at_store() and is_open() # counter prices
func yard(v: Vehicle = main.truck) -> String: return "Park the %s at the store" % fuel.name_(v) if not parked(v) else ("" if is_open() else "The store " + shut()) # what keeps goods from being loaded there
func parked(v: Vehicle = main.truck) -> bool: var t: Vector3 = v.global_position; return Vector2(t.x - 170, t.z + 120).length() < 45
func market(first: bool) -> void:
	for k: String in BASE: S.was[k] = S.mul.get(k, 1.0); S.mul[k] = 1.0 if first else clampf(S.mul[k] * rf(.93, 1.09) + (1 - S.mul[k]) * .25, .6, 1.5)
	S.was.wheat = S.priceG; S.was.cattle = S.priceC
func trend(k: String) -> int: var n: float = S.priceG if k == "wheat" else (S.priceC if k == "cattle" else S.mul[k]); var o: float = S.was.get(k, n); return 1 if n > o * 1.005 else (-1 if n < o * .995 else 0)
func selling(k: String, name_: String, icon: String, note: String) -> Dictionary: var real := Wood.ITEM.has(k); var n: int = W.have(k, "town" if at_store() else "ranch") if real else int(S.inv[k]); return {verb = "Sell", name = name_, icon = icon, note = note, have = n, unit = BASE[k] * S.mul[k] * (1.0 if full() else .9), max = n, trend = trend(k), off = ("Still at the ranch" if real and at_store() and W.have(k) else "None to sell") if n < 1 else ("The store " + shut() if real and at_store() and not is_open() else ""), act = sell_inv.bind(k)}
func spend(k: String, n: int) -> void:
	if Wood.ITEM.has(k): W.spend(k, n, "town" if at_store() else "ranch")
	else: S.inv[k] -= n
func sell_inv(n: int, k: String) -> float: var u: float = BASE[k] * S.mul[k] * (1.0 if full() else .9); spend(k, n); S.mul[k] = maxf(.6, S.mul[k] * (1 - minf(.12, n * (.0004 if k == "game" else (.002 if k == "eggs" else .008))))); return n * u
func buying(id: String, name_: String, icon: String, note: String, cost: float, have: Variant, act: Callable, o := {}) -> Dictionary: var u := roundf(cost * (1.0 if o.has("flat") or full() else 1.1)); var off: String = o.get("off", ""); return {id = id, verb = "Buy", name = name_, icon = icon, note = note, have = have, unit = u, max = 1 if o.has("one") else mini(o.get("max", 99), int(S.money / u)), one = o.has("one"), trend = 0, off = off if off != "" else ("Not enough cash" if S.money < u else ""), act = repeat.bind(act, u)}
func repeat(n: int, f: Callable, u: float) -> float:
	for i in n: f.call()
	return -n * u
func add_inv(k: String, n := 1) -> void: S.inv[k] += n
func beast(k: String, name_: String, cost: float, note: String) -> Dictionary: var cattle := k in ["cow", "calf"]; var have := cows.size() if cattle else many(k); var on: int = S.cargo.filter(func(c: Dictionary) -> bool: return c.k == k and not c.has("sell")).size(); var free := maxi(0, cap(k) - have - on); var fit := room(k); return buying("buy-" + k, name_, k, note, cost, "%d/%d" % [have, cap(k)], put_aboard.bind(k), {flat = 1, max = mini(free, fit), off = ("You have one" if k == "cat" or k in SIRE.values() else "No housing left") if free < 1 else (yard() if yard() != "" else (("Hitch the stock trailer first" if k in BIG and main.truck.towing != main.stocktrailer else "No room on board") if fit < 1 else ""))})
func put_aboard(k: String) -> void: S.cargo.append({k = k, w = {"cow": rf(1150, 1300), "calf": rf(470, 540), "pig": rf(60, 80), "sheep": .6, "goat": .6}.get(k, 0.0), v = 3 if k == "cow" else rng.randi() % 2}); draw_cargo()
func sell_wheat(n: int) -> float:
	var t := 0.0; var k := float(n); while k > 0: var m := minf(500, k); t += m * S.priceG; S.priceG = maxf(4.2, S.priceG * (1 - .015 * m / 500)); k -= m
	S.grain -= n; S.sold += n; return t
func heaviest() -> Dictionary:
	var b := {}
	for c: Dictionary in cows: if not c.stray and c.w > 700 and (b.is_empty() or c.w > b.w): b = c
	return b
func sell_cow(_n: int) -> float: var c := heaviest(); var v: float = c.w * S.priceC; drop_cow(c); return v
func worth() -> float:
	var t := 0.0
	for c: Dictionary in S.cargo: if c.has("sell"): t += c.w * 1.25 if c.k == "pig" else ((60.0 if c.w < 0 else {"sheep": 150.0, "goat": 135.0}[c.k]) if c.k in ["sheep", "goat"] else {"bull": 1500.0, "boar": 260.0, "ram": 210.0, "billy": 180.0}.get(c.k, 14.0))
	return t
func sell_load(_n: int) -> float: var t := worth(); S.cargo = S.cargo.filter(func(c: Dictionary) -> bool: return not c.has("sell")); draw_cargo(); return t
func pay_note(_n: int) -> float: var n: float = S.note; S.note = 0.0; main.hud.panel = ""; return -n
const LOAN := 2000.0; const OWED := 2200.0; const DAILY := 110.0 # each loan is paid back over twenty days
func loans() -> int: return ceili(S.loan / OWED - .001)
func borrow(_n: int) -> float: S.loan += OWED; snd("chime"); return LOAN
func clear_loan(_n: int) -> float: var n: float = S.loan; S.loan = 0.0; return -n
func instalment() -> void: # every morning, until it is paid
	if S.loan <= 0: return
	var n := minf(S.loan, DAILY * loans())
	if S.money >= n: S.money -= n; S.loan = maxf(0.0, S.loan - n); say("The bank took %s for your loan. %s" % [usd(n), usd(S.loan) + " to go" if S.loan > 0 else "That was the last of it"])
	else: S.loan += 40.0; radio([[RUTH, "Your loan payment of %s didn't clear this morning. I've added forty dollars. Nobody's coming for the cows, just get it right tomorrow." % usd(n)]])
func seed_field() -> void: main.farm.sow(); S.plots = [0.0, 0.0, 0.0, 0.0]; S.crops = ["wheat", "wheat", "wheat", "wheat"]; S.rich = [0.0, 0.0, 0.0, 0.0]
func young_crop() -> float:
	var l := 1.0; for i in 4: if main.farm.stand[i] > 600: l = minf(l, S.plots[i])
	return l
func add_paint() -> void: S.cans += 6 # counted in plank pieces
func add_seed(k: String) -> void: S.seeds[k] += Farm.PLOT
func own_tool(k: String) -> void: S.own.append(k); say("It waits by the tractor. Sit in the tractor and press 3")
func in_bins() -> float: return S.grain + S.bin.corn + S.bin.sunflower
func store(k: String, n: float) -> void:
	if k == "wheat": S.grain += n
	else: S.bin[k] += n
func sell_crop(n: int, k: String) -> float: # like wheat, the price slips as you unload
	var t := 0.0; var left := float(n); while left > 0: var m := minf(500, left); t += m * BASE[k] * S.mul[k]; S.mul[k] = maxf(.55, S.mul[k] * (1 - .015 * m / 500)); left -= m
	S.bin[k] -= n; return t
func grain_card(k: String, name_: String) -> Dictionary: return {verb = "Sell", name = name_, icon = "wheat", note = "Bushels in the bins", have = int(S.bin[k]), unit = BASE[k] * S.mul[k], trend = trend(k), max = int(S.bin[k]), step = 100, off = "None in the bins" if S.bin[k] < 1 else "", act = sell_crop.bind(k)}
func seed_card(k: String, cost: float) -> Dictionary: return buying("seed-" + k, "%s seed" % k.capitalize(), "wheat", "Enough for one plot, a quarter of the field", cost, "%d%%" % roundi(S.seeds[k] / Farm.PLOT * 100), add_seed.bind(k), {max = 4})
func own_atv() -> void: dealer.own("atv")
func goods(tab: String) -> Array:
	var I: Dictionary = S.inv
	var L := W.lorry(STORE) # goods go into whichever truck is nearer to the store
	match tab:
		"Buy": return [buying("feed", "Feed sack", "feed", "Waiting outside the store" if full() else "Left by the hog pen", 18, W.have("feed"), W.pile.bind("feed", 1, PAD if full() else FEED)), buying("planks", "Planks, bundle of six", "fence", "Loaded on your %s" % fuel.name_(L), 24, "", W.sold, {max = W.space("planks", L), off = yard(L) if yard(L) != "" else ("The %s is full" % ("pickup bed" if L == main.truck else "box truck") if W.space("planks", L) < 1 else "")}), buying("hay", "Hay, eight bales", "bale", "Stacked in your barn", 72, "", stack.bind(8), {max = 4}), seed_card("wheat", 380), seed_card("corn", 640), seed_card("sunflower", 560), buying("cultivator", "Cultivator", "wheat", "Works the soil, 8.4 m wide. For the tractor", 1400, "", own_tool.bind("cultivator"), {one = 1, flat = 1, off = "Owned" if S.own.has("cultivator") else ""}), buying("drill", "Seed drill", "wheat", "Sows wheat, corn and sunflower. For the tractor", 1900, "", own_tool.bind("drill"), {one = 1, flat = 1, off = "Owned" if S.own.has("drill") else ""}), buying("seed", "Hired crew, whole field", "wheat", "Growing, %d%% ripe" % roundi(young_crop() * 100) if young_crop() < .85 else "They sow it all with wheat", 2400, "", seed_field, {one = 1, flat = 1, off = "Already growing" if young_crop() < .85 else ("Harvest first" if main.farm.done() < .03 else "")}), buying("packets", "Garden seeds, three packets", "wheat", "One packet plants one garden bed", 24, I.packets, add_inv.bind("packets", 3)), buying("ammo", "Shells, box of ten", "shells", "For the hunting rifle", 20, I.ammo, add_inv.bind("ammo", 10)), buying("rifle", "Hunting rifle", "rifle", "Bolt action with a scope", 650, "", func() -> void: S.rifle = 1; S.inv.ammo += 5, {one = 1, flat = 1, off = "Owned" if S.rifle else ""}), buying("deerTag", "Deer tag", "tag", "Good for one deer", 35, I.deerTag, add_inv.bind("deerTag"), {flat = 1}), buying("mooseTag", "Moose tag", "tag", "Good for one moose", 160, I.mooseTag, add_inv.bind("mooseTag"), {flat = 1}), buying("turkeyTag", "Turkey tag", "tag", "Good for one bird", 25, I.turkeyTag, add_inv.bind("turkeyTag"), {flat = 1})] + fuel.wares() + [buying("spreader", "Compost spreader", "compost", "Twelve loads cover a plot for a better crop. For the tractor", 1100, "", own_tool.bind("spreader"), {one = 1, flat = 1, off = "Owned" if S.own.has("spreader") else ""}), buying("compost", "Compost, six loads", "compost", "Your own pens make it for nothing", 270, int(S.inv.muck), add_inv.bind("muck", 6), {max = 4}), buying("tonic", "Animal tonic, one bottle", "can", "Puts a poorly animal right at once", 35, int(S.inv.tonic), add_inv.bind("tonic")), buying("paint", "Paint, one can", "paint", "Covers six plank pieces. Eight colours, on the brush", 38, S.cans, add_paint, {max = 12})]
		"Sell": return [{verb = "Sell", name = "Wheat", icon = "wheat", note = "Bushels in the bins", have = int(S.grain), unit = S.priceG, trend = trend("wheat"), max = int(S.grain), step = 100, off = "Bins are empty" if S.grain < 1 else "", act = sell_wheat}, selling("eggs", "Eggs", "eggs", "Each"), selling("milk", "Milk", "can", "Per can"), selling("goatmilk", "Goat milk", "can", "Per can"), selling("cheese", "Cheese", "cheese", "Per wheel. The café pays more"), selling("wool", "Wool", "wool", "Per fleece"), selling("game", "Game meat", "meat", "Per pound"), selling("veg", "Vegetables", "wheat", "Per crate, from the garden"), selling("muck", "Compost", "compost", "Per load"), selling("feed", "Surplus feed", "feed", "Per sack"), grain_card("corn", "Corn"), grain_card("sunflower", "Sunflower seed")]
		"Livestock":
			var c := heaviest(); var w := worth(); return [{verb = "Sell", name = "%s, your heaviest" % c.name if c else "Heaviest animal", icon = "cow", note = "%d lb at $%.2f a pound" % [roundi(c.w), S.priceC] if c else "Nothing over 700 lb", have = cows.size(), unit = c.w * S.priceC if c else 0.0, trend = trend("cattle"), max = 1, one = true, off = "None ready" if c.is_empty() else ("Keep at least four" if cows.size() < 5 else ""), act = sell_cow}, {verb = "Sell", name = "Animals on the pickup", icon = "pig", note = "Load hogs, sheep, goats or hens at home", have = S.cargo.filter(func(q: Dictionary) -> bool: return q.has("sell")).size(), unit = w, trend = 0, max = 1, one = true, off = "None loaded" if w == 0 else (yard() if yard() != "" else ""), act = sell_load}, beast("cow", "Dairy cow", 1600, "Two cans a milking. Needs the trailer"), beast("calf", "Calf", 950, "About 500 lb, grows on hay"), beast("hen", "Hen", 25, "About an egg a day"), beast("rooster", "Rooster", 40, "Hens hatch chicks"), beast("pig", "Weaner pig", 140, "Fatten on feed"), beast("sheep", "Ewe", 190, "A fleece every day and a half"), beast("goat", "Nanny goat", 170, "A can of goat milk a day"), beast("bull", "Bull", 2400, "Calves come sooner. Needs the trailer"), beast("boar", "Boar", 380, "Litters come sooner, even with one sow"), beast("ram", "Ram", 310, "Ewes have lambs"), beast("billy", "Billy goat", 260, "Nannies have kids"), beast("cat", "Barn cat", 60, "Keeps to the barn, mostly")]
	var l := [{verb = "Pay", name = "Pay the bank note", icon = "note", note = ("No deadline. Pay when you can" if S.free else "Due by the end of day %d" % S.due) if S.note > 0 else "Paid in full", have = "", unit = S.note, trend = 0, max = 1, one = true, off = "Settled" if S.note <= 0 else ("%s short" % usd(S.note - S.money) if S.money < S.note else ""), act = pay_note}, {verb = "Borrow", name = "Loan from the county bank", icon = "note", note = "Pays back $110 a day for 20 days" if S.loan <= 0 else "%d of 5 running, %s a day" % [loans(), usd(minf(S.loan, DAILY * loans()))], have = "", unit = LOAN, trend = 0, max = 1, one = true, off = "Five at a time" if loans() >= 5 else "", act = borrow}] + ([{verb = "Pay", name = "Pay the loan off", icon = "note", note = "No charge for paying early", have = "", unit = S.loan, trend = 0, max = 1, one = true, off = "%s short" % usd(S.loan - S.money) if S.money < S.loan else "", act = clear_loan}] if S.loan > 0 else []) + [buying("atv", "ATV", "atv", "Quick way to reach the timber. Waiting at the machine lot in town", 5200, "", own_atv, {one = 1, flat = 1, off = "Owned" if S.own.has("atv") else ""})]
	for i in BUILD.size(): var b: Array = BUILD[i]; l.append({verb = "Place", name = b[1], icon = b[0] if b[0] != "o-planter" else "wheat", note = b[3] + (". Takes %d planks" % Wood.FRAME[b[0]] if Wood.FRAME.has(b[0]) else ""), have = S.built.filter(func(q: Array) -> bool: return q[0] == b[0]).size(), unit = float(b[2]), trend = 0, max = 1, one = true, off = "Not enough cash" if S.money < b[2] else "", act = start_build.bind(i)})
	return l
func orders() -> void:
	specials()
	S.orders = S.orders.filter(func(o: Dictionary) -> bool: return o.due >= S.day)
	for k: String in ["cheese", "eggs", "milk"]: if S.orders.size() < 3 and not S.orders.any(func(o: Dictionary) -> bool: return o.k == k): var n: int = {"cheese": 1 + int(rf(0, 1 + S.rep * .4)), "eggs": 6 * (1 + rng.randi() % 2), "milk": 2 + rng.randi() % 2}[k]; S.orders.append({k = k, n = n, due = S.day + 3, pay = roundf(n * {"cheese": 165.0, "eggs": 2.6, "milk": 38.0}[k] * (1 + minf(.5, S.rep * .05)))})
func deliver(_n: int, o: Dictionary) -> float:
	W.spend("crate" if o.k == "cheese" else o.k, o.n, "town")
	S.orders.erase(o)
	S.rep += 1
	S.did.order = 1
	return o.pay
func sell_crates(_n: int, u: float) -> float: var n := W.have("crate", "town"); W.spend("crate", n, "town"); S.did.order = 1; return n * u
const WANTS := {eggs = ["Eggs", "eggs", 12], milk = ["Milk", "can", 3], goatmilk = ["Goat milk", "can", 3], crate = ["Cheese", "cheese", 2], veg = ["Veg", "wheat", 4]} # what the café may ask for: name, picture, how many it takes in a day
func specials() -> void: # two goods a day that pay 30 to 80% over the market; S.special holds [what, times the price, how many it still takes]. Own dice, so the rest of the ranch rolls as it did
	var l := WANTS.keys(); S.special = []
	for i in 2: var k: String = l.pop_at(dice.randi() % l.size()); S.special.append([k, 1.3 + .1 * (dice.randi() % 6), WANTS[k][2]])
	write_board()
func write_board() -> void: board.text = "TODAY\n" + "\n".join(S.special.map(func(q: Array) -> String: return "%s +%d%%" % [WANTS[q[0]][0], roundi(q[1] * 100 - 100)] if q[2] > 0 else "%s: full" % WANTS[q[0]][0])) + "\nOpen 7 to 8"
func boxed() -> float: return 125 * (1 + minf(.4, S.rep * .04)) # a box of cheese at the café without an order
func sell_special(n: int, q: Array, u: float) -> float:
	W.spend(q[0], n, "town"); q[2] -= n; write_board()
	if q[0] == "crate": S.did.order = 1
	return n * u
func cafe() -> Array:
	var l := []; for o: Dictionary in S.orders: var have: int = W.have("crate" if o.k == "cheese" else o.k, "town"); l.append({verb = "Deliver", name = "%d %s" % [o.n, {"cheese": "box of cheese" if o.n == 1 else "boxes of cheese", "eggs": "eggs", "milk": "cans of milk"}[o.k]], icon = {"cheese": "cheese", "eggs": "eggs", "milk": "can"}[o.k], note = "Due day %d. %d here" % [o.due, have], have = "", unit = float(o.pay), trend = 0, max = 1, one = true, off = "Not enough yet" if have < o.n else "", act = deliver.bind(o)})
	for q: Array in S.special:
		var w: Array = WANTS[q[0]]; var here := W.have(q[0], "town"); var v: float = (boxed() if q[0] == "crate" else BASE[q[0]] * S.mul[q[0]]) * q[1]
		l.append({verb = "Sell", name = w[0] + ", today's special", icon = w[1], note = "Pays %d%% extra. Takes %d more today" % [roundi(q[1] * 100 - 100), q[2]] if q[2] > 0 else "Back to the usual price tomorrow", have = here, unit = v, trend = 0, max = mini(here, int(q[2])), off = "Has enough for today" if q[2] < 1 else ("None here" if here < 1 else ""), act = sell_special.bind(q, v)})
	var u := boxed(); var n := W.have("crate", "town"); l.append({verb = "Sell", name = "Boxed cheese, no order", icon = "cheese", note = "%s a box. %d here" % [usd(u), n], have = "", unit = n * u, trend = 0, max = 1, one = true, off = "None" if n < 1 else "", act = sell_crates.bind(u)}); return l
# ---- building
func start_build(_n: int, i: int) -> float: stop_build(); ghosti = i; ghost = main.inst(BUILD[i][0]); ghost.material_override = main.M.ghost; ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ghost); ghostry = roundf(main.cyaw / (PI / 2)) * PI / 2; main.hud.panel = ""; say("Walk to choose a spot. Turn rotates it"); return 0.0
func stop_build() -> void: if ghost: ghost.queue_free(); ghost = null
func aim_ghost() -> void:
	var wide := BUILD[ghosti][0] as String in ["shelter", "grainbin", "windpump", "coop", "hoghut"]; var p: Vector3 = main.hero.global_position + Vector3(sin(main.cyaw), 0, cos(main.cyaw)) * (8.0 if wide else 4.5); p.x = snappedf(p.x, .5); p.z = snappedf(p.z, .5); p.y = h(p.x, p.z); ghost.transform = Transform3D(Basis(Vector3.UP, ghostry), p); var bb: AABB = main.mesh(BUILD[ghosti][0]).get_aabb(); var q := PhysicsShapeQueryParameters3D.new(); q.shape = main.box(Vector3(maxf(.2, bb.size.x - .3), 1.2, maxf(.2, bb.size.z - .3))); q.transform = Transform3D(Basis(Vector3.UP, ghostry), p + Vector3(0, 1.0, 0)); q.exclude = [main.hero.get_rid()]; ghostok = get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() and not Farm.F.has_point(Vector2(p.x, p.z)); main.M.ghost.albedo_color = Color(.36, .80, .74, .55) if ghostok else Color(.95, .10, .10, .55)
func place_ghost() -> void:
	var b: Array = BUILD[ghosti]; if not ghostok: say("No room there"); return
	if S.money < b[2]: say("%s costs %s" % [b[1], usd(b[2])]); return
	pay(-b[2]); var p := ghost.position; if Wood.FRAME.has(b[0]): var fr := [b[0], p.x, p.z, ghostry, 0]; S.frames.append(fr); W.work(fr); say("Marked out. Nail on %d planks" % Wood.FRAME[b[0]])
	else: S.built.append([b[0], p.x, p.z, ghostry]); construct(b[0], p.x, p.z, ghostry)
	snd("thud"); if b[0] != "fence": stop_build()
	save_game()
func construct(n: String, x: float, z: float, ry: float) -> void:
	var t := Transform3D(Basis(Vector3.UP, ry), at3(x, z))
	if n == "fence": var p: RigidBody3D = main.rbody("fence", main.box(Vector3(4.0, 1.35, .14)), Vector3(0, .72, 0), t, 60, true); p.add_to_group("fence"); return
	var m: MeshInstance3D = main.inst(n); m.transform = t; add_child(m); if W.HOUSE.has(n): main.homes.append([n, m]); W.recoat()
	for q: Array in main.L.put:
		if q[0] != n: continue
		for b: Array in q[5]: main.fixed(main.box(Vector3(b[3], b[4], b[5]) * 2.0), t * Transform3D(Basis(), Vector3(b[0], b[1], b[2])))
		break
	if n == "light": main.lampm.append(m)
	match n:
		"bunk": bunks.append(t.origin)
		"coop": S.coops = 1 + S.built.filter(func(b: Array) -> bool: return b[0] == "coop").size()
		"hoghut": S.huts = 1 + S.built.filter(func(b: Array) -> bool: return b[0] == "hoghut").size()
		"grainbin": S.bins = 3 + S.built.filter(func(b: Array) -> bool: return b[0] == "grainbin").size()
		"light": lamp(t)
		"o-planter": garden.add(t.origin, ry); main.fixed(main.box(Vector3(1.72, .34, 1.64)), t * Transform3D(Basis(), Vector3(0, .17, 0)))
func lamp(t: Transform3D) -> void:
	var l := SpotLight3D.new(); l.transform = t * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 5.36, 1.2)); l.spot_range = 17; l.spot_angle = 62; l.spot_attenuation = .8; l.light_color = Color(1, .84, .58); l.light_energy = 0.0; l.light_volumetric_fog_energy = .6; l.visible = false; add_child(l); lampsn.append(l); main.glow(l, .9, 1.7); main.beam(l, 5.2, 3.6, .10)
# ---- sky, night and storm
func weather() -> void:
	rain = GPUParticles3D.new(); rain.amount = 900 if main.phone else 2600; rain.lifetime = .7; rain.emitting = false; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(14, .5, 14); m.direction = Vector3(.18, -1, .08); m.spread = 1.5; m.initial_velocity_min = 17; m.initial_velocity_max = 22; m.gravity = Vector3(0, -9, 0); rain.process_material = m; var q := QuadMesh.new(); q.size = Vector2(.012, .55); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(.78, .84, .92, .36); s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; s.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; s.distance_fade_min_distance = 1.5; s.distance_fade_max_distance = 5.0; q.material = s; rain.draw_pass_1 = q; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rain.visibility_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40)); main.add_child(rain)
	for p: Array in main.L.put: if p[0] == "light": lamp(Transform3D(Basis(Vector3.UP, p[4]), Vector3(p[1], p[2], p[3])))
func daylight() -> void: # sun path, sky brightness and colour from the clock and the storm
	var st := clampf(S.storm / 8.0, 0, 1) * clampf((70 - S.storm) / 6.0 + .2, 0, 1); var k: float = (S.hour - 5.6) / 14.6; var el := signf(sin(k * PI)) * pow(absf(sin(k * PI)), 1.5); var day := smoothstep(-.07, .09, el); var low := 1.0 - smoothstep(.04, .62, el); var gold := 1.0 - smoothstep(.10, .85, el); night = 1.0 - smoothstep(-.12, .05, el); var az := lerpf(1.9, -1.9, k); var d := Vector3(sin(az), maxf(.10, el * .95), cos(az)).normalized() if el > -.02 else Vector3(-.4, .75, .45).normalized()
	var sun: DirectionalLight3D = main.sun; sun.look_at_from_position(d, Vector3.ZERO); sun.light_energy = lerpf(.26, lerpf(2.05, 1.75, low), day) * lerpf(1.0, lerpf(.55, .30, day), st) + flash * 2.0; main.M.pane.emission_energy_multiplier = .02 + .50 * day * lerpf(1.0, .5, st); sun.light_color = Color(.55, .68, 1.0).lerp(Color(1.0, .94, .82).lerp(Color(1.0, .80, .54), gold).lerp(Color(1.0, .60, .32), low * low * .8), day); var e: Environment = main.env; var tint := Color(.30, .42, .74).lerp(Color(1, 1, 1).lerp(Color(1.10, .92, .78), low * .55), day); var gain := lerpf(.085, .84, day) * lerpf(1.0, .50, st) + flash * .5
	if main.web: sun.light_energy *= .84
	var m := e.sky.sky_material as ShaderMaterial; m.set_shader_parameter("gain", gain); m.set_shader_parameter("low", smoothstep(.25, .95, low) * day); m.set_shader_parameter("tint", tint.lerp(Color(.40, .46, .56).lerp(Color(.72, .78, .86), day), st)); m.set_shader_parameter("stars", night * (1 - st)); m.set_shader_parameter("grey", maxf(maxf(st * .92, night * .75), .34 * (1.0 - low))); e.ambient_light_sky_contribution = day; e.ambient_light_color = Color(.36, .46, .66); m.set_shader_parameter("spin", az - atan2(-.55, .56)); e.ambient_light_energy = lerpf(.30, .95 + .35 * st + .55 * low, day) * (1.65 if main.web else 1.0); e.fog_light_color = (Color(.74, .79, .84).lerp(Color(.95, .72, .55), low * .6) .lerp(Color(.42, .56, .85), 1.0 - day) * lerpf(.05, .92, day)).lerp(Color(.42, .47, .54) * maxf(.24, day), st); e.fog_density = lerpf(.00024 + .00030 * day, .0042, st); for l: SpotLight3D in lampsn: l.visible = night > .25; l.light_energy = night * 16.0
	if main.phone: main.M.ground.set_shader_parameter("lift", .7 * day)
	for q: Array in main.rooms: q[0].set_instance_shader_parameter("room", Vector4(q[1].x, q[1].y, q[1].z, .10 + .32 * day * lerpf(1.0, .6, st))) # indoors: soft light comes from the room, not from the open sky
	main.M.window.set_shader_parameter("night", night); main.M.window.set_shader_parameter("day", (.04 + .96 * day) * lerpf(1.0, .5, st)); for lm: MeshInstance3D in main.lampm: lm.set_instance_shader_parameter("on", night)
	var mist := exp(-pow((S.hour - 6.9) / 1.3, 2.0)) + night * .22; mist = clampf(mist * (1 - st) + st * .35, 0, 1); e.fog_height = -1.5; e.fog_height_density = mist * .035; e.fog_sun_scatter = (.12 + .30 * mist * day) * (1.0 if e.volumetric_fog_enabled else .25); e.volumetric_fog_density = .0003 + .0030 * mist * lerpf(.35, 1.0, day); main.M.pines.set_shader_parameter("thick", 1.0 - exp(-e.volumetric_fog_density * 170.0) if e.volumetric_fog_enabled else 0.0); e.volumetric_fog_albedo = Color(.96, .95, .92); e.volumetric_fog_ambient_inject = .2 + .3 * mist; var glow := maxf(mist, low * .5); e.volumetric_fog_anisotropy = lerpf(.30, .65, glow); sun.light_volumetric_fog_energy = lerpf(.35, .8, glow) # by full day the mist no longer bleaches trees towards the sun
	var hz: Color = e.fog_light_color * .82; for rm: String in ["range", "pines"]: var hc: Color = hz * Color(1, 1, 1).lerp(Color(.74, .62, .58), mist * day) if rm == "pines" and e.volumetric_fog_enabled else hz; main.M[rm].set_shader_parameter("haze", Vector3(hc.r, hc.g, hc.b)); main.M[rm].set_shader_parameter("veil", mist * day * (.35 if e.volumetric_fog_enabled else .2))
	RenderingServer.global_shader_parameter_set("sunward", d.normalized() * day * lerpf(1.0, .25, st)) # where the sun is and how much of it reaches the leaves
	main.M.shaft.set_shader_parameter("sun", d); main.M.shaft.set_shader_parameter("col", Vector3(sun.light_color.r, sun.light_color.g, sun.light_color.b)); main.M.shaft.set_shader_parameter("amount", day * (1.0 - st) * smoothstep(.95, .35, d.y))
	if main.woodfog: var bk := .006 + .029 * mist; main.woodfog.material.set_shader_parameter("amount", bk); main.M.pines.set_shader_parameter("bank", bk if e.volumetric_fog_enabled else 0.0) # mornings only, a trace by day
	if main.creekfog: main.creekfog.material.set_shader_parameter("amount", mist * .16)
	if main.mistm: main.mistm.set_shader_parameter("amount", mist * (.55 if day > .3 else .35)); main.mistm.set_shader_parameter("col", Vector3(.030, .036, .050).lerp(Vector3(.66, .71, .78), day)); main.mistm.set_shader_parameter("glow", Vector3(.036, .042, .060).lerp(Vector3(.98, .80, .62), day)); main.mistm.set_shader_parameter("sun", d)
	main.M.creek.set_shader_parameter("rain", st); var me: Environment = e.duplicate(); me.tonemap_mode = Environment.TONE_MAPPER_LINEAR; me.glow_enabled = false; me.adjustment_enabled = false; me.ssao_enabled = false; me.ssil_enabled = false; me.volumetric_fog_enabled = false; main.mcam.environment = me
func _physics_process(dt: float) -> void:
	if not main.ready_ or not main.farm: return
	fast = (main.run and main.stick.length() > .3 and main.mode != "drive") or (main.mode == "ride" and main.hv > 5.0); greet(dt); wade.walk(0, dt); people(dt)
	if wade.position.distance_to(main.focus()) < 9: wade.rotation.y = lerp_angle(wade.rotation.y, atan2(main.focus().x - wade.position.x, main.focus().z - wade.position.z), dt * 3.0)
	for c: Dictionary in cows: herd(c, dt)
	for q: Dictionary in stock: roam(q, dt)
	for c: Dictionary in coyotes.duplicate(): prowl(c, dt)
	if not started: daylight_step(); return
	fuel.step(); garden.step(dt); dealer.step(dt); S.hour += dt / HOUR; if S.hour >= 24: S.hour -= 24; new_day()
	tick(dt); tell(); lie(dt); tutor.step(); reload = maxf(0, reload - dt); recoil = lerpf(recoil, 0, dt * 7); var dark: bool = S.hour > 20.4 or S.hour < 4.5
	if dark and not S.pack and (S.chapter >= 11 or S.free and S.day >= 3) and (S.chapter == 11 and on() or rng.randf() < dt * .02): S.pack = 1; spawn_coyotes(4 if S.chapter == 11 and on() else 2 + rng.randi() % 3)
	if S.front > 0 and S.hour >= S.front: S.front = 0.0; S.storm = 70.0
	if S.chapter == 11 and on() and dark and coyotes.is_empty() and S.scared < 4: spawn_coyotes(4 - S.scared)
	if S.storm > 0: S.storm = maxf(0, S.storm - dt); if rng.randf() < dt * .22 and S.storm > 5 and S.storm < 64: flash = 1.0; snd("thunder")
	damp = move_toward(damp, 1.0 if S.storm > 4 else 0.0, dt * (.12 if S.storm > 4 else .010)); RenderingServer.global_shader_parameter_set("wet", damp)
	flash = maxf(0, flash - dt * 3.5); rain.emitting = S.storm > 3 and S.storm < 68; rain.position = main.cam.global_position + Vector3(0, 8, 0); main.au.rain.volume_db = lerpf(main.au.rain.volume_db, -10.0 if rain.emitting else -70.0, dt * 2)
	if line: linet -= dt; if linet < 0: next_line()
	if held: W.carry(held, dt); main.man.hold = W.grips(held, dt); if main.mode == "walk": main.man.grip() # once Jolt knows where it goes, the hands can go along
	if ghost: aim_ghost()
	var act := action(); var pressed: bool = main.hud.pressing()
	var beat: bool = act.size() > 0 and "to milk" in act.label and not main.hud.touching # a tap sits you down to milk; A and D in turn do the work, holding E is the slow way
	if beat and pressed and holding == "": seat = act.label
	if seat != "" and (not beat or act.label != seat or absf(main.stick.y) > .3): seat = ""
	squirt -= dt
	if act and act.sec > 0 and (pressed or seat != "") and (holding == "" or holding == act.label):
		holding = act.label; if pressed: hold += dt / act.sec
		if hold >= 1.0: hold = 0.0; seat = ""; holding = "" if act.has("again") else "done"; act.act.call()
	else:
		hold = 0.0
		if not pressed: holding = ""
	show_props(dt, act); W.step(dt, act, pressed)
	if on() and finished() and S.chapter < STORY.size() - 1:
		if S.free: S.job = 0; S.chapter += 1; S.step = 0; pay(200); say("Job done. Wade paid you $200"); save_game()
		else: chapter(S.chapter + 1)
	savet -= dt; if savet < 0: savet = 20.0; save_game()
	daylight_step()
var seat := ""; var side := 0; var squirt := 0.0 # what you sit down to milk, the hand that pulled last, and how long its stream still shows
func stroke(i: int) -> void: # the other hand each time, or nothing comes
	if seat == "" or i == side: return
	side = i; squirt = .22; hold += 1.0 / 14; snd("pour")
func daylight_step() -> void: if absf(S.hour - lit) > .04 or flash > 0 or S.storm > 0: lit = S.hour; daylight()
func _process(dt: float) -> void:
	gun.visible = rifle and not aim
	gun.position = Vector3(.16, -.17, -.42 + recoil * .12)
	gun.rotation.x = recoil * .08
	if rifle and main.mode != "walk": rifle = false
	calm += dt
