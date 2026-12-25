class_name Creature
extends Node3D
## El cuerpo de la criatura: esqueleto movido a tirones, como fotogramas sueltos.

var scene := "res://assets/creature.glb"
var skel: Skeleton3D
var rest := {}
var _pose := 0

func _ready() -> void:
	if ResourceLoader.exists(scene):
		var m: Node3D = load(scene).instantiate()
		add_child(m)
		skel = m.find_children("*", "Skeleton3D")[0]
		for i in skel.get_bone_count(): rest[skel.get_bone_name(i)] = i
		for q in m.find_children("*", "MeshInstance3D"):
			q.extra_cull_margin = 1.0
	else:
		var m := MeshInstance3D.new()
		var c := CapsuleMesh.new()
		c.radius = 0.25
		c.height = 2.1
		m.mesh = c
		m.position.y = 1.05
		add_child(m)
	pose(0, 0.0)

func bone(b: String, x: float, y := 0.0, z := 0.0) -> void:
	if skel == null or not rest.has(b): return
	var i: int = rest[b]
	# Giros en ejes del modelo (x: adelante/atrás, y: giro, z: hacia los lados).
	var g := skel.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var q := Quaternion.from_euler(Vector3(x, y, z))
	skel.set_bone_pose_rotation(i, skel.get_bone_rest(i).basis.get_rotation_quaternion() * g.inverse() * q * g)

## Dónde queda la cara, en coordenadas de la criatura.
func face_at() -> Vector3:
	if skel == null: return Vector3(0, 1.8, 0.1)
	return skel.get_bone_global_pose(rest["head"]) * Vector3(0, -0.05, 0.16)

## k: número de fotograma. reach: 0 anda, 1 se abalanza.
func pose(k: int, reach: float) -> void:
	_pose = k
	var r := RandomNumberGenerator.new()
	r.seed = k * 7919 + 13
	var j := func(a: float) -> float: return r.randf_range(-a, a)
	var s := 1.0 if k % 2 == 0 else -1.0
	bone("hips", 0.10 + 0.12 * reach, 0.12 * s + j.call(0.08), 0.06 * s)
	bone("spine", 0.16 + 0.22 * reach + j.call(0.08), -0.16 * s, j.call(0.10))
	bone("chest", 0.10 + 0.1 * reach, -0.10 * s, j.call(0.08))
	bone("neck", -0.18 - 0.2 * reach + j.call(0.1), j.call(0.2), j.call(0.15))
	bone("head", -0.12 - 0.1 * reach + j.call(0.12), j.call(0.25), 0.32 * j.call(1.0))
	bone("jaw", 0.03 + absf(j.call(0.06)) + 0.10 * reach, 0.0, j.call(0.10))
	for q in [["l", 1.0], ["r", -1.0]]:
		var a: String = q[0]
		var side: float = q[1]
		var f := s * side
		bone("thigh_" + a, -0.42 * f - 0.08, 0.0, 0.0)
		bone("shin_" + a, 0.35 + 0.35 * maxf(0.0, -f), 0.0, 0.0)
		bone("foot_" + a, -0.12 + 0.2 * f, 0.0, 0.0)
		bone("arm_" + a, lerpf(0.35 * f + j.call(0.2), -1.35 + j.call(0.16), reach), 0.0, side * (0.05 - 0.22 * reach) + j.call(0.08))
		bone("fore_" + a, lerpf(-0.35 - absf(j.call(0.5)), -0.35 + j.call(0.2), reach), 0.0, j.call(0.1))
		bone("hand_" + a, lerpf(j.call(0.4), 0.5 + j.call(0.35), reach), j.call(0.3), j.call(0.2))
