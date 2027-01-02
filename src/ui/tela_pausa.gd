class_name TelaPausa
extends TelaBase

const ICONE_MAPA := "res://assets/ui/icones/interface/icone_mapa.png"

var _bt_toque: Button
var _bt_desempenho: Button
var _bt_dicas: Button
var _bt_comida: Button
var _bt_vida: Button
var _bt_graficos: Button
var _dica_graficos: Label


func montar() -> void:
	titulo.text = Dados.t("pausa_titulo")
	# duas colunas: à esquerda, pra onde ir; à direita, som e opções (numa só, tudo encolhia no celular)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 28)
	conteudo.add_child(colunas)
	var ir := VBoxContainer.new()
	var opcoes := VBoxContainer.new()
	for c in [ir, opcoes]:
		c.add_theme_constant_override("separation", 10)
		c.custom_minimum_size.x = 430
		colunas.add_child(c)
	var continuar := _botao(ir, Dados.t("pausa_continuar"), fechar)
	Tema.pintar_botao(continuar, Tema.DESTAQUE)
	Tema.por_icone(_botao(ir, Dados.t("pausa_ajuda"), func(): loja.abrir_ajuda(true)), "info", 44)
	var livro := _botao(ir, Dados.t("pausa_receitas"), func(): loja.abrir_receitas(true))
	Tema.por_icone(livro, "livro_receitas", 44)
	if Caderninho.pode(loja):
		Tema.por_icone(_botao(ir, Dados.t("cv_pausa_caderninho"), func(): Caderninho.abrir(loja, "", true)), "coisa_caderno", 44)
	var b_mapa := _botao(ir, Dados.t("pausa_mapa"), func(): loja.delivery.abrir_mapa())
	if ResourceLoader.exists(ICONE_MAPA):
		b_mapa.icon = load(ICONE_MAPA)
		b_mapa.add_theme_constant_override("icon_max_width", 44)
	Tema.por_icone(_botao(ir, Dados.t("pausa_especial"), func(): loja.abrir_tela(_nova_especial())), "hamburguer", 44)
	var evo := _botao(ir, Dados.t("pausa_evolucao"), func(): TelaEvolucao.abrir(loja))
	evo.name = "Evolucao"
	Tema.por_icone(evo, "estrela_xp", 44)
	Tema.por_icone(_botao(ir, Dados.t("pausa_conquistas"), _on_conquistas), "estrela", 44)
	var roupa := _botao(ir, Dados.t("pausa_guarda_roupa"), func(): loja.abrir_guarda_roupa())
	roupa.name = "GuardaRoupa"
	Tema.por_icone(roupa, "chapeu_bone", 44)
	var bt_opcoes := _botao(ir, Dados.t("pausa_opcoes"), func(): loja.abrir_tela(_novas_opcoes()))
	bt_opcoes.name = "Opcoes"
	Tema.por_icone(bt_opcoes, "camera_primeira", 44)
	_bt_toque = _botao(opcoes, "", _on_toque)
	if OS.is_debug_build():  # ferramenta de quem faz o jogo, não de quem joga
		_botao(opcoes, Dados.t("pausa_visuais"), _on_visuais)
	_botao(ir, Dados.t("pausa_menu"), _on_menu)
	opcoes.add_child(Tema.rotulo(Dados.t("pausa_som"), 24, Tema.DESTAQUE))
	for canal in Som.CANAIS:
		opcoes.add_child(_volume(canal))
	opcoes.add_child(HSeparator.new())
	_bt_graficos = _botao(opcoes, "", _on_graficos)
	_dica_graficos = Tema.rotulo("", 17, Tema.fraco(0.7))
	_dica_graficos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica_graficos.custom_minimum_size.x = 430
	opcoes.add_child(_dica_graficos)
	_bt_vida = _botao(opcoes, "", func():
		Graficos.definir_vida(VidaCidade.DENSIDADES[(VidaCidade.DENSIDADES.find(Graficos.vida) + 1) % VidaCidade.DENSIDADES.size()])
		_atualizar())
	_bt_vida.name = "DensidadeDaCidade"
	_bt_dicas = _botao(opcoes, "", func():
		Jogo.dicas_ligadas = not Jogo.dicas_ligadas
		_atualizar())
	_bt_desempenho = _botao(opcoes, "", _on_desempenho)
	_bt_desempenho.name = "Medidor"
	_bt_comida = _botao(opcoes, "", _on_comida)
	var aviso := Tema.rotulo(Dados.t("pausa_aviso_save"), 18, Tema.fraco(0.7))
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(aviso)
	_atualizar()
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS


