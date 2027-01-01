class_name VistaMapa
extends Control
## O mapa grande: arrasta, aproxima e toca nos lugares. O norte (o mar) fica sempre pra cima.
## - Mouse: arrastar, roda do mouse (no ponto da seta), clique. Teclado: WASD ou setas andam, + e − aproximam.
## - Toque: um dedo arrasta, dois dedos aproximam e arrastam juntos (o ponto entre os dedos não foge), toque escolhe.
## - De longe aparecem os bairros e os lugares grandes; de perto, as ruas e o resto. Nome nenhum sai por cima do outro.

signal escolheu(lugar: Dictionary)

const TOQUE := 14.0  # px: mexeu menos que isso, foi toque e não arrasto
const ALCANCE_DO_DEDO := 30.0
const ESCALA_MAX := 6.0
const CIDADE := Rect2(-476, -118, 952, 960)  # o que interessa ver, em metros

var loja: Loja
var p := PintorMapa.new()
var filtro := ""  # categoria; "" = tudo
var marcado: Dictionary = {}  # o lugar tocado
var lugares: Array = []

var _alvo := 1.0  # escala pra onde o zoom está indo
var _ancora := Vector2.ZERO  # px que não sai do lugar durante o zoom
var _dedos := {}  # dedo -> px
var _inicio := Vector2.ZERO
var _andou := 0.0
var _arrastando := false
var _t := 0.0
var _caminhos := {}  # endereço do delivery -> rota da moto
var _voo: Tween


func _ready() -> void:
	name = "Vista"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(_prender)
	recontar()


func recontar() -> void:
	lugares = LugaresMapa.todos(loja) if loja != null and is_instance_valid(loja.jogador) else []
	if not marcado.is_empty() and str(marcado["ref"]).get_slice(":", 0) != "ponto":
		var de_novo := LugaresMapa.achar(str(marcado["ref"]), loja)
		if not de_novo.is_empty():
			marcado = de_novo


# --- A janela --------------------------------------------------------------------------------

func escala_min() -> float:
	return maxf(0.1, minf(size.x / CIDADE.size.x, size.y / CIDADE.size.y))


func ver_tudo() -> void:
	_parar_voo()
	p.escala = escala_min()
	_alvo = p.escala
	p.centro = CIDADE.get_center()
	_prender()


## Centro em `q` com `escala` px por metro. `macio`: o mapa voa até lá.
func ir_para(q: Vector2, escala := 0.0, macio := true) -> void:
	_parar_voo()
	var e := clampf(escala if escala > 0.0 else p.escala, escala_min(), ESCALA_MAX)
	if not macio or Acesso.calma or not is_inside_tree():
		p.centro = q
		p.escala = e
		_alvo = e
		_prender()
		return
	_alvo = e
	_voo = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_voo.tween_property(p, "centro", q, 0.35)
	_voo.tween_property(p, "escala", e, 0.35)
	_voo.chain().tween_callback(func(): _voo = null)


## Os pontos todos na tela, com folga.
func enquadrar(pts: Array, macio := false) -> void:
	var r := Rect2(pts[0], Vector2.ZERO)
	for q: Vector2 in pts:
		r = r.expand(q)
	r = r.grow(45.0)
	ir_para(r.get_center(), minf(minf(size.x / r.size.x, size.y / r.size.y), 2.4), macio)


func _parar_voo() -> void:
	if _voo != null:
		_voo.kill()
		_voo = null
		_alvo = p.escala


## Aproxima (`f` > 1) ou afasta, mantendo no lugar o que está em `onde` (px; sem ele, o meio).
func zoom(f: float, onde := Vector2.INF, macio := true) -> void:
	_parar_voo()
	_ancora = onde if onde != Vector2.INF else size / 2.0
	_alvo = clampf(_alvo * f, escala_min(), ESCALA_MAX)
	if not macio or Acesso.calma:
		_escalar(_alvo)


func _escalar(e: float) -> void:
	var q := p.no_mapa(_ancora)
	p.escala = clampf(e, escala_min(), ESCALA_MAX)
	p.centro += q - p.no_mapa(_ancora)
	_prender()


func arrastar(d: Vector2) -> void:
	_parar_voo()
	p.centro -= d / p.escala
	_prender()


