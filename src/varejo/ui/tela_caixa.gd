class_name TelaCaixaVarejo
extends TelaBase
## Passar as compras: bipar cada peça, oferecer uma coisinha na boca do caixa e cobrar. Rápido e simpático vale nota.

var cliente: ClienteVarejo
var _bipados: Array[bool] = []
var _pago := false
var _t := 0.0
var _brinde: Dictionary = {}  # o que dá pra oferecer: {e, i, p, c}
var _ofereceu := false
var _area: VBoxContainer


func montar() -> void:
	titulo.text = Dados.t("vcx_titulo")
	for s in cliente.sacola:
		_bipados.append(false)
	_brinde = _coisinha()
	_area = AppKit.coluna(conteudo, 12)
	_area.custom_minimum_size = Vector2(860, 420)
	refazer()


func _process(delta: float) -> void:
	_t += delta


func fechar() -> void:
	if not _pago and is_instance_valid(cliente):
		cliente.reservado = false
	super()


## Um acessório barato, que dá pra pegar na hora, pra oferecer no caixa.
func _coisinha() -> Dictionary:
	var lista: Array = Mercadoria.opcoes().filter(func(op):
		var id := str(op["p"])
		return Mercadoria.preco(id) <= 60.0 and str(Mercadoria.tipo(id).get("categoria", "")) == "acessorios" \
			and not (cliente.f["levou"] as Array).has(str(Mercadoria.produto(id)["tipo"])) and Mercadoria.onde_tem(op, Fregues.tamanho(cliente.f, id)) != "")
	return lista[loja._rng.randi() % lista.size()] if not lista.is_empty() else {}


func refazer() -> void:
	for x in _area.get_children():
		x.queue_free()
	_area.add_child(AppKit.paragrafo(Dados.t("vcx_dica"), 18, Tema.fraco(0.8)))
	var esteira := HFlowContainer.new()
	esteira.add_theme_constant_override("h_separation", 10)
	esteira.add_theme_constant_override("v_separation", 10)
	esteira.custom_minimum_size.y = 190
	_area.add_child(esteira)
	var soma := 0.0
	for i in cliente.sacola.size():
		var s: Dictionary = cliente.sacola[i]
		var k := Mercadoria.abrir(s["k"])
		soma += float(s["preco"]) if _bipados[i] else 0.0
		var b := AppKit.botao(esteira, "", _bipar.bind(i), Tema.SUCESSO if _bipados[i] else Tema.CREME, Vector2(160, 176))
		b.name = "Item_%d" % i
		b.disabled = _bipados[i]
		var v := VBoxContainer.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(v)
		var f := FotoProduto.criar(k[0], k[1], 90)
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(f)
		var l := AppKit.paragrafo(Mercadoria.nome(k[0]) + " " + Mercadoria.texto_tam(k[2]), 14)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.max_lines_visible = 2
		v.add_child(l)
		var p := AppKit.rot("R$ " + Dados.reais(float(s["preco"])), 17, AppKit.VERDE)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(p)
	var visor := AppKit.cartao(_area, Color("#22302A"), 12)
	var t := AppKit.rot("R$ " + Dados.reais(soma), 40, Color("#8CF08A"))
	t.name = "Total"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	visor.add_child(t)
	var h := AppKit.linha(_area, 12)
	if not _brinde.is_empty() and not _ofereceu:
		AppKit.botao(h, Dados.t("vcx_oferecer", {"produto": Mercadoria.nome(_brinde["p"]), "v": Dados.reais(Mercadoria.preco(_brinde["p"]))}), _oferecer,
			Tema.CREME, Vector2(430, 62), 18).name = "Oferecer"
	var falta := _bipados.count(false)
	var c := AppKit.botao(h, Dados.t("vcx_cobrar") if falta == 0 else Dados.t("vcx_faltam", {"n": falta}), _cobrar, Tema.DESTAQUE, Vector2(330, 62), 22)
	c.name = "Cobrar"
	c.disabled = falta > 0


func _bipar(i: int) -> void:
	if _bipados[i]:
		return
	_bipados[i] = true
	Visuais.tocar("bip_caixa", -4.0)
	refazer()


func _oferecer() -> void:
	_ofereceu = true
	var id := str(_brinde["p"])
	var tam := Fregues.tamanho(cliente.f, id)
	if loja._rng.randf() < Fregues.chance(cliente.f, id, 0.3) * 0.65 and Mercadoria.pegar(_brinde, tam):
		var k := Mercadoria.chave(id, _brinde["c"], tam)
		Mercadoria.segurar(k)
		cliente.sacola.append({"p": id, "k": k, "preco": Mercadoria.preco(id)})
		Fregues.levou(cliente.f, id)
		_bipados.append(false)
		Eventos.avisar(Dados.t("vcx_levou_mais"), "bom")
	else:
		Eventos.avisar(Dados.t("vcx_nao_quis"), "")
	refazer()


func _cobrar() -> void:
	if _pago or _bipados.has(false):
		return
	_pago = true
	Visuais.tocar("sacola_papel", -4.0)
	cliente.reservado = false
	cliente.ajudou_jogador = true
	cliente.pagar(clampf(1.25 - _t / (6.0 + 3.0 * _bipados.size()) * 0.5, 0.2, 1.0))
	fechar()
