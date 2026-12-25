extends SceneTree
## Vídeo vertical grabado del propio juego.
## godot -s tests/reel.gd --write-movie salida.avi --fixed-fps 30 --resolution 1080x1920
var m
var t := 0.0
var scene := ""
var head: Label
var sub: Label
var layer: CanvasLayer
var black: ColorRect
var slats: Array[ColorRect] = []
var crawl := -1
var done := {}
var run_a := Vector2.ZERO
var run_b := Vector2.ZERO
var job := {}
var box := {}
var side := Vector2.ZERO

func _init() -> void:
	seed(7)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	process_frame.connect(tick)

func label(size: int, y: float, h: float, color: Color) -> Label:
	var l: Label = m._label("", size, m.bold, color)
	l.position = Vector2(50, y)
	l.size = Vector2(744, h)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 22)
	l.add_theme_constant_override("line_spacing", -6)
	layer.add_child(l)
	return l

func setup() -> void:
	m.save.caps = false
	m.begin(1)
	m.mode = "reel"
	m.ui.hud.modulate.a = 0.0
	m.world.cam.fov = 68
	m.world.bright = 2.1
	for b in m.world.body_nodes: b.position.y = -50
	layer = CanvasLayer.new()
	layer.layer = 20
	root.add_child(layer)
	for i in 18:
		var q := ColorRect.new()
		q.color = Color(0.01, 0.015, 0.02)
		q.size = Vector2(844, 40)
		q.position = Vector2(0, i * 88 - 8)
		q.visible = false
		slats.append(q)
		layer.add_child(q)
	black = ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(844, 1600)
	black.visible = false
	layer.add_child(black)
	head = label(88, 215, 330, Color("f4ead2"))
	sub = label(54, 860, 200, Color("f4ead2"))
	var r = m.r
	# El pasillo recto más largo, para la carrera.
	var best := 0
	for a in [1, 7, 13, 19]:
		for turn in 2:
			var start := -1
			for i in 22:
				var q := Vector2i(a, i) if turn == 0 else Vector2i(i, a)
				if not r.wall(q) and (q != Vector2i(1, 0)):
					if start < 0: start = i
				elif start >= 0:
					if i - start > best:
						best = i - start
						run_a = Rules.center(Vector2i(a, start) if turn == 0 else Vector2i(start, a))
						run_b = Rules.center(Vector2i(a, i - 1) if turn == 0 else Vector2i(i - 1, a))
					start = -1
	for q in r.jobs: if q.kind == "valve": job = q
	box = r.lockers[0]
	side = Vector2(-box.dir.y, box.dir.x)
	print("carrera ", best, " taquilla ", box, " de ", r.lockers.size())

func go(id: String) -> bool:
	if scene == id: return false
	scene = id
	crawl = -1
	return true

func once(id: String) -> bool:
	if done.has(id): return false
	done[id] = true
	return true

func face(d: Vector2) -> float: return atan2(d.x, d.y)

## Mueve a 2got y hace sonar sus pasos.
func put(p: Vector2) -> void:
	var r = m.r
	var d: Vector2 = p - r.c
	if d.length() > 0.001 and d.length() < 1.0:
		r.c_walked += d.length()
		r.c_dir = face(d)
	r.c = p
	r.c_on = true
	r.dist = r.p.distance_to(p)
	var c := floori(r.c_walked / 0.9)
	if c != crawl:
		crawl = c
		m.snd.play_at("bones", World.at(r.c, 1.6), 6.0, randf_range(0.85, 1.15))

func steps(speed: float) -> void:
	m.world.bob += speed / 30.0 * 0.95
	if int(t * speed / 1.5) != int((t - 0.034) * speed / 1.5): m.snd.play("step%d" % (randi() % 3), 1.0)

