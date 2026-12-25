extends "res://tests/shots.gd"
func run() -> void:
	await wait(0.3)
	m.save.unlocked = 4
	m._show_nights()
	await shot("0n")
	m.begin(4)
	await wait(0.1)
	await end(m.r, "a")
	print("final malo: ", m.ui.end_title.text)
	quit()
func end(r, k: String) -> void:
	r.c_on = true
	r.count = r.need
	r.p = Rules.center(Vector2i(1, 1))
	m.yaw = PI
	m.is_touch = false
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	while m.mode == "play": await process_frame
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	for q in ([2.2, 2.9, 5.0, 6.7, 100.35] if k == "a" else [4.0]):
		while m.cut < q: await process_frame
		await shot("3%s%06.2f" % [k, q])
	while m.mode != "end": await process_frame
	await shot("3%s999" % k)
