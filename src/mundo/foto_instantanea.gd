class_name FotoInstantanea
extends Control
## Clique: a tela sem a HUD vira um cartão de foto que aparece, fica um instante e cai.

const TAM := Vector2(420, 300)


static func tirar(loja: Loja) -> void:
	loja.ui.visible = false
	loja.mundo_vivo.na_foto(false)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(loja):
		return
	var img := loja.get_viewport().get_texture().get_image()
	loja.ui.visible = true
	loja.mundo_vivo.na_foto(true)
	var alto := img.get_height() * 0.8
	var largo := alto * TAM.x / TAM.y
	img = img.get_region(Rect2i(int((img.get_width() - largo) / 2.0), int(img.get_height() * 0.1), int(largo), int(alto)))
	img.resize(int(TAM.x), int(TAM.y))
	var f := FotoInstantanea.new()
	f._foto = ImageTexture.create_from_image(img)
	loja.ui.add_child(f)


var _foto: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var tela := get_viewport_rect().size
	var cartao := PanelContainer.new()
	cartao.mouse_filter = MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#FFFDF7")
	s.set_content_margin_all(16)
	s.set_corner_radius_all(6)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 12
	cartao.add_theme_stylebox_override("panel", s)
	add_child(cartao)
	var col := AppKit.coluna(cartao, 8)
	var img := TextureRect.new()
	img.texture = _foto
	col.add_child(img)
	var l := AppKit.rot(Dados.t("mv_foto_legenda"), 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	cartao.size = cartao.get_combined_minimum_size()
	cartao.pivot_offset = cartao.size / 2.0
	cartao.position = (tela - cartao.size) / 2.0
	cartao.rotation = -0.06
	var clarao := ColorRect.new()
	clarao.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	clarao.mouse_filter = MOUSE_FILTER_IGNORE
	clarao.color = Color(1, 1, 1, 0.0 if Acesso.calma else 0.9)
	add_child(clarao)
	var tw := create_tween()
	tw.tween_property(clarao, "color:a", 0.0, 0.35)
	tw.parallel().tween_property(cartao, "scale", Vector2.ONE, 0.25).from(Vector2.ONE * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.7)
	tw.tween_property(cartao, "position:y", tela.y + 60.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
