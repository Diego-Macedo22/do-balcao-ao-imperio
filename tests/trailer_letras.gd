extends Node
## As letras do trailer em PNG transparente: a logo e as legendas, na fonte do jogo.
## xvfb-run -a godot --rendering-method gl_compatibility res://tests/trailer_letras.tscn -- <pasta> nome=texto[|tamanho] ...

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for x in a.slice(1):
		var nome := x.get_slice("=", 0)
		var resto := x.get_slice("=", 1)
		var v := SubViewport.new()
		v.transparent_bg = true
		v.size = Vector2i(1920, 420)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		if resto == "LOGO":
			v.size = Vector2i(1540, 476)
			var t := TextureRect.new()
			var img := Image.new()
			img.load_svg_from_string(FileAccess.get_file_as_string("res://assets/ui/logo_curvas.svg"), 1.4)
			t.texture = ImageTexture.create_from_image(img)
			v.add_child(t)
		else:
			var l := Label.new()
			l.text = resto.get_slice("|", 0)
			l.size = v.size
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_override("font", Tema.fonte(true))
			var t := int(resto.get_slice("|", 1)) if "|" in resto else 92
			l.add_theme_font_size_override("font_size", t)
			l.add_theme_color_override("font_color", Color("#FFF6E3"))
			l.add_theme_color_override("font_outline_color", Color("#4A2414"))
			l.add_theme_constant_override("outline_size", int(t * 0.3))
			l.add_theme_color_override("font_shadow_color", Color(0.1, 0.04, 0.02, 0.45))
			l.add_theme_constant_override("shadow_offset_x", 0)
			l.add_theme_constant_override("shadow_offset_y", 7)
			l.add_theme_constant_override("shadow_outline_size", int(t * 0.3))
			v.add_child(l)
		for k in 4:
			await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/%s.png" % [a[0], nome])
		v.queue_free()
	get_tree().quit()
