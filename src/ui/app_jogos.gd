class_name AppJogos
extends RefCounted
## Computador da loja, app Jogos: por enquanto um fliperama só, o "Asfalto Neon" (AsfaltoNeon). A capa é a própria
## pista parada, com o recorde e o prêmio do dia; jogar troca a capa pelo jogo, dentro da mesma janela.


static func montar(tela: TelaComputador, area: VBoxContainer) -> void:
	_capa(tela, area)


static func _limpar(area: VBoxContainer) -> void:
	for f in area.get_children():
		area.remove_child(f)
		f.queue_free()


static func _capa(tela: TelaComputador, area: VBoxContainer) -> void:
	_limpar(area)
	var quadro := Control.new()
	quadro.name = "CapaAsfalto"
	quadro.clip_contents = true
	quadro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quadro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	quadro.custom_minimum_size = Vector2(640, 420)
	area.add_child(quadro)
	var arte := CapaAsfalto.new()
	arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quadro.add_child(arte)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 28)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", 6)
	quadro.add_child(v)
	var tit := Tema.rotulo(Dados.t("asfalto_titulo"), 72, Color("#f4f6f8"))
	tit.add_theme_color_override("font_outline_color", Color("#ff2e7e"))
	tit.add_theme_constant_override("outline_size", 14)
	v.add_child(tit)
	var baixo := [Tema.rotulo(Dados.t("asfalto_chamada"), 24, Color("#f4f6f8")),
		Tema.rotulo(Dados.t("asfalto_recorde", {"n": AsfaltoNeon.milhar(int(Jogo.contadores.get("asfalto_recorde", 0)))}), 28, Color("#ffd94d"))]
	if int(Jogo.contadores.get("asfalto_dia", -1)) != Jogo.dia:
		baixo.append(Tema.rotulo(Dados.t("asfalto_premio", {"n": 15}), 20, Color("#39ff6a")))
	for r: Label in baixo:
		r.add_theme_color_override("font_outline_color", Color("#0b0a24"))
		r.add_theme_constant_override("outline_size", 8)
		v.add_child(r)
	var folga := Control.new()
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(folga)
	var b := Tema.botao(Dados.t("asfalto_jogar"), func(): _jogar(tela, area), Vector2(280, 76))
	b.name = "BotaoJogar"
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(b)
	b.grab_focus.call_deferred()


static func _jogar(tela: TelaComputador, area: VBoxContainer) -> void:
	_limpar(area)
	var jogo := AsfaltoNeon.new()
	jogo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jogo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	jogo.custom_minimum_size = Vector2(640, 420)
	area.add_child(jogo)
	jogo.saiu.connect(func(): _capa.call_deferred(tela, area))


## A pista desenhada uma vez, sem rodar.
class CapaAsfalto extends AsfaltoNeon:
	func _ready() -> void:
		name = "Arte"
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		piloto_teste = true
		estado = "capa"
		andou = 700.0
		x = 1.2
		_usando = true
		carros = [{"z": 14.0, "x": -3.9, "tipo": 1}, {"z": 30.0, "x": 3.9, "tipo": 2}, {"z": 52.0, "x": 0.0, "tipo": 3}]
		set_process(false)
		set_process_input(false)

	func _notification(_o_que: int) -> void:
		pass

	func _placar(_w: float, _h: float) -> void:
		pass
