class_name Abandono
extends StaticBody3D
## Coisas do Dia 0 que o jogador resolve com a mira (DiaZero):
## - "teia": no canto perto do teto; duas vassouradas e ela cai.
## - "mofo": mancha na parede; uma passada do esfregão (balde com pano) e some.
## - "interruptor": acende as luzes da loja.

const VASSOURADAS := 2
const TAM_TEIA := Vector2(1.05, 0.85)

var dono: DiaZero
var tipo := "teia"
var golpes := 0
var _visual: Node3D
var _limpando := false  # o esfregão já está passando: outro toque não conta de novo


## `pos` é o ponto da parede (face desenhada) ou a quina do teto, no caso da teia.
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
			caixa.size = Vector3(0.95, 0.8, 0.3)
			_visual = VisualSujeira.teia(dono.sorte(), TAM_TEIA)
			# atravessada na quina: as pontas encostam nas duas paredes e o alto no forro. Mais perto que isto
			# as pontas entram na parede e a teia some
			global_position = pos + plano * TAM_TEIA.x * 0.5 - Vector3(0, TAM_TEIA.y * 0.5, 0)
		"mofo":
			caixa.size = Vector3(0.85, 0.85, 0.16)
			var tam := randf_range(0.75, 1.05)
			_visual = VisualSujeira.mofo(dono.sorte(), Vector2(tam, tam * randf_range(0.85, 1.15)))
			global_position = pos + plano * 0.012
		"interruptor":
			caixa.size = Vector3(0.42, 0.46, 0.1)  # bem maior que a plaquinha: no dedo, a mira não precisa ser exata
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
	b.size = Vector3(0.14, 0.2, 0.015)
	p.mesh = b
	p.material_override = Visuais.material(Color("#EFE2C4"))
	raiz.add_child(p)
	var tecla := MeshInstance3D.new()
	tecla.name = "Tecla"
	var bt := BoxMesh.new()
	bt.size = Vector3(0.05, 0.08, 0.02)
	tecla.mesh = bt
	tecla.material_override = Visuais.material(Color("#8A5A3B"))
	tecla.position.z = 0.012
	tecla.rotation.x = 0.25
	raiz.add_child(tecla)
	raiz.add_child(_halo())
	return raiz


## Clarão em volta da plaquinha enquanto a luz está apagada: no breu, é a primeira coisa que se vê.
func _halo() -> MeshInstance3D:
	var h := MeshInstance3D.new()
	h.name = "Halo"
	var q := QuadMesh.new()
	q.size = Vector2(0.95, 0.95)
	h.mesh = q
	h.position.z = 0.004
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.82, 0.36, 0.95))
	g.set_color(1, Color(1.0, 0.72, 0.2, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = t
	h.material_override = m
	if not Acesso.calma:
		h.ready.connect(func():
			var tw := h.create_tween().set_loops()
			tw.tween_property(h, "scale", Vector3.ONE * 1.3, 0.8).set_trans(Tween.TRANS_SINE)
			tw.tween_property(h, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_SINE))
	return h


func acao(j: Jogador) -> String:
	match tipo:
		"interruptor":
			return "" if dono.luz_acesa else Dados.t("dia0_acao_luz")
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
			var halo := _visual.get_node_or_null("Halo")
			if halo != null:
				halo.queue_free()
			if not dono.luz_acesa:
				Visuais.tocar("interruptor")
			dono.acender()
		"teia":
			if not j.segura("vassoura"):
				return
			j.usar_ferramenta()
			Visuais.tocar("vassoura")
			Visuais.tocar("teia")
			golpes += 1
			if golpes >= VASSOURADAS:
				_sumir(true)
			else:
				var tw := create_tween()
				tw.tween_property(_visual, "scale", Vector3(0.7, 0.6, 1.0), 0.15)
		"mofo":
			if not j.segura("esfregao") or _limpando:
				return
			_limpando = true
			var t := j.usar_ferramenta()
			Visuais.tocar("esfregar")
			get_tree().create_timer(maxf(t * 0.7, 0.2)).timeout.connect(_sumir.bind(false))


## Teia cai rodopiando; o mofo desbota na parede.
func _sumir(caindo: bool) -> void:
	if dono == null:
		return
	collision_layer = 0
	dono.limpou(self)
	Visuais.tocar("limpou")
	Efeitos.brilho(dono.loja, global_position)
	var tw := create_tween().set_parallel(true)
	if caindo:
		tw.tween_property(self, "global_position:y", 0.05, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "rotation:z", 2.5, 0.9)
	tw.tween_method(func(a: float): VisualSujeira.opacidade(_visual, a), 1.0, 0.0, 0.8 if caindo else 0.5)
	tw.chain().tween_callback(queue_free)
