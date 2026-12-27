class_name Fogao
extends Chapa
## Fogão com frigideiras nas bocas da frente: frango e linguiça. Mesma regra da chapa (dois lados,
## virar, margem, queima), mas cada frigideira leva uma peça e a virada é no tranco da frigideira:
## ela dá um solavanco pra frente e pra cima e a peça gira no ar. Tempos em data/ramos.json → fogao.

const MAX_FRIGIDEIRAS := 2
const RAIO := 0.12  # frigideira de 24 cm
const ALTURA_PULO_PANELA := 0.3
const VOLTAS_PANELA := 1.5  # uma volta e meia: cai com o outro lado pra baixo
const TEMPO_TRANCO := 0.62

const FRIGIDEIRA_NOVA := "res://assets/modelos/loja/lanchonete/frigideira.glb"
const FRIGIDEIRA_MARIN := "res://assets/modelos/cozinha/frigideira.glb"
const PANELA_MARIN := "res://assets/modelos/cozinha/panela_sopa.glb"
const LARGURA_PANELA := 0.34  # com as alças

var _bocas: Array[Vector3] = []  # centro de cada boca (no espaço do fogão), da frente pra trás
var _frigideiras: Array[Node3D] = []
var _fundo := 0.014  # altura do fundo da frigideira, onde a comida assenta


func preparar() -> void:
	_achar_bocas()
	for i in lugares():
		var f := _frigideira()
		f.position = _bocas[i]
		add_child(f)
		Perspectiva.marcar(f, 1.2)
		_frigideiras.append(f)
	if _bocas.size() > lugares() and ResourceLoader.exists(PANELA_MARIN):
		var panela := _panela()
		panela.position = _bocas[lugares()]  # numa boca de trás, só fazendo cena
		add_child(panela)


## As bocas do modelo da Marin (anel0..3, mescladas no visual: lê do .glb cru) ou, sem modelo, duas na frente.
func _achar_bocas() -> void:
	var cat: Dictionary = Dados.peca(id_peca)
	var categoria := str(cat.get("categoria", "loja"))
	var ramo := Jogo.ramo if categoria == "loja" else ""
	var c := Visuais.caminho(categoria, str(cat.get("modelo", id_peca)), ramo) if Visuais.CAMINHOS.has(categoria) else ""
	if c != "" and ResourceLoader.exists(c) and visual.name != "Placeholder":
		var cru: Node3D = (load(c) as PackedScene).instantiate()
		for i in 4:
			var anel := cru.find_child("anel%d" % i, true, false) as Node3D
			if anel != null:
				_bocas.append(visual.transform * anel.position)
		cru.free()
	if _bocas.is_empty():
		for lado: float in [-1.0, 1.0]:
			_bocas.append(Vector3(lado * tamanho.x * 0.24, tamanho.y + 0.01, tamanho.z * 0.15))
	# as da frente primeiro (z maior = mais perto de quem cozinha)
	_bocas.sort_custom(func(a: Vector3, b: Vector3): return a.z > b.z + 0.05 or (absf(a.z - b.z) <= 0.05 and a.x < b.x))


## Frigideira da Marin (loja/frigideira.glb) ou uma em código: fundo, borda baixa e cabo pra frente.
func _frigideira() -> Node3D:
	# a de 24 cm que pedi (loja/lanchonete) ou a da cozinha (com ovo de enfeite, que fica escondido)
	var c := FRIGIDEIRA_NOVA if ResourceLoader.exists(FRIGIDEIRA_NOVA) else FRIGIDEIRA_MARIN
	if ResourceLoader.exists(c):
		var v: Node3D = (load(c) as PackedScene).instantiate()
		for nome in ["ovo_clara", "ovo_gema"]:
			var ovo := v.find_child(nome, true, false)
			if ovo != null:
				ovo.free()
		var nova := c == FRIGIDEIRA_NOVA
		var corpo := _caixa_de(v, ["corpo"] if nova else ["frigideira_corpo", "frigideira_borda"])
		var k := RAIO * 2.0 / maxf(minf(corpo.size.x, corpo.size.z) if nova else maxf(corpo.size.x, corpo.size.z), 0.01)
		v.scale = Vector3.ONE * k
		# o cabo tem que vir pra frente (+Z), pro lado de quem cozinha
		v.rotation.y = PI if nova else -PI / 2.0
		v.position.y = -corpo.position.y * k
		var fundo := _caixa_de(v, ["fundo_interno"] if nova else ["frigideira_fundo"])
		if fundo.size != Vector3.ZERO:
			_fundo = (fundo.end.y - corpo.position.y) * k + 0.004
		for g in v.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var piv := Node3D.new()
		piv.name = "Frigideira"
		piv.add_child(v)
		return piv
	var raiz := Node3D.new()
	raiz.name = "Frigideira"
	var ferro := Visuais.material(Color("#2E2F33"))
	var fundo := MeshInstance3D.new()
	var cf := CylinderMesh.new()
	cf.top_radius = RAIO
	cf.bottom_radius = RAIO * 0.86
	cf.height = 0.012
	cf.radial_segments = 20
	fundo.mesh = cf
	fundo.material_override = ferro
	fundo.position.y = 0.006
	raiz.add_child(fundo)
	var borda := MeshInstance3D.new()
	var tb := TorusMesh.new()
	tb.inner_radius = RAIO - 0.008
	tb.outer_radius = RAIO + 0.006
	tb.rings = 24
	tb.ring_segments = 6
	borda.mesh = tb
	borda.material_override = ferro
	borda.scale = Vector3(1.0, 2.6, 1.0)
	borda.position.y = 0.022
	raiz.add_child(borda)
	var cabo := MeshInstance3D.new()
	var cc := CapsuleMesh.new()
	cc.radius = 0.014
	cc.height = 0.2
	cabo.mesh = cc
	cabo.material_override = Visuais.material(Color("#5A3A26"))
	cabo.rotation = Vector3(PI / 2.0 - 0.18, 0, 0)
	cabo.position = Vector3(0, 0.04, RAIO + 0.09)
	raiz.add_child(cabo)
	return raiz