func _botao(coluna: Container, texto: String, ao_apertar: Callable) -> Button:
	var b := Tema.botao(texto, ao_apertar, Vector2(430, 58))
	coluna.add_child(b)
	return b


## Volume de um canal: arrasta e já ouve; fica salvo no aparelho (Som).
func _volume(canal: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var nome := Tema.rotulo(Dados.t("som_" + canal.to_lower()), 20)
	nome.custom_minimum_size.x = 120
	h.add_child(nome)
	var s := HSlider.new()
	s.name = "Volume" + canal
	s.max_value = 1.0
	s.step = 0.05
	s.value = Som.volume(canal)
	s.custom_minimum_size = Vector2(0, 44)  # alvo pro dedo
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(s)
	var pct := Tema.rotulo("%d%%" % roundi(s.value * 100.0), 20)
	pct.custom_minimum_size.x = 60
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(pct)
	s.value_changed.connect(func(v: float):
		Som.definir_volume(canal, v)
		pct.text = "%d%%" % roundi(v * 100.0))
	s.drag_ended.connect(func(_m): Visuais.tocar("pop_ui" if canal != "Vozes" else "resmungo_feliz"))
	return h


func _atualizar() -> void:
	_bt_dicas.text = Dados.t("pausa_dicas_sim" if Jogo.dicas_ligadas else "pausa_dicas_nao")
	_bt_graficos.text = Dados.t("pausa_graficos", {"qual": Graficos.nome()})
	_dica_graficos.text = Dados.t("graficos_dica_" + Graficos.modo)
	_bt_vida.text = Dados.t("pausa_vida", {"qual": Dados.t("vida_dens_" + Graficos.vida)})
	_bt_toque.text = Dados.t("pausa_toque", {"estado": Dados.t("ligado") if Jogo.usar_toque() else Dados.t("desligado")})
	_bt_desempenho.text = Dados.t("pausa_desempenho", {"estado": Dados.t("ligado") if Jogo.mostrar_desempenho else Dados.t("desligado")})
	_bt_comida.text = Dados.t("pausa_comida", {"qual": "KayKit" if Visuais.comida_kaykit else "Marin"})


## Teste: troca o visual da comida (vale pra tudo que aparecer daqui pra frente).
func _on_comida() -> void:
	Visuais.comida_kaykit = not Visuais.comida_kaykit
	if loja.bancada != null:
		loja.bancada._atualizar_pilha()
		loja.bancada._atualizar_palitos()
		loja.bancada._atualizar_tabua()
	_atualizar()


func _on_graficos() -> void:
	Graficos.definir(Graficos.proxima())
	_atualizar()


func _on_desempenho() -> void:
	Jogo.mostrar_desempenho = not Jogo.mostrar_desempenho
	_atualizar()


func _on_toque() -> void:
	Jogo.controles_toque = 0 if Jogo.usar_toque() else 1
	if is_instance_valid(loja.tutorial):
		loja.tutorial._escrever()
	_atualizar()


func _on_conquistas() -> void:
	var t := TelaConquistas.new()
	t.loja = loja
	loja.abrir_tela(t)


func _on_visuais() -> void:
	var t := TelaVisuais.new()
	t.loja = loja
	loja.abrir_tela(t)


func _on_menu() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _exit_tree() -> void:
	# indo pra outra tela que também pausa (pausa <-> receitas), o jogo continua parado
	if loja == null or not loja.tem_tela_aberta() or loja._tela_aberta == self:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func _novas_opcoes() -> TelaOpcoes:
	var t := TelaOpcoes.new()
	t.loja = loja
	return t.vindo_da_pausa()


func _nova_especial() -> TelaEspecial:
	var t := TelaEspecial.new()
	t.loja = loja
	return t
