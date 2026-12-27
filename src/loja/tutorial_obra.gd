class_name TutorialObra
extends Node
## As aulas do modo Obra: curtas, uma por função, cada uma na primeira vez que o jogador usa aquilo. Ninguém lê manual: a
## mão animada mostra o gesto no lugar certo da loja, o jogador faz, e o passo anda sozinho quando a ação acontece de
## verdade (sinal ModoObra.aconteceu). Errou ou travou: uma dica curta, sem punir. Trocou de ferramenta no meio: a aula
## espera e continua quando ele voltar. O progresso fica em Jogo.aulas_obra; dá pra pular, rever e desligar.
##
## Aula nova: uma linha em AULAS, a regra de quando ela aparece em _hora_de, o que conta como feito em _valeu, a
## demonstração em _demo, e os textos aula_<id>_t, aula_<id>_<passo> (e _toque) e aula_<id>_<passo>_x (a ajuda).

const AULAS := [
	{"id": "vista", "ic": "camera_inclinada", "f": "", "passos": ["arrastar", "girar"]},
	{"id": "ferramentas", "ic": "grupo_obra", "f": "", "passos": ["parede"]},
	{"id": "parede", "ic": "obra_parede", "f": "parede", "passos": ["arrastar", "confirmar"]},
	{"id": "quadrado", "ic": "obra_comodo", "f": "comodo", "passos": ["arrastar", "confirmar"]},
	{"id": "retangulo", "ic": "obra_comodo", "f": "comodo", "passos": ["arrastar", "ajustar", "confirmar"]},
	{"id": "conectar", "ic": "obra_parede", "f": "parede", "passos": ["arrastar", "confirmar"]},
	{"id": "porta", "ic": "obra_porta", "f": "porta", "passos": ["modelo", "lugar", "confirmar"]},
	{"id": "mover_porta", "ic": "obra_porta", "f": "mover", "passos": ["escolher", "arrastar", "confirmar"]},
	{"id": "mover", "ic": "obra_mover", "f": "mover", "passos": ["escolher", "arrastar", "confirmar"]},
	{"id": "girar", "ic": "girar", "f": "mover", "passos": ["escolher", "girar", "confirmar"]},
	{"id": "remover", "ic": "obra_apagar", "f": "apagar", "passos": ["tirar", "desfazer"]},
	{"id": "cancelar", "ic": "obra_desfazer", "f": "mover", "passos": ["escolher", "errar", "corrigir", "cancelar"]},
]
const TRAVADO := 11.0  # s parado no mesmo passo: entra a ajuda
const ACERTO := 1.1
const PERGUNTA := 6.0  # s pra decidir se o que construiu na aula fica na loja
const RESPIRO := 1.6  # s entre uma aula e a próxima
const METROS_GRATIS := {"parede": 5.0, "conectar": 5.0, "quadrado": 16.0, "retangulo": 16.0}  # o material da aula é da Dona Neide
const PORTA_GRATIS := 200.0

var obra: ModoObra
var aula := ""  # a que está na tela ("" = nenhuma)
var passo := 0
var pedida := false  # escolhida na lista: leva até a ferramenta em vez de esperar
var _parado := 0.0
var _festa := 0.0
var _fim_da_aula := false
var _descanso := 0.8
var _puxou := false
var _dica_viva := 0.0
var _perguntando := false  # acabou uma aula de construir: deixa ou tira?

var _cartao: PanelContainer
var _icone: TextureRect
var _titulo: Label
var _texto: Label
var _ajuda: Label
var _bolas: HBoxContainer
var _pular: Button
var _tirar: Button
var _deixar: Button
var _mao: MaoGuia
var _lugar := {}  # demonstração do passo, calculada uma vez
var _lugar_de := ""
var _molde: Array = []  # as paredes de mentira que a mão levanta


func montar(p_obra: ModoObra) -> TutorialObra:
	obra = p_obra
	name = "Aulas"
	obra.aconteceu.connect(_aconteceu)
	_montar_cartao()
	_mao = MaoGuia.new()
	obra._ui.get_child(0).add_child(_mao)
	for i in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.material_override = obra._mat_previa
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		obra.add_child.call_deferred(mi)
		_molde.append(mi)
	return self


static func dados_da(id: String) -> Dictionary:
	for a in AULAS:
		if a["id"] == id:
			return a
	return {}


static func feita(id: String) -> bool:
	return Jogo.aulas_obra.has(id)


static func ligadas() -> bool:
	return not bool(Jogo.aulas_obra.get("_desligadas", false)) and bool(Dados.cfg("tutorial", true))


func id_passo() -> String:
	return dados_da(aula)["passos"][passo] if aula != "" else ""


# --- Quando ----------------------------------------------------------------------------------

