class_name Minimapa
extends Control
## O mapinha da rua: um círculo no canto direito, embaixo dos botões, com a cidade virando junto com a câmera.
## - A seta é o jogador (azul a pé, tomate na moto). O destino fora do círculo encosta na borda, do lado certo.
## - Embaixo, o cartão do guia: a próxima esquina, o nome do destino e quanto falta. Sem destino, a rua e o bairro.
## - Toque (ou M) abre o mapa grande. − e + (na tela do celular), roda do mouse, + − ou Z mudam o zoom.
## - Só existe na rua: dentro da loja, de casa e do Bigode o canto é das comandas.

const ZOOMS := [2.3, 1.25, 0.62]  # px por metro com o raio de 100
const RAIO := 98.0
const RAIO_MIN := 68.0
const CARTAO := 56.0
const LARGURA := 236.0

var loja: Loja
var raio := RAIO
var _p := PintorMapa.new()
var _lugares: Array = []
var _t := 0.0
var _alfa := 0.0
var _bt_mapa: Button
var _bt_mais: Button
var _bt_menos: Button
var _bairro := ""
var _rua := ""
var _painel := Tema.cartao(0)
var _circulo := PackedVector2Array()
var _pulso := 0.0
var _pintado := []  # como o mapa estava na última pintada
var _pintou_ha := 1.0


func _ready() -> void:
	name = "Minimapa"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	# os de zoom vêm antes do mapa: o dedo procura o botão nesta ordem (ControlesToque._botao_em)
	_bt_menos = Tema.botao_icone("diminuir", func(): zoom(1), 54.0)
	_bt_menos.name = "ZoomMenos"
	_bt_mais = Tema.botao_icone("aumentar", func(): zoom(-1), 54.0)
	_bt_mais.name = "ZoomMais"
	_bt_mapa = Button.new()
	_bt_mapa.name = "AbrirMapa"
	_bt_mapa.flat = true
	for e in ["normal", "hover", "pressed", "focus"]:
		_bt_mapa.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	_bt_mapa.pressed.connect(func(): TelaMapa.abrir(loja))
	for b: Button in [_bt_menos, _bt_mais, _bt_mapa]:
		b.focus_mode = Control.FOCUS_NONE
	for b: Button in [_bt_mapa, _bt_menos, _bt_mais]:  # os de zoom por cima do que abre o mapa
		add_child(b)
	for par: Array in [[_bt_mais, "+"], [_bt_menos, "−"]]:
		(par[0] as Button).icon = null
		(par[0] as Button).text = par[1]
		Tema.letra(par[0], 32)


## Na rua, a pé ou de moto, com a tela livre.
func deve_aparecer() -> bool:
	if loja == null or not loja.pronta or loja.cidade == null or loja.guia == null or loja.tem_tela_aberta() or loja.modo_obra != null:
		return false
	if not loja.hud._acao.visible or not loja.hud._tickets.visible:
		return false
	if loja.casas != null and loja.casas.dentro() or loja.rival != null and loja.rival.visitante != null:
		return false
	var p := loja.jogador.global_position
	return not loja.retangulo_lote().has_point(Vector2(p.x, p.z))


## Muda o zoom: -1 = mais perto, 1 = mais longe. `volta`: do último passa pro primeiro (tecla Z).
func zoom(passo: int, volta := false) -> void:
	var e := Guia.estado()
	var z := int(e["zoom"]) + passo
	e["zoom"] = posmod(z, ZOOMS.size()) if volta else clampi(z, 0, ZOOMS.size() - 1)
	Visuais.tocar("pop_ui", -10.0)


func _unhandled_input(ev: InputEvent) -> void:
	if not visible or not deve_aparecer():
		return
	var passo := 0
	if ev.is_action_pressed("mapa_mais") or ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
		passo = -1
	elif ev.is_action_pressed("mapa_menos") or ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		passo = 1
	elif ev.is_action_pressed("mapa_zoom"):
		zoom(1, true)
		get_viewport().set_input_as_handled()
	if passo != 0:
		zoom(passo)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var quer := deve_aparecer()
	_alfa = move_toward(_alfa, 1.0 if quer else 0.0, delta * (8.0 if quer else 14.0))
	visible = _alfa > 0.0 and (quer or not loja.tem_tela_aberta())
	if not visible:
		_pintado.clear()
		return
	modulate.a = _alfa
	_arrumar()
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		_lugares = LugaresMapa.todos(loja)
		var q := MapaCidade.para_o_mapa(loja.jogador.global_position, loja)
		_bairro = Dados.t("bairro_" + MapaCidade.bairro_em(q))
		var r := RuasCidade.rua_em(q)
		_rua = MapaCidade.nome_da_rua(str(r["rua"])) if float(r["d"]) < 14.0 else ""
	_pulso += delta
	# a vista: vai na frente quando corre, e o zoom muda macio
	var j := loja.jogador
	var alvo: float = ZOOMS[clampi(int(Guia.estado()["zoom"]), 0, ZOOMS.size() - 1)] * raio / 100.0
	if j.moto != null:
		alvo *= lerpf(1.0, 0.72, clampf(absf(j.moto.kmh()) / 58.0, 0.0, 1.0))
	_p.escala = alvo if _p.escala <= 0.0 or _alfa < 0.2 else lerpf(_p.escala, alvo, 1.0 - exp(-7.0 * delta))
	_p.giro = 0.0 if bool(Guia.estado()["norte"]) else -PI / 2.0 - MapaCidade.rumo_da_camera(loja)
	_p.meio = Vector2(size.x - raio, raio)
	_p.centro = MapaCidade.para_o_mapa(j.global_position, loja)
	_pintou_ha += delta
	if _vale_pintar():
		queue_redraw()