# --- Regras ------------------------------------------------------------------------

## Panela de sopa da Marin, com vapor subindo.
func _panela() -> Node3D:
	var piv := Node3D.new()
	piv.name = "PanelaSopa"
	var v: Node3D = Visuais.modelo("cozinha", "panela_sopa", "", Vector3.ONE * LARGURA_PANELA)
	var caixa := _caixa_de(v, [])
	var k := LARGURA_PANELA / maxf(caixa.size.x, caixa.size.z)
	v.scale = Vector3.ONE * k
	v.position.y = -caixa.position.y * k
	v.rotation.y = PI / 2.0  # alças pros lados do fogão viram frente/fundo: não esbarram nas frigideiras
	piv.add_child(v)
	var vapor := CPUParticles3D.new()
	vapor.amount = 12
	vapor.lifetime = 2.2
	vapor.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	vapor.emission_sphere_radius = LARGURA_PANELA * 0.25
	vapor.direction = Vector3.UP
	vapor.spread = 12.0
	vapor.initial_velocity_min = 0.08
	vapor.initial_velocity_max = 0.16
	vapor.gravity = Vector3(0, 0.02, 0)
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.4))
	curva.add_point(Vector2(1, 1.6))
	vapor.scale_amount_curve = curva
	var cor := Gradient.new()
	cor.set_color(0, Color(1, 1, 1, 0.45))
	cor.set_color(1, Color(1, 1, 1, 0.0))
	vapor.color_ramp = cor
	var m := SphereMesh.new()
	m.radius = 0.035
	m.height = 0.07
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	vapor.mesh = m
	vapor.position.y = caixa.size.y * k * 0.9
	piv.add_child(vapor)
	return piv


## Caixa das malhas com esses nomes (todas, se vazio), no espaço de `no` (sem contar a escala dele).
static func _caixa_de(no: Node3D, nomes: Array) -> AABB:
	var total := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		if not nomes.is_empty() and not nomes.has(str(mi.name)):
			continue
		var t := Transform3D()
		var atual: Node = mi
		while atual != null and atual != no:
			t = (atual as Node3D).transform * t
			atual = atual.get_parent()
		var a := t * (mi as MeshInstance3D).get_aabb()
		total = a if primeiro else total.merge(a)
		primeiro = false
	return total


func limites() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("fogao", {"lado": 12.0, "margem": 9.0})


func lugares() -> int:
	return mini(MAX_FRIGIDEIRAS, maxi(_bocas.size(), 1)) if not _bocas.is_empty() else MAX_FRIGIDEIRAS


func _posicao_lugar(lugar: int) -> Vector3:
	if lugar < _bocas.size():
		return _bocas[lugar] + Vector3(0, _fundo, 0)
	return Vector3(0, tamanho.y + 0.02, 0)


