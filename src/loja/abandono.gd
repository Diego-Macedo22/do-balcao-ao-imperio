class_name Abandono
extends StaticBody3D
## Coisas do Dia 0 que o jogador resolve com a mira (DiaZero):
## - "teia": no canto perto do teto; duas vassouradas e ela cai.
## - "mofo": mancha na parede; uma passada do esfregão (balde com pano) e some.
## - "interruptor": acende as luzes da loja.

const VASSOURADAS := 2

var dono: DiaZero
var tipo := "teia"
var golpes := 0
var _visual: Node3D


func criar(p_dono: DiaZero, p_tipo: String, pos: Vector3, normal: Vector3) -> void:
	dono = p_dono
	tipo = p_tipo
	name = "Abandono_" + tipo
	collision_layer = 2
	collision_mask = 0
	dono.add_child(self)
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	add_child(forma)
	forma.shape = caixa
	var plano := normal
	plano.y = 0.0
	plano = plano.normalized() if plano.length() > 0.01 else Vector3.FORWARD
	match tipo:
		"teia":
			caixa.size = Vector3(0.9, 0.7, 0.2)
			_visual = dono._quad(DiaZero.textura("teia"), Vector2(1.05, 0.85))
			global_position = pos + plano * 0.25
		"mofo":
			caixa.size = Vector3(0.8, 0.8, 0.1)
			var tam := randf_range(0.6, 1.0)
			_visual = dono._quad(DiaZero.textura("mofo"), Vector2(tam, tam * randf_range(0.8, 1.3)))
			global_position = pos + plano * 0.012
		"interruptor":
			caixa.size = Vector3(0.18, 0.22, 0.1)
			_visual = _placa()
			global_position = pos + plano * 0.01
	add_child(_visual)
	look_at(global_position + plano, Vector3.UP)
	rotate_object_local(Vector3.UP, PI)  # o quad mostra a frente (+Z) pra dentro da sala


## Plaquinha de interruptor antiga (creme amarelado, tecla marrom).
func _placa() -> Node3D:
	var raiz := Node3D.new()
	var p := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.09, 0.13, 0.015)
	p.mesh = b
	p.material_override = Visuais.material(Color("#EFE2C4"))
	raiz.add_child(p)
	var tecla := MeshInstance3D.new()
	tecla.name = "Tecla"
	var bt := BoxMesh.new()
	bt.size = Vector3(0.03, 0.05, 0.015)
	tecla.mesh = bt
	tecla.material_override = Visuais.material(Color("#8A5A3B"))
	tecla.position.z = 0.012
	tecla.rotation.x = 0.25
	raiz.add_child(tecla)
	return raiz


func acao(j: Jogador) -> String:
	match tipo:
		"interruptor":
			return Dados.t("dia0_acao_luz")
		"teia":
			if j.segura("vassoura"):
				return Dados.t("dia0_acao_teia", {"n": golpes + 1, "total": VASSOURADAS})
			return Dados.t("acao_precisa_vassoura")
		"mofo":
			if j.segura("esfregao"):
				return Dados.t("dia0_acao_mofo")
			return Dados.t("dia0_precisa_balde")
	return ""


func interagir(j: Jogador) -> void:
	match tipo:
		"interruptor":
			var tecla := _visual.find_child("Tecla", false, false) as Node3D
			if tecla != null:
				tecla.rotation.x = -0.25
			dono.acender()
		"teia":
			if not j.segura("vassoura"):
				return
			j.usar_ferramenta()
			Visuais.tocar("vassoura")
			golpes += 1
			if golpes >= VASSOURADAS:
				_sumir(true)
			else:
				var tw := create_tween()
				tw.tween_property(_visual, "scale", Vector3(0.7, 0.6, 1.0), 0.15)
		"mofo":
			if not j.segura("esfregao"):
				return
			var t := j.usar_ferramenta()
			get_tree().create_timer(maxf(t * 0.7, 0.2)).timeout.connect(_sumir.bind(false))


## Teia cai rodopiando; o mofo desbota na parede.
func _sumir(caindo: bool) -> void:
	if dono == null:
		return
	collision_layer = 0
	dono.limpou(self)
	var tw := create_tween().set_parallel(true)
	var m := (_visual as MeshInstance3D).material_override as StandardMaterial3D if _visual is MeshInstance3D else null
	if caindo:
		tw.tween_property(self, "global_position:y", 0.05, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "rotation:z", 2.5, 0.9)
	if m != null:
		tw.tween_property(m, "albedo_color:a", 0.0, 0.8 if caindo else 0.5)
	tw.chain().tween_callback(queue_free)
