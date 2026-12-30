class_name TelaCaderninho
extends TelaBase
## O caderninho do balcão: uma página por freguês (vínculo, o que deve, o de sempre, o que já aconteceu) e a primeira
## página, da rua (quanto está pendurado, do que a casa tem fama, o que andam dizendo). Só leitura: cobrar é cara a cara.

const RUA := "_rua"

var foco := ""
var _voltar_pausa := false
var _lista: VBoxContainer
var _pagina: VBoxContainer
var _botoes := {}


## Quem já tem página: quem deve primeiro, depois os mais chegados.
static func conhecidos() -> Array:
	var ids: Array = Bairro.estado()["pessoas"].keys().filter(func(id): return Jogo.fixos.has(id))
	ids.sort_custom(func(a, b):
		var da := float(Bairro.pessoa(a)["deve"]) > 0.0
		var db := float(Bairro.pessoa(b)["deve"]) > 0.0
		return da if da != db else Bairro.vinculo(a) > Bairro.vinculo(b))
	return ids


## Aberto pelo menu de pausa: fechar volta pra ele.
func vindo_da_pausa() -> TelaCaderninho:
	_voltar_pausa = true
	return self


func _on_fechar() -> void:
	if _voltar_pausa and loja != null:
		loja.abrir_pausa()
	else:
		fechar()


func montar() -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	titulo.text = Dados.t("bai_caderninho")
	var corpo := AppKit.linha(conteudo, 20)
	corpo.custom_minimum_size = Vector2(1080, 470)
	var esq := AppKit.linha(corpo, 0)
	esq.custom_minimum_size.x = 330
	_lista = AppKit.rolagem(esq)
	_pagina = AppKit.rolagem(corpo)
	_aba(RUA, Dados.t("bai_pagina_rua"))
	for id: String in conhecidos():
		var deve := float(Bairro.pessoa(id)["deve"])
		_aba(id, Bairro.nome(id) + ("  ·  R$ " + Dados.reais(deve) if deve > 0.0 else ""))
	mostrar(foco if _botoes.has(foco) else RUA)


func _aba(id: String, texto: String) -> void:
	var b := AppKit.botao(_lista, texto, mostrar.bind(id), Tema.CREME, Vector2(300, 56), 20)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	_botoes[id] = b


func mostrar(id: String) -> void:
	foco = id
	for k in _botoes:
		Tema.pintar_botao(_botoes[k], Color("#F2B872") if k == id else Tema.CREME)
	for f in _pagina.get_children():
		_pagina.remove_child(f)
		f.queue_free()
	if id == RUA:
		_da_rua()
	else:
		_da_pessoa(id)


func _da_rua() -> void:
	var c := AppKit.cartao(_pagina)
	var s: Dictionary = Bairro.estado()["soma"]
	AppKit.par(c, Dados.t("bai_pendurado"), "R$ " + Dados.reais(Bairro.na_rua()), AppKit.VERMELHO if Bairro.na_rua() > 0.0 else Tema.TEXTO, 21)
	AppKit.par(c, Dados.t("bai_recebido"), "R$ " + Dados.reais(float(s.get("recebido", 0.0))), AppKit.VERDE)
	AppKit.par(c, Dados.t("bai_perdoado"), "R$ " + Dados.reais(float(s.get("perdoado", 0.0))))
	var f := AppKit.cartao(_pagina)
	f.add_child(AppKit.rot(Dados.t("bai_fama_" + Bairro.fama()) if Bairro.fama() != "" else Dados.t("bai_fama_nenhuma"), 23, Tema.DESTAQUE))
	for k in Bairro.EIXOS:
		var h := AppKit.linha(f)
		var n := AppKit.rot(Dados.t("bai_eixo_" + k), 18)
		n.custom_minimum_size.x = 170
		h.add_child(n)
		AppKit.barra(h, float(Bairro.estado()["fama"].get(k, 0.0)) / 100.0, Color("#F2A541"))
	var b := AppKit.cartao(_pagina)
	b.add_child(AppKit.rot(Dados.t("bai_dizem"), 21, Tema.DESTAQUE))
	var l := Bairro.boatos_de(Jogo.dia)
	if l.is_empty():
		b.add_child(AppKit.paragrafo(Dados.t("bai_ninguem_diz"), 18, Tema.fraco(0.75)))
	for x in l:
		b.add_child(AppKit.paragrafo(Bairro.texto_boato(x), 19))
	var lembrancas: Array = Conversas.estado()["lembrancas"]
	if lembrancas.is_empty():
		return
	var m := AppKit.cartao(_pagina)  # o mural: o que as conversas deixaram
	m.name = "Lembrancas"
	m.add_child(AppKit.rot(Dados.t("cv_lembrancas"), 21, Tema.DESTAQUE))
	for x: Dictionary in lembrancas:
		m.add_child(AppKit.paragrafo(Dados.t("bai_linha", {"dia": int(x["dia"]), "t": Dados.t("cv_lembranca_" + str(x["k"]))}), 18))


