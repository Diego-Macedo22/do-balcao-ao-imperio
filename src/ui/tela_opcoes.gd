class_name TelaOpcoes
extends TelaBase
## Idioma e acessibilidade, pelo menu do começo e pela pausa. Tudo vale na hora e fica salvo (Dados e Acesso).
## O estado de cada opção está escrito no botão (e marcado com ✓), nunca só na cor.

signal fechou  # o menu do começo se refaz no idioma novo

const LARGURA := 520.0

var _video := false
var _voltar_pausa := false


func vindo_da_pausa() -> TelaOpcoes:
	_voltar_pausa = true
	return self


func montar() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if loja != null:
		get_tree().paused = true
	conteudo.add_theme_constant_override("separation", 14)
	Dados.idioma_mudou.connect(_refazer)
	Acesso.mudou.connect(func(k: String):
		if k != "olhar":  # arrastando a barra, ela não pode sumir debaixo do dedo
			_refazer())
	_preencher()


## Refaz a tela no idioma (ou no tamanho) novo, com o foco do teclado no mesmo botão.
func _refazer() -> void:
	if not _fechando:
		_preencher.call_deferred()


func _preencher() -> void:
	var dono := get_viewport().gui_get_focus_owner()
	var foco := str(dono.name) if dono != null and is_ancestor_of(dono) else ""
	for f in conteudo.get_children():
		if f != titulo:
			conteudo.remove_child(f)
			f.queue_free()
	titulo.text = Dados.t("opcoes_titulo")
	if bt_x != null:
		bt_x.tooltip_text = Dados.t("fechar")
	conteudo.add_child(_linha_idioma())
	conteudo.add_child(HSeparator.new())
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 32)
	conteudo.add_child(colunas)
	if _video:
		_painel_video(colunas)
	else:
		var ver := _coluna(colunas, "opcoes_ver")
		_escolha(ver, "texto", ["opcoes_normal", "opcoes_grande", "opcoes_maior"])
		_liga(ver, "contraste")
		_liga(ver, "cores")
		_liga(ver, "calma")
		var ouvir := _coluna(colunas, "opcoes_controlar")
		_liga(ouvir, "legendas")
		_barra_olhar(ouvir)
		_escolha(ouvir, "botoes", ["opcoes_normal", "opcoes_grande"])
		_escolha(ouvir, "confusao", ["opcoes_normal", "opcoes_pouca", "opcoes_nenhuma"])
		if Bebidas.versao_com_alcool():
			_liga(ouvir, "alcool")
		if loja != null:  # o ritmo é desta carreira
			escolha_do_ritmo(ouvir, Ritmo.modo(), func(m: String):
				Ritmo.definir_modo(m)
				_refazer())
	var pe := HBoxContainer.new()
	pe.alignment = BoxContainer.ALIGNMENT_CENTER
	pe.add_theme_constant_override("separation", 16)
	conteudo.add_child(pe)
	var alternar := Tema.botao(Dados.t("opcoes_titulo" if _video else "perf_video"), func():
		_video = not _video
		_refazer(), Vector2(300, 60))
	alternar.name = "Video"
	pe.add_child(alternar)
	var padrao := Tema.botao(Dados.t("opcoes_padrao"), _restaurar_video if _video else Acesso.restaurar, Vector2(300, 60))
	padrao.name = "Padrao"
	pe.add_child(padrao)
	var ok := Tema.botao(Dados.t("menu_voltar"), _on_fechar, Vector2(300, 60))
	ok.name = "Voltar"
	Tema.pintar_botao(ok, Tema.DESTAQUE)
	pe.add_child(ok)
	if foco != "":
		var b := conteudo.find_child(foco, true, false) as Control
		if b != null:
			b.grab_focus()
	_encaixar.call_deferred()


## Cada idioma no próprio nome: quem não lê português acha o seu.
func _linha_idioma() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var r := Tema.rotulo(Dados.t("opcoes_idioma"), 24, Tema.DESTAQUE)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(r)
	for b in botoes_idioma(Vector2(250, 62)):
		h.add_child(b)
	return h


static func botoes_idioma(tam: Vector2) -> Array:
	return Dados.IDIOMAS.keys().map(func(id):
		var b := _marcavel(Dados.IDIOMAS[id], Dados.idioma == id, func(): Dados.definir_idioma(id), tam)
		b.name = "Idioma_" + id
		return b)


## Botão de escolha: o escolhido tem ✓ e cor cheia.
static func _marcavel(texto: String, sim: bool, ao_apertar: Callable, tam: Vector2) -> Button:
	var b := Tema.botao(("✓ " if sim else "") + texto, ao_apertar, tam)
	Tema.letra(b, 21)
	Tema.pintar_botao(b, Tema.DESTAQUE if sim else Tema.CREME)
	return b