## É hora desta aula? (primeira vez na ferramenta, com o que ela precisa já na loja)
func _hora_de(id: String) -> bool:
	var livre := obra._sel == null and not obra.plano.existe()
	var f := obra.ferramenta
	match id:
		"vista": return livre
		"ferramentas": return feita("vista") and livre and f == "mover"
		"parede": return f == "parede" and livre
		"quadrado": return f == "comodo" and livre
		"retangulo": return f == "comodo" and livre and feita("quadrado")
		"conectar": return f == "parede" and livre and feita("parede") and _parede_solta() != null
		"porta": return f == "porta" and livre and not _portas_possiveis().is_empty()
		"mover_porta": return f in ["mover", "porta"] and feita("porta") and livre and _porta_da_loja() != null and not obra._painel.visible
		"mover": return f == "mover" and livre and feita("ferramentas") and not obra._painel.visible
		"girar": return f == "mover" and feita("mover") and obra._sel != null and not Paredes.eh(obra._sel) and not obra._sel_nova
		"remover": return f == "apagar" and livre
		"cancelar": return f == "mover" and feita("mover") and obra._sel != null and obra.estado == "erro" and not obra._arrastando_peca
	return false


func _process(delta: float) -> void:
	if _festa > 0.0:
		_por_cartao(delta)
		_festa -= delta
		if _festa <= 0.0:
			if _fim_da_aula:
				_encerrar()
			else:
				_mostrar()
		return
	_descanso = maxf(0.0, _descanso - delta)
	if aula == "":
		if _descanso <= 0.0 and ligadas() and obra._toques.is_empty() and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			for a in AULAS:
				if not feita(a["id"]) and _hora_de(a["id"]):
					comecar(a["id"])
					break
		return
	var no_lugar := _na_ferramenta()
	_cartao.visible = (no_lugar or pedida) and not (obra._painel.visible and not (aula == "porta" and no_lugar))
	if not _cartao.visible:
		obra.calar_dica(false)
		_mao.esconder()
		_esconder_molde()
		return
	if no_lugar:
		_recuar_se_perdeu()
		if _ja_esta():
			_acertou()
			return
	_por_cartao(delta)
	_cartao.reset_size()
	_parado += delta
	if _dica_viva > 0.0:
		_dica_viva -= delta
		if _dica_viva <= 0.0 and _parado < TRAVADO:
			_ajuda.visible = false
			_cartao.reset_size()
	if _parado > TRAVADO and not _ajuda.visible:
		_ajudar()
	_demonstrar(delta)


## O cartão fica embaixo da faixa de cima. Enquanto a faixa só repetiria a dica da ferramenta, ela some e o cartão sobe:
## uma instrução por vez.
func _por_cartao(delta: float) -> void:
	obra.calar_dica(_cartao.visible and _festa <= 0.0)
	var y := 16.0 if not obra._selo.visible else obra._selo.get_global_rect().end.y + 10.0
	_cartao.position = Vector2(24.0, y if obra._sem_animar() or absf(_cartao.position.y - y) < 1.0 else lerpf(_cartao.position.y, y, 1.0 - exp(-16.0 * delta)))


func _na_ferramenta() -> bool:
	var f := str(dados_da(aula).get("f", ""))
	return f == "" or obra.ferramenta == f or (aula == "mover_porta" and obra.ferramenta == "porta")


func comecar(id: String, p_pedida := false) -> void:
	aula = id
	passo = 0
	pedida = p_pedida
	_puxou = false
	_mostrar()


# --- O que conta ------------------------------------------------------------------------------

func _aconteceu(o_que: String) -> void:
	if o_que == "ferramenta" and aula != "":
		_mostrar()
	if o_que == "alca":
		_puxou = true
	if _perguntando and not o_que in ["vista", "giro", "zoom"]:
		_encerrar()  # já foi fazer outra coisa: o que construiu fica
	if _festa > 0.0 and not _fim_da_aula:
		_mostrar()  # jogador rápido: já fez o próximo passo enquanto o cartão comemorava o anterior
	if aula == "" or _festa > 0.0 or (not _na_ferramenta() and aula != "ferramentas"):
		return
	if o_que in ["vista", "giro", "zoom"] and aula != "vista":
		return
	if _valeu(o_que):
		_acertou()
	elif not o_que in ["ferramenta", "alca"] and not (aula == "vista"):
		_ajudar(3.5)


