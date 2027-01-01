class_name TelaDespacho
extends TelaBase
## Antes da van sair: o que vai por cada rota, quanto pesa e quanto custa de combustível. Rota com um pacotinho só pode esperar a próxima
## viagem ("Fica"). Quem quiser, arruma a carga antes: sai em ordem, gasta menos e volta mais cedo.

var van: VanCorreio
var _lista: VBoxContainer
var _rodape: Label
var _bt_ir: Button
var _bt_arrumar: Button
var _bt_dirigir: Button


func montar() -> void:
	titulo.text = Dados.t("cor_desp_titulo")
	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 8)
	conteudo.add_child(_lista)
	_rodape = Tema.rotulo("", 22)
	_rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(_rodape)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	conteudo.add_child(h)
	_bt_arrumar = Tema.botao(Dados.t("cor_desp_arrumar"), _arrumar, Vector2(300, 72))
	_bt_arrumar.name = "Arrumar"
	Tema.pintar_botao(_bt_arrumar, Tema.CREME)
	h.add_child(_bt_arrumar)
	_bt_dirigir = Tema.botao(Dados.t("cor_desp_dirigir"), _dirigir, Vector2(220, 72))
	_bt_dirigir.name = "Dirigir"
	Tema.pintar_botao(_bt_dirigir, Tema.DESTAQUE)
	h.add_child(_bt_dirigir)
	_bt_ir = Tema.botao(Dados.t("cor_desp_ir"), _ir, Vector2(300, 72))
	_bt_ir.name = "Ir"
	Tema.pintar_botao(_bt_ir, Tema.SUCESSO)
	h.add_child(_bt_ir)
	atualizar()


func atualizar() -> void:
	for c in _lista.get_children():
		_lista.remove_child(c)
		c.queue_free()
	var i := 0
	for d: String in Correio.rotas_da_van():
		i += 1
		var ps := Correio.em("van", d)
		var kg := 0.0
		for p in ps:
			kg += float(p["peso"])
		var l := HBoxContainer.new()
		l.add_theme_constant_override("separation", 12)
		_lista.add_child(l)
		var cor := ColorRect.new()
		cor.color = Correio.cor_destino(d)
		cor.custom_minimum_size = Vector2(14, 64)
		l.add_child(cor)
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 470
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		l.add_child(v)
		v.add_child(Tema.rotulo("%d. %s" % [i, Correio.nome_destino(d)], 25))
		var pressa := ps.filter(func(p): return p["expresso"]).size()
		v.add_child(Tema.rotulo(Dados.t("cor_desp_linha", {"n": ps.size(), "kg": ("%.1f" % kg), "d": int(Correio.destino(d)["dias"]), "v": Dados.reais(float(Correio.destino(d)["combustivel"]))}) +
			(" · " + Dados.t("cor_desp_pressa", {"n": pressa}) if pressa > 0 else ""), 18, Tema.fraco(0.85)))
		var b := Tema.botao(Dados.t("cor_desp_fica"), _fica.bind(d), Vector2(120, 64))
		b.name = "Fica_" + d
		l.add_child(b)
	var arrumada := van != null and van.arrumada != ""
	_rodape.text = Dados.t("cor_desp_total", {"n": Correio.na_van(), "c": int(Correio.veiculo()["cabe"]), "kg": "%.0f" % Correio.peso_na_van(), "k": int(Correio.veiculo().get("kg", 60)),
		"v": Dados.reais(Correio.combustivel() * (Correio.num("combustivel_ordem", 0.75) if arrumada and van.arrumada == "perfeito" else 1.0))})
	_bt_ir.disabled = Correio.na_van() == 0
	_bt_arrumar.visible = not arrumada and (Correio.na_van() >= 4 or not Volume.na_van().is_empty())
	_bt_dirigir.visible = not Correio.em("van", "bairro").is_empty()
	_encaixar.call_deferred()


## Desce da van e espera a próxima, na gaiola (ou no chão da loja, se a rota não tem gaiola).
func _fica(d: String) -> void:
	for p in Correio.em("van", d):
		if Volume.eh(p):  # o grande não cabe em gaiola: volta pra calçada
			p.erase("casa")
			(loja as LojaCorreios).por_no_balcao(p, null)
			continue
		Correio.por(p, "gaiola", d)
	(loja as LojaCorreios)._assentar()
	Visuais.tocar("repor")
	if Correio.na_van() == 0:
		fechar()
	else:
		atualizar()


func _arrumar() -> void:
	(loja as LojaCorreios).arrumar_carga(van)  # abrir a outra tela já fecha esta


func _dirigir() -> void:
	var v := van
	var j: Jogador = loja.jogador
	fechar()
	v.dirigir(j)


func _ir() -> void:
	var v := van
	fechar()
	v.sair()