## Relaxado, Normal ou Desafiador, com a frase do que muda (aqui e na carreira nova).
static func escolha_do_ritmo(pai: Control, atual: String, ao_escolher: Callable) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pai.add_child(v)
	v.add_child(Tema.rotulo(Dados.t("ritmo_titulo"), 21))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	for m: String in Ritmo.MODOS:
		var b := _marcavel(Dados.t("ritmo_" + m), m == atual, func(): ao_escolher.call(m), Vector2(0, 56))
		b.name = "Ritmo_" + m
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)
	v.add_child(Tema.rotulo(Dados.t("ritmo_%s_dica" % atual), 16, Tema.fraco()))


func _coluna(pai: Control, chave: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = LARGURA
	pai.add_child(v)
	v.add_child(Tema.rotulo(Dados.t(chave), 24, Tema.DESTAQUE))
	return v


## Nome e pra que serve, com o controle do lado.
func _opcao(pai: Control, k: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	pai.add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Tema.rotulo(Dados.t("acesso_" + k), 21))
	v.add_child(Tema.rotulo(Dados.t("acesso_%s_dica" % k), 16, Tema.fraco()))
	return h


func _liga(pai: Control, k: String) -> void:
	var sim := bool(Acesso.valor(k))
	var b := _marcavel(Dados.t("ligado" if sim else "desligado"), sim, func(): Acesso.definir(k, not Acesso.valor(k)), Vector2(170, 56))
	b.name = "Op_" + k
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_opcao(pai, k).add_child(b)


func _escolha(pai: Control, k: String, nomes: Array) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	pai.add_child(v)
	_opcao(v, k)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	for i in nomes.size():
		var b := _marcavel(Dados.t(nomes[i]), int(Acesso.valor(k)) == i, func(): Acesso.definir(k, i), Vector2(0, 56))
		b.name = "Op_%s_%d" % [k, i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b)


func _barra_olhar(pai: Control) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pai.add_child(v)
	var pct := Tema.rotulo("%d%%" % roundi(Acesso.olhar * 100.0), 21)
	pct.autowrap_mode = TextServer.AUTOWRAP_OFF
	_opcao(v, "olhar").add_child(pct)
	var s := HSlider.new()
	s.name = "Op_olhar"
	s.min_value = Acesso.OLHAR.x
	s.max_value = Acesso.OLHAR.y
	s.step = 0.1
	s.value = Acesso.olhar
	s.custom_minimum_size.y = 48
	s.value_changed.connect(func(x: float):
		Acesso.definir("olhar", x)
		pct.text = "%d%%" % roundi(x * 100.0))
	v.add_child(s)


func _on_fechar() -> void:
	if _voltar_pausa and loja != null:
		loja.abrir_pausa()
	else:
		fechar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_fechar()


func _exit_tree() -> void:
	if loja == null:
		fechou.emit()
	elif not loja.tem_tela_aberta() or loja._tela_aberta == self:
		get_tree().paused = false


func _restaurar_video() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Graficos.CAMINHO)
	if cfg.has_section("ajustes"):
		cfg.erase_section("ajustes")
	cfg.save(Graficos.CAMINHO)
	Graficos.ajustes.clear()
	Graficos.definir("auto")
	Graficos.definir_vida("auto")
	_refazer()


func _painel_video(colunas: HBoxContainer) -> void:
	var esq := _coluna(colunas, "perf_video")
	var dir := _coluna(colunas, "perf_detalhes")
	var perfil := Tema.botao(Dados.t("pausa_graficos", {"qual": Graficos.nome()}), func():
		Graficos.definir(Graficos.proxima())
		_refazer(), Vector2(LARGURA, 60))
	perfil.name = "Perfil"
	esq.add_child(perfil)
	var i := 0
	for k: String in Graficos.AJUSTES:
		var v: Variant = Graficos.valor_de(k)
		var texto := str(v)
		if v == Graficos.AJUSTES[k][0]:
			texto = Dados.t("graficos_auto")
		elif k in ["msaa", "anisotropia"]:
			texto = ["—", "2×", "4×", "8×"][v]
		elif k == "luzes" or (k == "sombra" and v == 0):
			texto = Dados.t("ligado" if v else "desligado")
		elif k in ["escala", "distancia", "particulas"]:
			texto += "%"
		var botao := Tema.botao(Dados.t("perf_" + k) + " · " + texto, _girar_video.bind(k), Vector2(LARGURA, 60))
		botao.name = "Video_" + k
		(esq if i < 4 else dir).add_child(botao)
		i += 1
	var vida := Tema.botao(Dados.t("pausa_vida", {"qual": Dados.t("vida_dens_" + Graficos.vida)}), func():
		var lista := VidaCidade.DENSIDADES
		Graficos.definir_vida(lista[(lista.find(Graficos.vida) + 1) % lista.size()])
		_refazer(), Vector2(LARGURA, 60))
	vida.name = "Vida"
	esq.add_child(vida)


func _girar_video(k: String) -> void:
	Graficos.girar(k)
	_refazer()