const PINTA_A_CADA := 0.048  # s: no celular, no máximo umas 20 vezes por segundo
const PINTA_SEMPRE := 0.4  # s: parado, só pra pôr em dia o que mudou nos lugares


## Cada pintada recorta os prédios e manda pra placa dezenas de desenhos novos, cada um criado e apagado.
## Parado olhando o mar não muda nada: só pinta quando o mapa andaria meio pixel ou giraria meio grau.
func _vale_pintar() -> bool:
	var rumo := MapaCidade.rumo_do_jogador(loja)
	var agora := [_p.centro * _p.escala, _p.giro, _p.escala, rumo, size, loja.jogador.moto != null, loja.guia.destino.get("ref", "")]
	var mudou: bool = _pintado.is_empty() or _pintado[4] != size or _pintado[5] != agora[5] or _pintado[6] != agora[6]
	if not mudou:
		if Jogo.usar_toque() and _pintou_ha < PINTA_A_CADA:
			return false
		mudou = _pintou_ha >= PINTA_SEMPRE or (not loja.guia.destino.is_empty() and not Acesso.calma) or (_pintado[0] as Vector2).distance_squared_to(agora[0]) > 0.25 \
				or absf(angle_difference(_pintado[1], agora[1])) > 0.009 or absf(float(_pintado[2]) - _p.escala) > 0.004 * _p.escala or absf(angle_difference(_pintado[3], rumo)) > 0.03
	if mudou:
		_pintado = agora
		_pintou_ha = 0.0
	return mudou


## Embaixo dos botões de cima, sem encostar no botão de ação: no celular o círculo encolhe o que precisar.
func _arrumar() -> void:
	var tela := get_parent_area_size()
	var hud := loja.hud
	var topo := 126.0
	if hud.botao_obra != null and hud.botao_obra.visible:
		topo = 186.0 if hud._bt_missoes == null or not hud._bt_missoes.visible else 200.0
	var toque := Jogo.usar_toque()
	var ate := tela.y - 170.0 - 110.0 * Acesso.escala_botoes - 10.0 if toque else tela.y - 40.0
	raio = clampf((ate - topo - CARTAO - 8.0) / 2.0, RAIO_MIN, RAIO)
	size = Vector2(LARGURA, raio * 2.0 + 8.0 + CARTAO)
	position = Vector2(tela.x - 16.0 - size.x, topo)
	_bt_mapa.position = Vector2(size.x - raio * 2.0, 0)
	_bt_mapa.size = Vector2(raio, raio) * 2.0
	for b: Button in [_bt_mais, _bt_menos]:
		b.visible = toque
		b.size = Vector2(54, 54)
	_bt_mais.position = Vector2(size.x - raio * 2.0 - 40.0, raio - 60.0)
	_bt_menos.position = Vector2(size.x - raio * 2.0 - 40.0, raio + 6.0)
	_painel.set_corner_radius_all(16)
	if _circulo.is_empty() or absf(_circulo[0].x - raio) > 0.1:
		_circulo.clear()
		for i in 56:
			_circulo.append(Vector2(raio, 0).rotated(TAU * i / 56.0))


## Até onde o mapa desce e onde ele começa à esquerda: a HUD arruma as comandas em volta.
func pe() -> float:
	return position.y + size.y