## A ação de agora é a que o passo pede?
func _valeu(o_que: String) -> bool:
	var p := obra.plano
	match aula + "." + id_passo():
		"vista.arrastar": return o_que == "vista"
		"vista.girar": return o_que in ["giro", "zoom"]
		"ferramentas.parede": return o_que == "ferramenta" and obra.ferramenta == "parede"
		"parede.arrastar": return o_que == "plano" and p.motivo == ""
		"quadrado.arrastar": return o_que == "plano" and p.motivo == "" and absf(p.medidas().x - p.medidas().y) < 0.3
		"retangulo.arrastar": return o_que == "plano" and p.motivo == "" and absf(p.medidas().x - p.medidas().y) > 0.6
		"retangulo.ajustar": return o_que == "plano" and p.motivo == "" and _puxou
		"conectar.arrastar": return o_que == "plano" and p.motivo == "" and _encosta(p)
		"parede.confirmar", "conectar.confirmar": return o_que == "parede"
		"quadrado.confirmar", "retangulo.confirmar": return o_que == "comodo"
		"porta.modelo": return o_que == "modelo"
		"porta.lugar": return o_que == "arrastou" and obra._sel_ok
		"porta.confirmar": return o_que == "porta"
		"mover_porta.escolher": return o_que == "escolheu" and obra._sel != null and Paredes.eh_porta(obra._sel.id_peca)
		"mover.escolher", "girar.escolher", "cancelar.escolher": return o_que == "escolheu" and obra._sel != null and not Paredes.eh(obra._sel)
		"mover_porta.arrastar", "mover.arrastar": return o_que == "arrastou" and obra._sel_ok and _saiu_do_lugar()
		"mover_porta.confirmar": return o_que == "moveu_porta"
		"mover.confirmar", "girar.confirmar": return o_que in ["moveu", "comprou"]
		"girar.girar": return o_que == "girou"
		"remover.tirar": return o_que == "tirou"
		"remover.desfazer": return o_que == "desfez"
		"cancelar.cancelar": return o_que == "cancelou"
	return false


## Passo que já está cumprido quando chega a vez dele (a peça já estava escolhida, a prévia já estava vermelha).
func _ja_esta() -> bool:
	var s := obra._sel
	match aula + "." + id_passo():
		"porta.modelo": return s != null and s.has_meta("provisoria")
		"mover_porta.escolher": return s != null and Paredes.eh_porta(s.id_peca)
		"mover.escolher", "girar.escolher", "cancelar.escolher": return s != null and not Paredes.eh(s)
		"cancelar.errar": return obra.estado == "erro" and not obra._arrastando_peca
		"cancelar.corrigir": return obra.estado == "cabe" and not obra._arrastando_peca
	return false


## Cancelou no meio: volta pro passo em que se começa de novo.
func _recuar_se_perdeu() -> void:
	if passo == 0 or aula in ["vista", "ferramentas", "remover"]:
		return
	var tem := obra.plano.existe() if aula in ["parede", "quadrado", "retangulo", "conectar"] else obra._sel != null
	if not tem:
		passo = 0
		_puxou = false
		_mostrar()


func _saiu_do_lugar() -> bool:
	return obra._sel != null and not obra._sel.global_transform.is_equal_approx(obra._sel_xf_inicio)


## O plano encosta numa parede que já existia?
func _encosta(p: PlanoObra) -> bool:
	for t in Paredes.trechos(obra.loja, obra.altura()):
		for ponta: Vector3 in [p.de, p.ate]:
			var v := ponta.x if t["em_x"] else ponta.z
			var l := ponta.z if t["em_x"] else ponta.x
			if absf(l - float(t["linha"])) < 0.1 and v > float(t["a"]) - 0.1 and v < float(t["b"]) + 0.1:
				return true
	return false


