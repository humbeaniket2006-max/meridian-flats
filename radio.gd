class_name Radio extends AudioStreamPlayer
## The radio in whatever you drive: three stations of our own short loops, made by src/radio.py. N turns the knob.
const STATIONS := ["Off", "Cottonwood Country", "Fence Line Fiddle", "Late Supper"]
var R: Ranch; var main: Node3D; var set_in: Vehicle = null # the machine it plays from
func _init(r: Ranch) -> void: R = r; main = r.main; volume_db = -70.0
func turn() -> void: # one press, one station
	R.S.radio = (int(R.S.radio) + 1) % STATIONS.size(); tune(); R.snd("radio"); R.say("Radio off" if R.S.radio == 0 else "Radio: %s" % STATIONS[R.S.radio])
func tune() -> void:
	if R.S.radio == 0: stop(); stream = null; return
	var s: AudioStreamOggVorbis = load("res://snd/radio%d.ogg" % R.S.radio); s.loop = true
	if stream != s: stream = s
	if not playing and is_inside_tree(): play()
func loud() -> float: # in the cab, outside the cab, or left running while you work beside it
	if R.S.radio == 0: return -70.0
	if main.mode == "drive": return -10.0 if main.view_ == 1 else -17.0
	return -22.0 - set_in.global_position.distance_to(main.focus()) * 1.6 if set_in else -70.0
func step(dt: float) -> void:
	if main.mode == "drive": set_in = main.veh; if R.S.radio > 0 and not playing: tune()
	var to := loud(); volume_db = lerpf(volume_db, to, minf(1.0, dt * 5.0)); if playing and to < -55.0 and volume_db < -54.0: stop()