## O mapa não foge da tela: a borda da cidade para na borda do quadro.
func _prender() -> void:
	p.meio = size / 2.0
	p.escala = maxf(p.escala, escala_min())
	_alvo = maxf(_alvo, escala_min())
	var meia := size / 2.0 / p.escala
	for eixo in 2:
		var de := CIDADE.position[eixo] + minf(meia[eixo], CIDADE.size[eixo] / 2.0)
		var ate := CIDADE.end[eixo] - minf(meia[eixo], CIDADE.size[eixo] / 2.0)
		p.centro[eixo] = clampf(p.centro[eixo], de, ate)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or loja == null:
		return
	if _voo == null and absf(_alvo - p.escala) > 0.002:
		_escalar(lerpf(p.escala, _alvo, 1.0 - exp(-14.0 * delta)))
	var v := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	if v != Vector2.ZERO:
		arrastar(-v * 620.0 * delta)
	var z := Input.get_axis("mapa_menos", "mapa_mais")
	if z != 0.0:
		zoom(pow(3.0, z * delta), Vector2.INF, false)
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		recontar()
	queue_redraw()


# --- Dedo e mouse ------------------------------------------------------------------------------

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouse and ev.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		return  # o dedo já chegou como toque
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_dedos[ev.index] = ev.position
			if _dedos.size() == 1:
				_comecar(ev.position)
			else:
				_andou = INF  # com dois dedos não é toque
				_parar_voo()
		else:
			_dedos.erase(ev.index)
			if _dedos.is_empty():
				_soltar(ev.position)
		accept_event()
	elif ev is InputEventScreenDrag and _dedos.has(ev.index):
		_mover_dedo(ev.index, ev.position)
		accept_event()
	elif ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT:
				if ev.pressed:
					_arrastando = true
					_comecar(ev.position)
				elif _arrastando:
					_arrastando = false
					_soltar(ev.position)
			MOUSE_BUTTON_WHEEL_UP:
				if ev.pressed:
					zoom(1.25, ev.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if ev.pressed:
					zoom(0.8, ev.position)
		accept_event()
	elif ev is InputEventMouseMotion and _arrastando:
		_andou += ev.relative.length()
		if _andou > TOQUE * 0.6:
			arrastar(ev.relative)
	elif ev is InputEventMagnifyGesture:  # o trackpad
		zoom(ev.factor, ev.position, false)
		accept_event()


func _comecar(onde: Vector2) -> void:
	_inicio = onde
	_andou = 0.0
	_parar_voo()


func _soltar(onde: Vector2) -> void:
	if _andou < TOQUE and onde.distance_to(_inicio) < TOQUE:
		tocar(onde)


func _mover_dedo(i: int, para: Vector2) -> void:
	var antes: Vector2 = _dedos[i]
	if _dedos.size() == 1:
		_andou += antes.distance_to(para)
		_dedos[i] = para
		if _andou > TOQUE:
			arrastar(para - antes)
		return
	var outro: Vector2 = antes
	for k in _dedos:
		if k != i:
			outro = _dedos[k]
			break
	_dedos[i] = para
	var meio_antes := (antes + outro) / 2.0
	var meio_agora := (para + outro) / 2.0
	var f := maxf(para.distance_to(outro), 20.0) / maxf(antes.distance_to(outro), 20.0)
	arrastar(meio_agora - meio_antes)
	_ancora = meio_agora
	_escalar(p.escala * f)
	_alvo = p.escala


## Tocou num pino: escolhe. Tocou no chão: marca o ponto.
func tocar(onde: Vector2) -> void:
	var melhor := {}
	var d_melhor := ALCANCE_DO_DEDO
	for l: Dictionary in visiveis():
		var q := p.na_tela(MapaCidade.para_o_mapa(l["pos"], loja))
		if str(l.get("pino", "")) != "" or l["ref"] == _ref_destino():
			q.y -= 20.0  # o corpo do pino fica acima da ponta
		var d := q.distance_to(onde) - float(l["peso"]) * 2.0
		if d < d_melhor:
			d_melhor = d
			melhor = l
	if melhor.is_empty():
		var q := p.no_mapa(onde)
		if not CIDADE.has_point(q):
			return
		melhor = LugaresMapa.ponto(q, loja)
	marcar(melhor)


func marcar(l: Dictionary) -> void:
	marcado = l
	Visuais.tocar("pop_ui", -6.0)
	escolheu.emit(l)


func _ref_destino() -> String:
	return str(loja.guia.destino.get("ref", "")) if loja != null and is_instance_valid(loja.guia) else ""


## Os lugares que este zoom (e este filtro) mostram.
func visiveis() -> Array:
	var minimo := 3 if p.escala < 0.8 else 2 if p.escala < 1.5 else 1
	return lugares.filter(func(l: Dictionary) -> bool:
		return l["ref"] == marcado.get("ref", "-") or l["ref"] == _ref_destino() or (l["cat"] == filtro if filtro != "" else int(l["peso"]) >= minimo or l["cat"] == "missoes"))


# --- O desenho -----------------------------------------------------------------------------------

var _ocupado: Array[Rect2] = []


func _draw() -> void:
	if loja == null:
		return
	_fundo()
	_p_cidade()
	p.predios_vivos(self, loja)
	_ocupado.clear()
	for c in get_children():  # nome nenhum atrás dos botões e da legenda
		if c is Control and c.visible:
			_ocupado.append(Rect2((c as Control).position, (c as Control).size))
	_ocupado.append(Rect2(size.x / 2.0 - 90.0, size.y - 36.0, 180.0, 36.0))  # nem em cima da régua
	_nomes_das_ruas()
	var guia := loja.guia
	var d: Dictionary = guia.destino if is_instance_valid(guia) else {}
	if not d.is_empty():
		p.rota(self, guia.adiante(), d["cor"], 6.0)
	_delivery()
	var lista := visiveis()
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["peso"]) < int(b["peso"]))
	var onde := {}
	for l: Dictionary in lista:
		if l["ref"] in [d.get("ref", "-"), marcado.get("ref", "-")]:
			continue
		var q := p.na_tela(MapaCidade.para_o_mapa(l["pos"], loja))
		if not Rect2(Vector2.ZERO, size).grow(24.0).has_point(q):
			continue
		var tam := clampf(18.0 + 6.0 * p.escala, 22.0, 34.0) + (4.0 if int(l["peso"]) == 3 else 0.0)
		PintorMapa.lugar(self, l, q, tam)
		_ocupado.append(Rect2(q - Vector2(tam, tam) / 2.0, Vector2(tam, tam)))
		onde[l["ref"]] = q + Vector2(0, tam / 2.0 + 9.0)
	var eu := p.na_tela(MapaCidade.para_o_mapa(loja.jogador.global_position, loja))
	p.eu(self, eu, MapaCidade.rumo_do_jogador(loja), 13.0, loja.jogador.moto != null)
	_ocupado.append(Rect2(eu - Vector2(16, 16), Vector2(32, 32)))
	for l: Dictionary in [marcado, d] if d.get("ref", "") != marcado.get("ref", "") else [d]:
		if l.is_empty():
			continue
		var q := p.na_tela(MapaCidade.para_o_mapa(l["pos"], loja))
		var onda := 0.0 if Acesso.calma else fmod(Time.get_ticks_msec() / 1400.0, 1.0)
		draw_arc(q, 7.0 + 18.0 * onda, 0, TAU, 32, Color(l["cor"], 1.0 - onda), 3.0, true)
		PintorMapa.lugar(self, l, q, 42.0, true)
		_ocupado.append(Rect2(q - Vector2(22, 54), Vector2(44, 56)))
		_nome(l, q + Vector2(0, 14), 17, true)
	_nomes_dos_bairros()
	lista.reverse()
	for l: Dictionary in lista:
		if onde.has(l["ref"]) and (int(l["peso"]) == 3 or p.escala > 1.1 or filtro != ""):
			_nome(l, onde[l["ref"]], 15 if int(l["peso"]) < 3 else 16)
	_regua()


