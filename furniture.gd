class_name Furniture
## Muebles hechos con cajas y cilindros de colores. Cada uno es una sola malla.
## De frente hacia +Z, con la espalda en -Z y el suelo en y = 0.

static var _made := {}
static var _paint: StandardMaterial3D

const TINT := {
	"": Color(1, 1, 1), "Morgue": Color(0.72, 0.86, 1.05), "Quirófano": Color(0.78, 1.08, 1.05), "Archivo": Color(1.05, 0.86, 0.62),
	"Lavandería": Color(1.0, 0.98, 0.72), "Enfermería": Color(1.1, 0.88, 0.86), "Almacén": Color(0.78, 0.78, 0.74), "Cocina": Color(1.08, 1.02, 0.84),
	"Consulta": Color(0.84, 1.02, 0.78), "Capilla": Color(0.84, 0.72, 1.0), "Calderas": Color(1.08, 0.76, 0.6),
}

static func paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.7
	return _paint

## parts: ["b", ancho, alto, fondo, x, y, z, color] o ["c", radio, alto, x, y, z, color, eje]
static func mesh(id: String, parts: Array) -> ArrayMesh:
	if _made.has(id): return _made[id]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in parts:
		if q[0] == "b": _box(st, Vector3(q[1], q[2], q[3]), Vector3(q[4], q[5], q[6]), Color(q[7]))
		else: _tube(st, q[1], q[2], Vector3(q[3], q[4], q[5]), Color(q[6]), q[7] if q.size() > 7 else "y")
	_made[id] = st.commit()
	return _made[id]

static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, k: Color) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.set_color(k)
		st.add_vertex(v)

static func _box(st: SurfaceTool, s: Vector3, at: Vector3, k: Color) -> void:
	var h := s / 2
	for i in 6:
		var b := Basis(Vector3.UP, i * PI / 2) if i < 4 else Basis(Vector3.RIGHT, PI / 2 if i == 4 else -PI / 2)
		var f := func(x: float, y: float) -> Vector3:
			var v := b * Vector3(x, y, 1)
			return at + v * h
		_face(st, f.call(-1, 1), f.call(1, 1), f.call(1, -1), f.call(-1, -1), b * Vector3(0, 0, 1), k)

static func _tube(st: SurfaceTool, r: float, tall: float, at: Vector3, k: Color, axis: String) -> void:
	var b := Basis() if axis == "y" else Basis(Vector3.RIGHT, PI / 2) if axis == "z" else Basis(Vector3.BACK, PI / 2)
	const S := 10
	for i in S:
		var a0 := TAU * i / S
		var a1 := TAU * (i + 1) / S
		var p0 := Vector3(sin(a0) * r, 0, cos(a0) * r)
		var p1 := Vector3(sin(a1) * r, 0, cos(a1) * r)
		var u := Vector3(0, tall / 2, 0)
		_face(st, at + b * (p0 + u), at + b * (p1 + u), at + b * (p1 - u), at + b * (p0 - u), b * (p0 + p1).normalized(), k)
		for s in [1.0, -1.0]:
			var tri: Array = [u * s, p1 + u * s, p0 + u * s] if s > 0 else [u * s, p0 + u * s, p1 + u * s]
			for v in tri:
				st.set_normal(b * Vector3(0, s, 0))
				st.set_color(k)
				st.add_vertex(at + b * v)

