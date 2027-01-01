class_name BalcaoCompra
extends RefCounted
## A tela da compra de um usado (PechinchaUsado) dentro da TelaOficina: quem está vendendo, a conversa, o laudo do exame, a oferta e os
## argumentos. Serve também pra joia, que traz o laudo dela.

const TONS := {"ele": Color("#FFFFFF"), "eu": Color("#CDE9C8")}


## Uma fala da pechincha, com uma das variações. `tipo`: "abre", "pista", "aceitou"... As de jeito têm o jeito no nome.
static func fala(tipo: String, n: PechinchaUsado, rng: RandomNumberGenerator) -> String:
	var v := {"v": Dados.reais(n.pede)}
	var k := "pz_%s_%s_%d" % [tipo, n.jeito, 1 + rng.randi() % 2]
	if Dados.textos.has(k):
		return Dados.t(k, v)
	return Dados.t("pz_%s_%d" % [tipo, 1 + rng.randi() % PechinchaUsado.VARIA], v)


static func abrir(t: TelaOficina, n: PechinchaUsado) -> void:
	t._neg = n
	t._oferta = snappedf(n.pede * 0.5, 5.0 if n.pede >= 40.0 else 1.0)
	t._conversa = [["ele", fala("abre", n, t.loja._rng)]]
	t._pista = fala("pista", n, t.loja._rng)
	desenhar(t)


static func desenhar(t: TelaOficina) -> void:
	var n := t._neg
	t._painel(true)
	t.limpar_conteudo()
	t.titulo.text = Dados.t("of_neg_titulo")
	var h := AppKit.linha(t.conteudo, 16)
	var esq := AppKit.coluna(h, 6, false)
	esq.custom_minimum_size.x = 210
	esq.add_child(_retrato(t))
	var hum := AppKit.rot(Dados.t("pz_clima_" + n.clima_id()), 17, Tema.fraco(0.85))
	hum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	esq.add_child(hum)
	AppKit.barra(esq, n.clima, Color("#D9534F").lerp(AppKit.VERDE, n.clima), 12.0)
	var vida := AppKit.rot("❤".repeat(maxi(n.paciencia, 0)) if not n.ultima else Dados.t("pz_pegar_largar"), 18, Tema.ALERTA if n.ultima else Tema.DESTAQUE)
	vida.name = "Paciencia"
	vida.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	esq.add_child(vida)
	var dir := AppKit.coluna(h, 8)
	dir.custom_minimum_size.x = 620
	dir.add_child(AppKit.paragrafo("👀 " + t._pista, 17, Tema.fraco(0.8)))
	for f: Array in t._conversa.slice(-3):  # as últimas falas, a de agora maior
		var agora: bool = is_same(f, t._conversa[-1])
		var b := AppKit.linha(dir, 0)
		var c := AppKit.cartao(b, TONS[f[0]], 10)
		var l := AppKit.paragrafo(f[1], 21 if agora else 16, Tema.DESTAQUE if agora else Tema.fraco(0.75))
		c.add_child(l)
		var folga := Control.new()
		folga.custom_minimum_size.x = 60
		b.add_child(folga)
		if f[0] == "eu":
			b.move_child(folga, 0)
	var a := AppKit.cartao(dir, Color("#DCEBF7"), 10)
	t._por_laudo(a)
	if n.acabou():
		AppKit.botao(t.conteudo, Dados.t("fechar"), t.fechar, Tema.SUCESSO, Vector2(300, 62), 22).name = "Pronto"
		return
	var args := HFlowContainer.new()
	args.add_theme_constant_override("h_separation", 8)
	args.add_theme_constant_override("v_separation", 8)
	t.conteudo.add_child(args)
	for id: String in n.disponiveis():
		var b := AppKit.botao(args, Dados.t("pz_arg_" + id, {"n": n.argumentos}), func(): argumentar(t, id), Color("#F3D9A4"), Vector2(0, 50), 17)
		b.name = "Defeito" if id == "defeito" else "Arg_" + id
	if n.raro and not n.sabe_raro and n.conhece >= 0.9:
		AppKit.botao(args, "💎 " + Dados.t("pz_contar"), func(): contar(t), Color("#D7C6F2"), Vector2(0, 50), 17).name = "Contar"
	var o := AppKit.linha(t.conteudo, 8)
	o.alignment = BoxContainer.ALIGNMENT_CENTER
	var grande := 25.0 if n.pede >= 60.0 else 5.0
	var pouco := 5.0 if n.pede >= 60.0 else 1.0
	if n.pede >= 600.0:
		grande = 100.0
		pouco = 20.0
	for d: float in [-grande, -pouco, 0.0, pouco, grande]:
		if d == 0.0:
			var l := AppKit.rot("R$ " + Dados.reais(t._oferta), 30, Tema.DESTAQUE)
			l.custom_minimum_size.x = 170
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			o.add_child(l)
		else:
			AppKit.botao(o, "%+d" % int(d), func():
				t._oferta = clampf(t._oferta + d, 1.0, n.pede)
				desenhar(t), Tema.CREME, Vector2(76, 56), 22)
	AppKit.botao(o, Dados.t("of_neg_oferecer"), t._oferecer, Tema.SUCESSO, Vector2(170, 56), 21).name = "Oferecer"
	AppKit.botao(o, Dados.t("pz_pagar", {"v": Dados.reais(n.pede)}), func():
		t._oferta = n.pede
		t._oferecer(), Tema.CREME, Vector2(190, 56), 18).name = "Pagar"
	AppKit.botao(o, Dados.t("of_neg_nao"), func(): t._fim_negocio(false), Tema.CREME, Vector2(140, 56), 18).name = "Recusar"


