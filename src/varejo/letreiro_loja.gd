class_name LetreiroLoja
extends ObjetoLoja
## O letreiro da frente, com o nome que o jogador deu à loja.


func preparar() -> void:
	var l := Label3D.new()
	l.font = Tema.fonte(true)
	l.text = Imperio.nome(Imperio.atual()).to_upper()
	l.font_size = 120
	l.pixel_size = minf(0.0036, (tamanho.x - 1.4) / maxf(l.text.length() * 78.0, 1.0))
	l.modulate = Color(str(Identidade.atual()["letra"]))
	l.outline_size = 0
	l.shaded = false
	l.position = Vector3(0.35, tamanho.y * 0.5, tamanho.z / 2.0 + 0.02)
	add_child(l)
