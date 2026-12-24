class_name Tutorial
extends Node
## Tutorial da primeira partida: um cartãozinho no canto com o passo atual e uma setinha 3D quicando em cima
## do que usar. Cada passo termina sozinho quando o jogador faz a coisa (sem botão de "próximo").
## Dá pra pular. Quando acaba, Jogo.tutorial_feito = true e não aparece mais.

signal terminou

const PASSOS := ["andar", "abrir", "anotar", "chapa", "carne_bancada", "montar", "entregar", "dinheiro",
	"computador", "mover", "fim"]

var loja: Loja
var passo := 0
var _cartao: PanelContainer
var _titulo: Label
var _texto: Label
var _seta: Sprite3D
var _borda: Apontador
var _inicio := Vector3.ZERO
var _t := 0.0
var _fim_t := 0.0
var _abriu_computador := false
var _moveu := false


func _ready() -> void:
	name = "Tutorial"
	_inicio = loja.jogador.global_position
	_montar_cartao()
	_seta = Sprite3D.new()
	_seta.name = "SetaTutorial"
	_seta.texture = Visuais.icone("seta_baixo")
	_seta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seta.no_depth_test = true
	_seta.render_priority = 10
	_seta.pixel_size = 0.0013
	loja.add_child(_seta)
	_borda = Apontador.new()
	loja.ui.add_child(_borda)
	_mostrar()


func _montar_cartao() -> void:
	_cartao = PanelContainer.new()
	_cartao.name = "CartaoTutorial"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF1D6")
	sb.set_corner_radius_all(20)
	sb.border_color = Color("#FF7A3D")
	sb.set_border_width_all(4)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	_cartao.add_theme_stylebox_override("panel", sb)
	# à esquerda, embaixo do quadro do dia/dinheiro: o meio e a direita ficam livres pros balões
	_cartao.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_cartao.custom_minimum_size = Vector2(400, 0)
	_cartao.offset_left = 62
	_cartao.offset_right = 462
	_cartao.offset_top = 318
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_cartao.add_child(v)
	_titulo = Tema.rotulo("", 22, Color("#D2552B"))
	_titulo.add_theme_font_override("font", Tema.fonte(true))
	v.add_child(_titulo)
	_texto = Tema.rotulo("", 20, Tema.TEXTO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(360, 0)
	v.add_child(_texto)
	var pular := Tema.botao(Dados.t("tut_pular"), pular_tutorial, Vector2(0, 44))
	pular.name = "Pular"
	pular.size_flags_horizontal = Control.SIZE_SHRINK_END
	pular.add_theme_font_size_override("font_size", 16)
	v.add_child(pular)
	loja.ui.add_child(_cartao)


func id_passo() -> String:
	return PASSOS[mini(passo, PASSOS.size() - 1)]


func _mostrar() -> void:
	var id := id_passo()
	_titulo.text = Dados.t("tut_titulo", {"n": mini(passo + 1, PASSOS.size() - 1), "total": PASSOS.size() - 1}) \
		if id != "fim" else Dados.t("tut_titulo_fim")
	var toque := Jogo.usar_toque()
	var chave := "tut_" + id
	_texto.text = Dados.t(chave + "_toque") if toque and Dados.textos.has(chave + "_toque") else Dados.t(chave)
	_cartao.pivot_offset = _cartao.size / 2.0
	_cartao.scale = Vector2(0.85, 0.85)
	_cartao.create_tween().tween_property(_cartao, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	if passo > 0:
		Visuais.tocar("pop_ui", -3.0)


## O passo atual já foi feito?
func _feito(id: String) -> bool:
	var j := loja.jogador
	match id:
		"andar": return j.global_position.distance_to(_inicio) > 1.5
		"abrir": return Jogo.fase != "fechada"
		"anotar": return not loja.tickets.is_empty() or not loja.esperando.is_empty() or int(Jogo.registro.get("atendidos", 0)) > 0
		"chapa": return loja.chapa == null or not loja.chapa.carnes.is_empty() or not j.mao_vazia()
		"carne_bancada": return loja.bancada == null or not loja.bancada.pontos_carne.is_empty() or j.segura("lanche")
		"montar": return j.segura("lanche") or int(Jogo.registro.get("atendidos", 0)) > 0
		"entregar": return int(Jogo.registro.get("atendidos", 0)) > 0
		"dinheiro": return float(Jogo.registro.get("vendas", 0.0)) > 0.0
		"computador": return _abriu_computador
		"mover": return _moveu
	return false


## Onde a setinha fica (null = esconde).
func _alvo(id: String) -> Variant:
	match id:
		"abrir": return _em_cima(loja.porta, 0.6)
		"anotar":
			var c := loja.cliente_aguardando_anotacao()
			return c.global_position + Vector3.UP * 3.25 if c != null else null
		"chapa": return _em_cima(loja.chapa, 0.5)
		"carne_bancada":
			return _em_cima(loja.bancada, 0.6) if not loja.jogador.mao_vazia() else _em_cima(loja.chapa, 0.5)
		"montar": return _em_cima(loja.bancada, 0.6)
		"entregar":
			for c in loja.esperando:
				if is_instance_valid(c):
					return c.global_position + Vector3.UP * 3.25
		"dinheiro":
			if not loja.dinheiros.is_empty() and is_instance_valid(loja.dinheiros[0]) and loja.jogador.mao_vazia():
				return loja.dinheiros[0].global_position + Vector3.UP * 0.7
			return _em_cima(loja.caixa, 0.6)
		"computador":
			for o in loja.pecas:
				if o is Computador:
					return _em_cima(o, 0.6)
	return null


func _em_cima(o: Node3D, folga: float) -> Variant:
	if o == null or not is_instance_valid(o):
		return null
	var alto := (o as ObjetoLoja).tamanho.y if o is ObjetoLoja else 1.0
	return o.global_position + Vector3.UP * (alto + folga)


func _process(delta: float) -> void:
	_t += delta
	if loja._tela_aberta is TelaComputador:
		_abriu_computador = true
	if loja.construcao != null and loja.construcao.id != "":
		_moveu = true
	var id := id_passo()
	if id == "fim":
		_seta.visible = false
		_borda.alvo = null
		_fim_t += delta
		if _fim_t > 7.0:
			_concluir()
		return
	if _feito(id):
		passo += 1
		while id_passo() != "fim" and _feito(id_passo()):
			passo += 1  # já fez o próximo também (ex.: pegou a carne e já levou pra bancada)
		_mostrar()
		return
	var alvo = _alvo(id)
	_seta.visible = alvo != null
	_borda.alvo = alvo if loja._tela_aberta == null else null
	if alvo != null:
		_seta.global_position = alvo + Vector3.UP * (0.12 * absf(sin(_t * 4.0)))
	_cartao.visible = loja._tela_aberta == null or loja._tela_aberta is TelaComputador


func pular_tutorial() -> void:
	_concluir()


func _concluir() -> void:
	Jogo.tutorial_feito = true
	Jogo.salvar()
	if is_instance_valid(_seta):
		_seta.queue_free()
	if is_instance_valid(_borda):
		_borda.queue_free()
	if is_instance_valid(_cartao):
		_cartao.queue_free()
	terminou.emit()
	queue_free()
