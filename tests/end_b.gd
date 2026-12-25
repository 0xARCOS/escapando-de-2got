extends "res://tests/shots.gd"
func run() -> void:
	await wait(0.3)
	m.save.notes = [0, 1, 2, 3, 4]
	m.begin(4)
	await wait(0.1)
	await end(m.r, "b")
	print("final bueno: ", m.ui.end_title.text, " ", m.save.ending, " ", m.save.unlocked)
	m.begin(5)
	await wait(0.2)
	m.r.count = m.r.need
	await end(m.r, "c")
	print("sin fin: ", m.ui.end_title.text, " mejor ", m.save.best)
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
	for q in ([2.2, 2.9, 5.0, 100.35] if k == "a" else [4.0] if k == "b" else [2.5]):
		while m.cut < q: await process_frame
		await shot("3%s%06.2f" % [k, q])
	while m.mode != "end": await process_frame
	await shot("3%s999" % k)
