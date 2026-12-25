class_name Rules
extends RefCounted
## Reglas del juego sin gráficos: se pueden simular sin abrir una ventana.

const N := 21
const T := 2.4
const R := 0.27
const WALK := 2.9
const GRAB := 0.85
const SIGHT := 8.5
const ALARM := 2.6
const RUN_TIME := 6.0
const REST_TIME := 5.0
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const START := Vector2i(1, 1)
const PLACES := ["Morgue", "Quirófano", "Archivo", "Lavandería", "Enfermería", "Almacén", "Cocina", "Consulta"]

## size: salas por lado. jobs: tareas en orden.
## speed: velocidad de 2got al patrullar, y persiguiendo al empezar y al final. alarms: sensores que lo llaman.
const NIGHTS := [
	{ "name": "Noche 1", "size": 2, "jobs": ["fuse", "fuse"], "speed": [1.4, 2.7, 2.8], "alarms": 0, "bodies": 0 },
	{ "name": "Noche 2", "size": 2, "jobs": ["key", "valve", "valve", "valve"], "speed": [1.5, 2.8, 3.0], "alarms": 0, "bodies": 0 },
	{ "name": "Noche 3", "size": 3, "jobs": ["fuse", "fuse", "fuse", "panel"], "speed": [1.6, 2.9, 3.1], "alarms": 9, "bodies": 0 },
	{ "name": "Noche 4", "size": 3, "jobs": ["tag", "tag", "tag", "key"], "speed": [1.7, 2.9, 3.15], "alarms": 4, "bodies": 9 },
	{ "name": "Noche 5", "size": 3, "jobs": ["key", "fuse", "fuse", "valve", "panel"], "speed": [1.8, 3.0, 3.25], "alarms": 7, "bodies": 5 },
]
## Segundos que hay que mantener la acción. Lo que no está aquí se coge al pasar.
const HOLD := { "valve": 2.2, "panel": 3.0, "tag": 1.4 }

var cfg: Dictionary
var g := PackedByteArray() ## 0 libre, 1 pared, 2 mueble en medio de una sala
var rng := RandomNumberGenerator.new()
var rooms: Array[Dictionary] = [] ## {at, name, doors, slots, locked}
var jobs: Array[Dictionary] = [] ## {kind, p, dir, room, got, prog}
var boxes: Array[Rect2] = [] ## muebles y marcos que frenan al jugador
var props: Array[Dictionary] = [] ## {kind, p, dir, room}
var lock := Vector2i(-1, -1)
var lock_room := -1
var opened := false
var note := Vector2.ZERO
var note_dir := Vector2i.ZERO
var note_got := false
var sensors: Array[Dictionary] = []
var bodies: Array[Vector2] = []

var p := Vector2.ZERO
var vel := Vector2.ZERO
var yaw := 0.0
var light := false
var breath := 1.0 ## aliento para correr
var tired := false
var lockers: Array[Dictionary] = [] ## {p, dir, home}
var hidden := -1 ## taquilla en la que estás
var by := -1 ## taquilla al alcance
var sensor := 0.0
var sensor_at := Vector2.ZERO
var count := 0
var need := 0
var target := -1 ## tarea que se puede hacer desde aquí
var t := 0.0
var over := ""
var why := ""
var events: Array[String] = []
var walked := 0.0

var c := Vector2.ZERO
var c_on := false
var c_dir := 0.0
var c_walked := 0.0
var c_moving := false
var mood := "patrol" ## patrol, search o hunt
var c_to := Vector2i.ZERO
var c_wait := 0.0
var c_left := 0.0
var c_lost := 0.0
var c_eye := 0.0
var c_knows := false ## te ha visto entrar en la taquilla
var _to := -1
var _leg := Vector2.INF ## centro de baldosa al que va: no cambia de idea a medio paso
var _way := PackedInt32Array()

var _key := -1
var _near := PackedInt32Array()
var _bump := 0.0
var _used := false

static func mid(i: int) -> float: return (i + 0.5) * T
static func center(q: Vector2i) -> Vector2: return Vector2(mid(q.x), mid(q.y))
static func tile(v: Vector2) -> Vector2i: return Vector2i(floori(v.x / T), floori(v.y / T))
static func inside(q: Vector2i) -> bool: return q.x >= 0 and q.y >= 0 and q.x < N and q.y < N

