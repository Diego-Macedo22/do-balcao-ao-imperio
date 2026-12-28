class_name TelaAtendimentoVarejo
extends TelaBase
## Atender quem chamou: ouvir o que a pessoa quer, medir o pé de quem não sabe o número, dizer a coisa certa sobre o produto
## e ir buscar (ou indicar outro). Atendimento bem feito vende mais e deixa nota melhor.

var cliente: ClienteVarejo
var ajuda := 0.15  # só de ter ido até lá
var _conversou := false
var _resolvido := false
var _area: HBoxContainer
var _medindo := false
var _cm := 0.0


func montar() -> void:
	titulo.text = "#%d · %s" % [cliente.numero, cliente.nome_perfil()]
	_area = linha()
	_area.custom_minimum_size = Vector2(1120, 500)
	refazer()


func fechar() -> void:
	if not _resolvido and is_instance_valid(cliente) and cliente.estado == "chamando":
		cliente.reservado = false
	super()


func _serve_medir() -> bool:
	return str(Mercadoria.tipo(cliente.op["p"]).get("prova", "")) == "banco" and not cliente._sabe_o_pe()


func refazer() -> void:
	for x in _area.get_children():
		x.queue_free()
	var id := str(cliente.op["p"])
	# --- quem é
	var esq := AppKit.coluna(_area, 8, false)
	esq.custom_minimum_size.x = 380
	var c := AppKit.cartao(esq)
	c.add_child(AppKit.paragrafo("“%s”" % cliente.pergunta(), 22, Tema.DESTAQUE))
	c.add_child(AppKit.paragrafo(Dados.t("vperfil_dica_" + str(cliente.f["perfil"])), 17, Tema.fraco(0.85)))
	AppKit.par(c, Dados.t("vat_gasta"), Dados.t("vat_verba_%d" % clampi(int(float(cliente.f["verba"]) / 150.0), 0, 3)), Tema.TEXTO, 18)
	if str(cliente.f.get("time", "")) != "":
		AppKit.par(c, Dados.t("vat_time"), str(Campeonato.time(cliente.f["time"]).get("nome", "")), Tema.TEXTO, 18)
	var conf := AppKit.cartao(esq)
	conf.add_child(AppKit.rot(Dados.t("vat_vontade"), 18, Tema.fraco(0.8)))
	AppKit.barra(conf, clampf(Fregues.chance(cliente.f, id, ajuda), 0.0, 1.0), Tema.SUCESSO, 18.0)
	# --- o produto
	var dir := AppKit.coluna(_area, 8)
	var p := AppKit.cartao(dir)
	var h := AppKit.linha(p, 14)
	h.add_child(FotoProduto.criar(id, int(cliente.op["c"]), 150))
	var d := AppKit.coluna(h, 3)
	d.add_child(AppKit.rot(Mercadoria.nome(id), 25, Tema.DESTAQUE))
	d.add_child(AppKit.paragrafo(Mercadoria.descricao(id), 17, Tema.fraco(0.8)))
	d.add_child(AppKit.rot("R$ " + Dados.reais(Mercadoria.preco(id)), 23))
	d.add_child(AppKit.paragrafo(" · ".join((Mercadoria.produto(id).get("tags", []) as Array).map(func(t): return Dados.t("vtag_" + str(t)))), 16, AppKit.VERDE))
	if _serve_medir():
		_medir(dir)
		return
	if not _conversou:
		_conversa(dir)
	_entrega(dir)


# --- Medir o pé -----------------------------------------------------------------------------------

## Do comprimento do pé pro número brasileiro (a mesma conta das tabelas das lojas, arredondada).
static func numero_do_cm(cm: float) -> int:
	return roundi(cm * 1.5 + 1.0)


