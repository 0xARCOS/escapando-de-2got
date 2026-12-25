extends SceneTree
## Partida guiada con capturas: godot -s tests/shots.gd -- <carpeta> <a|b>
var m
var dir := ""
func shot(n: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
func wait(s: float) -> void: await create_timer(s).timeout
func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	run()
func look(at: Vector2, from: Vector2, p := -0.1) -> void:
	m.r.p = from
	var d := at - from
	m.yaw = atan2(d.x, d.y)
	m.pitch = p
func job(k: String) -> Dictionary:
	for j in m.r.jobs:
		if j.kind == k: return j
	return {}
func stay() -> void: m.r.c_on = false
func run() -> void:
	await wait(0.2)
	m.is_touch = true
	if OS.get_cmdline_user_args()[1] == "a":
		await wait(1.5)
		await shot("00home")
		m.begin(1)
		await wait(0.6)
		await shot("01start")
		for i in 4:
			var o = m.r.rooms[i]
			var d = o.doors[0]
			var side := Vector2(d.dir.y, d.dir.x) * Rules.T
			look(Rules.center(d.at + d.dir) , Rules.center(d.at + d.dir) + side * (1.3 if m.r.open(d.at + d.dir + Vector2i(d.dir.y, d.dir.x)) else -1.3), 0.05)
			await wait(0.2)
			await shot("02door%d" % i)
			look(Rules.center(o.at) + Vector2(0.5, 0.3), Rules.center(d.at - d.dir))
			await wait(0.2)
			await shot("03room%d" % i)
		var j = job("valve")
		look(j.p, j.home)
		m.touches[5] = "use"
		await wait(0.7)
		await shot("04valve")
		quit()
		return
	await wait(0.3)
	m.begin(4)
	await wait(0.2)
	var j = job("key")
	look(j.p, j.home - Vector2(j.dir) * 0.6, -0.45)
	await shot("10key")
	j = job("panel")
	look(j.p, j.home)
	await shot("11panel")
	var l = m.r.lockers[0]
	look(l.p, l.home)
	await wait(0.2)
	await shot("12locker")
	m.r._wake()
	m.r.c = l.home - Vector2(l.dir) * 1.5
	m.r.mood = "patrol"
	m.touches[5] = "use"
	await wait(0.1)
	m.touches.erase(5)
	m.r.c = l.home - Vector2(l.dir) * 1.2
	await wait(0.2)
	await shot("13hidden")
	m.map_on = true
	await shot("14map")
	m.map_on = false
	m.r.hidden = -1
	look(Vector2(Rules.mid(1), 20), Rules.center(Vector2i(1, 1)), 0.0)
	m.r.c = Rules.center(Vector2i(1, 4))
	m.r.c_dir = PI
	await wait(0.7)
	await shot("15hunt")
	m.r.c = m.r.p + Vector2(0, 0.6)
	await wait(0.6)
	await shot("16dead")
	quit()