func tick() -> void:
	if head == null:
		setup()
		return
	t += root.get_process_delta_time()
	var r = m.r
	r.light = true
	r.sensor = 0.0
	r.t += 1.0 / 30.0
	m.pitch = 0.0
	m.lean = 0.0
	var danger := 0.0
	var hunted := false
	var D: Vector2 = (run_b - run_a).normalized()
	if t < 3.2:
		if go("a"):
			r.p = run_a + D * 1.0
			r.c = r.p + D * 8.0
			head.text = "Se llama 2got\ny te ha oído"
			m.snd.play("wake", -2.0)
		m.yaw = face(D) + sin(t * 1.3) * 0.02
		put(r.p + D * lerpf(8.0, 3.0, t / 3.2))
		danger = lerpf(0.2, 0.7, t / 3.2)
	elif t < 7.6:
		var u := t - 3.2
		if go("b"):
			head.text = "Corre"
			m.snd.play("wail", 2.0, 1.1)
		hunted = true
		danger = 0.75
		r.p = run_a + D * (2.6 + minf(u * 3.9, (run_b - run_a).length() - 3.4))
		steps(4.4)
		# Mira atrás un momento sin dejar de correr.
		var back := smoothstep(1.3, 1.65, u) - smoothstep(2.8, 3.15, u)
		m.yaw = face(D) + back * PI * 0.97 + sin(t * 5.0) * 0.02
		m.lean = back * 0.06
		put(r.p - D * lerpf(4.0, 2.3, clampf((u - 1.3) / 1.6, 0.0, 1.0)))
		if u > 1.5: head.text = "No mires atrás"
	elif t < 9.6:
		var u := t - 7.6
		if go("c"):
			head.text = "Rápido,\nescóndete"
			r.c_on = false
		hunted = true
		danger = 0.5
		r.p = (box.home - Vector2(box.dir) * lerpf(2.2, 0.0, minf(1.0, u * 0.8))) + side * lerpf(0.9, 0.0, minf(1.0, u * 0.8))
		m.yaw = face(box.p - r.p)
		steps(3.6)
		if u > 1.75 and once("locker"): m.snd.play("locker", 4.0)
	elif t < 14.6:
		var u := t - 9.6
		if go("d"):
			head.text = "No hagas ruido"
			for q in slats: q.visible = true
			r.hidden = r.lockers.find(box)
			r.p = box.home
			r.c = box.home - Vector2(box.dir) * 0.6 - side * 2.6
		m.yaw = face(-Vector2(box.dir)) + sin(t) * 0.02
		# Pasa, se para delante, mira y se va.
		var x := lerpf(-2.6, 0.0, clampf(u / 1.9, 0.0, 1.0)) + lerpf(0.0, 2.8, clampf((u - 3.4) / 1.6, 0.0, 1.0))
		put(box.home - Vector2(box.dir) * 0.6 + side * x)
		if u > 1.9 and u < 3.4: r.c_dir = lerp_angle(face(side), face(Vector2(box.dir)), smoothstep(1.9, 2.4, u))
		danger = 0.75
	elif t < 18.0:
		var u := t - 14.6
		if go("e"):
			head.text = "Cada noche,\nuna misión"
			for q in slats: q.visible = false
			r.hidden = -1
			r.c_on = false
			m.snd.play("valve", 4.0)
		r.p = job.home - (job.p - job.home).normalized() * lerpf(1.3, 0.7, minf(1.0, u / 2.6))
		m.world.bright = 1.3
		m.yaw = face(job.p - r.p)
		m.pitch = -0.14
		job.prog = minf(1.0, u / 2.6)
		if u > 2.6 and once("steam"):
			job.got = true
			m.snd.play("steam", 2.0)
	elif t < 21.4:
		var u := t - 18.0
		m.world.bright = 2.1
		if go("f"):
			head.text = "Y un ascensor\npara salir"
			m.snd.play("ding", 6.0)
			r.count = r.need
			r.c_on = false
		m.door = 1.0
		m.lift = 0.55
		r.p = Vector2(Rules.mid(1), lerpf(Rules.mid(5), Rules.mid(1) + 0.4, minf(1.0, u / 3.0)))
		m.yaw = PI
		steps(3.0)
		danger = 0.2
		if u > 1.6: head.text = "Tranquilo.\nYa has escapado"
	elif t < 22.0:
		if go("g"):
			head.text = ""
			r.c = r.p + Vector2(0, 1.2)
			r.c_on = true
			r.c_dir = PI
		m.yaw = PI * (1.0 - smoothstep(21.4, 21.85, t))
		danger = 1.0
	elif t < 23.2:
		if go("h"):
			m.yaw = 0.0
			m.snd.play("scream", 5.0)
			m.mode = "dead"
			m.cut = 0.0
			m.beat = -1
	else:
		if go("i"):
			black.visible = true
			m.mode = "off"
			m.world.glare = 1.0
			m.snd.stop()
			m.snd.play("slam", 2.0)
			head.add_theme_font_size_override("font_size", 124)
			head.add_theme_color_override("font_color", Color("d12c21"))
			head.position.y = 420
			head.text = "Escapando\nde 2got"
			sub.position.y = 770
			sub.text = "Juego de terror\npara móvil y navegador"
		if t > 26.4: quit()
	m.danger = danger * 0.7
	if m.mode == "reel":
		m.snd.tick(1.0 / 30.0, danger, World.at(r.c, 1.6), r.c_on, World.at(job.p, 1.0), scene == "e", hunted)
