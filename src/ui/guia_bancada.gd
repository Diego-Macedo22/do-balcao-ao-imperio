class_name GuiaBancada
extends Control
## O professor dentro da bancada: um balão em cima com a frase do passo e a mão mostrando o gesto (do pote pra tábua, na faca,
## no botão). Aparece sozinho numa lição da família e na primeira vez de cada receita; pra quem já fez, só o balão de erro
## (avisar), que some em alguns segundos. Quem decide o passo é o GuiaPedido.

const DURA := 4.5

var tela: TelaMontagem
var ligado := false
var _balao: PanelContainer
var _cara: TextureRect
var _texto: Label
var _mao: MaoGuia
var _aviso := ""
var _aviso_t := 0.0
var _id := ""
var _parado := 0.0  # s sem nada mudar na bancada


func iniciar(p_tela: TelaMontagem) -> void:
	tela = p_tela
	name = "GuiaBancada"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ligado = tela.loja.professor() != null or Escola.acompanha(tela.ticket_atual())


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_balao = PanelContainer.new()
	_balao.name = "BalaoGuia"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF1D6")
	sb.set_corner_radius_all(18)
	sb.border_color = Color("#FF7A3D")
	sb.set_border_width_all(4)
	sb.set_content_margin_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	_balao.add_theme_stylebox_override("panel", sb)
	_balao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_balao)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balao.add_child(h)
	_cara = PainelReceita.imagem("mao_gesto", 56)
	_cara.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_cara)
	_texto = Tema.rotulo("", 21, Tema.TEXTO)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(400, 0)
	_texto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_texto)
	_mao = MaoGuia.new()
	add_child(_mao)
	_balao.visible = false


## Um erro, dito com calma: o motivo e nada de castigo.
func avisar(texto: String) -> void:
	_aviso = texto
	_aviso_t = DURA
	if not Acesso.calma:
		_balao.pivot_offset = _balao.size / 2.0
		_balao.scale = Vector2(0.9, 0.9)
		_balao.create_tween().tween_property(_balao, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


## Quem ainda está aprendendo e fica parado na bancada recebe a orientação de volta, como na primeira vez da receita.
func _ver_se_travou(delta: float) -> void:
	var p := tela.ticket_atual()
	var id := str(GuiaPedido.passo(tela.loja, p)) if p != null else ""
	_parado = _parado + delta if id == _id else 0.0
	_id = id
	if _parado >= AjudaCozinha.PARADO and p != null and Dicas.ligadas() and Ritmo.experiencia() < AjudaCozinha.ATE_EXPERIENCIA:
		ligado = true
		_id = ""


## O passo de agora, visto daqui de dentro.
func passo() -> Dictionary:
	var p := tela.ticket_atual()
	if p == null or not ligado or tela.palco != null:
		return {"id": ""}
	return GuiaPedido.passo(tela.loja, p)


func _process(delta: float) -> void:
	_aviso_t = maxf(_aviso_t - delta, 0.0)
	if not ligado:
		_ver_se_travou(delta)
	var s := passo()
	var id := str(s.get("id", ""))
	if ligado and id != _id:
		if _id != "" and id != "" and _aviso_t <= 0.0:
			Visuais.tocar("encaixe_bom", -12.0)
		_id = id
	var aula := tela.loja.professor()
	var mostra := (id != "" or _aviso_t > 0.0) and tela.palco == null
	if mostra != _balao.visible:
		_balao.visible = mostra
		Eventos.avisos_visiveis.emit(not mostra)  # os avisos comuns moram no mesmo lugar
	if _balao.visible:
		_cara.texture = Visuais.icone("alerta") if _aviso_t > 0.0 else aula.rosto() if aula != null else Visuais.icone("mao_gesto")
		_texto.text = _aviso if _aviso_t > 0.0 else _frase(s)
		_texto.add_theme_color_override("font_color", Tema.ALERTA.darkened(0.25) if _aviso_t > 0.0 else Tema.TEXTO)
		_balao.size = Vector2.ZERO
		# no meio do vão entre a receita (esquerda) e os botões (direita)
		var esq: float = (tela._ui["aba"] as Control).get_global_rect().end.x if tela._ui.get("aba") != null else 300.0
		var dir: float = (tela._ui["lado"] as Control).get_global_rect().position.x
		_balao.position = Vector2(clampf((esq + dir - _balao.size.x) / 2.0, esq + 8.0, maxf(esq + 8.0, dir + 60.0 - _balao.size.x)), 14.0)
	_mostrar_mao(id, s, delta)


func _exit_tree() -> void:
	Eventos.avisos_visiveis.emit(true)


func _frase(s: Dictionary) -> String:
	var id := str(s["id"])
	if not bool(s.get("dentro", false)):
		id = "sair"
	elif id == "cortar" and tela.bancada.cortando:
		id = "cortando"
	var chave := "guia_" + id
	return Dados.t(chave, {"ing": Dados.nome_ingrediente(str(s.get("ing", ""))).to_lower() if str(s.get("ing", "")) != "" else ""})


func _mostrar_mao(id: String, s: Dictionary, delta: float) -> void:
	var modo := tela.modo
	if id == "" or modo == null or not is_instance_valid(modo) or modo._cam == null or tela.bancada.cortando:
		_mao.esconder()
		return
	var botao: Button = null
	if not bool(s.get("dentro", false)):
		botao = tela._bt_sair
	elif id == "embrulhar":
		botao = tela._bt_embrulhar
	elif id == "sobra":
		botao = tela._bt_lixo
	if botao != null:
		_mao.mostrar([botao.get_global_rect().get_center()], botao, false, delta)
		return
	if id == "cortar":
		_mao.mostrar([modo._na_tela(modo._lugar_alvo("tabua"))], null, false, delta)
		return
	var ing := str(s.get("ing", ""))
	var onde := modo._na_tela(modo._lugar_alvo(modo.alvo_de(ing)))
	if modo.segurando() != "":
		_mao.mostrar([onde], null, false, delta)
		return
	for p in modo._potes:
		if p["ing"] == ing:
			_mao.mostrar([modo._na_tela(p["base"] + Vector3(0, 0.03, 0)), onde], null, false, delta)
			return
	_mao.esconder()
