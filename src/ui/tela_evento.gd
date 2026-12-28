class_name TelaEvento
extends TelaBase
## Popup de momento importante (ex.: primeira contratação). Não é um botão qualquer: é um evento.

var texto_titulo := ""
var texto := ""
var noite := false


func montar() -> void:
	titulo.text = texto_titulo
	Tema.letra(titulo, 40)
	painel.custom_minimum_size = Vector2(700, 0)
	conteudo.add_child(CenaLoja.criar(noite, 480.0, "acenar"))
	conteudo.move_child(titulo, 1)
	var l := Tema.rotulo(texto, 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(l)
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(Tema.botao(Dados.t("evento_ok"), fechar, Vector2(260, 72)))
	painel.pivot_offset = painel.get_combined_minimum_size() / 2.0
	painel.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(painel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
