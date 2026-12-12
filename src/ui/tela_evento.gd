class_name TelaEvento
extends TelaBase
## Popup de momento importante (ex.: primeira contratação). Não é um botão qualquer: é um evento.

var texto_titulo := ""
var texto := ""


func montar() -> void:
	titulo.text = texto_titulo
	titulo.add_theme_font_size_override("font_size", 40)
	painel.custom_minimum_size = Vector2(700, 0)
	var l := Tema.rotulo(texto, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(l)
	var h := linha()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(Tema.botao(Dados.t("evento_ok"), fechar, Vector2(260, 72)))
	painel.pivot_offset = Vector2(350, 150)
	painel.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(painel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