func _medir(pai: Control) -> void:
	var c := AppKit.cartao(pai, Color("#DCEBF7"))
	var tem: bool = loja.pecas.any(func(o): return is_instance_valid(o) and o is MedidorPe)
	if _cm == 0.0:
		_cm = (int(cliente.tam) - 1.0) / 1.5 + (0.0 if tem else loja._rng.randf_range(-0.35, 0.35))
	c.add_child(AppKit.paragrafo(Dados.t("vat_medir_com" if tem else "vat_medir_sem"), 18))
	c.add_child(_Regua.new(_cm, not tem))
	var h := AppKit.linha(c, 8)
	var certo := int(cliente.tam)
	var ini := certo - 1 - int(cliente.numero / 4) % 3
	for n in range(ini, ini + 4):
		AppKit.botao(h, str(n), _chutar.bind(n), Tema.DESTAQUE, Vector2(96, 60), 26).name = "Num_%d" % n


func _chutar(n: int) -> void:
	cliente.mediu = true
	if n == int(cliente.tam):
		ajuda += 0.3
		Eventos.avisar(Dados.t("vat_acertou", {"n": n}), "bom")
		Visuais.tocar("encaixe_bom", -3.0)
		cliente.devolver_coracoes(4.0)
	else:
		ajuda -= 0.15
		Eventos.avisar(Dados.t("vat_errou", {"n": n, "c": cliente.tam}), "ruim")
		cliente.paciencia -= cliente.paciencia_max * 0.2
	refazer()


## O pé em cima da régua. Sem o medidor a régua é uma trena torta: dá pra errar.
class _Regua extends Control:
	var cm := 26.0
	var torta := false

	func _init(p_cm: float, p_torta: bool) -> void:
		cm = p_cm
		torta = p_torta
		custom_minimum_size = Vector2(640, 128)

	func _draw() -> void:
		var x0 := 40.0
		var por_cm := (size.x - 90.0) / 14.0  # de 19 a 33 cm: o calcanhar está no zero, fora da folha
		var f := Tema.fonte()
		draw_rect(Rect2(x0 - 14, 84, size.x - 52, 34), Color("#E3B21B") if torta else Color("#C3CBD1"))
		for i in 29:
			var v := 19.0 + i * 0.5
			var x := x0 + (v - 19.0) * por_cm
			draw_line(Vector2(x, 84), Vector2(x, 100 if i % 2 == 0 else 92), Color("#2A2E3A"), 2.0)
			if i % 2 == 0:
				draw_string(f, Vector2(x - 20, 115), str(int(v)), HORIZONTAL_ALIGNMENT_CENTER, 40, 15, Color("#2A2E3A"))
		# números BR na régua de cima
		for n in range(30, 50):
			var x := x0 + ((n - 1.0) / 1.5 - 19.0) * por_cm
			if x > x0 - 10 and x < size.x - 40:
				draw_string(f, Vector2(x - 20, 80), str(n), HORIZONTAL_ALIGNMENT_CENTER, 40, 14, Color("#2F6FD6") if not torta else Color("#8a7a50"))
		var ponta := x0 + (cm - 19.0) * por_cm
		var pele := Color("#E8B48C")
		draw_rect(Rect2(0, 20, ponta - 22, 38), pele)
		draw_circle(Vector2(ponta - 16, 36), 16, pele)
		for i in 4:
			draw_circle(Vector2(ponta - 22 - i * 5, 52 + i * 2.5), 7.5 - i, pele)
		draw_line(Vector2(ponta, 10), Vector2(ponta, 100), Color("#D9382E"), 3.0)


# --- Conversa -------------------------------------------------------------------------------------

## O que pesa pra essa pessoa: "qualidade", "preco" ou "uso".
static func o_que_pesa(f: Dictionary) -> String:
	if float(f["preco"]) >= 1.0:
		return "preco"
	return "qualidade" if float(f["gosto"]) >= 2.2 else "uso"


