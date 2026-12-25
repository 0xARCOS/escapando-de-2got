extends "res://tests/shots.gd"
## Capturas para las tiendas, sin mandos en pantalla.
func run() -> void:
	await wait(0.3)
	m.save.caps = false
	m.begin(4)
	m.mode = "off"
	m.ui.hud.modulate.a = 0.0
	m.world.bright = 1.6
	await wait(0.1)
	var r = m.r
	m.r.light = true
	r._wake()
	var x := Rules.mid(1)
	look(Vector2(x, 20), Vector2(x, Rules.mid(1)), 0.0)
	r.c = Vector2(x + 0.2, r.p.y + 3.0)
	r.c_dir = PI
	r.c_walked = 0.5
	m.danger = 0.5
	await wait(0.3)
	await shot("1caza")
	var l = r.lockers[0]
	r.hidden = 0
	r.p = l.home
	m.yaw = atan2(-l.dir.x, -l.dir.y)
	r.c = l.home - Vector2(l.dir) * 1.0
	r.c_dir = atan2(l.dir.x, l.dir.y)
	m.mode = "play"
	m.ui.pads.reparent(m)
	m.is_touch = false
	await process_frame
	await shot("2taquilla")
	r.hidden = -1
	m.ui.pads.visible = false
	m.mode = "off"
	m.danger = 0.0
	r.c_on = false
	var k := 3
	for o in r.rooms:
		var d = o.doors[0]
		look(Rules.center(o.at) + Vector2(0.5, 0.3), Rules.center(d.at - d.dir) , -0.12)
		await wait(0.15)
		await shot("%d%s" % [k, o.name.left(4)])
		k += 1
	look(Vector2(x, 0), Vector2(x, Rules.mid(3)), 0.0)
	r.count = r.need
	m.door = 1.0
	m.lift = 0.9
	await wait(0.2)
	await shot("zascensor")
	quit()
