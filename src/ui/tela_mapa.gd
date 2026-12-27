class_name TelaMapa
extends TelaBase
## Mapa da cidade: a cidade 2 vista de cima (uma foto tirada na hora, por uma câmera ortográfica que
## enxerga só o chão e as casas), com a loja, os endereços de delivery, os pedidos com o prazo correndo
## e a motinha do entregador indo e voltando. Abre falando com o entregador ou pela pausa.

const TAMANHO := Vector2(900, 470)
const METROS := 1250.0  # largura do mapa em metros (os endereços vão até uns 550 m da loja)
const CENTRO := Vector3(40, 0, 140)  # no meio dos endereços, não da loja
const CAMADA_CEU := 20  # a cúpula do céu sai da foto

var _foto: SubViewport
var _desenho: Control


func montar() -> void:
	titulo.text = Dados.t("mapa_titulo")
	Visuais.tocar("mapa_abrir")
	var caixa := Control.new()
	caixa.custom_minimum_size = TAMANHO
	caixa.clip_contents = true
	conteudo.add_child(caixa)
	_foto = fotografar(loja, TAMANHO)
	caixa.add_child(_foto)
	var tela := TextureRect.new()
	tela.texture = _foto.get_texture()
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if loja == null or loja.cidade == null:
		tela.visible = false  # sem a cidade: fundo liso com os pinos
		var fundo := ColorRect.new()
		fundo.color = Color("#CDE7B0")
		fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		caixa.add_child(fundo)
	caixa.add_child(tela)
	_desenho = _Pinos.new()
	_desenho.set("mapa", self)
	_desenho.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_desenho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(_desenho)
	var legenda := Tema.rotulo(Dados.t("mapa_legenda"), 18, Tema.fraco(0.75))
	legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	conteudo.add_child(legenda)


## A cidade vista de cima, uma foto só. O norte é sempre o da matriz, mesmo com a cidade girada em volta de uma filial.
static func fotografar(p_loja: Loja, tam: Vector2) -> SubViewport:
	var foto := SubViewport.new()
	foto.size = Vector2i(tam)
	foto.render_target_update_mode = SubViewport.UPDATE_ONCE
	foto.own_world_3d = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = METROS
	cam.near = 1.0
	cam.far = 900.0
	cam.cull_mask = 0xFFFFF & ~(1 << (CAMADA_CEU - 1))
	if p_loja != null and p_loja.ceu != null:
		# sem a névoa da distância (a câmera fica a 450 m) e com o chão do horizonte em volta da cidade
		if p_loja.ceu._ambiente != null:
			var env := p_loja.ceu._ambiente.duplicate() as Environment
			env.fog_enabled = false
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color("#A9C982")
			cam.environment = env
		for g in p_loja.ceu.find_children("*", "VisualInstance3D", true, false):
			if g.name != "ChaoHorizonte":
				(g as VisualInstance3D).layers = 1 << (CAMADA_CEU - 1)
	foto.add_child(cam)
	cam.transform = Cidade.da_matriz() * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), CENTRO + Vector3(0, 450, 0))
	return foto


## Metro do mundo (espaço da loja) -> pixel num mapa de tamanho `tam`.
static func ponto_no_mapa(p: Vector3, tam: Vector2) -> Vector2:
	var q := Cidade.da_matriz().affine_inverse() * p
	return tam / 2.0 + Vector2(q.x - CENTRO.x, q.z - CENTRO.z) * tam.x / METROS


func no_mapa(p: Vector3) -> Vector2:
	return ponto_no_mapa(p, TAMANHO)


func _process(_delta: float) -> void:
	if _desenho != null:
		_desenho.queue_redraw()


class _Pinos:
	extends Control
	var mapa: TelaMapa

	func _draw() -> void:
		var d: Delivery = mapa.loja.delivery if mapa.loja != null else null
		var fonte := ThemeDB.fallback_font
		var cores := {"perto": Color("#3DAA5C"), "medio": Color("#E8A33A"), "longe": Color("#D9534F")}
		if d != null:
			for e in d.enderecos():
				draw_circle(mapa.no_mapa(e["pos"]), 4.0, Color(cores.get(e["faixa"], Color.GRAY), 0.8))
		for id: String in Imperio.unidades():  # as outras unidades da rede
			var marca := str(Imperio.unidade(id)["terreno"])
			if id != Imperio.atual() and mapa.loja != null and mapa.loja.cidade != null and mapa.loja.cidade.marcadores.has(marca):
				var u := mapa.no_mapa(mapa.loja.cidade.marcadores[marca]["pos"])
				draw_circle(u, 9.0, Color("#7B4BB7"))
				draw_arc(u, 9.0, 0, TAU, 20, Color.WHITE, 2.0)
				draw_string(fonte, u + Vector2(12, 6), Imperio.nome(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Tema.TEXTO)
		var loja_px := mapa.no_mapa(Vector3(0, 0, 7))
		draw_circle(loja_px, 12.0, Tema.DESTAQUE)
		draw_arc(loja_px, 12.0, 0, TAU, 24, Color.WHITE, 3.0)
		draw_string(fonte, loja_px + Vector2(16, 6), Dados.t("mapa_sua_loja"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Tema.TEXTO)
		if mapa.loja != null and mapa.loja.mundo_vivo != null:  # missões: quem pede e pra onde ir
			for m: Array in mapa.loja.mundo_vivo.no_mapa():
				var ponta := mapa.no_mapa(m[0])
				draw_texture_rect(Visuais.icone(m[1]), Rect2(ponta - Vector2(17, 43), Vector2(34, 44)), false)
		if mapa.loja != null and mapa.loja.casas != null and mapa.loja.cidade != null:
			mapa.loja.casas.desenhar_no_mapa(self, mapa)
		if d == null:
			return
		var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
		for e in d.pedidos:
			if e["estado"] == "feito":
				continue
			var px := mapa.no_mapa(e["endereco"]["pos"])
			var cor: Color = cores.get(e["endereco"]["faixa"], Color.GRAY)
			draw_circle(px, 9.0 + 4.0 * pulso, Color(cor, 0.35))
			draw_circle(px, 8.0, cor)
			draw_arc(px, 8.0, 0, TAU, 20, Color.WHITE, 2.0)
			var resto := d.restante(e)
			var texto := "#%d  %s" % [(e["pedido"] as Pedido).numero, e["endereco"]["nome"]]
			if e["estado"] == "cozinha":
				texto += "  " + (Dados.t("mapa_prazo", {"s": int(ceil(resto))}) if resto > 0 else Dados.t("mapa_atrasado"))
			draw_string(fonte, px + Vector2(12, -8), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		for m in d.motoboys:
			var v := m.viagem
			if v.is_empty():
				continue
			var a := loja_px
			var b := mapa.no_mapa(v["endereco"]["pos"])
			draw_dashed_line(a, b, Color(1, 1, 1, 0.7), 2.0, 8.0)
			var moto := a.lerp(b, m.progresso())
			draw_circle(moto, 11.0, Color("#3A78C8"))
			draw_arc(moto, 11.0, 0, TAU, 20, Color.WHITE, 2.5)
			draw_string(fonte, moto + Vector2(-7, 6), "M", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