## Modo sin fin: cada planta mezcla tareas y es algo más dura que la anterior.
static func endless(floor_n: int) -> Dictionary:
	var k := minf(floor_n, 12.0)
	var mix := [["fuse", "fuse", "panel"], ["key", "valve", "valve"], ["tag", "tag", "fuse", "panel"], ["key", "valve", "fuse", "panel"]]
	return { "name": "Planta −%d" % floor_n, "size": 2 if floor_n < 3 else 3, "jobs": mix[(floor_n - 1) % 4], "speed": [1.6 + k * 0.03, 2.85 + k * 0.03, 3.0 + k * 0.04], "alarms": mini(floor_n, 9), "bodies": 3 + mini(floor_n, 6) }

func _init(config: Dictionary, seed_value: int) -> void:
	cfg = config
	rng.seed = seed_value
	need = cfg.jobs.size()
	while not _build(): pass
	p = center(START)

func wall(q: Vector2i) -> bool: return not inside(q) or g[q.y * N + q.x] == 1
func open(q: Vector2i) -> bool: return inside(q) and g[q.y * N + q.x] == 0
func _put(q: Vector2i, v: int) -> void: g[q.y * N + q.x] = v

func field(from: Vector2i) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(N * N)
	d.fill(-1)
	if not inside(from): return d
	d[from.y * N + from.x] = 0
	var q: Array[Vector2i] = [from]
	var i := 0
	while i < q.size():
		var a := q[i]
		i += 1
		for u in DIRS:
			var b := a + u
			if open(b) and d[b.y * N + b.x] < 0:
				d[b.y * N + b.x] = d[a.y * N + a.x] + 1
				q.append(b)
	return d

func sees(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.2)
	for i in range(1, n):
		if wall(tile(a.lerp(b, float(i) / n))): return false
	return true

func _mix(a: Array) -> Array:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = a[i]
		a[i] = a[j]
		a[j] = x
	return a