static func side(room: String) -> ArrayMesh:
	var o := []
	match room:
		"Morgue":
			o.append(["b", 1.9, 2.05, 0.7, 0, 1.025, -0.05, "6f7a80"])
			for x in 3:
				for y in 3:
					o.append(["b", 0.57, 0.58, 0.04, (x - 1) * 0.62, 0.38 + y * 0.64, 0.31, "93a0a6"])
					o.append(["b", 0.18, 0.04, 0.05, (x - 1) * 0.62, 0.5 + y * 0.64, 0.35, "30363a"])
		"Quirófano":
			o.append(["b", 1.1, 0.04, 0.55, -0.3, 0.9, 0, "a9b4b6"])
			o.append(["b", 1.1, 0.04, 0.55, -0.3, 0.35, 0, "8b9698"])
			for x in [-0.82, 0.22]:
				for z in [-0.24, 0.24]: o.append(["b", 0.04, 0.9, 0.04, x, 0.45, z, "7d888a"])
			for i in 5: o.append(["b", 0.03, 0.02, 0.26, -0.7 + i * 0.13, 0.93, 0, "dfe6e6"])
			o.append(["b", 0.5, 1.15, 0.45, 0.62, 0.58, -0.1, "5b6a68"])
			o.append(["b", 0.46, 0.36, 0.3, 0.62, 1.36, -0.08, "2b3331"])
			o.append(["b", 0.36, 0.24, 0.02, 0.62, 1.37, 0.08, "3f8f74"])
		"Archivo":
			for y in 4: o.append(["b", 1.9, 0.04, 0.5, 0, 0.2 + y * 0.6, -0.12, "5e4a32"])
			for x in [-0.93, 0.0, 0.93]: o.append(["b", 0.05, 2.1, 0.5, x, 1.05, -0.12, "4d3c28"])
			var c := ["8a7347", "6d4b3a", "4f5a4a", "9b8a62", "71583a"]
			for i in 18: o.append(["b", 0.13, 0.32 + 0.05 * (i % 3), 0.34, -0.8 + (i % 6) * 0.31, 0.4 + (i / 6) * 0.6, -0.1, c[(i * 7) % 5]])
		"Lavandería":
			for x in 3:
				o.append(["b", 0.6, 0.95, 0.62, (x - 1) * 0.64, 0.475, -0.05, "9d9b8e"])
				o.append(["c", 0.2, 0.05, (x - 1) * 0.64, 0.45, 0.27, "2a3033", "z"])
				o.append(["b", 0.5, 0.08, 0.02, (x - 1) * 0.64, 0.84, 0.27, "77776c"])
			o.append(["b", 0.5, 0.3, 0.4, -0.6, 1.1, -0.05, "9c8f6e"])
		"Enfermería":
			o.append(["b", 1.85, 0.1, 0.78, 0, 0.42, 0, "8d9694"])
			o.append(["b", 1.8, 0.16, 0.74, 0, 0.55, 0, "a39c8b"])
			o.append(["b", 0.4, 0.1, 0.55, -0.65, 0.67, 0, "e0dac8"])
			o.append(["b", 0.9, 0.05, 0.76, 0.4, 0.64, 0, "6d8078"])
			for x in [-0.92, 0.92]: o.append(["b", 0.04, 0.9, 0.78, x, 0.5, 0, "77807e"])
			o.append(["b", 0.3, 0.02, 0.3, 0.55, 0.67, 0.05, "5a100c"])
		"Cocina":
			o.append(["b", 1.9, 0.86, 0.66, 0, 0.43, -0.06, "8f8a78"])
			o.append(["b", 1.94, 0.06, 0.72, 0, 0.89, -0.04, "b9b6aa"])
			o.append(["c", 0.17, 0.26, -0.55, 1.05, -0.05, "6c7072"])
			o.append(["c", 0.13, 0.18, -0.1, 1.01, 0.05, "7d5a3c"])
			o.append(["b", 1.7, 0.5, 0.34, 0, 1.75, -0.22, "7e7a6a"])
			for x in 3: o.append(["b", 0.03, 0.14, 0.03, (x - 1) * 0.6, 0.6, 0.29, "3a3a36"])
		"Consulta":
			o.append(["b", 1.6, 0.06, 0.7, 0, 0.76, 0, "6b4f35"])
			o.append(["b", 0.45, 0.72, 0.62, -0.52, 0.37, 0, "57402b"])
			o.append(["b", 0.06, 0.72, 0.62, 0.74, 0.37, 0, "57402b"])
			o.append(["b", 0.42, 0.34, 0.34, 0.25, 0.97, -0.12, "b0a98f"])
			o.append(["b", 0.32, 0.24, 0.02, 0.25, 0.98, 0.06, "243029"])
			o.append(["b", 0.3, 0.02, 0.22, -0.35, 0.8, 0.12, "d8d2bd"])
		"Capilla":
			o.append(["b", 1.85, 0.07, 0.45, 0, 0.46, 0.1, "573a26"])
			o.append(["b", 1.85, 0.6, 0.06, 0, 0.75, -0.16, "4a3020"])
			for x in [-0.9, 0.9]: o.append(["b", 0.07, 0.95, 0.55, x, 0.48, 0.02, "3f281a"])
		"Calderas":
			o.append(["c", 0.38, 1.7, -0.45, 0.95, 0, "7b3f28"])
			o.append(["c", 0.4, 0.08, -0.45, 1.5, 0, "4a2a1e"])
			o.append(["c", 0.4, 0.08, -0.45, 0.5, 0, "4a2a1e"])
			o.append(["c", 0.07, 2.7, 0.35, 1.35, -0.2, "8a6a4a"])
			o.append(["c", 0.07, 2.7, 0.62, 1.35, -0.2, "6d5239"])
			o.append(["c", 0.06, 0.8, 0.1, 1.55, -0.2, "8a6a4a", "x"])
			o.append(["c", 0.13, 0.05, -0.45, 1.05, 0.39, "d8d2bd", "z"])
		_:
			o.append(["b", 0.85, 0.8, 0.72, -0.48, 0.4, 0, "7a6240"])
			o.append(["b", 0.75, 0.7, 0.66, 0.45, 0.35, -0.02, "6a5538"])
			o.append(["b", 0.65, 0.6, 0.6, -0.4, 1.1, -0.03, "86704a"])
			o.append(["b", 0.87, 0.06, 0.74, -0.48, 0.55, 0, "4d3d27"])
	return mesh("s" + room, o)

