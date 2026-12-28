class_name Tutorial
extends Node
## Tutorial da primeira partida: um cartãozinho no canto com o passo atual e uma setinha 3D quicando em cima
## do que usar. Cada passo termina sozinho quando o jogador faz a coisa (sem botão de "próximo").
## O cartão responde sempre o mesmo: o que fazer (título), com o quê (desenho), como (uma frase) e como saber que
## deu certo (a linha do ✔). Textos: tut_<passo>_t, tut_<passo>[_toque] e tut_<passo>_ok.
## Dá pra pular. Quando acaba, Jogo.tutorial_feito = true e não aparece mais.

signal terminou

const PASSOS := ["andar", "abrir", "anotar", "chapa", "carne_bancada", "montar", "entregar", "dinheiro",
	"computador", "mover", "fim"]

const ICONES := {"andar": "camera_primeira", "abrir": "relogio", "anotar": "bloquinho", "chapa": "acao_chapa", "carne_bancada": "acao_virar",
	"montar": "hamburguer", "entregar": "acao_servir", "dinheiro": "moeda", "computador": "estoque_cheio", "mover": "girar", "fim": "estrela"}
const ACERTO := 0.9  # s do "Isso!" antes do próximo passo

var loja: Loja
var passo := 0
var passos: Array = PASSOS
var icones: Dictionary = ICONES
var _agir: Button  # atalho do passo (abre a obra, o computador...)
var _icone: TextureRect
var _ok: Label
var _pular: Button
var _bolinhas: HBoxContainer
var _festa := 0.0
var _cartao: PanelContainer
var _titulo: Label
var _texto: Label
var _seta: Sprite3D
var _borda: Apontador
var _inicio := Vector3.ZERO
var _t := 0.0
var _fim_t := 0.0
var _fim_dura := 7.0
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
	Dados.idioma_mudou.connect(_escrever)
	Acesso.mudou.connect(func(_k): _escrever())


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
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 12)
	v.add_child(topo)
	_icone = PainelReceita.imagem("novo", 52)
	_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topo.add_child(_icone)
	_titulo = Tema.rotulo("", 23, Tema.DESTAQUE.darkened(0.2))
	_titulo.add_theme_font_override("font", Tema.fonte(true))
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	topo.add_child(_titulo)
	_texto = Tema.rotulo("", 20, Tema.TEXTO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(360, 0)
	v.add_child(_texto)
	_ok = Tema.rotulo("", 17, Tema.SUCESSO.darkened(0.35))
	v.add_child(_ok)
	_agir = Tema.botao("", func(): atalho(id_passo()), Vector2(0, 52))
	_agir.name = "Agir"
	Tema.pintar_botao(_agir, Tema.SUCESSO.darkened(0.12))
	_agir.focus_mode = Control.FOCUS_NONE
	_agir.visible = false
	v.add_child(_agir)
	# embaixo: em que passo está (bolinhas) e a saída
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 5)
	v.add_child(pe)
	_bolinhas = HBoxContainer.new()
	_bolinhas.add_theme_constant_override("separation", 5)
	_bolinhas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bolinhas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pe.add_child(_bolinhas)
	for i in passos.size() - 1:
		_bolinhas.add_child(_Bolinha.new())
	_pular = Tema.botao(Dados.t("tut_pular"), pular_tutorial, Vector2(0, 52))
	_pular.name = "Pular"
	Tema.pintar_botao(_pular, Tema.CREME)
	_pular.focus_mode = Control.FOCUS_NONE
	Tema.letra(_pular, 17)
	pe.add_child(_pular)
	loja.ui.add_child(_cartao)


func id_passo() -> String:
	return passos[mini(passo, passos.size() - 1)]


## A chave dos textos do passo.
func chave(id: String) -> String:
	return "tut_" + id


func _mostrar() -> void:
	_festa = 0.0
	_escrever()
	if not Acesso.calma:
		_cartao.pivot_offset = _cartao.size / 2.0
		_cartao.scale = Vector2(0.85, 0.85)
		_cartao.create_tween().tween_property(_cartao, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	if passo > 0:
		Visuais.tocar("pop_ui", -3.0)


func _escrever() -> void:
	var id := id_passo()
	_pular.text = Dados.t("tut_pular")
	_pular.visible = id != "fim"
	for i in _bolinhas.get_child_count():
		(_bolinhas.get_child(i) as _Bolinha).definir(1 if i < passo else (0 if i > passo else 2))
	if _festa > 0.0:
		_agir.visible = false
		_titulo.text = Dados.t("dica_feito")
		_icone.texture = Visuais.icone("certo")
		return
	var k := chave(id)
	var base := "tut_" + id  # título, sinal de pronto e botão: os do ramo, se ele tiver; senão os de todo mundo
	var de := func(fim: String) -> String: return k + fim if Dados.textos.has(k + fim) else base + fim
	_titulo.text = Dados.t(de.call("_t"))
	_icone.texture = Visuais.icone(icones[id])
	_texto.text = Dados.t(k + "_toque") if Jogo.usar_toque() and Dados.textos.has(k + "_toque") else Dados.t(k)
	_ok.visible = id != "fim"
	_ok.text = "✔ " + Dados.t(de.call("_ok"))
	_agir.visible = Dados.textos.has(de.call("_agir"))
	_agir.text = Dados.t(de.call("_agir")) if _agir.visible else ""
	_cartao.offset_top = loja.hud.topo_dos_cartoes()
	_cartao.size = Vector2.ZERO


## Acertou: um "Isso!" rápido no mesmo cartão, e o próximo passo entra sozinho.
func _comemorar() -> void:
	_festa = ACERTO
	_escrever()
	Visuais.tocar("encaixe_bom", -8.0)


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
		if _festa > 0.0:
			_festa -= delta
			if _festa <= 0.0:
				_mostrar()
		_seta.visible = false
		_borda.alvo = null
		_fim_t += delta
		if _fim_t > _fim_dura:
			_concluir()
		return
	if _feito(id):
		passo += 1
		while id_passo() != "fim" and _feito(id_passo()):
			passo += 1  # já fez o próximo também (ex.: pegou a carne e já levou pra bancada)
		_comemorar()
		return
	if _festa > 0.0:
		_festa -= delta
		if _festa <= 0.0:
			_mostrar()
	var alvo = _alvo(id)
	_seta.visible = alvo != null
	_borda.alvo = alvo if loja._tela_aberta == null else null
	if alvo != null:
		_seta.global_position = alvo + Vector3.UP * (0.12 * absf(sin(_t * 4.0)))
	_cartao.visible = loja._tela_aberta == null or loja._tela_aberta is TelaComputador


## O botão do cartão (só alguns passos têm).
func atalho(_id: String) -> void:
	pass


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


## Um passo: anel vazio (falta), cheio com ✔ (feito) ou cheio e maior (agora). A forma diz, não só a cor.
class _Bolinha extends Control:
	var _estado := 0

	func _init() -> void:
		custom_minimum_size = Vector2(17, 17)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func definir(e: int) -> void:
		_estado = e
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		match _estado:
			0: draw_arc(c, 5.0, 0, TAU, 20, Tema.BORDA, 2.5, true)
			1:
				draw_circle(c, 7.0, Tema.SUCESSO.darkened(0.2), true, -1.0, true)
				draw_polyline(PackedVector2Array([c + Vector2(-3.4, 0.2), c + Vector2(-0.8, 2.8), c + Vector2(3.6, -2.6)]), Color.WHITE, 2.0, true)
			2: draw_circle(c, 8.0, Tema.DESTAQUE, true, -1.0, true)
