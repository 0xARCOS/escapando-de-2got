extends SceneTree
## Dedos de verdad: linterna, palanca, mirar y pausa.
var m
func _init() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	run()
func wait(s: float) -> void: await create_timer(s).timeout
func finger(i: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = root.get_final_transform() * p
	e.pressed = on
	Input.parse_input_event(e)
func drag(i: int, p: Vector2, r: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = r
	Input.parse_input_event(e)
func tap(i: int, p: Vector2) -> void:
	finger(i, p, true)
	await wait(0.1)
	finger(i, p, false)
	await wait(0.2)
func run() -> void:
	await wait(0.5)
	await tap(0, m.ui.go.get_global_rect().get_center())
	print("entrar -> ", m.mode)
	var p0: Vector2 = m.r.p
	var y0: float = m.yaw
	finger(1, Vector2(120, 280), true)
	drag(1, Vector2(120, 120), Vector2(0, -160))
	finger(2, Vector2(560, 200), true)
	drag(2, Vector2(530, 200), Vector2(-30, 0))
	await wait(0.6)
	print("corre ", snappedf(p0.distance_to(m.r.p) / 0.6, 0.1), " m/s, palanca sigue ", m.origin.y < 270, ", gira ", m.yaw > y0 + 0.05)
	finger(1, Vector2(120, 120), false)
	finger(2, Vector2(530, 200), false)
	await wait(0.4)
	print("suelta: palanca ", m.stick, " parado ", m.r.vel.length() < 0.05)
	await tap(3, m._lamp_at())
	print("luz apagada ", not m.r.light)
	await tap(3, m._lamp_at())
	print("luz encendida ", m.r.light)
	await tap(3, Vector2(m.size.x - 148, 36))
	print("mapa ", m.mode == "map")
	await tap(3, Vector2(m.size.x - 80, m.size.y / 2))
	print("mapa cerrado ", m.mode == "play")
	var l = m.r.lockers[0]
	m.r.p = l.home
	m.yaw = atan2((l.p - l.home).x, (l.p - l.home).y)
	await wait(0.2)
	await tap(3, m._use_at())
	print("escondido ", m.r.hidden == 0)
	await tap(3, m._use_at())
	print("sale ", m.r.hidden < 0)
	var j = null
	for q in m.r.jobs: if q.kind == "fuse" and j == null: j = q
	m.r.p = j.home
	for i in 40:
		if j.got: break
		m.r.p = m.r.p.move_toward(j.p, 0.06)
		await process_frame
	print("fusible ", j.got, " ", m._job_text().replace("\n", " / "))
	await tap(3, Vector2(m.size.x - 56, 36))
	var t: float = m.r.t
	await wait(0.4)
	print("pausa -> ", m.mode, " congelado ", t == m.r.t)
	quit()
