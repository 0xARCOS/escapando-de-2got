class_name World
extends Node3D
## La planta del edificio: paredes, ascensor, luces y criatura.

const H := 2.75
const T := Rules.T
const N := Rules.N
var r: Rules
var cam := Camera3D.new()
var flash := SpotLight3D.new()
var fill := OmniLight3D.new()
var lamp := OmniLight3D.new()
var lift := OmniLight3D.new()
var face := OmniLight3D.new()
var env := Environment.new()
var creature := Creature.new()
var walls := MultiMeshInstance3D.new()
var level := Node3D.new()
var doors: Array[MeshInstance3D] = []
var led := StandardMaterial3D.new()
var job_nodes: Array[Node3D] = []
var lock_node: Node3D
var lamps: Array[Dictionary] = [] ## {p, node, mat, state}
var bulbs: Array[OmniLight3D] = []
var pipes := MultiMeshInstance3D.new()
var rails := MultiMeshInstance3D.new()
var dust := CPUParticles3D.new()
var sparks := CPUParticles3D.new()
var breath := CPUParticles3D.new()
var font: Font = load("res://assets/SairaStencilOne-Regular.ttf")
var bulb_max := 3
var spark := false ## acaba de saltar un chispazo cerca
var _clock := 0.0
var _sway := Vector2.ZERO
var _look := Vector2.ZERO
var body_nodes: Array[Node3D] = []
var sensor_mats: Array[StandardMaterial3D] = []
var note_node: Node3D
var glow := 0.0
var glare := 1.0 ## baja la linterna cuando la criatura tapa la vista
var bright := 1.0
var calm := false
var bob := 0.0
var _step := -1

static func mat(o: Dictionary) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 0.85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	for k in o: m.set(k, o[k])
	return m

static func box(size: Vector3, m: Material, at: Vector3, parent: Node) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	q.mesh = b
	q.material_override = m
	q.position = at
	parent.add_child(q)
	return q

func _quad(size: Vector2, m: Material, at: Vector3, rot: Vector3, parent: Node) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var b := QuadMesh.new()
	b.size = size
	q.mesh = b
	q.material_override = m
	q.position = at
	q.rotation = rot
	parent.add_child(q)
	return q

static func at(p: Vector2, y := 0.0) -> Vector3: return Vector3(p.x, y, p.y)

