extends SceneTree
## Coste de dibujar en varios puntos de la noche 5, y botones con el pulgar puesto en la palanca.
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
func tap(i: int, p: Vector2) -> void:
	finger(i, p, true)
	await wait(0.1)
	finger(i, p, false)
	await wait(0.25)
func run() -> void:
	await wait(0.4)
	m.begin(4)
	await wait(0.3)
	var r = m.r
	var sum := [0.0, 0.0, 0.0, 0.0, 0.0]
	var worst := 0.0
	var n := 0
	var spots := []
	for o in r.rooms: spots.append([Rules.center(o.doors[0].at - o.doors[0].dir), Rules.center(o.at)])
	for c in [[1, 1], [1, 5], [7, 7], [13, 13]]: spots.append([Rules.center(Vector2i(c[0], c[1])), Rules.center(Vector2i(c[0], c[1] + 3))])
	for q in spots:
		r.c_on = false
		r.p = q[0]
		m.yaw = atan2((q[1] - q[0]).x, (q[1] - q[0]).y)
		for i in 3: await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 6: await process_frame
		var vp: RID = m.view.get_viewport_rid()
		var V := RenderingServer
		var a: float = V.viewport_get_render_info(vp, V.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, V.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		sum[0] += a
		sum[1] += V.viewport_get_render_info(vp, V.VIEWPORT_RENDER_INFO_TYPE_SHADOW, V.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		sum[2] += V.viewport_get_render_info(vp, V.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, V.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		sum[3] += (Time.get_ticks_usec() - t0) / 6000.0
		sum[4] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		worst = maxf(worst, a)
		n += 1
	print("llamadas %d (peor %d), sombra %d, triángulos %d, fotograma %.1f ms, lógica %.1f ms" % [sum[0] / n, worst, sum[1] / n, sum[2] / n, sum[3] / n, sum[4] / n])
	finger(0, Vector2(110, 290), true)
	await wait(0.1)
	await tap(1, Vector2(m.size.x - 148, 36))
	print("con el pulgar en la palanca, abre el mapa: ", m.mode == "map")
	await tap(1, Vector2(m.size.x - 80, m.size.y / 2))
	print("con el pulgar puesto, se cierra: ", m.mode == "play")
	await tap(1, Vector2(m.size.x - 148, 36))
	await tap(1, Vector2(60, 200))
	print("tocando fuera, se cierra: ", m.mode == "play")
	await tap(1, Vector2(m.size.x - 148, 36))
	m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	print("con Atrás, se cierra: ", m.mode == "play")
	await tap(1, Vector2(m.size.x - 56, 36))
	print("Pausa con el pulgar puesto: ", m.mode == "pause")
	var box = m.ui.pause.find_children("*", "CheckBox", true, false)[0]
	var was: bool = box.button_pressed
	await tap(1, box.get_global_rect().get_center())
	print("las casillas cambian una vez: ", box.button_pressed != was)
	await tap(1, box.get_global_rect().get_center())
	finger(0, Vector2(110, 290), false)
	await wait(0.2)
	m.resume()
	finger(0, Vector2(110, 290), true)
	await wait(0.1)
	print("la palanca vuelve a responder: ", m.touches.values().has("stick"))
	finger(0, Vector2(110, 290), false)
	var t0 := Time.get_ticks_usec()
	for i in 600: m.r.step(0.016, Vector2.ZERO, 0.0, true, false)
	print("reglas %.2f ms" % ((Time.get_ticks_usec() - t0) / 600000.0))
	t0 = Time.get_ticks_usec()
	for i in 200: m.world.draw(0.016, { "pitch": 0.0, "yaw": 0.0, "cut": false, "door": 0.0, "lift": 0.0, "face": 0.3, "kick": 0.0 })
	print("escena %.2f ms, calidad %d" % [(Time.get_ticks_usec() - t0) / 200000.0, m.level])
	quit()