func _acertou() -> void:
	_mao.esconder()
	_esconder_molde()
	passo += 1
	_parado = 0.0
	_fim_da_aula = passo >= (dados_da(aula)["passos"] as Array).size()
	_festa = ACERTO if _fim_da_aula else 0.45
	if DisplayServer.get_name() == "headless":
		_festa = 0.05
	if _fim_da_aula:
		passo -= 1
		Jogo.aulas_obra[aula] = true
		Jogo.salvar()
	_pintar_bolas(passo + (1 if _fim_da_aula else 0))
	_ajuda.visible = false
	_titulo.text = Dados.t("dica_feito")
	_icone.texture = Visuais.icone("certo")
	_pular.visible = not _fim_da_aula
	if _fim_da_aula:
		_texto.text = Dados.t("aula_%s_ok" % aula)
		if METROS_GRATIS.has(aula) and obra.historico.tem():
			_perguntar()
		Visuais.tocar("estrela_charme", -6.0)
		if AULAS.all(func(a): return feita(a["id"])):
			_texto.text = Dados.t("aula_formatura")
			_festa = maxf(_festa, 3.0)
			Efeitos.confete_tela(obra._ui.get_child(0))
	else:
		Visuais.tocar("encaixe_bom", -8.0)
	_cartao.reset_size()
	if not Acesso.calma:
		_icone.pivot_offset = _icone.size / 2.0
		_icone.scale = Vector2.ONE * 0.4
		_icone.create_tween().tween_property(_icone, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A parede da aula era de treino: um toque tira, e a loja volta a ser como estava. Sem responder, ela fica.
func _perguntar() -> void:
	_perguntando = true
	if DisplayServer.get_name() != "headless":
		_festa = PERGUNTA
	_texto.text += "\n" + Dados.t("aula_deixar_pergunta")
	_tirar.visible = true
	_deixar.visible = true


## Resposta da pergunta do fim da aula.
func responder(deixa: bool) -> void:
	if not _perguntando:
		return
	_festa = 0.0
	_encerrar()
	if not deixa:
		obra.desfazer()


func _encerrar() -> void:
	if aula == "vista" and feita("vista"):
		obra.ver_tudo()  # brincou com a vista: a próxima aula começa com a loja no lugar
	aula = ""
	_perguntando = false
	_tirar.visible = false
	_deixar.visible = false
	obra.calar_dica(false)
	pedida = false
	_fim_da_aula = false
	_descanso = 0.05 if DisplayServer.get_name() == "headless" else RESPIRO
	_cartao.visible = false
	_mao.esconder()
	_esconder_molde()


func pular() -> void:
	if aula == "":
		return
	Jogo.aulas_obra[aula] = "pulada"
	Jogo.salvar()
	_mao.esconder()
	_esconder_molde()
	_festa = 0.0
	_encerrar()


## A Dona Neide paga o material da aula (uma vez só por aula, até um tamanho razoável).
func paga(tipo: String, quanto: float) -> bool:
	if aula == "" or feita(aula) or not _na_ferramenta():
		return false
	if tipo == "porta":
		return aula == "porta" and quanto <= PORTA_GRATIS
	return METROS_GRATIS.has(aula) and (tipo == "comodo") == (aula in ["quadrado", "retangulo"]) and quanto <= float(METROS_GRATIS[aula]) + 0.01


# --- Cartão -----------------------------------------------------------------------------------

func _montar_cartao() -> void:
	_cartao = PanelContainer.new()
	_cartao.name = "CartaoAula"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFF1D6")
	sb.set_corner_radius_all(20)
	sb.border_color = Color("#FF7A3D")
	sb.set_border_width_all(4)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 8
	sb.set_content_margin_all(12)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	_cartao.add_theme_stylebox_override("panel", sb)
	_cartao.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_cartao.offset_left = 24
	_cartao.offset_top = 110
	_cartao.custom_minimum_size = Vector2(392, 0)
	_cartao.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_cartao.add_child(h)
	_icone = PainelReceita.imagem("grupo_obra", 72)
	_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_icone)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_titulo = Tema.rotulo("", 17, Tema.DESTAQUE.darkened(0.2))
	v.add_child(_titulo)
	_texto = Tema.rotulo("", 22, Tema.TEXTO)
	_texto.add_theme_font_override("font", Tema.fonte(true))
	_texto.custom_minimum_size = Vector2(270, 0)
	v.add_child(_texto)
	_ajuda = Tema.rotulo("", 17, Tema.ALERTA.darkened(0.25))
	_ajuda.custom_minimum_size = Vector2(270, 0)
	_ajuda.visible = false
	v.add_child(_ajuda)
	var pe := HBoxContainer.new()
	v.add_child(pe)
	_bolas = HBoxContainer.new()
	_bolas.add_theme_constant_override("separation", 5)
	_bolas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bolas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pe.add_child(_bolas)
	pe.add_theme_constant_override("separation", 8)
	_pular = _bt_pe("aula_pular", pular, "PularAula", Tema.CREME)
	_pular.visible = true
	pe.add_child(_pular)
	_tirar = _bt_pe("aula_tirar", responder.bind(false), "TirarDaAula", Tema.CREME)
	pe.add_child(_tirar)
	_deixar = _bt_pe("aula_deixar", responder.bind(true), "DeixarDaAula", Tema.SUCESSO.lightened(0.35))
	pe.add_child(_deixar)
	obra._ui.get_child(0).add_child(_cartao)


func _bt_pe(texto: String, faz: Callable, nome: String, cor: Color) -> Button:
	var b := Tema.botao(Dados.t(texto), faz, Vector2(0, 48))
	b.name = nome
	b.focus_mode = Control.FOCUS_NONE
	Tema.pintar_botao(b, cor)
	Tema.letra(b, 17)
	b.visible = false
	return b


