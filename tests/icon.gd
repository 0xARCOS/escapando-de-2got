extends SceneTree
## Icono y gráfico de Play con la criatura del juego.
func _init() -> void: run()
func shot(w: int, h: int, out: String, clear: bool, z: float, x: float, y: float) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(w, h)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.transparent_bg = clear
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("060707")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("38506a")
	e.environment.ambient_light_energy = 0.25
	if not clear: v.add_child(e)
	var c := Creature.new()
	v.add_child(c)
	await process_frame
	c.bone("jaw", 0.08, 0, 0)
	c.bone("head", 0.0, 0.18, 0.12)
	await process_frame
	var f := c.face_at() + Vector3(0, -0.12, 0)
	var l := SpotLight3D.new()
	l.spot_angle = 50
	l.spot_range = 5
	l.light_energy = 5.0
	l.light_color = Color("ffe9c0")
	l.position = f + Vector3(0.35, -0.5, 1.1)
	v.add_child(l)
	l.look_at(f + Vector3(0, 0.05, 0))
	var b := OmniLight3D.new()
	b.light_color = Color("d02a1c")
	b.light_energy = 2.5
	b.position = f + Vector3(-0.7, 0.3, -0.2)
	v.add_child(b)
	var k := Camera3D.new()
	k.fov = 30
	k.position = f + Vector3(x, y, z)
	v.add_child(k)
	for i in 4: await process_frame
	v.get_texture().get_image().save_png(out)
func run() -> void:
	var d: String = OS.get_cmdline_user_args()[0]
	await shot(512, 512, d + "/icon.png", false, 1.35, 0.0, 0.04)
	await shot(432, 432, d + "/icon_fg.png", true, 1.95, 0.0, 0.04)
	await shot(1024, 500, d + "/feature.png", false, 1.7, -0.42, 0.04)
	quit()