## Pasillos en cuadrícula y una sala de 3 × 3 en cada hueco.
func _build() -> bool:
	g.resize(N * N)
	g.fill(1)
	for a in [rooms, jobs, boxes, props, sensors, bodies, lockers]: a.clear()
	lock = Vector2i(-1, -1)
	lock_room = -1
	opened = false
	var size: int = cfg.size
	var far := 1 + 6 * size
	for k in range(0, size + 1):
		for i in range(1, far + 1):
			_put(Vector2i(1 + 6 * k, i), 0)
			_put(Vector2i(i, 1 + 6 * k), 0)
	_put(Vector2i(1, 6), 1)
	# Algunos tramos de pasillo están hundidos, para que cada planta sea distinta.
	var cuts: Array = []
	for a in range(0, size + 1):
		for b in size:
			if a > 0: cuts.append([Vector2i(1 + 6 * a, 4 + 6 * b), Vector2i(0, 1)])
			if a > 0 or b > 0: cuts.append([Vector2i(4 + 6 * b, 1 + 6 * a), Vector2i(1, 0)])
	_mix(cuts)
	for i in size * 2 - 2:
		var q: Vector2i = cuts[i][0]
		var u: Vector2i = cuts[i][1]
		for s in range(-1, 2): _put(q + u * s, 1)
		if field(START)[far * N + far] < 0 or not _whole():
			for s in range(-1, 2): _put(q + u * s, 0)
	var names := _mix(PLACES.duplicate())
	names.append("Capilla")
	for y in size:
		for x in size: rooms.append({ "at": Vector2i(4 + 6 * x, 4 + 6 * y), "name": names[rooms.size()], "doors": [], "slots": [], "locked": false })
	if cfg.jobs.has("key") and cfg.jobs.has("valve"):
		lock_room = 1 + rng.randi() % (rooms.size() - 1)
		rooms[lock_room].name = "Calderas"
		rooms[lock_room].locked = true
	for i in rooms.size():
		var o: Dictionary = rooms[i]
		for a in range(-1, 2):
			for b in range(-1, 2): _put(o.at + Vector2i(a, b), 0)
		var sides: Array = []
		for u in DIRS:
			for s in range(-1, 2):
				if open(o.at + u * 3 + Vector2i(u.y, u.x) * s): sides.append([u, s])
		_mix(sides)
		var used: Array = []
		for q in sides:
			if used.size() == (1 if o.locked else 2): break
			if used.has(q[0]): continue
			used.append(q[0])
			var d: Vector2i = o.at + q[0] * 2 + Vector2i(q[0].y, q[0].x) * q[1]
			o.doors.append({ "at": d, "dir": q[0] })
			_put(d, 0)
		if used.is_empty(): return false
		# Huecos junto a la pared: uno por baldosa, nunca delante de una puerta.
		for a in range(-1, 2):
			for b in range(-1, 2):
				if a == 0 and b == 0: continue
				var q: Vector2i = o.at + Vector2i(a, b)
				var near_door := false
				for d in o.doors: near_door = near_door or (d.at - q).length_squared() == 1
				if near_door: continue
				var us: Array = []
				for u in DIRS:
					if wall(q + u): us.append(u)
				if not us.is_empty(): o.slots.append({ "q": q, "dir": us[rng.randi() % us.size()] })
		_mix(o.slots)
	if not _whole(): return false
	for o in rooms:
		if not o.slots.is_empty(): _locker(o.slots.pop_front())
	_place()
	for o in rooms:
		_put(o.at, 2)
		props.append({ "kind": "island", "p": center(o.at), "dir": Vector2i(1, 0) if rng.randf() < 0.5 else Vector2i(0, 1), "room": o.name })
		var s := Vector2(1.7, 0.9) if props.back().dir.x else Vector2(0.9, 1.7)
		boxes.append(Rect2(center(o.at) - s / 2, s))
		for q in o.slots:
			if rng.randf() < 0.2: continue
			var u := Vector2(q.dir)
			var at := center(q.q) + u * 0.8
			props.append({ "kind": "side", "p": at, "dir": q.dir, "room": o.name })
			_solid_at(at, u, 1.9, 0.8)
		for d in o.doors:
			var u := Vector2(d.dir)
			var v := Vector2(u.y, u.x)
			for k in [-1.0, 1.0]: _solid_at(center(d.at) + v * k * (T / 2 - 0.15), u, 0.3, T)
	if lock_room >= 0:
		lock = rooms[lock_room].doors[0].at
		_put(lock, 1)
		var d := field(START)
		for j in jobs:
			if j.room != lock_room and d[tile(j.home).y * N + tile(j.home).x] < 0: return false
	return true

func _locker(s: Dictionary) -> void:
	var u := Vector2(s.dir)
	lockers.append({ "p": center(s.q) + u * 0.88, "dir": s.dir, "home": center(s.q) })
	_solid_at(lockers.back().p, u, 0.8, 0.64)

## Una caja pegada a la pared: ancho a lo largo de ella y fondo hacia la sala.
func _solid_at(at: Vector2, u: Vector2, wide: float, deep: float) -> void:
	var s := Vector2(deep, wide) if absf(u.x) > 0.5 else Vector2(wide, deep)
	boxes.append(Rect2(at - s / 2, s))

func _whole() -> bool:
	var d := field(START)
	for i in N * N:
		if g[i] == 0 and d[i] < 0: return false
	return true