func _mostrar() -> void:
	if aula == "":
		return
	_pular.visible = true
	_festa = 0.0
	_parado = 0.0
	_dica_viva = 0.0
	_lugar_de = ""
	var d := dados_da(aula)
	var chave := _chave()
	_titulo.text = Dados.t("aula_%s_t" % aula)
	_icone.texture = Visuais.icone(d["ic"])
	_texto.text = ModoObra._dica(chave)
	_ajuda.visible = false
	for b in _bolas.get_children():
		_bolas.remove_child(b)
		b.queue_free()
	for i in (d["passos"] as Array).size():
		_bolas.add_child(Tutorial._Bolinha.new())
	_pintar_bolas(passo)
	_cartao.visible = true
	_cartao.reset_size()
	if not Acesso.calma and passo == 0:
		_cartao.pivot_offset = Vector2(0, 40)
		_cartao.scale = Vector2(0.85, 0.85)
		_cartao.create_tween().tween_property(_cartao, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Aula pedida na lista com outra ferramenta na mão: o primeiro passo é escolher a certa.
func _chave() -> String:
	return "aula_%s_%s" % [aula, id_passo()] if _na_ferramenta() else "aula_pegue_" + str(dados_da(aula)["f"])


func _pintar_bolas(feitas: int) -> void:
	for i in _bolas.get_child_count():
		_bolas.get_child(i).definir(1 if i < feitas else (0 if i > feitas else 2))


func _ajudar(segundos := 0.0) -> void:
	var chave := "aula_%s_%s_x" % [aula, id_passo()]
	if not _na_ferramenta() or not Dados.textos.has(chave):
		return
	_ajuda.text = ModoObra._dica(chave)
	_ajuda.visible = true
	_dica_viva = segundos
	_cartao.reset_size()


# --- Demonstração: a mão e as paredes de mentira ------------------------------------------------

func _demonstrar(delta: float) -> void:
	var chave := aula + str(passo) + str(_na_ferramenta())
	if chave != _lugar_de:
		_lugar_de = chave
		_lugar = _demo()
		_levar_vista()
	elif _parado > 6.0 and fmod(_parado, 6.0) < delta:
		_lugar = _demo()  # a loja muda (gente andando, vista girada): procura de novo de vez em quando
		_levar_vista()
	var mexendo := not obra._toques.is_empty() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if _lugar.is_empty() or mexendo:
		_mao.esconder()
		_esconder_molde()
		return
	var pts := []
	for p in _lugar["pontos"]:
		# o botão pode ter sumido com o painel dele (nó apagado não aceita nem `is`): procura o lugar de novo
		if typeof(p) == TYPE_OBJECT and (not is_instance_valid(p) or not (p as Control).is_visible_in_tree()):
			_lugar_de = ""
			_mao.esconder()
			return
		if p is Control:
			var rb := (p as Control).get_global_rect()
			# num canto do botão, pra dar pra ler o nome; na barra de baixo a mão vem de cima e para no desenho
			var embaixo := rb.end.y > obra.get_viewport().get_visible_rect().size.y - 40.0
			var no_canto := rb.end.x > obra.get_viewport().get_visible_rect().size.x - 40.0
			pts.append(rb.position + rb.size * (Vector2(0.5, 0.12) if embaixo else (Vector2(0.15, 0.6) if no_canto else Vector2(0.72, 0.72))))
		elif p is Vector2:
			pts.append(p)
		else:
			pts.append(obra.cam.unproject_position(p))
	_mao.mostrar(pts, _lugar["pontos"][0] if _lugar["pontos"][0] is Control else null, bool(_lugar.get("dois", false)), delta)
	_mostrar_molde(_mao.progresso)


## O lugar da demonstração está fora da vista, embaixo da interface ou pequeno demais pro dedo? A câmera vai até lá.
func _levar_vista() -> void:
	if _lugar.is_empty() or aula == "vista" or not obra._toques.is_empty():
		return
	var pts: Array = (_lugar["pontos"] as Array).filter(func(p): return p is Vector3)
	if pts.is_empty():
		return
	var curto := pts.size() == 2 and not _lugar.has("ver") and obra._caixa_na_tela(pts).size.length() < 170.0
	if _lugar.has("ver"):
		pts = _lugar["ver"]
	elif pts.size() == 2:  # arraste na diagonal: os outros dois cantos também precisam aparecer
		pts = pts + [Vector3(pts[0].x, pts[0].y, pts[1].z), Vector3(pts[1].x, pts[0].y, pts[0].z)]
	var area := _area()
	var visto := obra._caixa_na_tela(pts)
	if area.encloses(visto) and not curto:
		return
	obra.enquadrar(pts, PERTO, true, area)


## A parte da tela livre da interface e deste cartão (os botões de Confirmar também ficam de fora).
func _area() -> Rect2:
	var a := obra.area_livre()
	a.size.y -= 78.0
	if a.size.x > a.size.y * 1.9:  # tela larga: o cartão fica do lado
		a.position.x += 400.0
		a.size.x -= 400.0
	else:
		a.position.y += 110.0
		a.size.y -= 110.0
	return a.grow(-34.0)


const PERTO := 9.5  # distância da câmera nas demonstrações


## Onde fazer o gesto deste passo: {"pontos": [Vector3, Vector2 na tela ou Control], "molde": "parede"/"comodo"}. Um ponto = toque;
## dois = arraste.
func _demo() -> Dictionary:
	if not _na_ferramenta():
		return {"pontos": [obra._barra.get_node("F_" + str(dados_da(aula)["f"]))]}
	var tela := obra.get_viewport().get_visible_rect().size
	var s := obra._sel
	match aula + "." + id_passo():
		"vista.arrastar":
			for y in [0.5, 0.58, 0.66, 0.42]:  # começa num pedaço de chão: em cima de um móvel, o arraste é do móvel
				for x in [0.62, 0.56, 0.7]:
					if obra._peca_no(tela * Vector2(x, y)) == null or not obra._serve(obra._peca_no(tela * Vector2(x, y))):
						return {"pontos": [tela * Vector2(x, y), tela * Vector2(x - 0.16, y)]}
			return {"pontos": [tela * Vector2(0.62, 0.5), tela * Vector2(0.46, 0.5)]}
		"vista.girar":
			return {"pontos": [obra._bt_giro]}
		"ferramentas.parede": return {"pontos": [obra._barra.get_node("F_parede")]}
		"parede.arrastar": return _primeiro_que_cabe([[3.0, 0.0], [2.0, 0.0]])
		"quadrado.arrastar": return _primeiro_que_cabe([[3.0, 3.0], [2.0, 2.0]])
		"retangulo.arrastar": return _primeiro_que_cabe([[4.0, 2.0], [2.0, 4.0], [3.0, 2.0], [2.0, 3.0]])
		"retangulo.ajustar":
			return _puxar_canto()
		"conectar.arrastar": return _a_partir_da_parede()
		"parede.confirmar", "conectar.confirmar", "quadrado.confirmar", "retangulo.confirmar", "porta.confirmar", "mover_porta.confirmar", "mover.confirmar", "girar.confirmar":
			return {"pontos": [obra._bt_confirmar]}
		"porta.modelo":
			for id in ModoObra.modelos_de_porta():
				if Jogo.movel_liberado(id):
					var c := obra._painel.find_child("Peca_" + id, true, false) as Control
					if c != null and obra._painel.visible:
						return {"pontos": [c]}
			return {"pontos": [obra._barra.get_node("F_porta")]}
		"porta.lugar", "mover_porta.arrastar":
			if s == null:
				return {}
			for op in _portas_possiveis(s.tamanho.x):
				if (op["pos"] as Vector3).distance_to(s.global_position) > 0.9:
					return {"pontos": [s.global_position + Vector3(0, 0.5, 0), op["pos"] + Vector3(0, 0.5, 0)]}
			return {"pontos": [s.global_position + Vector3(0, 0.5, 0)]}
		"mover_porta.escolher":
			var po := _porta_da_loja()
			return {"pontos": [po.global_position + Vector3(0, 0.8, 0)]} if po != null else {}
		"mover.escolher", "girar.escolher", "cancelar.escolher":
			var m := _movel_livre()
			return {"pontos": [m.global_position + Vector3(0, m.tamanho.y * 0.6, 0)]} if m != null else {}
		"mover.arrastar": return _pra_onde_cabe(s)
		"girar.girar": return {"pontos": [obra._bt_girar]}
		"remover.tirar":
			var w := _parede_solta(true)
			return {"pontos": [w.global_position + Vector3(0, PlanoObra.ALTO * 0.8, 0)]} if w != null else {}
		"remover.desfazer": return {"pontos": [obra._bt_desfazer]}
		"cancelar.errar":
			return {"pontos": [s.global_position + Vector3(0, 0.3, 0), Vector3(obra.loja.retangulo_lote().position.x - 1.5, obra.altura(), s.global_position.z)]} if s != null else {}
		"cancelar.corrigir": return _pra_onde_cabe(s)
		"cancelar.cancelar": return {"pontos": [obra._acoes_sel.get_node("CancelarPeca")]}
	return {}


## Uma bolinha do retângulo pra puxar 1 m e ele continuar retângulo: de preferência crescendo, senão encolhe o lado maior.
func _puxar_canto() -> Dictionary:
	var pl := obra.plano
	var alto := Vector3(0, PlanoObra.ALTO, 0)
	var m := pl.medidas()
	var no_x := m.x >= m.y
	for passo_m in [1.0, -1.0]:
		for par in pl._pontos():
			var fora: Vector3 = par[0] - par[1]
			var d := Vector3(signf(fora.x), 0, 0) if no_x else Vector3(0, 0, signf(fora.z))
			var novo: Vector3 = par[0] + d * passo_m
			var ts := obra._perimetro(par[1], novo)
			if ts.is_empty() or not ts.all(func(t): return t["estado"] == "tem" or obra.motivo_do_trecho(t) == ""):
				continue
			var lados := Paredes.cantos(obra.loja, par[1], novo, obra.altura()).size
			if absf(lados.x - lados.y) > 0.6:
				return {"pontos": [par[0] + alto, novo + alto], "ver": pl._pontos().map(func(q): return q[0]) + [novo]}
	return {"pontos": [pl.ate + alto], "ver": [pl.de, pl.ate]}


## O meio do salão (entre a porta e o balcão), onde o treino não atrapalha a cozinha. Nos outros andares, o meio da vista.
func _meio_do_salao() -> Vector3:
	if obra.andar > 0:
		return obra.alvo
	return (obra.loja.porta_entrada + obra.loja.ponto_pedido) / 2.0


## Um pedaço livre da loja pra demonstrar uma parede (dz 0) ou um cômodo, o mais perto do meio do salão.
func _lugar_livre(dx: float, dz: float, sem_parede := true) -> Dictionary:
	var r := obra.loja.retangulo_lote().grow(-1.0)
	var y := obra.altura()
	var meia := Vector3(dx / 2.0, 0, dz / 2.0)
	var cantos := []
	for i in maxi(0, floori(r.size.x - dx + 0.01) + 1):
		for k in maxi(0, floori(r.size.y - dz + 0.01) + 1):
			cantos.append(Vector3(r.position.x + i, y, r.position.y + k))
	var meio := _meio_do_salao()
	cantos.sort_custom(func(p, q): return (p + meia).distance_squared_to(meio) < (q + meia).distance_squared_to(meio))
	for a: Vector3 in cantos:
		var b: Vector3 = a + Vector3(dx, 0, dz)
		var ts := obra._linha(a, b) if dz == 0.0 else obra._perimetro(a, b)
		if ts.is_empty() or not ts.all(func(t): return t["estado"] == "nova" and obra.motivo_do_trecho(t) == ""):
			continue
		var area := Rect2(a.x, a.z, dx, dz).grow(-0.2)
		if dz > 0.0 and sem_parede and Paredes.trechos(obra.loja, y).any(func(t): return area.intersects(Rect2(Vector2(t["a"], t["linha"]), Vector2(t["b"] - t["a"], 0.01)) if t["em_x"] \
				else Rect2(Vector2(t["linha"], t["a"]), Vector2(0.01, t["b"] - t["a"])))):
			continue  # já tem parede no meio dele
		if dz == 0.0:
			return {"molde": "parede", "pontos": [Paredes.ponto(ts[0], ts[0]["a"]), Paredes.ponto(ts[-1], ts[-1]["b"])]}
		var q := Paredes.cantos(obra.loja, a, b, y)
		return {"molde": "comodo", "pontos": [Vector3(q.position.x, y, q.position.y), Vector3(q.end.x, y, q.end.y)]}
	return {}


## O primeiro tamanho [dx, dz] que cabe em algum lugar.
func _primeiro_que_cabe(tamanhos: Array) -> Dictionary:
	for vazio in [true, false]:  # de preferência num lugar sem parede no meio
		for t in tamanhos:
			var l := _lugar_livre(t[0], t[1], vazio)
			if not l.is_empty():
				return l
	return {}


## Da ponta de uma parede que já existe, 2 m pra dentro da loja.
func _a_partir_da_parede() -> Dictionary:
	var w := _parede_solta()
	if w == null:
		return {}
	# a última parede pode estar cercada (o cômodo da aula anterior num canto): serve qualquer outra que tenha espaço
	for comp in [2.0, 1.0]:
		for i in range(obra.loja.pecas.size() - 1, -1, -1):
			var o: ObjetoLoja = obra.loja.pecas[i]
			if not Paredes.eh(o) or o.id_peca != "parede" or absf(o.position.y - obra.altura()) >= 0.3:
				continue
			var t := Paredes.trecho(o)
			for ponta in [t["b"], t["a"]]:
				for lado in [comp, -comp]:
					var a := Paredes.ponto(t, ponta)
					var b := a + (Vector3(0, 0, lado) if t["em_x"] else Vector3(lado, 0, 0))
					var ts := obra._linha(a, b)
					if not ts.is_empty() and ts.all(func(q): return q["estado"] == "nova" and obra.motivo_do_trecho(q) == ""):
						return {"molde": "parede", "pontos": [a, b]}
	return {"pontos": [w.global_position]}


## A última parede que ele fez (`a_vista`: que o toque alcança, sem outra na frente).
func _parede_solta(a_vista := false) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	for i in range(obra.loja.pecas.size() - 1, -1, -1):
		var o: ObjetoLoja = obra.loja.pecas[i]
		if Paredes.eh(o) and o.id_peca == "parede" and absf(o.position.y - obra.altura()) < 0.3:
			if not a_vista or obra._peca_no(obra.cam.unproject_position(o.global_position + Vector3(0, PlanoObra.ALTO * 0.8, 0))) == o:
				return o
			if melhor == null:
				melhor = o
	return melhor


func _porta_da_loja() -> ObjetoLoja:
	var r: ObjetoLoja = null
	for o in obra.loja.pecas:
		if Paredes.eh(o) and Paredes.eh_porta(o.id_peca) and absf(o.position.y - obra.altura()) < 0.3:
			r = o
	return r


func _portas_possiveis(largura := 1.0) -> Array:
	var y := obra.altura()
	var r := []
	for t in Paredes.trechos(obra.loja, y):
		if (t["obj"] as ObjetoLoja).id_peca != "parede":
			continue
		var e := Paredes.encaixar(obra.loja, Paredes.centro(t), largura, y, obra._sel)
		if e["motivo"] == "" and Paredes.na_frente(obra.loja, e, [obra._sel]) == null:
			r.append(e)
	if obra._sel != null:
		var p := obra._sel.global_position
		r.sort_custom(func(a, b): return (a["pos"] as Vector3).distance_squared_to(p) < (b["pos"] as Vector3).distance_squared_to(p))
	return r


## Um móvel de chão, sem ninguém usando, perto do meio do salão. Cadeira e enfeite antes: tirar o balcão do lugar numa aula
## atrapalharia a loja.
func _movel_livre() -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	var d := INF
	var meio := _meio_do_salao()
	for o in obra.loja.pecas:
		if not is_instance_valid(o) or Paredes.eh(o) or not Dados.peca(o.id_peca).get("movel", false) or absf(o.position.y - obra.altura()) > 0.2 \
				or Construcao.nao_ocupa_chao(o.id_peca) or o is Escada or o is Elevador or RegrasObra.motivo_uso(obra.loja, o) != "":
			continue
		var cat := Dados.peca(o.id_peca)
		var dist: float = o.global_position.distance_to(meio) + (8.0 if str(cat.get("grupo", "")) == "cozinha" else 0.0) \
			+ (20.0 if str(cat.get("papel", "")) != "" or obra.loja.essencial(o) else 0.0) + (3.0 if maxf(o.tamanho.x, o.tamanho.z) > 1.0 else 0.0)
		if dist < d:
			d = dist
			melhor = o
	return melhor


func _pra_onde_cabe(s: ObjetoLoja) -> Dictionary:
	if s == null:
		return {}
	var c := obra.loja.construcao
	for raio in [1.0, 1.5, 2.0, 3.0]:
		for a in 8:
			var p: Vector3 = s.global_position + Vector3(cos(a * PI / 4.0), 0, sin(a * PI / 4.0)) * raio
			p = Vector3(snappedf(p.x, 0.25), p.y, snappedf(p.z, 0.25))
			c.objeto = s
			c.id = s.id_peca
			c.tamanho = s.tamanho
			c.apoiados = obra._sel_apoiados
			var ok := c.validar(Transform3D(s.global_transform.basis, p)) == ""
			c.objeto = null
			c.id = ""
			c.apoiados = []
			if ok:
				return {"pontos": [s.global_position + Vector3(0, 0.3, 0), p + Vector3(0, 0.3, 0)]}
	return {}


## As paredes que a mão "levanta" enquanto arrasta.
func _mostrar_molde(k: float) -> void:
	var tipo := str(_lugar.get("molde", ""))
	if tipo == "" or k <= 0.02:
		_esconder_molde()
		return
	var a: Vector3 = _lugar["pontos"][0]
	var b: Vector3 = a.lerp(_lugar["pontos"][1], k)
	var lados := [[a, b]] if tipo == "parede" else [[a, Vector3(b.x, a.y, a.z)], [Vector3(a.x, a.y, b.z), b], [a, Vector3(a.x, a.y, b.z)], [Vector3(b.x, a.y, a.z), b]]
	for i in 4:
		var mi: MeshInstance3D = _molde[i]
		mi.visible = i < lados.size()
		if not mi.visible:
			continue
		var p: Vector3 = lados[i][0]
		var q: Vector3 = lados[i][1]
		(mi.mesh as BoxMesh).size = Vector3(maxf(absf(q.x - p.x), 0.16), PlanoObra.ALTO, maxf(absf(q.z - p.z), 0.16))
		mi.position = (p + q) / 2.0 + Vector3(0, PlanoObra.ALTO / 2.0, 0)


func _esconder_molde() -> void:
	for m in _molde:
		m.visible = false


# --- A lista de aulas (botão ?) -----------------------------------------------------------------

func abrir_lista() -> void:
	var v := obra._limpar_painel()
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 14)
	v.add_child(cab)
	var n := AULAS.filter(func(a): return Jogo.aulas_obra.get(a["id"]) is bool).size()
	var tit := Tema.rotulo("%s  %d/%d" % [Dados.t("aula_titulo"), n, AULAS.size()], 22, Tema.TEXTO)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	var liga := CheckBox.new()
	liga.name = "MostrarAulas"
	liga.text = Dados.t("aula_mostrar_sozinha")
	liga.button_pressed = ligadas()
	liga.toggled.connect(func(sim: bool):
		if sim:
			Jogo.aulas_obra.erase("_desligadas")
		else:
			Jogo.aulas_obra["_desligadas"] = true
			if aula != "" and not pedida:
				_mao.esconder()
				_encerrar()
		Jogo.salvar())
	cab.add_child(liga)
	cab.add_child(Tema.botao_icone("recusar", func(): obra._painel.visible = false, 52.0))
	var fila := obra._rolo(150)
	v.add_child(fila.get_parent())
	for i in AULAS.size():
		var a: Dictionary = AULAS[i]
		var b := Tema.botao(Dados.t("aula_%s_t" % a["id"]), rever.bind(a["id"]), Vector2(168 * (1.0 + (Acesso.escala_texto - 1.0) * 0.7), 138))
		b.name = "Aula_" + str(a["id"])
		Tema.por_icone(b, a["ic"], 60)
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		Tema.letra(b, 18)
		b.disabled = a["f"] == "comodo" and not Obra.liberado("comodo")
		if b.disabled:
			b.icon = Visuais.icone("cadeado")
		if Jogo.aulas_obra.get(a["id"]) is bool:
			var ok := PainelReceita.imagem("certo", 34)
			ok.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			ok.offset_left = -38
			ok.offset_right = -4
			ok.offset_top = 4
			ok.offset_bottom = 38
			b.add_child(ok)
		fila.add_child(b)


## Fazer a aula de novo (sem material grátis se já foi feita).
func rever(id: String) -> void:
	obra._painel.visible = false
	obra._soltar_selecao(false)
	if obra.plano.existe():
		obra.cancelar()
	if id == "mover_porta" and _porta_da_loja() == null:
		id = "porta"
	if id in ["conectar", "remover"] and _parede_solta() == null:
		id = "parede"
	comecar(id, true)
