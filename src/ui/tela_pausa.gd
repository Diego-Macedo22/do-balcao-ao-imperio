class_name TelaPausa
extends TelaBase

const ICONE_MAPA := "res://assets/ui/icones/interface/icone_mapa.png"

var _bt_toque: Button
var _bt_vista: Button
var _bt_desempenho: Button
var _bt_comida: Button
var _bt_graficos: Button
var _dica_graficos: Label


func montar() -> void:
	titulo.text = Dados.t("pausa_titulo")
	painel.custom_minimum_size = Vector2(560, 0)
	conteudo.add_child(Tema.botao(Dados.t("pausa_continuar"), fechar, Vector2(480, 68)))
	conteudo.add_child(Tema.botao(Dados.t("pausa_receitas"), func(): loja.abrir_receitas(true), Vector2(480, 68)))
	if Jogo.dia > 0:
		conteudo.add_child(Tema.botao(Dados.t("pausa_caderninho"), _on_caderninho, Vector2(480, 68)))
	var b_mapa := Tema.botao(Dados.t("pausa_mapa"), func(): loja.delivery.abrir_mapa(), Vector2(480, 68))
	if ResourceLoader.exists(ICONE_MAPA):
		b_mapa.icon = load(ICONE_MAPA)
		b_mapa.add_theme_constant_override("icon_max_width", 44)
	conteudo.add_child(b_mapa)
	conteudo.add_child(Tema.botao(Dados.t("pausa_especial"), func(): loja.abrir_tela(_nova_especial()), Vector2(480, 68)))
	conteudo.add_child(Tema.botao(Dados.t("pausa_conquistas"), _on_conquistas, Vector2(480, 68)))
	conteudo.add_child(Tema.botao(Dados.t("pausa_visuais"), _on_visuais, Vector2(480, 68)))
	_bt_graficos = Tema.botao("", _on_graficos, Vector2(480, 68))
	conteudo.add_child(_bt_graficos)
	_dica_graficos = Tema.rotulo("", 16, Color(Tema.TEXTO, 0.7))
	_dica_graficos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica_graficos.custom_minimum_size.x = 480
	conteudo.add_child(_dica_graficos)
	_bt_vista = Tema.botao("", _on_vista, Vector2(480, 68))
	conteudo.add_child(_bt_vista)
	_bt_toque = Tema.botao("", _on_toque, Vector2(480, 68))
	conteudo.add_child(_bt_toque)
	_bt_desempenho = Tema.botao("", _on_desempenho, Vector2(480, 68))
	conteudo.add_child(_bt_desempenho)
	_bt_comida = Tema.botao("", _on_comida, Vector2(480, 68))
	conteudo.add_child(_bt_comida)
	conteudo.add_child(Tema.botao(Dados.t("pausa_menu"), _on_menu, Vector2(480, 68)))
	conteudo.add_child(Tema.rotulo(Dados.t("pausa_aviso_save"), 18, Color(Tema.TEXTO, 0.7)))
	_atualizar()
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS


func _atualizar() -> void:
	_bt_graficos.text = Dados.t("pausa_graficos", {"qual": Graficos.nome()})
	_dica_graficos.text = Dados.t("graficos_dica_" + Graficos.qualidade)
	_bt_vista.text = Dados.t("pausa_vista", {"qual": Dados.t("vista_" + Jogo.vista)})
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


func _on_vista() -> void:
	loja.trocar_vista()
	_atualizar()


func _on_toque() -> void:
	Jogo.controles_toque = 0 if Jogo.usar_toque() else 1
	_atualizar()


func _on_conquistas() -> void:
	var t := TelaConquistas.new()
	t.loja = loja
	loja.abrir_tela(t)


func _on_visuais() -> void:
	var t := TelaVisuais.new()
	t.loja = loja
	loja.abrir_tela(t)


func _on_caderninho() -> void:
	var t := TelaCaderninho.new()
	t.loja = loja
	t.da_pausa = true
	loja.abrir_tela(t)


func _on_menu() -> void:
	Jogo.salvar()  # com a loja aberta, o "Continuar" volta nesta hora do dia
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


func _nova_especial() -> TelaEspecial:
	var t := TelaEspecial.new()
	t.loja = loja
	return t
