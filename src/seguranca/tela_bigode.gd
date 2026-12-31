class_name TelaBigode
extends TelaBase
## Uma palavrinha com o Seu Bigode: o que ele disse e as respostas, na metade de baixo da tela (o jogo espera). Fechar sem responder não
## acontece nada: ele fica falando sozinho. Também é a carta que ele deixou cair (sem opções, só o "entendi").
##
## Cada opção: {t, nota, f}. Depois da escolha a tela fecha e a reação acontece na rua, com ele.

var fala := ""
var opcoes: Array = []
var sem_resposta := Callable()
var carta := false
var cabeca := ""  # título (vazio: o nome dele)
var _respondeu := false


static func abrir(p_loja: Loja, p_fala: String, p_opcoes: Array, p_titulo := "", p_sem := Callable(), p_carta := false) -> TelaBigode:
	var t := TelaBigode.new()
	t.loja = p_loja
	t.fala = p_fala
	t.opcoes = p_opcoes
	t.cabeca = p_titulo
	t.sem_resposta = p_sem
	t.carta = p_carta
	p_loja.abrir_tela(t)
	return t


func montar() -> void:
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fundo.color = Color(0, 0, 0, 0.18)
	_centro.anchor_top = 0.0 if carta else 0.42
	titulo.text = cabeca if cabeca != "" else Dados.t("bg_nome")
	painel.custom_minimum_size = Vector2(760 if carta else 1040, 0)
	var h := AppKit.linha(conteudo, 20)
	if not carta:
		var r := RetratoGente.new()
		r.custom_minimum_size = Vector2(150, 150)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.stretch = true
		r._corpo = Bairro._de_frente("seu_bigode")
		h.add_child(r)
	var col := AppKit.coluna(h, 12)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := AppKit.paragrafo(fala, 24 if carta else 26)
	p.custom_minimum_size.x = 700 if carta else 800
	col.add_child(p)
	var bts := AppKit.linha(conteudo, 12)
	bts.name = "Opcoes"
	for i in opcoes.size():
		var o: Dictionary = opcoes[i]
		var nota := str(o.get("nota", ""))
		var b := AppKit.botao(bts, ("" if Jogo.usar_toque() or opcoes.size() == 1 else "%d.  " % (i + 1)) + str(o["t"]) + ("\n(" + nota + ")" if nota != "" else ""),
			responder.bind(i), Tema.LANCHONETE_CREME, Vector2((700.0 if carta else 1000.0) / opcoes.size() - 12.0, 92), 20)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Visuais.tocar("pop_ui", -4.0)
	if not carta:
		Visuais.tocar("resmungo_grave", -6.0)


func responder(i: int) -> void:
	if _respondeu:
		return
	_respondeu = true
	loja.fechar_tela()
	var f: Callable = opcoes[i]["f"] if i >= 0 and i < opcoes.size() else sem_resposta
	if f.is_valid():
		f.call()


## Outra tela tomou o lugar: ele fica sem resposta.
func _exit_tree() -> void:
	if not _respondeu:
		_respondeu = true
		_sem.call_deferred(sem_resposta)


static func _sem(f: Callable) -> void:
	if f.is_valid():
		f.call()


func _on_fechar() -> void:
	responder(-1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		responder(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_1
		if n >= 0 and n < opcoes.size():
			get_viewport().set_input_as_handled()
			responder(n)
