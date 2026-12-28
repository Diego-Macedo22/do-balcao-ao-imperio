class_name CartaoMundo
extends PanelContainer
## Na HUD, embaixo do quadro do dia: só o evento que está acontecendo ou a missão que se está seguindo, com o progresso,
## o tempo e uma setinha que aponta o lugar.

var mundo: MundoVivo
var _icone: TextureRect
var _nome: Label
var _texto: Label
var _barra: ProgressBar
var _segundos: Label
var _seta: Control
var _metros: Label
var _linha_seta: HBoxContainer
var _alvo: Variant = null
var _tw: Tween


func _ready() -> void:
	name = "CartaoMundo"
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Tema.cartao(10))
	custom_minimum_size.x = 268
	visible = false
	var h := AppKit.linha(self, 8)
	h.mouse_filter = MOUSE_FILTER_IGNORE
	_icone = PainelReceita.imagem("missoes", 44)
	_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_icone)
	var col := AppKit.coluna(h, 2)
	col.mouse_filter = MOUSE_FILTER_IGNORE
	_nome = Tema.rotulo("", 19, Tema.DESTAQUE)
	_nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_nome.custom_minimum_size.x = 190
	col.add_child(_nome)
	_texto = Tema.rotulo("", 17)
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size.x = 190
	col.add_child(_texto)
	_barra = ProgressBar.new()
	_barra.custom_minimum_size.y = 10
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.step = 0.0
	_barra.mouse_filter = MOUSE_FILTER_IGNORE
	for par in [["background", Tema.CREME.darkened(0.12)], ["fill", Color("#58B368")]]:
		var s := StyleBoxFlat.new()
		s.bg_color = par[1]
		s.set_corner_radius_all(5)
		_barra.add_theme_stylebox_override(par[0], s)
	var h_tempo := AppKit.linha(col, 6)
	h_tempo.mouse_filter = MOUSE_FILTER_IGNORE
	_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_tempo.add_child(_barra)
	_segundos = Tema.rotulo("", 17)
	_segundos.autowrap_mode = TextServer.AUTOWRAP_OFF
	h_tempo.add_child(_segundos)
	_linha_seta = AppKit.linha(col, 6)
	_linha_seta.mouse_filter = MOUSE_FILTER_IGNORE
	_seta = Control.new()
	_seta.custom_minimum_size = Vector2(26, 26)
	_seta.mouse_filter = MOUSE_FILTER_IGNORE
	_seta.draw.connect(func():
		_seta.draw_circle(Vector2(13, 13), 13.0, Tema.DESTAQUE)
		_seta.draw_colored_polygon(seta(Vector2(13, 13), 8.5, _angulo()), Color.WHITE))
	_linha_seta.add_child(_seta)
	_metros = Tema.rotulo("", 17)
	_metros.autowrap_mode = TextServer.AUTOWRAP_OFF
	_linha_seta.add_child(_metros)
	set_process(false)


## O desenho de uma seta gordinha apontando pro ângulo (0 = direita).
static func seta(c: Vector2, r: float, angulo: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v: Vector2 in [Vector2(1, 0), Vector2(0.05, 0.95), Vector2(0.05, 0.36), Vector2(-0.95, 0.36), Vector2(-0.95, -0.36), Vector2(0.05, -0.36), Vector2(0.05, -0.95)]:
		p.append(c + (v * r).rotated(angulo))
	return p


## Pra que lado da tela fica o alvo: pra cima é pra frente.
func _angulo() -> float:
	if _alvo == null:
		return 0.0
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var d := (_alvo as Vector3) - mundo.loja.jogador.global_position
	var frente := -cam.global_transform.basis.z
	if absf(frente.y) > 0.95:  # câmera de cima
		frente = cam.global_transform.basis.y
	return Vector2(d.x, d.z).angle() - Vector2(frente.x, frente.z).angle() - PI / 2.0


func _process(_delta: float) -> void:
	_seta.queue_redraw()


## Chamado pelo relógio do MundoVivo.
func atualizar() -> void:
	var l := mundo.loja
	var e := mundo.evento
	var a := Missoes.seguida()
	var oferta := str(Missoes.estado()["seguindo"]) if e == null and a.is_empty() and mundo.alvo() != null else ""
	# sem missão nem evento, a meta do caminho do ramo (depois dos primeiros passos)
	var meta := Caminho.atual() if e == null and a.is_empty() and oferta == "" and not is_instance_valid(l.tutorial) and Negocio.atual().eh_varejo() else {}
	visible = mundo.ativo() and l.modo_obra == null and l.hud._acao.visible and l.hud._tickets.visible and (e != null or not a.is_empty() or oferta != "" or not meta.is_empty())
	_alvo = mundo.alvo() if visible else null
	set_process(visible and _alvo != null)
	if not visible:
		return
	if e != null:
		_por(str(e.cfg["icone"]), Dados.t("mv_ev_" + e.id), e.texto(), e.resta / e.tempo, e.resta)
	elif not meta.is_empty():
		var x := Caminho.andamento(meta)
		_por("estrela", Dados.t("caminho_titulo"), Caminho.texto(meta) + ("  %d/%d" % [mini(int(x[0]), int(x[1])), x[1]] if int(x[1]) > 1 else ""), clampf(float(x[0]) / float(x[1]), 0.0, 1.0) if int(x[1]) > 1 else -1.0)
	elif oferta != "":
		_por(Missoes.icone(oferta), Missoes.titulo(oferta), Dados.t("mv_obj_ajudar", {"nome": Missoes.nome_de(str(Missoes.def(oferta)["quem"]))}), -1.0)
	else:
		var m := Missoes.meta(a["id"])
		var texto := Missoes.objetivo(a) if Missoes.vale_aqui(Missoes.def(a["id"])["ramos"]) else Dados.t("mv_em_unidade")
		if a.has("resta"):
			_por(Missoes.icone(a["id"]), Missoes.titulo(a["id"]), texto, float(a["resta"]) / float(a["tempo"]), float(a["resta"]))
		else:
			_por(Missoes.icone(a["id"]), Missoes.titulo(a["id"]), texto, float(a["n"]) / m if m > 1 else -1.0)
	_linha_seta.visible = _alvo != null
	if _alvo != null:
		_metros.text = Dados.t("mv_a_metros", {"m": int((_alvo as Vector3).distance_to(l.jogador.global_position))})
	var q := l.hud.get_node("Estado") as Control
	position = Vector2(q.position.x, l.hud.pe_do_quadro() + 10.0)
	reset_size()


func _por(icone: String, nome: String, texto: String, f: float, segundos := -1.0) -> void:
	_icone.texture = Visuais.icone(icone)
	_nome.text = nome
	_segundos.visible = segundos >= 0.0
	_segundos.text = "%d s" % ceili(segundos)
	_texto.text = texto
	_barra.visible = f >= 0.0
	_barra.value = f
	_barra.modulate = Color("#FF8A6B") if segundos >= 0.0 and f < 0.25 else Color.WHITE


## Andou: o cartão dá um pulinho.
func pulsar() -> void:
	if Acesso.calma or not visible:
		return
	pivot_offset = size / 2.0
	if _tw != null:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "scale", Vector2(1.07, 1.07), 0.08)
	_tw.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
