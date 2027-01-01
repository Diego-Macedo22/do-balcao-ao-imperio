class_name TelaSucata
extends TelaBase
## Um monte de sucata aberto: quatro peças à vista e duas mãos. O jogador escolhe o que leva (o que falta no robô ou o que vale mais).

const MAOS := 2

var chave := ""
var ao_levar: Callable
var achadas: Array = []
var marcadas: Array = []
var _cartoes: Array = []
var _bt: Button


func montar() -> void:
	titulo.text = Dados.t("rob_sucata_titulo")
	if achadas.is_empty():
		achadas = Robotica.sucata(chave)
	painel.custom_minimum_size.x = 920
	conteudo.add_child(AppKit.paragrafo(Dados.t("rob_sucata_como", {"n": MAOS}), 20))
	var h := AppKit.linha(conteudo, 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for k in achadas.size():
		var p: Dictionary = achadas[k]
		var b := Tema.botao("", func(): marcar(k), Vector2(212, 290))
		b.name = "Peca_%d" % k
		h.add_child(b)
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		TelaRobotica.ficha_peca(v, p, 110.0)
		_cartoes.append(b)
	_bt = AppKit.botao(conteudo, "", levar, Tema.SUCESSO, Vector2(360, 66), 24)
	_bt.name = "Levar"
	_bt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_pintar()


func marcar(k: int) -> void:
	if marcadas.has(k):
		marcadas.erase(k)
	else:
		if marcadas.size() >= MAOS:
			marcadas.pop_front()
		marcadas.append(k)
	_pintar()


func _pintar() -> void:
	for k in _cartoes.size():
		Tema.pintar_botao(_cartoes[k], Color("#CFE8C4") if marcadas.has(k) else Tema.CREME)
	_bt.text = Dados.t("rob_sucata_levar", {"n": marcadas.size(), "t": MAOS})
	_bt.disabled = marcadas.is_empty()


func levar() -> void:
	if marcadas.is_empty():
		return
	Robotica.levar_sucata(chave, marcadas.map(func(k): return achadas[k]))
	Visuais.tocar("encaixe_bom", -4.0)
	if ao_levar.is_valid():
		ao_levar.call()
	fechar()