static func argumentar(t: TelaOficina, id: String) -> void:
	var r := t._neg.argumentar(id)
	if r == "":
		return
	var rng := t.loja._rng
	t._conversa.append(["eu", Dados.t("pz_digo_%s_%d" % [id, 1 + rng.randi() % 2])])
	t._conversa.append(["ele", Dados.t("pz_%s_%s" % [id, r], {"v": Dados.reais(t._neg.pede)}) if id != "defeito" else fala("viu", t._neg, rng)])
	t._oferta = minf(t._oferta, t._neg.pede)
	if t._neg.foi_embora:  # recolheu a peça e foi
		t._fim_negocio(false)
		return
	Visuais.tocar("resmungo_bravo" if r == "azeda" else ("encaixe_bom" if r == "cola" else "resmungo_medio"), -8.0)
	desenhar(t)


static func contar(t: TelaOficina) -> void:
	if not t._neg.contar_que_e_raro():
		return
	Jogo.penalizar_reputacao(-0.05)  # penalidade ao contrário: conta pra fama e avisa a tela
	t._conversa.append(["eu", Dados.t("pz_digo_raro")])
	t._conversa.append(["ele", Dados.t("pz_raro_obrigado", {"v": Dados.reais(t._neg.pede)})])
	desenhar(t)


## Quem está vendendo, de verdade, com a cara do clima. Sem cliente (Demo & Testes), um freguês qualquer.
static func _retrato(t: TelaOficina) -> Control:
	var id := "cliente_normal"
	if t.cliente != null and is_instance_valid(t.cliente):
		id = str(t.cliente._modelo_id)
		t.set_meta("vendedor", id)
	elif t.has_meta("vendedor"):
		id = str(t.get_meta("vendedor"))
	var r := RetratoGente.new()
	r.custom_minimum_size = Vector2(200, 180)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.stretch = true
	r._corpo = Visuais.modelo("personagem", id if Visuais.existe("personagem", id) else "cliente_normal", "", Vector3(0.6, 1.6, 0.6))
	r._corpo.rotation.y = 0.25  # de frente pra quem compra
	var n := t._neg
	if n.foi_embora or n.clima < 0.25 or n.estado == "ofendido":
		Cara.zangar(r._corpo, true)
	elif n.estado in ["baixa", "recusou", "ultima"] and not n.fechou:
		Cara.ficar_serio(r._corpo, true)
	return r