func _ready() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("020304")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7f98b8")
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("020304")
	env.fog_depth_begin = 2.0
	env.fog_depth_end = 21.0
	env.fog_depth_curve = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam.fov = 72
	cam.near = 0.05
	cam.far = 40
	cam.rotation_order = EULER_ORDER_YXZ
	add_child(cam)
	flash.light_color = Color("fff0cf")
	flash.spot_range = 18
	flash.spot_angle = 38
	flash.spot_angle_attenuation = 2.2
	flash.spot_attenuation = 0.45
	flash.shadow_enabled = true
	flash.shadow_bias = 0.12
	flash.shadow_normal_bias = 2.0
	flash.position = Vector3(0.22, -0.24, -0.05)
	flash.rotation_degrees = Vector3(2, 3, 0)
	cam.add_child(flash)
	fill.light_color = Color("ffe6c0")
	fill.omni_range = 5
	cam.add_child(fill)
	lamp.light_color = Color("ff2a1c")
	lamp.omni_range = 11
	add_child(lamp)
	lift.light_color = Color("ffdf9e")
	lift.omni_range = 7
	lift.position = Vector3(Rules.mid(1), 2.3, Rules.mid(0))
	add_child(lift)
	face.light_color = Color("ffc9b0")
	face.omni_range = 3
	face.position = Vector3(0.35, 1.9, 1.1)
	creature.add_child(face)
	add_child(creature)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _wall_mesh()
	walls.multimesh = mm
	walls.material_override = mat({ "albedo_texture": load("res://assets/wall.png"), "vertex_color_use_as_albedo": true })
	add_child(walls)
	var pm := MultiMesh.new()
	pm.transform_format = MultiMesh.TRANSFORM_3D
	pm.mesh = Furniture.mesh("pipe", [["c", 0.07, T, 0, 2.55, -0.98, "6b4a34", "x"], ["c", 0.04, T, 0, 2.6, -0.8, "7d8480", "x"]])
	pipes.multimesh = pm
	pipes.material_override = Furniture.paint()
	add_child(pipes)
	var rm := MultiMesh.new()
	rm.transform_format = MultiMesh.TRANSFORM_3D
	rm.mesh = Furniture.mesh("rail", [["b", T, 0.09, 0.05, 0, 0.95, -1.13, "4d3b2a"]])
	rails.multimesh = rm
	rails.material_override = Furniture.paint()
	add_child(rails)
	for i in 3:
		var b := OmniLight3D.new()
		b.omni_range = 7.5
		b.omni_attenuation = 0.8
		add_child(b)
		bulbs.append(b)
	_puffs(dust, 46, 6.0, 0.011, Color(1, 0.95, 0.8, 0.3))
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(2.4, 1.1, 2.4)
	dust.gravity = Vector3(0.03, -0.03, 0.02)
	_puffs(sparks, 24, 0.7, 0.03, Color(1, 0.75, 0.3))
	sparks.one_shot = true
	sparks.emitting = false
	sparks.explosiveness = 0.9
	sparks.gravity = Vector3(0, -7, 0)
	sparks.initial_velocity_max = 2.4
	sparks.spread = 80
	sparks.direction = Vector3.DOWN
	_puffs(breath, 10, 1.2, 0.16, Color(0.6, 0.75, 0.9, 0.05))
	breath.emitting = false
	breath.gravity = Vector3(0, 0.25, 0)
	breath.initial_velocity_max = 0.3
	var uv := Vector3(N, N, 1)
	_plane(mat({ "albedo_texture": load("res://assets/floor.png"), "roughness": 0.4, "uv1_scale": uv }), 0.0, -PI / 2)
	_plane(mat({ "albedo_texture": load("res://assets/ceil.png"), "uv1_scale": uv }), H, PI / 2)
	# Ascensor
	var steel := mat({ "albedo_color": Color("6b7176"), "metallic": 0.45, "roughness": 0.5 })
	for s in [-1, 1]: doors.append(box(Vector3(T / 2, H, 0.08), steel, Vector3(Rules.mid(1) + s * T / 4, H / 2, T - 0.02), self))
	_quad(Vector2(T, H), steel, Vector3(Rules.mid(1), H / 2, 0.02), Vector3.ZERO, self)
	# Cabina: madera, espejo, pasamanos y botonera.
	var cab := MeshInstance3D.new()
	cab.mesh = Furniture.mesh("cab", [["b", 2.36, 1.0, 0.05, 0, 0.5, 0.05, "6a4327"], ["b", 0.7, 1.5, 0.05, -0.8, 1.8, 0.05, "8a5a34"], ["b", 0.7, 1.5, 0.05, 0.8, 1.8, 0.05, "8a5a34"], ["b", 0.84, 1.5, 0.03, 0, 1.8, 0.05, "34464a"], ["b", 2.2, 0.06, 0.06, 0, 1.03, 0.14, "c9b27a"], ["b", 0.3, 0.7, 0.06, 0.8, 1.55, 0.1, "b9bdb8"], ["b", 0.2, 0.12, 0.02, 0.8, 1.8, 0.14, "c0281c"]])
	cab.material_override = Furniture.paint()
	cab.position = Vector3(Rules.mid(1), 0, 0)
	add_child(cab)
	for i in 6: _pilot(Color("ffd98a") if i != 1 else Color("ff5a3a"), Vector3(Rules.mid(1) + 0.75 + 0.1 * (i % 2), 1.32 + 0.12 * (i / 2), 0.135), self, 0.04)
	var arch := MeshInstance3D.new()
	arch.mesh = Furniture.mesh("arch", [["b", 0.22, H, 0.14, -T / 2 + 0.11, H / 2, 0, "7a8084"], ["b", 0.22, H, 0.14, T / 2 - 0.11, H / 2, 0, "7a8084"], ["b", T, 0.42, 0.14, 0, H - 0.21, 0, "2a3033"]])
	arch.material_override = Furniture.paint()
	arch.position = Vector3(Rules.mid(1), 0, T + 0.09)
	add_child(arch)
	_sign("ASCENSOR", 58, Color("ffe2a0"), Vector3(Rules.mid(1) - 0.15, H - 0.2, T + 0.17), 0, self)
	led.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	led.disable_fog = true
	box(Vector3(0.34, 0.06, 0.05), led, Vector3(Rules.mid(1) + 0.78, H - 0.2, T + 0.17), self)
	_quad(Vector2(2.1, 1.5), mat({ "albedo_texture": load("res://assets/sign.png"), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA }), Vector3(Rules.mid(1), 1.5, 6 * T - 0.02), Vector3(0, PI, 0), self)
	add_child(level)

