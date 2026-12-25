class_name Sound
extends Node
## Sonidos sueltos y bucles. Lo que está en el edificio suena desde su sitio.

var lib := {}
var flat: Array[AudioStreamPlayer] = []
var spots: Array[AudioStreamPlayer3D] = []
var loops := {}
var breath: AudioStreamPlayer3D
var hum: AudioStreamPlayer3D
var _heart := 0.0
var _i := 0
var _j := 0

func setup(world: Node3D) -> void:
	for n in ["on", "off", "empty", "step0", "step1", "step2", "bump", "fuse", "note", "wake", "warn", "surge", "sensor", "door", "ding", "slam", "heart", "drone", "hum", "scream", "breath", "bones", "ambience", "wail", "locker", "valve", "steam", "unlock", "alarm", "panel", "key", "chase"]:
		var p := "res://assets/snd/%s.wav" % n
		if ResourceLoader.exists(p): lib[n] = load(p)
	for i in 8:
		var a := AudioStreamPlayer.new()
		add_child(a)
		flat.append(a)
	for i in 5:
		var a := AudioStreamPlayer3D.new()
		a.unit_size = 4.0
		a.max_distance = 26.0
		world.add_child(a)
		spots.append(a)
	for n in ["drone", "ambience", "chase"]:
		if not lib.has(n): continue
		var a := AudioStreamPlayer.new()
		a.stream = _loop(lib[n])
		a.volume_db = -60
		add_child(a)
		loops[n] = a
	hum = _spot_loop(world, "hum", 1.3, 9.0)
	breath = _spot_loop(world, "breath", 1.6, 8.0)

func _loop(s: AudioStreamWAV) -> AudioStreamWAV:
	var c: AudioStreamWAV = s.duplicate()
	c.loop_mode = AudioStreamWAV.LOOP_FORWARD
	c.loop_end = int(c.get_length() * c.mix_rate)
	return c

func _spot_loop(world: Node3D, n: String, unit: float, far: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	if lib.has(n): a.stream = _loop(lib[n])
	a.unit_size = unit
	a.max_distance = far
	world.add_child(a)
	return a

func start() -> void:
	for a in loops.values():
		if not a.playing: a.play()
	for a in [hum, breath]:
		if a.stream and not a.playing: a.play()

func stop() -> void:
	for a in loops.values(): a.volume_db = -60
	hum.stop()
	breath.stop()

func play(n: String, db := 0.0, pitch := 1.0) -> void:
	if not lib.has(n): return
	_i = (_i + 1) % flat.size()
	flat[_i].stream = lib[n]
	flat[_i].volume_db = db
	flat[_i].pitch_scale = pitch
	flat[_i].play()

func play_at(n: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not lib.has(n): return
	_j = (_j + 1) % spots.size()
	spots[_j].stream = lib[n]
	spots[_j].position = at
	spots[_j].volume_db = db
	spots[_j].pitch_scale = pitch
	spots[_j].play()

## danger: 0 lejos, 1 encima.
func tick(dt: float, danger: float, monster: Vector3, awake: bool, fuse: Vector3, has_fuse: bool, hunted := false) -> void:
	if loops.has("drone"): loops.drone.volume_db = lerpf(-17.0, -6.0, danger)
	if loops.has("ambience"): loops.ambience.volume_db = -13.0
	if loops.has("chase"): loops.chase.volume_db = move_toward(loops.chase.volume_db, -5.0 if hunted else -60.0, dt * (160.0 if hunted else 26.0))
	breath.position = monster
	breath.volume_db = 0.0 if awake else -80.0
	hum.position = fuse
	hum.volume_db = -8.0 if has_fuse else -80.0
	_heart -= dt
	if danger > 0.12 and _heart < 0.0:
		_heart = 1.05 - 0.55 * danger
		play("heart", lerpf(-14.0, -1.0, danger))
