class_name Fritadeira
extends ObjetoLoja
## Fritadeira da lanchonete: um cesto por vez. Mão vazia põe batata palito no cesto, que desce no
## óleo. Leva `tempo` segundos pra ficar no ponto (data/ramos.json → fritadeira); depois há `margem`
## segundos pra tirar, senão queima. Sai na mão como porção de fritas, que vai pra bancada junto do lanche.

const DESCIDA := 0.09  # o cesto afunda no óleo
const ESCALA_BATATA := 1.6  # os palitos da Marin têm 20 cm; o cesto, 44
const COR_CRUA := Color("#F2DFA0")
const COR_PRONTA := Color("#E8A93A")
const COR_QUEIMADA := Color("#3A2614")
const LUZ_DESLIGADA := Color("#5A5A5A")
const LUZ_FRITANDO := Color("#FF9A2E")

var fritando := false
var dono: Node = null  # quem pôs a batata (null = jogador)
var segundos := 0.0
var _cesto: Node3D  # pivô com o cesto, a grade e o cabo da Marin
var _batata: Node3D
var _etiqueta: Label3D
var _luz: MeshInstance3D
var _bolhas: CPUParticles3D
var _fumaca: CPUParticles3D
var _avisou := false


func preparar() -> void:
	_cesto = Node3D.new()
	_cesto.name = "Cesto"
	visual.add_child(_cesto)
	for n in visual.find_children("*", "Node3D", false, false):
		var nome := str(n.name)
		if nome.begins_with("cesto") or nome.begins_with("grade") or nome.begins_with("cabo_cesto"):
			n.reparent(_cesto, false)
	_luz = visual.find_child("luz", true, false) as MeshInstance3D
	_etiqueta = Label3D.new()
	_etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_etiqueta.pixel_size = 0.0018
	_etiqueta.font_size = 30
	_etiqueta.outline_size = 9
	_etiqueta.no_depth_test = true
	_etiqueta.position = Vector3(0, tamanho.y + 0.25, 0.05)
	_etiqueta.visible = false
	add_child(_etiqueta)
	_bolhas = CPUParticles3D.new()
	_bolhas.amount = 24
	_bolhas.lifetime = 0.5
	_bolhas.emitting = false
	_bolhas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_bolhas.emission_box_extents = Vector3(0.22, 0.01, 0.2)
	_bolhas.direction = Vector3.UP
	_bolhas.spread = 15.0
	_bolhas.initial_velocity_min = 0.1
	_bolhas.initial_velocity_max = 0.25
	_bolhas.gravity = Vector3.ZERO
	_bolhas.scale_amount_min = 0.5
	_bolhas.scale_amount_max = 1.0
	var esfera := SphereMesh.new()
	esfera.radius = 0.012
	esfera.height = 0.024
	esfera.radial_segments = 6
	esfera.rings = 3
	_bolhas.mesh = esfera
	_bolhas.material_override = Visuais.material(Color("#FFF4C8"))
	_bolhas.position = Vector3(0, _altura_oleo(), 0)
	add_child(_bolhas)
	_pintar_luz(LUZ_DESLIGADA)


func _altura_oleo() -> float:
	var oleo := visual.find_child("oleo", true, false) as Node3D
	return oleo.position.y + 0.03 if oleo != null else tamanho.y - 0.1


## Porção de fritas pra mostrar (mão, bancada, junto do lanche): queimada fica preta, crua clarinha.
static func porcao_visual(ponto_fritas: String) -> Node3D:
	var v := Visuais.modelo("produto", "porcao_fritas", Jogo.ramo, Vector3(0.2, 0.3, 0.12),
		{"cor": COR_PRONTA, "cru": true})
	var cor := COR_PRONTA
	match ponto_fritas:
		"queimado": cor = COR_QUEIMADA
		"cru": cor = COR_CRUA
		_: return v
	for mi in v.find_children("frita*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = Visuais.material(cor)
	return v


# --- Regras ------------------------------------------------------------------------

func limites() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("fritadeira", {})


func tempo_fritar() -> float:
	return float(limites().get("tempo", 12.0))


func margem() -> float:
	return float(limites().get("margem", 8.0))


static func ponto_de(s: float, tempo: float, margem_s: float) -> String:
	if s > tempo + margem_s:
		return "queimado"
	if s >= tempo:
		return "ponto"
	return "cru"


func ponto() -> String:
	return ponto_de(segundos, tempo_fritar(), margem())


# --- Interação ---------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := str(j.segurando["ingrediente"])
		if ing != "batata":
			return Dados.t("acao_so_batata")
		if Jogo.estacao_cheia(ing):
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(ing)})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.segura("batata_palito"):
		if fritando:
			return Dados.t("fritadeira_ocupada")
		return Dados.t("acao_por_palitos")
	if not j.mao_vazia():
		return Dados.t("acao_mao_cheia")
	if fritando and dono != null:
		return Dados.t("fritadeira_do_cozinheiro", {"nome": dono.nome()})
	if fritando:
		match ponto():
			"ponto": return Dados.t("acao_tirar_fritas")
			"queimado": return Dados.t("acao_tirar_fritas_queimadas")
			_: return Dados.t("fritadeira_fritando")
	return Dados.t("acao_corte_batata_antes")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := str(j.segurando["ingrediente"])
		if ing == "batata" and not Jogo.estacao_cheia(ing):
			j.esvaziar_mao()
			Jogo.repor_estacao(ing)
			Visuais.tocar("repor")
		return
	if j.segura("batata_palito"):
		if por_batata(null, false):
			j.esvaziar_mao()
		return
	if not j.mao_vazia():
		return
	if fritando and dono != null:
		return  # as fritas são do cozinheiro
	if fritando:
		var item := tirar()
		if not item.is_empty():
			j.segurar(item)


