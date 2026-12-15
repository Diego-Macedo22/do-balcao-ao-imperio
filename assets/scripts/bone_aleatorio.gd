extends Node3D

const CORES: Array[Color] = [
	Color(0.85, 0.15, 0.12),
	Color(0.12, 0.35, 0.85),
	Color(0.15, 0.65, 0.30),
	Color(0.98, 0.75, 0.10),
	Color(0.55, 0.25, 0.80),
	Color(0.95, 0.45, 0.10),
	Color(0.10, 0.70, 0.75),
	Color(0.92, 0.40, 0.65),
]

func _ready() -> void:
	var bone := find_child("bone", true, false) as MeshInstance3D
	if bone == null:
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = CORES.pick_random()
	material.roughness = 0.8
	bone.material_override = material
	if randf() < 0.5:
		bone.rotate_y(PI)
		bone.position.y += 0.01
		bone.position.z -= 0.09