## O mar e o mato continuam pra fora da foto (a janela é mais larga que a cidade).
func _fundo() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#C5DFA0"))
	var y := p.na_tela(Vector2(0, -95)).y
	if y > 0.0:
		var fundo := p.na_tela(Vector2(0, -150)).y
		var mar := Color("#7CC9E2")
		draw_rect(Rect2(0, 0, size.x, maxf(minf(y, size.y), 0.0)), mar.darkened(0.16))
		draw_polygon(PackedVector2Array([Vector2(0, fundo), Vector2(size.x, fundo), Vector2(size.x, y), Vector2(0, y)]),
			PackedColorArray([mar.darkened(0.16), mar.darkened(0.16), mar, mar]))


func _p_cidade() -> void:
	var a := MapaCidade.area()
	draw_texture_rect(MapaCidade.textura(), Rect2(p.na_tela(a.position), a.size * p.escala), false)


## Reserva o lugar do nome. false = já tem outro ali.
func _cabe(r: Rect2) -> bool:
	if not Rect2(Vector2(-20, -10), size + Vector2(40, 20)).encloses(r):
		return false
	for o in _ocupado:
		if o.intersects(r):
			return false
	_ocupado.append(r)
	return true


func _nome(l: Dictionary, q: Vector2, tam: int, sempre := false) -> void:
	var s := str(l["nome"])
	var t := mini(Tema.tamanho(tam), tam + 4)
	var w := Tema.fonte(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
	if sempre:
		q.x = clampf(q.x, w / 2.0 + 6.0, size.x - w / 2.0 - 6.0)
	var r := Rect2(q - Vector2(w / 2.0 + 2.0, t * 0.55), Vector2(w + 4.0, t * 1.1))
	if _cabe(r) or sempre:
		PintorMapa.texto(self, s, q, t, Color(l["cor"]).darkened(0.35), Color(1, 1, 1, 0.92))


func _nomes_dos_bairros() -> void:
	var alfa := clampf((2.6 - p.escala) / 0.6, 0.0, 1.0)
	if alfa <= 0.0:
		return
	var b: Dictionary = MapaCidade.dados()["bairros"]
	var aqui := MapaCidade.bairro_em(MapaCidade.para_o_mapa(loja.jogador.global_position, loja))
	for id: String in b:
		var q := p.na_tela(Vector2(b[id]["centro"][0], b[id]["centro"][1]))
		var t := Tema.tamanho(19)
		var s := Dados.t("bairro_" + id)
		var w := Tema.fonte(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		for dy: float in [0.0, 24.0, -24.0, 46.0, -46.0]:  # um pino no meio: o nome sai do lado
			if _cabe(Rect2(q + Vector2(-w / 2.0 - 4.0, dy - t * 0.6), Vector2(w + 8.0, t * 1.2))):
				PintorMapa.texto(self, s, q + Vector2(0, dy), t, Color(Tema.DESTAQUE if id == aqui else Color("#6A4A38"), alfa), Color(1.0, 0.98, 0.93, 0.9 * alfa), 0.0, 9)
				break


func _nomes_das_ruas() -> void:
	if p.escala < 0.95:
		return
	for l: Dictionary in MapaCidade.dados()["letreiros"]:
		var pts: Array = l["pts"]
		var a := p.na_tela(Vector2(pts[0][0], pts[0][1]))
		var b := p.na_tela(Vector2(pts[-1][0], pts[-1][1]))
		var m := a.lerp(b, 0.5)
		if pts.size() > 2:  # na curva, o nome fica em cima do asfalto e não na corda dela
			var c := PackedVector2Array()
			for x: Array in pts:
				c.append(p.na_tela(Vector2(x[0], x[1])))
			m = RuasCidade.ponto_a(c, RuasCidade.comprimento(c) / 2.0)
			var antes := RuasCidade.ponto_a(c, RuasCidade.comprimento(c) / 2.0 - 30.0)
			var depois := RuasCidade.ponto_a(c, RuasCidade.comprimento(c) / 2.0 + 30.0)
			a = antes
			b = depois
		if not Rect2(Vector2.ZERO, size).grow(40.0).has_point(m):
			continue
		var t := clampi(int(float(l["largura"]) * p.escala * 0.72), 11, 17)
		var s := MapaCidade.nome_da_rua(str(l["rua"]))
		var w := Tema.fonte(true).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
		if w > 95.0 * p.escala:
			continue
		var ang := (b - a).angle()
		if absf(ang) > PI / 2.0:
			ang += PI
		PintorMapa.texto(self, s, m, t, Color("#8A6F58"), Color(1, 1, 1, 0.85), ang, 4)


## Os pedidos na rua: o endereço com o prazo correndo e a moto do entregador, que agora anda pelas ruas.
func _delivery() -> void:
	var d := loja.delivery
	if d == null or filtro not in ["", "entregas"]:
		return
	if filtro == "entregas":
		for e: Dictionary in d.enderecos():
			var q := p.na_tela(MapaCidade.para_o_mapa(e["pos"], loja))
			draw_circle(q, 6.5, Color.WHITE, true, -1.0, true)
			draw_circle(q, 5.0, LugaresMapa.FAIXAS.get(e["faixa"], Color.GRAY), true, -1.0, true)
	var pulso := 0.5 if Acesso.calma else 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
	for e: Dictionary in d.pedidos:
		if e["estado"] == "feito":
			continue
		var q := p.na_tela(MapaCidade.para_o_mapa(e["endereco"]["pos"], loja))
		var cor: Color = LugaresMapa.FAIXAS.get(e["endereco"]["faixa"], Color.GRAY)
		draw_circle(q, 11.0 + 5.0 * pulso, Color(cor, 0.35), true, -1.0, true)
		draw_circle(q, 9.0, Color.WHITE, true, -1.0, true)
		draw_circle(q, 7.0, cor, true, -1.0, true)
		var resto := d.restante(e)
		var s := "#%d  %s" % [(e["pedido"] as Pedido).numero, e["endereco"]["nome"]]
		if e["estado"] == "cozinha":
			s += "  " + (Dados.t("mapa_prazo", {"s": int(ceil(resto))}) if resto > 0 else Dados.t("mapa_atrasado"))
		PintorMapa.texto(self, s, q + Vector2(0, -22), 15, cor.darkened(0.45), Color(1, 1, 1, 0.95))
		_ocupado.append(Rect2(q - Vector2(70, 32), Vector2(140, 44)))
	for m in d.motoboys:
		if m.viagem.is_empty():
			continue
		var e: Dictionary = m.viagem["endereco"]
		var de: Dictionary = m.viagem.get("de", {}) if not m.viagem.has("pagamento") else {}  # veio de outra parada; a volta é pra loja
		var chave := str(e["id"]) + "|" + str(de.get("id", ""))
		if not _caminhos.has(chave):
			var porta := MapaCidade.para_o_mapa(de["pos"] if not de.is_empty() else Vector3(0, 0, loja.retangulo_lote().end.y + 1.0), loja)
			var fim := MapaCidade.para_o_mapa(e["pos"], loja)
			var r := RuasCidade.rota(porta, fim)
			_caminhos[chave] = r["pts"] if not r.is_empty() else PackedVector2Array([porta, fim])
		var pts: PackedVector2Array = _caminhos[chave]
		var linha := PackedVector2Array()
		for x in pts:
			linha.append(p.na_tela(x))
		draw_polyline(linha, Color("#7B4BB7", 0.55), 4.0, true)
		var q := p.na_tela(RuasCidade.ponto_a(pts, RuasCidade.comprimento(pts) * m.progresso()))
		draw_texture_rect(PinoMapa.fazer("moto", LugaresMapa.CORES["entregas"], false), Rect2(q - Vector2(15, 15), Vector2(30, 30)), false)


## A régua: quantos metros tem um palmo do mapa.
func _regua() -> void:
	var m := 50.0
	for x: float in [100.0, 200.0, 500.0]:
		if x * p.escala < 150.0:
			m = x
	var w := m * p.escala
	var a := Vector2(size.x / 2.0 - w / 2.0, size.y - 14.0)
	for passo: Array in [[7.0, Color(1, 1, 1, 0.85)], [3.0, Color("#6A4A38")]]:
		draw_polyline(PackedVector2Array([a + Vector2(0, -6), a, a + Vector2(w, 0), a + Vector2(w, -6)]), passo[1], passo[0])
	PintorMapa.texto(self, "%d m" % int(m), a + Vector2(w / 2.0, -11), 13, Color("#6A4A38"), Color(1, 1, 1, 0.9))