func _plane(m: Material, y: float, rx: float) -> void:
	_quad(Vector2(N * T, N * T), m, Vector3(N * T / 2, y, N * T / 2), Vector3(rx, 0, 0), self)

## Muchas piezas planas iguales en una sola llamada de dibujo.
func _many(list: Array[Transform3D], size: Vector2, m: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var b := QuadMesh.new()
	b.size = size
	mm.mesh = b
	mm.instance_count = list.size()
	for i in list.size(): mm.set_instance_transform(i, list[i])
	var q := MultiMeshInstance3D.new()
	q.multimesh = mm
	q.material_override = m
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.add_child(q)

func quality(q: int) -> void:
	flash.shadow_enabled = q == 0
	bulb_max = 1 if q == 2 else 3
	dust.amount = [46, 24, 8][q]

func _puffs(q: CPUParticles3D, n: int, life: float, size: float, color: Color) -> void:
	q.amount = n
	q.lifetime = life
	q.local_coords = false
	var b := QuadMesh.new()
	b.size = Vector2(size, size)
	b.material = mat({ "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "billboard_mode": BaseMaterial3D.BILLBOARD_PARTICLES, "vertex_color_use_as_albedo": true, "disable_fog": true, "blend_mode": BaseMaterial3D.BLEND_MODE_ADD })
	if size > 0.1:
		var g := Gradient.new()
		g.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, 0)]
		var soft := GradientTexture2D.new()
		soft.gradient = g
		soft.width = 32
		soft.height = 32
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(1.0, 0.5)
		b.material.albedo_texture = soft
	q.mesh = b
	q.color = color
	add_child(q)

## Una cara de pared que mira a +Z, con el centro de su baldosa en el origen.
func _wall_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(Vector2(q[0], q[1]))
		st.add_vertex(Vector3((q[0] - 0.5) * T, (0.5 - q[1]) * H, -T / 2))
	return st.commit()

func _prop(m: Mesh, p: Vector2, dir: Vector2i, y := 0.0) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	q.mesh = m
	q.material_override = Furniture.paint()
	q.position = at(p, y)
	q.rotation.y = atan2(-dir.x, -dir.y)
	q.visibility_range_end = 20
	level.add_child(q)
	return q

func _sign(text: String, size: int, color: Color, pos: Vector3, ry: float, parent: Node) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = size
	l.pixel_size = 0.0042
	l.modulate = color
	l.outline_size = 0
	l.position = pos
	l.rotation.y = ry
	l.visibility_range_end = 14
	parent.add_child(l)

func _pilot(color: Color, pos: Vector3, parent: Node, size := 0.05) -> MeshInstance3D:
	return box(Vector3.ONE * size, mat({ "albedo_color": color, "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "disable_fog": true }), pos, parent)

func _table(n: Node3D) -> void:
	var q := MeshInstance3D.new()
	q.mesh = Furniture.mesh("table", [["b", 0.5, 0.05, 0.5, 0, 0.8, 0, "5f4a33"], ["b", 0.42, 0.78, 0.42, 0, 0.39, 0, "46372a"]])
	q.material_override = Furniture.paint()
	n.add_child(q)

## Lo que hay que coger o usar en cada misión.
func _job(j: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.position = at(j.p)
	n.rotation.y = atan2(-j.dir.x, -j.dir.y)
	level.add_child(n)
	var take := Node3D.new()
	take.name = "take"
	n.add_child(take)
	var q := MeshInstance3D.new()
	q.material_override = Furniture.paint()
	match j.kind:
		"fuse":
			_table(n)
			q.mesh = Furniture.mesh("fuse", [["c", 0.055, 0.2, 0, 0.98, 0, "e0aa3c"], ["c", 0.062, 0.05, 0, 0.87, 0, "b0a898"], ["c", 0.062, 0.05, 0, 1.09, 0, "b0a898"]])
			_pilot(Color("ffb52e"), Vector3(0, 1.17, 0), take)
		"key":
			_table(n)
			q.mesh = Furniture.mesh("key", [["b", 0.05, 0.03, 0.26, 0, 0.85, 0, "e8c04a"], ["b", 0.15, 0.03, 0.12, 0, 0.85, -0.15, "e8c04a"], ["b", 0.09, 0.03, 0.04, 0.05, 0.85, 0.11, "e8c04a"], ["b", 0.12, 0.02, 0.2, 0.14, 0.84, -0.12, "c0281c"]])
			_pilot(Color("ffd95a"), Vector3(0, 0.95, 0), take)
		"valve":
			var body := MeshInstance3D.new()
			body.mesh = Furniture.mesh("valve", [["c", 0.09, 2.75, 0, 1.37, -0.12, "7d5a40"], ["c", 0.13, 0.1, 0, 1.45, -0.12, "4a3527"], ["c", 0.13, 0.1, 0, 0.85, -0.12, "4a3527"], ["c", 0.04, 0.22, 0, 1.15, 0, "9a9a90", "z"]])
			body.material_override = Furniture.paint()
			n.add_child(body)
			q.mesh = Furniture.mesh("wheel", [["c", 0.24, 0.04, 0, 0, 0, "c83422", "z"], ["c", 0.18, 0.05, 0, 0, 0, "3a2018", "z"], ["b", 0.4, 0.05, 0.07, 0, 0, 0, "e04a34"], ["b", 0.05, 0.4, 0.07, 0, 0, 0, "e04a34"], ["c", 0.05, 0.1, 0, 0, 0, "d8d2bd", "z"]])
			take.position = Vector3(0, 1.15, 0.12)
			var s := CPUParticles3D.new()
			s.name = "steam"
			_puffs(s, 22, 1.1, 0.5, Color(0.8, 0.85, 0.9, 0.16))
			remove_child(s)
			n.add_child(s)
			s.position = Vector3(0, 1.75, 0)
			s.direction = Vector3(0.3, 0.4, 1)
			s.spread = 18
			s.gravity = Vector3(0, 0.6, 0)
			s.initial_velocity_min = 0.7
			s.initial_velocity_max = 1.4
			_pilot(Color("ff4a30"), Vector3(0, 1.45, 0.05), n).name = "led"
		"panel":
			var body := MeshInstance3D.new()
			body.mesh = Furniture.mesh("panel", [["b", 1.0, 1.3, 0.22, 0, 1.35, -0.12, "59636a"], ["b", 0.84, 1.1, 0.03, 0, 1.35, 0.0, "3a4247"], ["b", 0.12, 0.3, 0.05, -0.25, 1.6, 0.03, "e0aa3c"], ["b", 0.12, 0.3, 0.05, 0, 1.6, 0.03, "e0aa3c"], ["b", 0.12, 0.3, 0.05, 0.25, 1.6, 0.03, "e0aa3c"]])
			body.material_override = Furniture.paint()
			n.add_child(body)
			q.mesh = Furniture.mesh("lever", [["b", 0.06, 0.34, 0.06, 0, 0.16, 0.05, "c0281c"], ["b", 0.2, 0.07, 0.08, 0, 0.34, 0.06, "e2ddd0"]])
			take.position = Vector3(0, 1.05, 0.04)
			_pilot(Color("ff4a30"), Vector3(0.32, 1.88, 0.02), n).name = "led"
		"tag":
			q.mesh = Furniture.mesh("tag", [["b", 0.2, 0.28, 0.01, 0, 1.36, 0.36, "e8d060"]])
			_pilot(Color("ffd95a"), Vector3(0, 1.36, 0.37), take, 0.03).name = "led"
	take.add_child(q)
	return n

func load_level(rules: Rules) -> void:
	r = rules
	for q in level.get_children(): q.queue_free()
	job_nodes.clear(); body_nodes.clear(); sensor_mats.clear(); lamps.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = r.rng.seed
	var zone := {} ## baldosa -> sala
	for o in r.rooms:
		for a in range(-1, 2):
			for b in range(-1, 2): zone[o.at + Vector2i(a, b)] = o.name
	var w: Array = []
	var line: Array[Transform3D] = []
	var rail: Array[Transform3D] = []
	var papers: Array[Transform3D] = []
	var blood: Array[Transform3D] = []
	for y in N:
		for x in N:
			var q := Vector2i(x, y)
			var lift_cell := q == Vector2i(1, 0)
			if r.wall(q) and q != r.lock and not lift_cell: continue
			var tint: Color = Furniture.TINT[zone.get(q, "")]
			for i in 4:
				var u: Vector2i = [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0)][i]
				var o := q + u
				if not r.wall(o) or o == r.lock or o == Vector2i(1, 0) or (lift_cell and u.y != 0): continue
				if not zone.has(q) and (x % 6 == 1 or y % 6 == 1) and not lift_cell and q.y > 1: rail.append(Transform3D(Basis(Vector3.UP, i * PI / 2), at(Rules.center(q))))
				w.append([Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3(Rules.mid(x), H / 2, Rules.mid(y))), tint])
			if not zone.has(q) and not lift_cell and (x % 6 == 1) != (y % 6 == 1):
				line.append(Transform3D(Basis(Vector3.UP, PI / 2 if x % 6 == 1 else 0.0), at(Rules.center(q))))
			var cross := x % 6 == 1 and y % 6 == 1
			if cross or (not zone.has(q) and (x % 6 == 4 or y % 6 == 4)) or zone.get(q, "") != "" and x % 6 == 4 and y % 6 == 4: _lamp(q, zone.get(q, ""), rng)
			if rng.randf() < 0.3: papers.append(Transform3D(Basis.from_euler(Vector3(-PI / 2, rng.randf() * 6.0, 0)), Vector3(Rules.mid(x) + rng.randf_range(-0.9, 0.9), 0.012, Rules.mid(y) + rng.randf_range(-0.9, 0.9))))
			if rng.randf() < 0.09: blood.append(Transform3D(Basis.from_euler(Vector3(-PI / 2, rng.randf() * 6.0, 0)) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 2.0)), Vector3(Rules.mid(x), 0.01, Rules.mid(y))))
	_many(papers, Vector2(0.21, 0.3), mat({ "albedo_color": Color("b7ae94"), "cull_mode": BaseMaterial3D.CULL_DISABLED }))
	_many(blood, Vector2.ONE, mat({ "albedo_texture": load("res://assets/blood.png"), "transparency": BaseMaterial3D.TRANSPARENCY_ALPHA, "roughness": 0.25 }))
	walls.multimesh.instance_count = 0
	walls.multimesh.instance_count = w.size()
	for i in w.size():
		walls.multimesh.set_instance_transform(i, w[i][0])
		walls.multimesh.set_instance_color(i, w[i][1])
	pipes.multimesh.instance_count = 0
	pipes.multimesh.instance_count = line.size()
	for i in line.size(): pipes.multimesh.set_instance_transform(i, line[i])
	rails.multimesh.instance_count = 0
	rails.multimesh.instance_count = rail.size()
	for i in rail.size(): rails.multimesh.set_instance_transform(i, rail[i])
	for o in r.rooms:
		_quad(Vector2(3 * T, 3 * T), mat({ "albedo_texture": load("res://assets/floor.png"), "albedo_color": Furniture.TINT[o.name] * 1.1, "roughness": 0.4, "uv1_scale": Vector3(4.5, 4.5, 1) }), at(Rules.center(o.at), 0.005), Vector3(-PI / 2, 0, 0), level)
		for d in o.doors:
			var turn := atan2(d.dir.x, d.dir.y)
			var n := Node3D.new()
			n.position = at(Rules.center(d.at))
			n.rotation.y = turn
			level.add_child(n)
			var q := MeshInstance3D.new()
			q.mesh = Furniture.mesh("frame", [["b", 0.3, H, T, -T / 2 + 0.15, H / 2, 0, "3c3a34"], ["b", 0.3, H, T, T / 2 - 0.15, H / 2, 0, "3c3a34"], ["b", T, 0.55, T, 0, H - 0.27, 0, "46443c"], ["b", T - 0.6, 0.02, T, 0, 0.01, 0, "35332d"]])
			q.material_override = Furniture.paint()
			n.add_child(q)
			# Letrero en bandera: se lee andando por el pasillo.
			box(Vector3(0.05, 0.25, 0.94), mat({ "albedo_color": Color("1e2a2c") }), Vector3(1.12, 2.16, T / 2 + 0.47), n)
			for k in [-1.0, 1.0]: _sign(o.name.to_upper(), 36, Color("e8d9a0"), Vector3(1.12 + k * 0.03, 2.16, T / 2 + 0.47), k * PI / 2, n)
			if d.at == r.lock:
				lock_node = Node3D.new()
				n.add_child(lock_node)
				var g := MeshInstance3D.new()
				g.mesh = Furniture.mesh("lock", [["b", 1.8, 2.2, 0.12, 0, 1.1, 0.5, "6a2f22"], ["b", 1.5, 0.08, 0.05, 0, 1.0, 0.59, "a0988a"], ["b", 0.2, 0.26, 0.08, 0.6, 1.1, 0.6, "2a2a28"]])
				g.material_override = Furniture.paint()
				lock_node.add_child(g)
				_sign("CERRADO", 70, Color("f0b0a0"), Vector3(0, 1.6, 0.58), 0.0, lock_node)
				_pilot(Color("ff3a24"), Vector3(0.6, 1.3, 0.62), lock_node)
	for q in r.props: _prop(Furniture.island(q.room) if q.kind == "island" else Furniture.side(q.room), q.p, q.dir)
	for q in r.lockers: _prop(Furniture.locker(), q.p, q.dir)
	for j in r.jobs: job_nodes.append(_job(j))
	note_node = Node3D.new()
	note_node.position = at(r.note)
	level.add_child(note_node)
	box(Vector3(0.5, 0.72, 0.4), mat({ "albedo_color": Color("4a4036") }), Vector3(0, 0.36, 0), note_node)
	var sheet := _quad(Vector2(0.24, 0.32), mat({ "albedo_color": Color("efe6c8"), "emission_enabled": true, "emission": Color("2c2818"), "cull_mode": BaseMaterial3D.CULL_DISABLED }), Vector3(0, 0.735, 0), Vector3(-PI / 2, 0.4, 0), note_node)
	sheet.name = "sheet"
	note_node.rotation.y = atan2(-r.note_dir.x, -r.note_dir.y)
	for s in r.sensors:
		var m := mat({ "albedo_color": Color("2fd08a"), "shading_mode": BaseMaterial3D.SHADING_MODE_UNSHADED, "disable_fog": true })
		box(Vector3(0.24, 0.1, 0.24), mat({ "albedo_color": Color("3d3a34") }), at(s.p, H - 0.05), level)
		box(Vector3(0.05, 0.03, 0.05), m, at(s.p, H - 0.115), level)
		sensor_mats.append(m)
	for i in r.bodies.size():
		var b := Creature.new()
		b.scene = "res://assets/body.glb"
		var p := r.bodies[i]
		level.add_child(b)
		b.position = at(p)
		var c := Rules.center(Rules.tile(p))
		b.rotation.y = atan2(c.x - p.x, c.y - p.y) + rng.randf_range(-0.5, 0.5)
		b.pose(rng.randi() % 50, 0.0)
		body_nodes.append(b)
	creature.visible = false
	_step = -1

## o: {pitch, yaw, cut, door, lift, face, kick}
func draw(dt: float, o: Dictionary) -> void:
	var lit := r.light
	glow = move_toward(glow, 1.0 if lit else 0.0, dt * (12.0 if lit else 18.0))
	_clock += dt
	var flick := 1.0 if calm else 1.0 - 0.08 * randf()
	cam.position = Vector3(r.p.x, 1.6 + sin(bob * 3.7) * 0.035 + o.get("duck", 0.0), r.p.y)
	if r.hidden >= 0: cam.position = at(r.lockers[r.hidden].p + Vector2(-r.lockers[r.hidden].dir) * 0.36, 1.52)
	cam.rotation = Vector3(o.pitch, o.yaw + PI, sin(bob * 1.85) * 0.008 + o.kick + o.get("lean", 0.0))
	# La linterna llega un poco después que la mirada.
	var d := Vector2(wrapf(o.yaw - _look.x, -PI, PI), o.pitch - _look.y)
	_look = Vector2(o.yaw, o.pitch)
	_sway = (_sway + d * 0.55).limit_length(0.3) * exp(-dt * 7.0)
	flash.rotation = Vector3(0.035 - _sway.y + sin(bob * 3.7) * 0.012, 0.05 - _sway.x, 0)
	var near := clampf(creature.position.distance_to(at(r.p)) / 3.6, 0.32, 1.0) if creature.visible else 1.0
	flash.light_energy = 3.5 * glow * flick * minf(near, glare)
	fill.light_energy = 0.22 * glow * flick
	var alarm := r.sensor > 0.0
	lamp.light_energy = (2.6 if calm else 2.6 * (0.5 + 0.5 * sin(_clock * 14.0))) if alarm else 0.0
	lamp.position = at(r.sensor_at, H - 0.35)
	_bulbs()
	dust.position = cam.position
	dust.visible = glow > 0.3
	breath.position = cam.position + Vector3(sin(o.yaw), -0.16, cos(o.yaw)) * 0.5
	breath.emitting = r.c_on and r.dist < 5.0 and not o.cut
	lift.light_energy = o.lift
	face.light_energy = o.face
	env.ambient_light_energy = 0.30 * bright
	led.albedo_color = Color("7dffb0") if r.count >= r.need else Color("a02018")
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		doors[i].position.x = Rules.mid(1) + s * T / 4 + s * o.door * T / 2 * 0.98
		doors[i].visible = o.door < 0.97
	for i in r.jobs.size(): _show_job(job_nodes[i], r.jobs[i], dt)
	if r.lock_room >= 0 and is_instance_valid(lock_node): lock_node.visible = not r.opened
	note_node.get_node("sheet").visible = not r.note_got
	for i in r.sensors.size():
		var ready: bool = r.t > r.sensors[i].ready
		sensor_mats[i].albedo_color = Color("ff3020") if ready and fmod(r.t + i, 1.0) > 0.3 else Color("3a0a06")
	for b in body_nodes: b.visible = b.position.distance_to(cam.position) < 13.0
	if not o.cut:
		creature.visible = r.c_on
		creature.position = at(r.c)
		creature.rotation.y = r.c_dir
		var k := floori(r.c_walked / 0.42)
		if k != _step:
			_step = k
			creature.pose(k, clampf((3.2 - r.dist) / 2.2, 0.0, 1.0))

func _lamp(q: Vector2i, room: String, rng: RandomNumberGenerator) -> void:
	var m := mat({ "albedo_color": Color("8d938a"), "emission_enabled": true, "emission": Color("fff2d0"), "disable_fog": true })
	var n := box(Vector3(1.1, 0.07, 0.18), m, at(Rules.center(q), H - 0.04), level)
	var w := rng.randf()
	var state := "off"
	if q == Vector2i(1, 1) or w < (0.5 if room != "" else 0.26): state = "on"
	elif w < (0.72 if room != "" else 0.46): state = "bad"
	lamps.append({ "p": Rules.center(q), "node": n, "mat": m, "state": state, "tint": Furniture.TINT[room], "seed": rng.randf() * 50.0 })

## Hay tres luces de verdad: siguen a las lámparas encendidas más cercanas.
func _bulbs() -> void:
	var on: Array = []
	spark = false
	for q in lamps:
		var e := 0.0
		if q.state == "on": e = 1.0
		elif q.state == "bad":
			var u := fmod(_clock + q.seed, 5.0)
			e = 0.55 if calm else 1.0 if u < 1.6 or (u > 2.2 and u < 2.3) or (u > 2.5 and u < 2.9) else 0.0
			if u > 2.5 and u - get_process_delta_time() <= 2.5 and q.p.distance_to(r.p) < 9.0 and not calm:
				spark = true
				sparks.position = at(q.p, H - 0.1)
				sparks.restart()
		q.mat.emission_energy_multiplier = e * 1.6
		if e > 0.0: on.append([q.p.distance_to(r.p), q, e])
	on.sort_custom(func(a, b): return a[0] < b[0])
	for i in 3:
		bulbs[i].visible = i < mini(bulb_max, on.size())
		if not bulbs[i].visible: continue
		bulbs[i].position = at(on[i][1].p, H - 0.45)
		bulbs[i].light_color = Color("ffe9c4") * on[i][1].tint.lerp(Color.WHITE, 0.6)
		bulbs[i].light_energy = 1.15 * on[i][2] * clampf((13.0 - on[i][0]) / 4.0, 0.0, 1.0)

func _show_job(n: Node3D, j: Dictionary, dt: float) -> void:
	var take := n.get_node("take") as Node3D
	match j.kind:
		"valve":
			take.rotation.z = j.prog * TAU * 1.5
			n.get_node("steam").emitting = not j.got and n.position.distance_to(cam.position) < 12.0
		"panel": take.rotation.x = -2.2 * j.prog
		"tag": take.get_node("led").visible = not j.got
		_: take.visible = not j.got
	if n.has_node("led"): (n.get_node("led").material_override as StandardMaterial3D).albedo_color = Color("5dffa0") if j.got else Color("ff4a30") if fmod(_clock, 1.2) < 0.8 else Color("40120c")