static func island(room: String) -> ArrayMesh:
	var o := []
	match room:
		"Morgue", "Quirófano":
			o = [["b", 1.7, 0.07, 0.75, 0, 0.88, 0, "98a3a6"], ["b", 0.35, 0.85, 0.4, 0, 0.42, 0, "6d777a"]]
			o.append(["b", 1.35, 0.2, 0.48, 0.05, 1.0, 0, "a8a494"])
			o.append(["b", 0.24, 0.24, 0.26, -0.7, 1.03, 0, "c4bda8"])
			o.append(["b", 0.3, 0.02, 0.3, 0.1, 1.11, 0, "6a120d"])
		"Lavandería", "Almacén":
			o = [["b", 1.5, 0.5, 0.8, 0, 0.55, 0, "7d7a68"], ["b", 1.35, 0.3, 0.66, 0, 0.88, 0, "8d8776"]]
			for x in [-0.6, 0.6]:
				for z in [-0.3, 0.3]: o.append(["c", 0.08, 0.06, x, 0.1, z, "22221f", "z"])
		"Capilla":
			o = [["b", 1.5, 1.0, 0.6, 0, 0.5, 0, "4a3020"], ["b", 1.7, 0.06, 0.8, 0, 1.03, 0, "8d1f1a"], ["b", 0.07, 0.8, 0.07, 0, 1.5, 0, "c9a24a"], ["b", 0.42, 0.07, 0.07, 0, 1.68, 0, "c9a24a"]]
			for x in [-0.6, 0.6]: o.append(["c", 0.04, 0.3, x, 1.2, 0, "e8dfc4"])
		"Calderas":
			o = [["b", 1.6, 1.1, 0.8, 0, 0.55, 0, "5a3a2c"], ["c", 0.3, 1.5, 0, 1.3, 0, "7b3f28", "x"], ["b", 0.4, 0.3, 0.05, -0.3, 0.5, 0.42, "d86a24"], ["c", 0.1, 1.4, 0.5, 2.0, 0, "6d5239"]]
		_:
			o = [["b", 1.7, 0.06, 0.9, 0, 0.76, 0, "6b4f35"]]
			for x in [-0.78, 0.78]:
				for z in [-0.38, 0.38]: o.append(["b", 0.07, 0.74, 0.07, x, 0.37, z, "57402b"])
			o.append(["b", 0.34, 0.1, 0.26, -0.3, 0.84, 0.1, "8a7347"])
			o.append(["b", 0.28, 0.02, 0.36, 0.3, 0.8, -0.1, "d8d2bd"])
	return mesh("i" + room, o)

static func locker() -> ArrayMesh:
	var o := [["b", 0.8, 1.98, 0.6, 0, 0.99, 0, "2f5570"], ["b", 0.37, 1.84, 0.03, -0.19, 1.0, 0.31, "447896"], ["b", 0.37, 1.84, 0.03, 0.19, 1.0, 0.31, "447896"], ["b", 0.03, 0.16, 0.05, 0.05, 1.0, 0.34, "e2c25a"]]
	for x in [-0.19, 0.19]:
		for i in 4: o.append(["b", 0.24, 0.025, 0.02, x, 1.5 + i * 0.07, 0.33, "0d1a22"])
	return mesh("locker", o)