func _draw() -> void:
	if _circulo.is_empty():
		return
	var m := _p.meio
	var guia := loja.guia
	draw_circle(m + Vector2(0, 5), raio + 5.0, Color(0.25, 0.12, 0.05, 0.28), true, -1.0, true)
	draw_circle(m, raio + 5.0, Tema.BORDA, true, -1.0, true)
	draw_circle(m, raio + 3.0, Tema.SUPERFICIE, true, -1.0, true)
	draw_circle(m, raio, Color("#C5DFA0"), true, -1.0, true)
	var borda := PackedVector2Array()
	for v in _circulo:
		borda.append(m + v)
	_p.cidade(self, borda)
	_p.predios_vivos(self, loja, borda)
	var d := guia.destino
	if not d.is_empty():
		_p.rota(self, guia.adiante(), Color(d["cor"]).lerp(PintorMapa.COR_ROTA, 0.0), 6.0, raio - 3.0)
	var z := int(Guia.estado()["zoom"])
	var na_borda := []
	for l: Dictionary in _lugares:
		if l["ref"] == d.get("ref", "-"):
			continue
		var p := _p.na_tela(MapaCidade.para_o_mapa(l["pos"], loja))
		var fora := p.distance_to(m) > raio - 13.0
		if fora:
			if l["cat"] == "meus" and str(l["ref"]) in ["loja:", "moto:", "casa:" + Casa.atual()]:
				na_borda.append(l)
			continue
		if int(l["peso"]) <= z and str(l["cat"]) != "missoes":
			continue  # de longe, só o que importa
		PintorMapa.lugar(self, l, p, 24.0 if int(l["peso"]) < 3 else 28.0)
	for l: Dictionary in na_borda:
		var dir := (_p.na_tela(MapaCidade.para_o_mapa(l["pos"], loja)) - m).normalized()
		PintorMapa.lugar(self, l.merged({"pino": ""}, true), m + dir * (raio - 9.0), 19.0, false, 0.9)
	_p.eu(self, m, MapaCidade.rumo_do_jogador(loja), 10.0, loja.jogador.moto != null)
	if not d.is_empty():
		_destino(d, m)
	# o N na borda: pra que lado fica o mar
	var n := m + Vector2(0, -raio - 1.0).rotated(_p.giro)
	draw_circle(n, 11.0, Tema.DESTAQUE, true, -1.0, true)
	draw_arc(n, 11.0, 0, TAU, 24, Tema.SUPERFICIE, 2.0, true)
	PintorMapa.texto(self, "N", n, 14, Color.WHITE, Color.TRANSPARENT, 0.0, 0)
	if not Jogo.usar_toque():
		PintorMapa.texto(self, "[M]", Vector2(size.x - 14.0, 8.0), 14, Tema.TEXTO, Tema.FUNDO)
	_cartao(d)


func _destino(d: Dictionary, m: Vector2) -> void:
	var p := _p.na_tela(MapaCidade.para_o_mapa(d["pos"], loja))
	var fora := p.distance_to(m) > raio - 14.0
	var onda := 0.0 if Acesso.calma else fmod(_pulso, 1.4) / 1.4
	if fora:
		var dir := (p - m).normalized()
		var b := m + dir * (raio - 2.0)
		var ponta := PackedVector2Array([b + dir * 17.0, b + dir.orthogonal() * 12.0, b - dir.orthogonal() * 12.0])
		draw_colored_polygon(ponta, d["cor"])
		PintorMapa.lugar(self, d.merged({"pino": ""}, true), b, 32.0 + 3.0 * sin(onda * TAU))
	else:
		draw_arc(p, 6.0 + 16.0 * onda, 0, TAU, 28, Color(d["cor"], 1.0 - onda), 3.0, true)
		PintorMapa.lugar(self, d, p, 32.0, true)


## A próxima esquina e o destino, ou onde se está.
func _cartao(d: Dictionary) -> void:
	var r := Rect2(0, raio * 2.0 + 12.0, size.x, CARTAO)
	draw_style_box(_painel, r)
	var guia := loja.guia
	var icone := "m_chegada"
	var cor := Color("#8A6B52")
	var em_cima := _rua if _rua != "" else _bairro
	var embaixo := _bairro if _rua != "" else ""
	if not d.is_empty():
		cor = d["cor"]
		var px := guia.proxima()
		var tipo := str(px.get("tipo", "chegada"))
		icone = "m_" + tipo
		em_cima = Guia.distancia_curta(float(px["em"]))
		if tipo == "chegada":
			em_cima = Dados.t("mapa_siga")
		elif str(px["rua"]) != "":
			em_cima += " · " + MapaCidade.nome_da_rua(str(px["rua"]))
		embaixo = "%s · %s" % [d["nome"], Guia.distancia_curta(guia.falta())]
	var q := Rect2(r.position + Vector2(7, 7), Vector2(CARTAO - 14.0, CARTAO - 14.0))
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = cor.darkened(0.08)
	fundo.set_corner_radius_all(11)
	draw_style_box(fundo, q)
	draw_texture_rect(LugaresMapa.icone(icone), q.grow(-5.0), false)
	var x := q.end.x + 9.0
	var w := r.end.x - x - 10.0
	if embaixo == "":
		_linha(em_cima, Vector2(x, r.get_center().y + 6.0), 18, Tema.TEXTO, w)
	else:
		_linha(em_cima, Vector2(x, r.position.y + 24.0), 18, Tema.TEXTO, w)
		_linha(embaixo, Vector2(x, r.position.y + 44.0), 15, cor.darkened(0.25) if not d.is_empty() else Tema.fraco(0.8), w)


## Uma linha que não passa da largura: primeiro a letra diminui um pouco, depois vêm as reticências.
func _linha(s: String, p: Vector2, tam: int, cor: Color, largura: float) -> void:
	var f := Tema.fonte(true)
	var t := mini(Tema.tamanho(tam), tam + 3)
	while t > tam - 4 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > largura:
		t -= 1
	if f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > largura:
		while s.length() > 3 and f.get_string_size(s + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, t).x > largura:
			s = s.left(-1)
		s = s.strip_edges() + "…"
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, t, cor)