func _place() -> void:
	var order: Array = range(rooms.size())
	_mix(order)
	# La primera sala, junto al ascensor, se deja para el final.
	if rooms.size() > 1:
		order.erase(0)
		order.append(0)
	if lock_room >= 0:
		order.erase(lock_room)
	var i := 0
	var in_lock := false
	for kind in cfg.jobs:
		var k: int
		if lock_room >= 0 and kind == "valve" and not in_lock:
			k = lock_room
			in_lock = true
		else:
			k = order[i % order.size()]
			i += 1
		while rooms[k].slots.is_empty(): k = order[(i + rng.randi()) % order.size()]
		var s: Dictionary = rooms[k].slots.pop_back()
		var u := Vector2(s.dir)
		var at := center(s.q) + u * (0.78 if kind == "tag" else 0.95)
		jobs.append({ "kind": kind, "p": at, "dir": s.dir, "home": center(s.q), "room": k, "got": false, "prog": 0.0 })
		if kind == "tag": bodies.append(at)
		elif kind != "valve" and kind != "panel": _solid_at(at, u, 0.5, 0.5)
	var k: int = order[i % order.size()]
	while rooms[k].slots.is_empty(): k = order[rng.randi() % order.size()]
	var n: Dictionary = rooms[k].slots.pop_back()
	note = center(n.q) + Vector2(n.dir) * 0.95
	note_dir = n.dir
	_solid_at(note, Vector2(n.dir), 0.6, 0.5)
	# Sensores y cuerpos: lejos del ascensor.
	var d := field(START)
	var free: Array = []
	for y in range(1, N):
		for x in range(1, N):
			var q := Vector2i(x, y)
			if open(q) and x > 1 and d[y * N + x] > 4 and (x % 6 == 1 or y % 6 == 1): free.append(q)
	_mix(free)
	for a in cfg.alarms: sensors.append({ "p": center(free.pop_back()), "ready": 0.0 })
	for a in 2 + cfg.size:
		var q: Vector2i = free.pop_back()
		for u in DIRS:
			if wall(q + u):
				_locker({ "q": q, "dir": u })
				break
	while bodies.size() < cfg.bodies and not free.is_empty():
		var q: Vector2i = free.pop_back()
		for u in DIRS:
			if wall(q + u):
				bodies.append(center(q) + Vector2(u) * 0.78)
				break

func solid(v: Vector2) -> bool:
	var q := tile(v)
	if q.y <= 0: return q.x != 1 or q.y < 0 or count < need
	return wall(q)