func _conversa(pai: Control) -> void:
	var c := AppKit.cartao(pai)
	c.add_child(AppKit.rot(Dados.t("vat_falar"), 19, Tema.DESTAQUE))
	var h := AppKit.linha(c, 8)
	var id := str(cliente.op["p"])
	var tags: Array = Mercadoria.produto(id).get("tags", ["pratico"])
	for assunto in ["qualidade", "preco", "uso"]:
		var b := AppKit.botao(h, Dados.t("vat_arg_" + assunto, {"tag": Dados.t("vtag_" + str(tags[0])).to_lower()}), _argumento.bind(assunto), Tema.CREME, Vector2(220, 78), 17)
		b.name = "Arg_" + assunto
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _argumento(assunto: String) -> void:
	_conversou = true
	var certo := assunto == o_que_pesa(cliente.f)
	ajuda += 0.45 if certo else 0.1
	cliente.falar(Dados.t("vat_gostou" if certo else "vat_tanto_faz"), 3.0, "feliz" if certo else "")
	Eventos.avisar(Dados.t("vat_gostou" if certo else "vat_tanto_faz"), "bom" if certo else "")
	Visuais.tocar("encaixe_bom" if certo else "pop_ui", -3.0)
	refazer()


# --- Entregar, buscar, indicar --------------------------------------------------------------------

func _entrega(pai: Control) -> void:
	var c := AppKit.cartao(pai)
	var id := str(cliente.op["p"])
	var onde := Mercadoria.onde_tem(cliente.op, cliente.tam)
	var tam := Mercadoria.texto_tam(cliente.tam)
	var h := AppKit.linha(c, 10)
	match onde:
		"vaga":
			AppKit.botao(h, Dados.t("vat_entregar", {"tam": tam}), func():
				if _resolvido:
					return  # toque repetido enquanto a tela fecha
				_resolvido = true
				cliente.receber(ajuda)
				fechar(), Tema.SUCESSO, Vector2(330, 62), 21).name = "Entregar"
		"estoque":
			AppKit.botao(h, Dados.t("vat_buscar", {"tam": tam, "n": Mercadoria.reserva(Mercadoria.chave(id, cliente.op["c"], cliente.tam))}), func():
				if _resolvido:
					return  # toque repetido enquanto a tela fecha
				_resolvido = true
				cliente.reservado = false
				cliente.esperar_busca("jogador", ajuda)
				fechar(), Tema.SUCESSO, Vector2(330, 62), 21).name = "Buscar"
		_:
			h.add_child(AppKit.rot(Dados.t("vat_nao_tem", {"tam": tam}), 20, AppKit.VERMELHO))
	AppKit.botao(h, Dados.t("vat_recusar"), func():
		if _resolvido:
			return  # toque repetido enquanto a tela fecha
		_resolvido = true
		cliente.reservado = false
		cliente.acabou()
		fechar(), Tema.CREME, Vector2(220, 62), 18).name = "Recusar"
	var outros := LojaVarejo.alternativas(cliente, 3)
	if outros.is_empty():
		return
	c.add_child(AppKit.rot(Dados.t("vat_indicar"), 18, Tema.fraco(0.8)))
	var g := AppKit.linha(c, 8)
	for op: Dictionary in outros:
		var b := AppKit.botao(g, "", _indicar.bind(op), Tema.CREME, Vector2(212, 92))
		b.name = "Indicar_" + str(op["p"])
		var hh := HBoxContainer.new()
		hh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		hh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hh)
		hh.add_child(FotoProduto.criar(op["p"], op["c"], 72))
		var l := AppKit.paragrafo("%s\nR$ %s" % [Mercadoria.nome(op["p"]), Dados.reais(Mercadoria.preco(op["p"]))], 15)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hh.add_child(l)


## Topa trocar se o outro chama quase tanto quanto o que ele escolheu (ou se o dele não tem).
func _indicar(op: Dictionary) -> void:
	var tinha := Mercadoria.onde_tem(cliente.op, cliente.tam) != ""
	if tinha and Fregues.interesse(cliente.f, op["p"]) < Fregues.interesse(cliente.f, cliente.op["p"]) * 0.7:
		ajuda -= 0.05
		Eventos.avisar(Dados.t("vat_prefere"), "")
		refazer()
		return
	if not tinha:
		Mercadoria.registrar_falta(cliente.op["p"])
	cliente.trocar_por(op)
	ajuda += 0.1
	Eventos.avisar(Dados.t("vat_topou"), "bom")
	refazer()
