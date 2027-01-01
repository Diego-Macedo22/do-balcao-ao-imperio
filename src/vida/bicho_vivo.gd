class_name BichoVivo
extends MultiMeshInstance3D
## Um bicho só, fora da cidade viva (o vira-lata que entra na loja, o gato perdido da missão), com a mesma malha, o
## mesmo shader e a mesma conta de passo dos da rua. Quem o põe move o pai (frente em +Z) e chama `mover` a cada quadro.

var b := Bicho.new()


static func criar(especie: String, cor := 0) -> BichoVivo:
	var v := BichoVivo.new()
	v.name = especie.capitalize()
	v.b.especie = especie
	v.b.cor = cor
	v.b.fase = randf() * TAU
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true  # sem isto o Compatibility multiplica a cor do vértice por zero
	mm.mesh = MalhasVida.malha(especie)
	mm.instance_count = 1
	mm.set_instance_color(0, Color.WHITE)
	mm.custom_aabb = AABB(Vector3(-0.5, -0.1, -0.6), Vector3(1.0, 1.0, 1.2))
	v.multimesh = mm
	v.material_override = MalhasVida.material_bicho(9.0 if especie == "cachorro" else 2.2)
	v.rotation.y = PI  # a malha olha pra -Z
	v.mover(0.016, 0.0, 0.0)
	return v


func posar(pose: int) -> void:
	b.pose_alvo = pose


## `andou` em metros neste quadro; `giro` = rotação em Y de quem carrega.
func mover(dt: float, andou: float, giro: float) -> void:
	b.giro = giro
	b.animar(dt, andou)
	multimesh.set_instance_transform(0, Transform3D(b.jeito(), Vector3.ZERO))
	multimesh.set_instance_custom_data(0, b.dados())