## Saca el círculo del jugador de paredes y muebles: así se resbala en vez de engancharse.
func _slide(v: Vector2) -> Vector2:
	for pass_n in 3:
		var q := tile(v)
		for y in range(q.y - 1, q.y + 2):
			for x in range(q.x - 1, q.x + 2):
				if solid(center(Vector2i(x, y))): v = _push(v, Rect2(x * T, y * T, T, T))
		for b in boxes:
			if absf(b.position.x - v.x) < 3.0 and absf(b.position.y - v.y) < 3.0: v = _push(v, b)
		for b in bodies:
			var d := v - b
			if d.length() < 0.5: v = b + (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * 0.5
	return v

func _push(v: Vector2, b: Rect2) -> Vector2:
	var k := v.clamp(b.position, b.end)
	var d := v - k
	var l := d.length()
	if l >= R: return v
	if l > 0.0001: return k + d / l * R
	var e := [v.x - b.position.x, b.end.x - v.x, v.y - b.position.y, b.end.y - v.y]
	match e.find(e.min()):
		0: v.x = b.position.x - R
		1: v.x = b.end.x + R
		2: v.y = b.position.y - R
		3: v.y = b.end.y + R
	return v

var dist: float:
	get: return c.distance_to(p) if c_on else 99.0

func near() -> PackedInt32Array:
	var q := tile(p)
	var k := q.y * N + q.x + (N * N if opened else 0)
	if k != _key:
		_key = k
		_near = field(q)
	return _near

## Qué falta, en orden: {kind, done, all, rooms}.
func goal() -> Dictionary:
	for kind in ["key", "fuse", "tag", "valve", "panel"]:
		var o := { "kind": kind, "done": 0, "all": 0, "rooms": [] }
		for j in jobs:
			if j.kind != kind: continue
			o.all += 1
			if j.got: o.done += 1
			else: o.rooms.append(rooms[j.room].name)
		if o.done < o.all: return o
	return { "kind": "lift", "done": 0, "all": 0, "rooms": [] }

func can(j: Dictionary) -> bool:
	if j.got: return false
	if j.kind == "panel":
		for q in jobs:
			if q.kind == "fuse" and not q.got: return false
	return true

func _wake() -> void:
	var d := near()
	var best := -1.0
	for y in range(1, N):
		for x in range(1, N):
			var k := d[y * N + x]
			if k < 6 or k > 14 or not open(Vector2i(x, y)): continue
			var s := rng.randf() + (0.0 if sees(p, Vector2(mid(x), mid(y))) else 5.0)
			if s > best:
				best = s
				c = Vector2(mid(x), mid(y))
	c_on = true
	c_dir = atan2(p.x - c.x, p.y - c.y)
	_search(p, 8.0)

func _die(reason: String) -> void:
	over = "dead"
	why = reason
	events.append("dead")

func _finish(j: Dictionary) -> void:
	j.got = true
	count += 1
	events.append(j.kind)
	if not c_on:
		_wake()
		events.append("wake")
	elif j.kind == "valve": _noise(j.p, 13.0)
	elif j.kind == "panel": _noise(j.p, 99.0)
	if count == need: events.append("ready")

## move: x = lateral, y = avance; 1 es andar y más de 1, correr. use: botón de acción pulsado.
func step(dt: float, move: Vector2, new_yaw: float, want_light: bool, use := false) -> void:
	if over != "": return
	t += dt
	yaw = new_yaw
	if want_light != light:
		light = want_light
		events.append("on" if light else "off")
	var press := use and not _used
	_used = use
	if hidden >= 0:
		move = Vector2.ZERO
		vel = Vector2.ZERO
		breath = minf(1.0, breath + dt / REST_TIME)
		if press:
			p = lockers[hidden].home
			hidden = -1
			press = false
			events.append("leave")
	var run := move.length() > 1.05 and not tired and vel.length() > 0.5
	breath = clampf(breath + dt * (-1.0 / RUN_TIME if run else 1.0 / REST_TIME), 0.0, 1.0)
	if breath <= 0.0 and not tired:
		tired = true
		events.append("tired")
	if breath > 0.35: tired = false
	if tired: move = move.limit_length(1.0)
	var m := move.limit_length(1.3) * WALK
	vel = vel.lerp(Vector2(sin(yaw) * m.y - cos(yaw) * m.x, cos(yaw) * m.y + sin(yaw) * m.x), 1.0 - exp(-dt * 13.0))
	if vel.length() > 0.03:
		var old := p
		p = _slide(p + vel * dt)
		var got := p.distance_to(old)
		_bump -= dt
		if m != Vector2.ZERO and got < vel.length() * dt * 0.3 and _bump < 0.0 and vel.length() > 1.5:
			_bump = 0.8
			events.append("bump")
		walked += got
		if walked > 1.05:
			walked = 0.0
			events.append("step")
			if run: _noise(p, 6.5)
	if hidden < 0: _work(dt, use, press)
	_alarms(dt)
	if not c_on and t > 40.0:
		_wake()
		events.append("wake")
	_creature(dt)
	if over == "" and count == need and tile(p).y == 0:
		over = "won"
		events.append("won")

func _work(dt: float, use: bool, press: bool) -> void:
	target = -1
	var f := Vector2(sin(yaw), cos(yaw))
	for i in jobs.size():
		var j := jobs[i]
		if j.got: continue
		var d: Vector2 = j.p - p
		if d.length() > 1.45 or not sees(p, p.lerp(j.p, 0.9)): continue
		if not HOLD.has(j.kind):
			if d.length() < 1.05: _finish(j)
			continue
		if d.normalized().dot(f) < 0.45: continue
		target = i
	for i in jobs.size():
		var j := jobs[i]
		if i == target and use and can(j):
			if j.prog == 0.0: events.append("use")
			j.prog += dt / HOLD[j.kind]
			if j.prog >= 1.0: _finish(j)
		elif not j.got: j.prog = maxf(0.0, j.prog - dt * 0.5)
	by = -1
	if target < 0:
		for i in lockers.size():
			var d: Vector2 = lockers[i].p - p
			if d.length() < 1.25 and d.normalized().dot(f) > 0.4: by = i
		if by >= 0 and press:
			hidden = by
			by = -1
			vel = Vector2.ZERO
			c_knows = c_on and mood == "hunt" and c_lost < 0.7
			events.append("hide")
	if lock_room >= 0 and not opened and p.distance_to(center(lock)) < T * 0.5 + 0.7:
		if has_key():
			opened = true
			_put(lock, 0)
			events.append("unlock")
	if not note_got and note.distance_to(p) < 1.05:
		note_got = true
		events.append("note")

func has_key() -> bool:
	for j in jobs:
		if j.kind == "key": return j.got
	return true

func _alarms(dt: float) -> void:
	if sensor > 0.0: sensor -= dt
	for s in sensors:
		if t > s.ready and s.p.distance_to(p) < 0.8 and hidden < 0:
			s.ready = t + 9.0
			sensor = ALARM
			sensor_at = s.p
			events.append("alarm")
			_noise(s.p, 99.0)

## Un ruido: si lo oye, va a mirar.
func _noise(at: Vector2, far: float) -> void:
	if c_on and mood != "hunt" and c.distance_to(at) < far:
		if mood == "patrol": events.append("heard")
		_search(at, 7.0)

func _search(at: Vector2, time: float) -> void:
	mood = "search"
	c_to = tile(at)
	c_left = time
	c_wait = 0.0

func spots() -> bool:
	if hidden >= 0: return false
	var d := p - c
	var l := d.length()
	if l > SIGHT or not sees(c, p): return false
	return l < 1.7 or d.normalized().dot(Vector2(sin(c_dir), cos(c_dir))) > 0.35

func _creature(dt: float) -> void:
	c_moving = false
	if not c_on: return
	var eye := spots()
	c_eye = clampf(c_eye + dt * ((2.2 - dist * 0.17) if eye else -0.8), 0.0, 1.0)
	if mood == "hunt":
		c_lost = 0.0 if eye else c_lost + dt
		if c_knows: c_to = tile(lockers[hidden].home) if hidden >= 0 else tile(p)
		elif c_lost < 1.0 and hidden < 0: c_to = tile(p)
		elif tile(c) == c_to:
			_search(c, 9.0)
			events.append("lost")
		if c_knows and hidden < 0: c_knows = false
	elif c_eye >= 1.0:
		mood = "hunt"
		c_lost = 0.0
		events.append("spot")
	var v: float = cfg.speed[0]
	if mood == "hunt": v = lerpf(cfg.speed[1], cfg.speed[2], float(count - 1) / maxi(1, need - 1))
	elif mood == "search": v = cfg.speed[0] * 1.35
	if mood == "search":
		c_left -= dt
		if c_left < 0.0 and tile(c) == c_to: mood = "patrol"
	if mood == "hunt" and hidden < 0 and eye and dist < 2.6:
		_leg = Vector2.INF
		_go(p, v * dt)
	elif _leg != Vector2.INF and c.distance_to(_leg) > 0.02: _go(_leg, v * dt)
	elif tile(c) == c_to and c.distance_to(center(c_to)) < 0.05:
		c_wait -= dt
		c_dir += dt * 1.4 * sin(t * 1.7)
		if c_wait < 0.0:
			c_wait = rng.randf_range(0.6, 1.8)
			c_to = _next()
	else:
		var q := tile(c)
		var k := c_to.y * N + c_to.x + (N * N if opened else 0)
		if k != _to:
			_to = k
			_way = field(c_to)
		var b := _way[q.y * N + q.x]
		var to := center(q)
		if b < 0: b = 999
		if q != c_to:
			var hit := false
			for u in DIRS:
				var w := q + u
				if not inside(w): continue
				var h := _way[w.y * N + w.x]
				if h >= 0 and h < b:
					b = h
					to = center(w)
					hit = true
			if not hit: c_to = q
		_leg = to
		_go(to, v * dt)
	var caught := hidden < 0 and dist < GRAB and sees(c, p)
	if hidden >= 0 and c_knows and c.distance_to(lockers[hidden].home) < 0.4: caught = true
	if caught: _die("locker" if hidden >= 0 else "hunt")

func _go(to: Vector2, s: float) -> void:
	var e := to - c
	if e.length() < 0.001: return
	c_dir = lerp_angle(c_dir, atan2(e.x, e.y), 0.18)
	var was := c
	c = c.move_toward(to, s)
	c_walked += was.distance_to(c)
	c_moving = true

## Siguiente sitio al que ir: cerca si busca, por tu zona si patrulla.
func _next() -> Vector2i:
	var d := field(tile(c)) if mood == "search" else near()
	var lo := 1 if mood == "search" else 3
	var hi := 4 if mood == "search" else 11
	var o: Array[Vector2i] = []
	for y in range(1, N):
		for x in range(1, N):
			var k := d[y * N + x]
			if k >= lo and k <= hi and open(Vector2i(x, y)): o.append(Vector2i(x, y))
	return o[rng.randi() % o.size()] if not o.is_empty() else tile(c)