## O que vai pro fogo agora: o que os pedidos anotados pedem e ainda não está nas frigideiras;
## sem pedido, o que tem menos no fogo. "" se não tem nada liberado com estoque.
func ingrediente_para_por() -> String:
	var opcoes: Array = []
	for ing in Jogo.ingredientes_em_uso():
		if Proteina.onde(ing) == "fogao":
			opcoes.append(ing)
	if opcoes.is_empty():
		return ""
	var falta := {}
	if loja != null:
		for p in loja.tickets:
			for ing in (p as Pedido).esperado(Dados.ramo(Jogo.ramo)):
				if opcoes.has(ing):
					falta[ing] = int(falta.get(ing, 0)) + 1
	for c in carnes:
		falta[c["ing"]] = int(falta.get(c["ing"], 0)) - 1
	var melhor := ""
	for ing in opcoes:
		if not Jogo.tem_na_estacao(ing):
			continue
		if melhor == "" or int(falta.get(ing, 0)) > int(falta.get(melhor, 0)):
			melhor = ing
	return melhor


func _nome(ing: String) -> String:
	return Dados.nome_ingrediente(ing).to_lower()


# --- Interação ---------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		return super.acao(j)
	if _cru_na_mao(j):
		return Dados.t("arr_por_cru")
	if not j.mao_vazia():
		return Dados.t("acao_mao_cheia")
	var c := mais_urgente()
	if not c.is_empty():
		var ing := _nome(str(c["ing"]))
		match ponto(c):
			"ponto": return Dados.t("acao_tirar_proteina", {"ing": ing})
			"queimado": return Dados.t("acao_tirar_proteina_queimada", {"ing": ing})
			_: return Dados.t("acao_virar_frigideira", {"ing": ing})
	if lugar_livre() < 0:
		return Dados.t("acao_frigideiras_ocupadas")
	var ing := ingrediente_para_por()
	if ing == "":
		var algum := Jogo.ingredientes_em_uso().any(func(i): return Proteina.onde(i) == "fogao")
		return Dados.t("acao_fogao_sem_estoque") if algum else Dados.t("acao_fogao_bloqueado")
	return Dados.t("acao_por_frigideira", {"ing": _nome(ing), "n": int(Jogo.estoque_estacao.get(ing, 0))})


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		super.interagir(j)
		return
	if _por_cru_da_mao(j) or not j.mao_vazia():
		return
	var c := mais_urgente()
	if not c.is_empty():
		if precisa_virar(c):
			virar(c)
		else:
			j.segurar(tirar(c))
		return
	var ing := ingrediente_para_por()
	if ing != "":
		colocar_carne(null, ing)


func colocar_carne(dono: Node = null, ing := "frango") -> bool:
	if ing == "carne":
		return false  # carne é na chapa
	if not super.colocar_carne(dono, ing):
		return false
	var c: Dictionary = carnes[-1]
	(c["no"] as Node3D).rotation.y = randf_range(-0.4, 0.4)
	_frigideiras[int(c["lugar"])].add_child(_chiado())
	return true


func tirar(c: Dictionary) -> Dictionary:
	var lugar := int(c.get("lugar", -1))
	var item := super.tirar(c)
	if not item.is_empty() and lugar >= 0 and lugar < _frigideiras.size():
		for p in _frigideiras[lugar].find_children("Chiado", "CPUParticles3D", false, false):
			p.queue_free()
	return item


## Tranco da frigideira: ela vai um pouco pra frente e levanta a borda; a peça sobe girando
## e cai de volta no meio, com o outro lado pra baixo.
func _animar_virada(c: Dictionary, no: Node3D, base: Vector3) -> Tween:
	var f := _frigideiras[int(c["lugar"])]
	var casa := f.position
	var tf := f.create_tween()
	tf.tween_property(f, "position", casa + Vector3(0, 0.03, 0.05), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tf.parallel().tween_property(f, "rotation:x", -0.35, 0.09)
	tf.tween_property(f, "position", casa + Vector3(0, 0.05, -0.03), 0.08).set_trans(Tween.TRANS_BACK)
	tf.parallel().tween_property(f, "rotation:x", 0.12, 0.08)
	tf.tween_interval(TEMPO_TRANCO - 0.3)
	tf.tween_property(f, "position", casa, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tf.parallel().tween_property(f, "rotation:x", 0.0, 0.13)
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_method(func(t: float):
		if is_instance_valid(no):
			no.position = base + Vector3(0, 4.0 * ALTURA_PULO_PANELA * t * (1.0 - t) + 0.04 * t, -0.03 * sin(t * PI))
			no.rotation.x = -t * VOLTAS_PANELA * TAU, 0.0, 1.0, TEMPO_TRANCO - 0.12)
	tw.tween_callback(func(): Visuais.tocar("chapa_chiando"))
	return tw


func _chiado() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Chiado"
	p.amount = 10
	p.lifetime = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = RAIO * 0.7
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.3
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var m := SphereMesh.new()
	m.radius = 0.008
	m.height = 0.016
	m.radial_segments = 6
	m.rings = 3
	p.mesh = m
	p.material_override = Visuais.material(Color("#FFF1C8"))
	p.position.y = 0.03
	return p
