class_name TelaFregues
extends TelaBase
## Uma palavrinha com o freguês: o que ele disse e duas ou três respostas. O jogo espera (ler com calma não queima lanche),
## a tela fecha na hora da escolha e a reação acontece no salão, com ele. Fechar sem responder escolhe a opção `padrao`:
## nenhuma conta fica no ar e o dia nunca espera por esta tela.
##
## Cada opção: {t: texto, nota: letrinha embaixo, cor: "bom", trava: true (aparece, mas não dá agora), f: Callable}.

var cliente: Cliente
var fala := ""
var opcoes: Array = []
var padrao := 0  # -1: usa `sem_resposta`
var sem_resposta := Callable()
var _respondeu := false


static func abrir(c: Cliente, p_fala: String, p_opcoes: Array, p_padrao := 0) -> TelaFregues:
	var t := TelaFregues.new()
	t.loja = c.loja
	t.cliente = c
	t.fala = p_fala
	t.opcoes = p_opcoes
	t.padrao = p_padrao
	c.loja.abrir_tela(t)
	return t


func montar() -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fundo.color = Color(0, 0, 0, 0.18)
	_centro.anchor_top = 0.42  # na metade de baixo: quem fala continua aparecendo em cima
	fechavel = false
	var id := str(cliente.fixo.get("id", ""))
	titulo.text = Conversas.nome_de(cliente)
	painel.custom_minimum_size = Vector2(1040, 0)
	var h := AppKit.linha(conteudo, 20)
	h.add_child(Bairro.retrato_de(cliente))
	var col := AppKit.coluna(h, 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := AppKit.paragrafo(fala, 25)
	p.custom_minimum_size.x = 800
	col.add_child(p)
	var deve := float(Bairro.pessoa(id).get("deve", 0.0)) if Bairro.cuida(id) else 0.0
	if deve > 0.0:
		col.add_child(AppKit.rot(Dados.t("bai_deve", {"valor": Dados.reais(deve)}), 19, AppKit.VERMELHO))
	var bts := AppKit.linha(conteudo, 12)  # lado a lado: cabe na metade de baixo em qualquer tela
	bts.name = "Opcoes"
	for i in opcoes.size():
		var o: Dictionary = opcoes[i]
		var nota := str(o.get("nota", ""))
		var b := AppKit.botao(bts, ("" if Jogo.usar_toque() else "%d.  " % (i + 1)) + str(o["t"]) + ("\n" + nota if nota != "" else ""), responder.bind(i),
			Tema.LANCHONETE_CREME if str(o.get("cor", "")) != "bom" else Color("#CFE8C6"), Vector2(1000.0 / opcoes.size() - 12.0, 92), 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = bool(o.get("trava", false))
	Visuais.tocar("pop_ui", -4.0)


func responder(i: int) -> void:
	if _respondeu or (i >= 0 and i < opcoes.size() and bool(opcoes[i].get("trava", false))):
		return
	_respondeu = true
	loja.fechar_tela()
	_cumprir(i)


func _cumprir(i: int) -> void:
	if not is_instance_valid(cliente) or not cliente.is_inside_tree():
		return
	var f: Callable = opcoes[i]["f"] if i >= 0 and i < opcoes.size() else sem_resposta
	if f.is_valid():
		f.call()


## Outra tela tomou o lugar, ou o jogador fechou: vale a resposta padrão, assim que a árvore assentar.
func _exit_tree() -> void:
	if not _respondeu:
		_respondeu = true
		if is_instance_valid(cliente):
			_responder_por_ele.call_deferred(cliente.get_instance_id(), opcoes[padrao]["f"] if padrao >= 0 and padrao < opcoes.size() else sem_resposta)


## Pelo número, e não pela referência: até lá o freguês pode ter saído da árvore junto com a loja.
static func _responder_por_ele(n: int, f: Callable) -> void:
	var c := instance_from_id(n) as Cliente
	if c != null and c.is_inside_tree() and f.is_valid():
		f.call()


func _on_fechar() -> void:
	responder(padrao)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		responder(padrao)
	elif event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_1
		if n >= 0 and n < opcoes.size():
			get_viewport().set_input_as_handled()
			responder(n)