func _da_pessoa(id: String) -> void:
	var p := Bairro.pessoa(id)
	var h: Dictionary = Jogo.fixos.get(id, {})
	var topo := AppKit.linha(_pagina, 18)
	topo.add_child(Bairro.retrato(id, 130.0))
	var v := AppKit.coluna(topo, 6)
	v.add_child(AppKit.rot(Bairro.nome(id), 28, Tema.DESTAQUE))
	v.add_child(AppKit.rot(Dados.t("bai_degrau_%d" % Bairro.degrau(id)), 20))
	AppKit.barra(v, Bairro.vinculo(id) / 10.0, Color("#E0607E"))
	v.add_child(AppKit.rot(Dados.t("bai_visitas", {"n": int(h.get("visitas", 0)), "dia": int(h.get("dia", 0))}), 17, Tema.fraco(0.75)))
	var c := AppKit.cartao(_pagina)
	var deve := float(p["deve"])
	if deve > 0.0:
		c.add_child(AppKit.rot(Dados.t("bai_deve_desde", {"valor": Dados.reais(deve), "dia": int(p.get("desde", 0))}), 22, AppKit.VERMELHO))
		var estado := "bai_conta_sumido" if int(p.get("sumido_ate", 0)) > 0 else "bai_conta_perdido" if bool(p.get("perdido", false)) \
			else "bai_conta_atrasado" if Bairro.atrasado(id) else "bai_conta_prazo"
		c.add_child(AppKit.paragrafo(Dados.t(estado, {"dia": int(p.get("vence", 0))}), 18))
	else:
		c.add_child(AppKit.rot(Dados.t("bai_nada_deve"), 20, AppKit.VERDE))
	c.add_child(AppKit.paragrafo(Dados.t(_palavra(id)), 18, Tema.fraco(0.85)))
	var costume: Dictionary = p.get("pedido", {})
	if not costume.is_empty():
		var q := Pedido.new()
		q.receita = str(costume["receita"])
		q.sem = costume.get("sem", [])
		q.mais = costume.get("mais", [])
		q.fritas = bool(costume.get("fritas", false))
		q.bebida = str(costume.get("bebida", ""))
		c.add_child(AppKit.paragrafo(Dados.t("bai_o_de_sempre", {"pedido": q.resumo()}), 20))
	var fatos: Array = p["fatos"]
	for i in range(fatos.size() - 1, -1, -1):
		_pagina.add_child(AppKit.paragrafo(Dados.t("bai_linha", {"dia": int(fatos[i]["d"]), "t": Bairro.texto_fato(fatos[i])}), 18))


## A palavra dele, só pelo que já se viu: sem fiado nenhum, ninguém sabe.
static func _palavra(id: String) -> String:
	if int(Bairro.pessoa(id).get("fiados", 0)) == 0:
		return "bai_palavra_nova"
	var n := Bairro.confianca(id)
	return "bai_palavra_boa" if n >= 75 else "bai_palavra_media" if n >= 45 else "bai_palavra_ruim"


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_fechar()