# --- Ações (jogador, testes e quem mais usar) --------------------------------------

## Põe palitos no cesto. Quem chama já cortou a batata na bancada (usar_estoque false); com
## usar_estoque true, a batata sai direto do estoque (testes).
func por_batata(p_dono: Node = null, usar_estoque := true) -> bool:
	if fritando or (usar_estoque and not Jogo.usar_da_estacao("batata")):
		return false
	fritando = true
	dono = p_dono
	segundos = 0.0
	_avisou = false
	_batata = Visuais.modelo("produto", "batata_palito", Jogo.ramo, Vector3(0.3, 0.05, 0.25),
		{"cor": COR_CRUA, "cru": true})
	if _batata.name != "Placeholder":
		_batata.scale = Vector3.ONE * ESCALA_BATATA
	# por cima da grade do cesto: mesmo afundado, os palitos aparecem acima do óleo (e mudam de cor)
	var cesto_y := _altura_oleo() + 0.03
	var grade := _cesto.find_child("grade*", false, false) as Node3D
	if grade != null:
		cesto_y = grade.position.y + 0.005
	_batata.position = Vector3(0, cesto_y, 0)
	_cesto.add_child(_batata)
	var tw := _cesto.create_tween()
	tw.tween_property(_cesto, "position:y", -DESCIDA, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bolhas.emitting = true
	_etiqueta.visible = true
	_pintar()
	Visuais.tocar("fritando")
	return true


## Tira o cesto do óleo e devolve a porção pra mão ({"tipo": "fritas", "ponto": ...}). Crua não sai.
func tirar() -> Dictionary:
	if not fritando or ponto() == "cru":
		return {}
	var p := ponto()
	fritando = false
	dono = null
	segundos = 0.0
	if _batata != null:
		_batata.queue_free()
		_batata = null
	if _fumaca != null:
		_fumaca.queue_free()
		_fumaca = null
	var tw := _cesto.create_tween()
	tw.tween_property(_cesto, "position:y", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bolhas.emitting = false
	_etiqueta.visible = false
	_pintar_luz(LUZ_DESLIGADA)
	return {"tipo": "fritas", "ponto": p}


# --- Fritando --------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not fritando:
		return
	var antes := ponto()
	segundos += delta
	var agora := ponto()
	if agora == "queimado" and antes != "queimado":
		_queimou()
	if not _avisou and agora == "ponto" and segundos > tempo_fritar() + margem() - 3.0 \
			and not (loja != null and loja.montagem_aberta()):
		_avisou = true
		Eventos.avisar(Dados.t("aviso_fritas_queimando"), "ruim")
	_pintar()


static func cor_da_batata(s: float, tempo: float, margem_s: float) -> Color:
	if s < tempo:
		return COR_CRUA.lerp(COR_PRONTA, s / tempo)
	if s <= tempo + margem_s:
		return COR_PRONTA.lerp(COR_PRONTA.darkened(0.3), (s - tempo) / margem_s)
	return COR_QUEIMADA


func _pintar() -> void:
	var t := tempo_fritar()
	var m := margem()
	if _batata != null:
		var cor := Chapa._arredondar(cor_da_batata(segundos, t, m))
		for mi in _batata.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = Visuais.material(cor)
	match ponto():
		"queimado":
			_etiqueta.text = Dados.t("fritas_queimou")
			_etiqueta.modulate = Tema.ALERTA
			_pintar_luz(Tema.ALERTA)
		"ponto":
			_etiqueta.text = Dados.t("fritas_prontas") + " " + Chapa._barra(1.0 - (segundos - t) / m)
			_etiqueta.modulate = Tema.SUCESSO
			_pintar_luz(Tema.SUCESSO)
		_:
			_etiqueta.text = Chapa._barra(segundos / t)
			_etiqueta.modulate = Color.WHITE
			_pintar_luz(LUZ_FRITANDO)


func _pintar_luz(cor: Color) -> void:
	if _luz != null:
		var mat := Visuais.material(cor)
		if _luz.material_override != mat:
			_luz.material_override = mat


func _queimou() -> void:
	_fumaca = CPUParticles3D.new()
	_fumaca.amount = 16
	_fumaca.lifetime = 1.4
	_fumaca.direction = Vector3.UP
	_fumaca.spread = 20.0
	_fumaca.initial_velocity_min = 0.2
	_fumaca.initial_velocity_max = 0.4
	_fumaca.gravity = Vector3(0, 0.1, 0)
	_fumaca.scale_amount_min = 0.6
	_fumaca.scale_amount_max = 1.4
	var esfera := SphereMesh.new()
	esfera.radius = 0.04
	esfera.height = 0.08
	_fumaca.mesh = esfera
	_fumaca.material_override = Visuais.material(Color("#555555"))
	_fumaca.position = Vector3(0, _altura_oleo() + 0.05, 0)
	add_child(_fumaca)
	Eventos.avisar(Dados.t("aviso_fritas_queimaram"), "ruim")
