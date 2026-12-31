class_name TelaRastreio
extends TelaBase
## "Cadê o meu pacote?" Achar o código na lista, ler por onde ele anda e responder. Quem inventa resposta perde o freguês; quem conta que
## o pacote ainda está aqui ganha um dia pra se redimir.

const RESPOSTAS := ["loja", "estrada", "entregue"]

var cliente: ClienteCorreios
var _lista: HBoxContainer
var _ficha: VBoxContainer
var _botoes: HBoxContainer
var _respondeu := false


func montar() -> void:
	titulo.text = Dados.t("cor_ras_titulo")
	var fala := Tema.rotulo("“" + cliente.pergunta() + "”", 22)
	fala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.custom_minimum_size.x = 640
	conteudo.add_child(fala)
	_lista = HBoxContainer.new()
	_lista.alignment = BoxContainer.ALIGNMENT_CENTER
	_lista.add_theme_constant_override("separation", 8)
	conteudo.add_child(_lista)
	for p in parecidos():
		var b := Tema.botao(Correio.codigo(p), _abrir_ficha.bind(p), Vector2(118, 64))
		b.name = "Cod_%d" % int(p["id"])
		_lista.add_child(b)
	_ficha = VBoxContainer.new()
	_ficha.custom_minimum_size = Vector2(640, 168)
	_ficha.alignment = BoxContainer.ALIGNMENT_CENTER
	conteudo.add_child(_ficha)
	_ficha.add_child(_centrado(Dados.t("cor_ras_ache"), 20, Tema.fraco(0.8)))
	_botoes = linha()
	_botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	for r: String in RESPOSTAS:
		var b := Tema.botao(Dados.t("cor_ras_r_" + r), _responder.bind(r), Vector2(208, 72))
		b.name = "R_" + r
		b.disabled = true
		_botoes.add_child(b)


func _centrado(t: String, tam: int, cor := Tema.TEXTO) -> Label:
	var l := Tema.rotulo(t, tam, cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## O dele e mais quatro, misturados sempre do mesmo jeito.
func parecidos() -> Array:
	var id := int(cliente.pacote["id"])
	var outros := Correio.pacotes().values().filter(func(p): return p["etapa"] != "chegada" and int(p["id"]) != id) + Correio.livro().filter(func(p): return int(p["id"]) != id)
	outros.sort_custom(func(a, b): return absi(int(a["id"]) - id) < absi(int(b["id"]) - id))
	var r := outros.slice(0, 4) + [cliente.pacote]
	r.sort_custom(func(a, b): return int(a["id"]) * 7 % 11 < int(b["id"]) * 7 % 11)
	return r


func _abrir_ficha(p: Dictionary) -> void:
	for c in _ficha.get_children():
		c.queue_free()
	Visuais.tocar("pop_ui", -8.0)
	_ficha.add_child(_centrado("%s · %s → %s" % [Correio.codigo(p), Correio.conteudo(p), Correio.nome_destino(str(p["destino"]))], 25))
	for t: String in passos(p):
		_ficha.add_child(_centrado(t, 20, Tema.fraco(0.9)))
	for b in _botoes.get_children():
		(b as Button).disabled = false
	_encaixar.call_deferred()


## A história dele em até quatro linhas.
static func passos(p: Dictionary) -> Array:
	if p.has("como"):
		return ["✔ " + Dados.t("cor_ras_saiu", {"d": Correio.nome_destino(str(p["destino"]))}), "✔ " + Dados.t("cor_ras_chegou" if p["como"] == "ok" else "cor_ras_acidente", {"n": int(p["dia"])})]
	var r := ["✔ " + Dados.t("cor_ras_recebido", {"n": int(p["dia"])})]
	if p["etapa"] == "recebido":
		r.append("… " + Dados.t("cor_ras_embalar"))
	elif p["etapa"] == "pronto":
		r.append_array(["✔ " + Dados.t("cor_ras_embalado"), "… " + Dados.t("cor_ras_na_loja")])
	else:
		r.append_array(["✔ " + Dados.t("cor_ras_embalado"), "✔ " + Dados.t("cor_ras_saiu", {"d": Correio.nome_destino(str(p["lugar"]))}), "… " + Dados.t("cor_ras_chega", {"n": int(p["chega"])})])
	return r


func _responder(r: String) -> void:
	if _respondeu:
		return
	_respondeu = true
	var c := cliente
	fechar()
	if is_instance_valid(c) and c.estado == "caixa":
		c.ajudou_jogador = true
		c.informado(r == Correio.pe(c.pacote), 0.9)


func _exit_tree() -> void:
	if not _respondeu and is_instance_valid(cliente):
		cliente.reservado = false
