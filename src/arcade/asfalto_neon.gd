class_name AsfaltoNeon
extends Control
## "Asfalto Neon": o fliperama do computador da loja. Versão de bolso do jogo de corrida do Diego
## (github diego-macedo22/neon-asfalt, em Three.js): mesma cidade neon, mesmos carros, nitro e polícia, refeitos num
## arcade dos anos 80 (pista em faixas, tudo desenhado no _draw, sem nó 3D nem textura).
##
## Partida de TEMPO s: ultrapassar raspando dá combo e enche o nitro; correr demais chama a Viatura; bater tira
## velocidade e zera o combo. A polícia encostada PRISAO s encerra a partida.
## Teclado: setas/WASD e Espaço no nitro. Controle: analógico e A. Toque: dedo na esquerda/direita vira, no meio é
## nitro. Esc/Start pausa; o acelerador é automático (puxar pra trás freia). Fechado não custa nada: sai da árvore.

signal acabou(resultado: Dictionary)
signal saiu

const TEMPO := 75.0
const VEL_MAX := 62.0  # m/s
const VEL_NITRO := 84.0
const TRECHO := 6.0  # m de cada faixa
const VISTA := 46  # faixas desenhadas
const LARGURA := 6.0  # m do meio à beira
const ALTURA_CAMERA := 2.5
const FOCO := 0.82  # × largura da tela
const PRISAO := 3.0
const RASPOU := 2.55  # m de lado a lado: mais perto que isso é raspando
const BATEU := 1.75
## Nome e cores do original (visual/carros3d.js); vel = fração da máxima.
const CARROS := [
	{"nome": "Falcão Hatch", "cor": Color("#ff2e7e"), "vel": 0.62, "alto": 1.35},
	{"nome": "Vetor GT", "cor": Color("#00e5ff"), "vel": 0.74, "alto": 1.15},
	{"nome": "Kobra V8", "cor": Color("#ffd21e"), "vel": 0.70, "alto": 1.25},
	{"nome": "Aurora S9", "cor": Color("#9b30ff"), "vel": 0.78, "alto": 1.05},
	{"nome": "Soberano GT", "cor": Color("#39ff6a"), "vel": 0.72, "alto": 1.2},
	{"nome": "Atlas V8", "cor": Color("#ff8a1e"), "vel": 0.55, "alto": 1.75},
	{"nome": "Trovão 440", "cor": Color("#ff3348"), "vel": 0.68, "alto": 1.3},
	{"nome": "Agulha R", "cor": Color("#f4f6f8"), "vel": 0.66, "alto": 1.35}]
const CEU := [Color("#0b0a24"), Color("#3a1259"), Color("#ff2e7e")]
const NEON := [Color("#00e5ff"), Color("#ff2e9e"), Color("#ffd94d"), Color("#9b30ff"), Color("#39ff6a")]

var estado := "contagem"  # contagem, correndo, pausa, fim
var tempo := TEMPO
var pontos := 0.0
var combo := 0
var melhor_combo := 0
var nitro := 0.5
var velocidade := 0.0
var x := 0.0  # m do meio da pista
var andou := 0.0  # m
var carros: Array = []  # {z, x, alvo, tipo, contou}
var policia := {}  # {} ou {z, x, tempo}
var perseguido := 0.0  # s que a polícia está colada
var presos := false
var _contagem := 3.0
var _usando := false
var _proximo := 40.0
var _calor := 0.0  # 0 a 1: correr muito esquenta
var _curva := 0.0
var _tremor := 0.0
var _ceu_x := 0.0
var _aviso := ""
var _aviso_t := 0.0
var _toque := {}  # índice do dedo -> posição
var _arrasto := {}
var _rng := RandomNumberGenerator.new()
var _motor: AudioStreamPlayer
var _vento: AudioStreamPlayer
var _quina := StyleBoxFlat.new()
var _botoes: Control
var piloto_teste := false  # os testes chamam `andar` na mão


func _ready() -> void:
	name = "AsfaltoNeon"
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()
	_quina.anti_aliasing = true
	_motor = Som.criar_laco("moto_motor", "Motor")
	_vento = Som.criar_laco("moto_vento", "Vento")
	add_child(_motor)
	add_child(_vento)
	recomecar()
	grab_focus.call_deferred()


func recomecar() -> void:
	estado = "contagem"
	_contagem = 3.0
	tempo = TEMPO
	pontos = 0.0
	combo = 0
	melhor_combo = 0
	nitro = 0.5
	velocidade = 0.0
	x = 0.0
	andou = 0.0
	carros.clear()
	policia = {}
	perseguido = 0.0
	presos = false
	_proximo = 40.0
	_calor = 0.0
	_aviso_t = 0.0
	_menu("")


# --- Pista -----------------------------------------------------------------------------------

## Curvatura (1/m) em cada metro: ondas longas somadas, começando reta.
static func curva_em(z: float) -> float:
	return (sin(z * 0.0031) * 0.55 + sin(z * 0.0079 + 1.0) * 0.45) * 0.0022 * smoothstep(60.0, 400.0, z)


static func morro_em(z: float) -> float:
	return (sin(z * 0.0052) * 4.5 + sin(z * 0.013) * 1.6) * smoothstep(80.0, 500.0, z)


## 0 no começo, 1 no fim: mais carros, mais rápidos, mais polícia.
func dificuldade() -> float:
	return clampf(1.0 - tempo / TEMPO, 0.0, 1.0)


# --- Partida ---------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not piloto_teste:
		andar(_ler(), delta)
	_sons()
	queue_redraw()


## x vira, y −1 = gás de propósito, +1 = freio; z = nitro.
func _ler() -> Vector3:
	var v := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	var n := 1.0 if Input.is_action_pressed("interagir_tecla") else 0.0
	for p: Vector2 in _toque.values():
		var f := p.x / maxf(size.x, 1.0)
		if f < 0.33:
			v.x = -1.0
		elif f > 0.67:
			v.x = 1.0
		else:
			n = 1.0
	return Vector3(v.x, v.y, n)


func andar(entrada: Vector3, delta: float) -> void:
	_aviso_t = maxf(0.0, _aviso_t - delta)
	_tremor = move_toward(_tremor, 0.0, delta * 2.5)
	if estado == "contagem":
		var antes := ceili(_contagem)
		_contagem -= delta
		if _contagem <= 0.0:
			estado = "correndo"
			Visuais.tocar("encaixe_perfeito", -4.0)
		elif ceili(_contagem) != antes:
			Visuais.tocar("encaixe_bom", -8.0)
		return
	if estado != "correndo":
		return
	tempo -= delta
	_usando = entrada.z > 0.5 and nitro > 0.0 and velocidade > 15.0
	nitro = clampf(nitro - delta * 0.30, 0.0, 1.0) if _usando else minf(1.0, nitro + delta * 0.012)
	var fora := absf(x) > LARGURA
	var alvo := VEL_NITRO if _usando else VEL_MAX
	if fora:
		alvo = 24.0
	if entrada.y > 0.3:
		velocidade = move_toward(velocidade, 12.0, 45.0 * entrada.y * delta)
	else:
		velocidade = move_toward(velocidade, alvo, (34.0 if _usando else (50.0 if velocidade > alvo else 15.0)) * delta)
	_curva = curva_em(andou + 8.0)
	x += entrada.x * 11.5 * clampf(velocidade / 30.0, 0.0, 1.0) * delta
	x -= _curva * velocidade * velocidade * 0.62 * delta  # a curva empurra pra fora
	x = clampf(x, -LARGURA - 3.0, LARGURA + 3.0)
	_ceu_x += _curva * velocidade * delta
	if fora and velocidade > 26.0:
		_tremor = maxf(_tremor, 0.25)
	var passo := velocidade * delta
	andou += passo
	pontos += passo * (1.0 + 0.1 * combo) * (1.5 if _usando else 1.0)
	_transito(delta)
	_perseguicao(delta)
	if tempo <= 0.0:
		tempo = 0.0
		_terminar(false)


func _transito(delta: float) -> void:
	_proximo -= maxf(velocidade - VEL_MAX * 0.45, 4.0) * delta
	if _proximo <= 0.0 and carros.size() < 12:
		var tipo := _rng.randi_range(0, CARROS.size() - 1)
		var faixa := _rng.randi_range(-1, 1) * 3.9
		carros.append({"z": VISTA * TRECHO, "x": faixa, "alvo": faixa, "tipo": tipo, "contou": false})
		_proximo = lerpf(34.0, 15.0, dificuldade()) * _rng.randf_range(0.7, 1.4)
	for i in range(carros.size() - 1, -1, -1):
		var c: Dictionary = carros[i]
		var antes: float = c["z"]
		c["z"] += (float(CARROS[c["tipo"]]["vel"]) * VEL_MAX * lerpf(0.82, 1.0, dificuldade()) - velocidade) * delta
		# rival troca de faixa de vez em quando, mais no fim; nunca em cima do jogador
		if c["z"] > 24.0 and _rng.randf() < delta * lerpf(0.05, 0.35, dificuldade()):
			c["alvo"] = _rng.randi_range(-1, 1) * 3.9
		c["x"] = move_toward(c["x"], c["alvo"], 3.2 * delta)
		var lado := absf(c["x"] - x)
		if absf(c["z"]) < 3.6 and lado < BATEU:
			_bater(c)
		elif antes > 0.0 and c["z"] <= 0.0 and not c["contou"]:
			c["contou"] = true
			_ultrapassou(lado, CARROS[c["tipo"]]["nome"])
		if c["z"] < -30.0 or c["z"] > VISTA * TRECHO + 80.0:
			carros.remove_at(i)


func _ultrapassou(lado: float, nome: String) -> void:
	if lado < RASPOU:
		combo += 1
		melhor_combo = maxi(melhor_combo, combo)
		nitro = minf(1.0, nitro + 0.16)
		pontos += 150.0 * combo
		_avisar(Dados.t("asfalto_raspou", {"n": combo, "carro": nome}))
		Visuais.tocar("encaixe_perfeito", -8.0, 1.0 + minf(combo, 8) * 0.05)
	else:
		pontos += 40.0
		nitro = minf(1.0, nitro + 0.03)


func _bater(c: Dictionary) -> void:
	combo = 0
	velocidade = minf(velocidade * 0.45, 26.0)
	c["z"] = 5.5 if c["z"] >= 0.0 else -5.5
	c["contou"] = true
	c["alvo"] = clampf(c["x"] + signf(c["x"] - x + 0.01) * 2.0, -5.0, 5.0)
	x += signf(x - c["x"] + 0.01) * 0.5
	_tremor = 1.0
	_avisar(Dados.t("asfalto_bateu"))
	Visuais.tocar("caixa_batendo", -2.0, 0.7)


## A Viatura aparece quando esquenta, cola em quem está devagar e larga quem abre distância.
func _perseguicao(delta: float) -> void:
	if policia.is_empty():
		_calor += delta * (0.045 if velocidade > VEL_MAX * 0.8 else 0.015) * (1.0 + dificuldade())
		if _calor >= 1.0:
			policia = {"z": -34.0, "x": -x * 0.5, "tempo": 0.0}
			perseguido = 0.0
			_avisar(Dados.t("asfalto_policia"))
			Visuais.tocar("apito_fiscal", -8.0)
		return
	policia["tempo"] += delta
	var dela := VEL_MAX * lerpf(0.97, 1.04, dificuldade())
	policia["z"] = minf(policia["z"] + clampf(dela - velocidade, -25.0, 14.0) * delta, -4.6)
	policia["x"] = move_toward(policia["x"], x, 2.6 * delta)
	var colada: bool = policia["z"] > -8.0 and absf(policia["x"] - x) < 3.0
	perseguido = perseguido + delta if colada else maxf(0.0, perseguido - delta * 1.5)
	if perseguido >= PRISAO:
		_terminar(true)
	elif policia["z"] < -60.0 or policia["tempo"] > 16.0:
		policia = {}
		_calor = 0.0
		perseguido = 0.0
		pontos += 1000.0
		_avisar(Dados.t("asfalto_escapou"))
		Visuais.tocar("brilho", -6.0)


func _avisar(t: String) -> void:
	_aviso = t
	_aviso_t = 1.3


func _terminar(preso: bool) -> void:
	estado = "fim"
	presos = preso
	_usando = false
	var total := int(pontos)
	var antes := int(Jogo.contadores.get("asfalto_recorde", 0))
	var novo := total > antes
	if novo:
		Jogo.contadores["asfalto_recorde"] = total
	# um agrado por dia, só pra quem correu de verdade
	var xp := 0
	if andou > 800.0 and int(Jogo.contadores.get("asfalto_dia", -1)) != Jogo.dia:
		Jogo.contadores["asfalto_dia"] = Jogo.dia
		xp = Progressao.ganhar("arcade", 1, "", 20.0)
	Visuais.tocar("erro_pedido" if preso else "comemoracao", -6.0)
	var linhas := [Dados.t("asfalto_pontos", {"n": milhar(total)}), Dados.t("asfalto_melhor_combo", {"n": melhor_combo})]
	if novo:
		linhas.append(Dados.t("asfalto_novo_recorde"))
	if xp > 0:
		linhas.append(Dados.t("asfalto_xp", {"n": xp}))
	_menu(Dados.t("asfalto_preso" if preso else "asfalto_fim"), linhas)
	acabou.emit({"pontos": total, "recorde": novo, "xp": xp, "preso": preso})


static func milhar(n: int) -> String:
	var t := str(n)
	var i := t.length() - 3
	while i > 0:
		t = t.insert(i, "," if Dados.idioma == "en" else ".")
		i -= 3
	return t


func pausar(sim: bool) -> void:
	if sim and estado in ["correndo", "contagem"]:
		estado = "pausa"
		_menu(Dados.t("asfalto_pausa"), [Dados.t("asfalto_controles_toque" if Jogo.usar_toque() else "asfalto_controles")])
	elif not sim and estado == "pausa":
		estado = "contagem"
		_contagem = 1.5
		_menu("")
		grab_focus()


func sair() -> void:
	saiu.emit()


## Cartão no meio: pausa e fim de partida. Título vazio esconde.
func _menu(tit: String, linhas: Array = []) -> void:
	if _botoes != null:
		_botoes.queue_free()
		_botoes = null
	if tit == "":
		return
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_botoes = centro
	var painel := PanelContainer.new()
	var cx := StyleBoxFlat.new()
	cx.bg_color = Color("#10142e", 0.94)
	cx.set_corner_radius_all(18)
	cx.set_border_width_all(3)
	cx.border_color = NEON[1]
	cx.set_content_margin_all(24)
	painel.add_theme_stylebox_override("panel", cx)
	centro.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	painel.add_child(v)
	v.add_child(_no_meio(Tema.rotulo(tit, 36, NEON[0])))
	for l in linhas:
		v.add_child(_no_meio(Tema.rotulo(l, 22, Color("#f4f6f8"))))
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var de_novo := Tema.botao(Dados.t("asfalto_continuar" if estado == "pausa" else "asfalto_de_novo"), func():
		if estado == "pausa":
			pausar(false)
		else:
			recomecar()
			grab_focus(), Vector2(210, 60))
	h.add_child(de_novo)
	h.add_child(Tema.botao(Dados.t("asfalto_sair"), sair, Vector2(170, 60)))
	de_novo.grab_focus.call_deferred()


func _no_meio(r: Label) -> Label:
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return r


# --- Entrada ---------------------------------------------------------------------------------

## Esc/Start pausa e volta, e não chega no computador (senão ele fecharia). Vem antes da tela: é _input.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("pausa") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if estado == "fim":
			sair()
		else:
			pausar(estado != "pausa")
	elif estado in ["correndo", "contagem"] and (event.is_action("interagir_tecla") or event.is_action("mover_frente") \
			or event.is_action("mover_tras") or event.is_action("mover_esquerda") or event.is_action("mover_direita")):
		get_viewport().set_input_as_handled()  # as setas não passeiam pelos botões da janela


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_toque[event.index] = event.position
		else:
			_toque.erase(event.index)
		accept_event()
	elif event is InputEventScreenDrag and _toque.has(event.index):
		_toque[event.index] = event.position
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed:
			_toque[-1] = event.position
		else:
			_toque.erase(-1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		pausar(true)


func _sons() -> void:
	var d := get_process_delta_time()
	var v := velocidade / VEL_MAX
	var ligado := estado == "correndo"
	Som.levar(_motor, -9.0 if ligado else Som.MUDO, d, 60.0)
	Som.levar(_vento, lerpf(-20.0, -7.0, clampf(v, 0.0, 1.0)) if ligado and _usando else Som.MUDO, d, 60.0)
	var marcha := fmod(clampf(v, 0.0, 1.3) * 4.0, 1.0)
	_motor.pitch_scale = lerpf(_motor.pitch_scale, 0.55 + v * 0.45 + marcha * 0.3 + (0.25 if _usando else 0.0), minf(1.0, d * 8.0))


# --- Desenho ---------------------------------------------------------------------------------

func _draw() -> void:
	var w := size.x
	var h := size.y
	var horizonte := h * 0.42
	var treme := Vector2.ZERO
	if _tremor > 0.0 and not Acesso.calma:
		treme = Vector2(sin(tempo * 90.0), cos(tempo * 77.0)) * 7.0 * _tremor * _tremor
	_fundo(w, h, horizonte)
	# projeta as faixas: cada uma guarda [x, y, meia largura, escala]
	var linhas := []
	var base := fmod(andou, TRECHO)
	var desvio := 0.0
	var inclina := 0.0
	var chao := morro_em(andou)
	for i in VISTA + 1:
		var z := maxf(i * TRECHO - base, 1.6)
		var zm := andou + i * TRECHO - base
		var esc := FOCO * w / (z + 2.2)
		linhas.append([w / 2.0 + (desvio - x) * esc + treme.x, horizonte + (ALTURA_CAMERA + chao - morro_em(zm)) * esc * 0.62 + treme.y, LARGURA * esc, esc])
		inclina += curva_em(zm) * TRECHO
		desvio += inclina * TRECHO
	# de longe pra perto; o que fica atrás do morro é coberto pela faixa da frente
	var n0 := int(andou / TRECHO)
	var fila := carros.duplicate()
	fila.sort_custom(func(a, b): return a["z"] > b["z"])
	var k := 0
	for i in range(VISTA - 1, -1, -1):
		_faixa(linhas[i + 1], linhas[i], n0 + i, w, 1.0 - i / float(VISTA))
		_beira(linhas[i], n0 + i, 1.0 - i / float(VISTA))
		while k < fila.size() and fila[k]["z"] >= i * TRECHO - base:
			var c: Dictionary = fila[k]
			k += 1
			if c["z"] < 0.5 or c["z"] > (VISTA - 1) * TRECHO:
				continue
			var f := clampf((c["z"] + base - i * TRECHO) / TRECHO, 0.0, 1.0)
			var a: Array = linhas[i]
			var b: Array = linhas[i + 1]
			var esc: float = FOCO * w / (float(c["z"]) + 2.2)
			_carro(Vector2(lerpf(a[0], b[0], f) + c["x"] * esc, lerpf(a[1], b[1], f)), esc, CARROS[c["tipo"]]["cor"], CARROS[c["tipo"]]["alto"], 0.0, false)
	# o carro do jogador
	var esc0 := FOCO * w / 6.4
	var meu := Vector2(w / 2.0, h * 0.93) + treme
	if _usando:
		for s in [-0.42, 0.42]:
			var p := meu + Vector2(s * esc0, -0.28 * esc0)
			var comp := esc0 * randf_range(0.35, 0.6)
			draw_colored_polygon(PackedVector2Array([p + Vector2(-0.12, 0) * esc0, p + Vector2(0.12, 0) * esc0, p + Vector2(0, comp)]), Color("#00e5ff", 0.9))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-0.06, 0) * esc0, p + Vector2(0.06, 0) * esc0, p + Vector2(0, comp * 0.6)]), Color.WHITE)
	_carro(meu, esc0, Color("#ff2e7e"), 1.2, clampf(_ler().x if estado == "correndo" and not piloto_teste else 0.0, -1.0, 1.0), false)
	if not policia.is_empty():
		_retrovisor(w)
	if _usando and not Acesso.calma:
		_riscos(w, h, horizonte)
	_placar(w, h)


func _fundo(w: float, h: float, horizonte: float) -> void:
	var meio := horizonte * 0.62
	_degrade(Rect2(0, 0, w, meio), CEU[0], CEU[1])
	_degrade(Rect2(0, meio, w, horizonte - meio + 4.0), CEU[1], CEU[2])
	# estrelas paradas, sol listrado e a cidade em duas camadas que andam com a curva
	for i in 34:
		draw_rect(Rect2(fposmod(i * 197.3 - _ceu_x * 40.0, w), fmod(i * 83.7, meio), 2, 2), Color(1, 1, 1, 0.25 + 0.5 * fmod(i * 0.37, 1.0)))
	var sol := Vector2(w * 0.5 - _ceu_x * 90.0, horizonte * 0.80)
	sol.x = fposmod(sol.x + w * 0.5, w * 2.0) - w * 0.5
	var r := h * 0.21
	draw_circle(sol, r * 1.18, Color("#ff8a1e", 0.16), true, -1.0, true)
	draw_circle(sol, r, Color("#ffd94d"), true, -1.0, true)
	for i in 6:
		var y := sol.y - r * 0.25 + i * r * 0.24
		var meia := sqrt(maxf(r * r - (y - sol.y) * (y - sol.y), 0.0)) + 2.0
		draw_rect(Rect2(sol.x - meia, y, meia * 2.0, 3.0 + i * 2.6), CEU[1].lerp(CEU[2], 0.35 + i * 0.12))
	for camada in 2:
		var cor := Color("#241145") if camada == 0 else Color("#10142e")
		var passo := 74.0 if camada == 0 else 104.0
		var ando := _ceu_x * (110.0 if camada == 0 else 190.0)
		var n := int(w / passo) + 3
		var de := floori(ando / passo)
		for i in n:
			var id := absi(hash((de + i) * 7 + camada * 1000))
			var px := (de + i) * passo - ando - passo
			var alto := horizonte * (0.20 + 0.26 * ((id % 100) / 100.0)) * (1.15 if camada == 0 else 0.85)
			var larg := passo * (0.72 + 0.26 * ((id / 100 % 100) / 100.0))
			draw_rect(Rect2(px, horizonte - alto, larg, alto + 6.0), cor)
			var luz: Color = NEON[id % NEON.size()]
			if camada == 1:
				draw_rect(Rect2(px, horizonte - alto, larg, 3), luz)
			for j in 9:
				if (id >> j) & 1:
					draw_rect(Rect2(px + larg * (0.16 + 0.28 * (j % 3)), horizonte - alto + 12.0 + (j / 3) * 17.0, larg * 0.13, 7.0), Color(luz, 0.75 if camada == 1 else 0.4))
	draw_rect(Rect2(0, horizonte, w, h - horizonte), Color("#3a1259"))


func _degrade(r: Rect2, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b]))


func _faixa(longe: Array, perto: Array, n: int, w: float, luz: float) -> void:
	if perto[1] <= longe[1]:
		return
	var y0: float = longe[1]
	var y1: float = perto[1] + 1.0
	var par := (n / 2) % 2 == 0
	var nevoa := Color("#5a1a5e")
	draw_rect(Rect2(0, y0, w, y1 - y0), nevoa.lerp(Color("#170f36") if par else Color("#1d1342"), luz))
	_trapezio(longe, perto, y0, y1, -1.09, 1.09, nevoa.lerp(NEON[1] if par else Color("#f4f6f8"), luz))
	_trapezio(longe, perto, y0, y1, -1.0, 1.0, nevoa.lerp(Color("#2a2f45") if par else Color("#262a40"), luz))
	if par:
		for m in [-0.33, 0.33]:
			_trapezio(longe, perto, y0, y1, m - 0.012, m + 0.012, nevoa.lerp(Color("#00e5ff"), luz))


func _trapezio(l: Array, p: Array, y0: float, y1: float, de: float, ate: float, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(l[0] + l[2] * de, y0), Vector2(l[0] + l[2] * ate, y0),
		Vector2(p[0] + p[2] * ate, y1), Vector2(p[0] + p[2] * de, y1)]), cor)


## Postes de neon e palmeiras na beira.
func _beira(l: Array, n: int, luz: float) -> void:
	if n % 4 != 0 or l[3] > size.x:
		return
	var lado := -1.0 if (n / 4) % 2 == 0 else 1.0
	var e: float = l[3]
	var pe := Vector2(l[0] + (LARGURA + 2.6) * lado * e, l[1])
	var cor: Color = NEON[(n / 4) % NEON.size()]
	cor.a = clampf(luz * 1.6, 0.0, 1.0)
	if (n / 4) % 3 == 0:
		var topo := pe + Vector2(0.35 * lado, -4.6) * e
		draw_line(pe, topo, Color("#10142e", cor.a), maxf(1.0, 0.24 * e))
		for i in 6:
			var a := PI + PI * i / 5.0
			draw_line(topo, topo + Vector2(cos(a) * 1.7, sin(a) * 0.9 + 0.55) * e, Color("#0f6b5c", cor.a), maxf(1.0, 0.22 * e))
	else:
		var topo := pe + Vector2(0, -5.2) * e
		draw_line(pe, topo, Color("#39415c", cor.a), maxf(1.0, 0.14 * e))
		var ponta := topo + Vector2(-lado * 1.8, 0.0) * e
		draw_line(topo, ponta, cor, maxf(1.5, 0.2 * e))
		draw_line(topo, ponta, Color(cor, 0.25 * cor.a), maxf(3.0, 0.7 * e))


## Traseira do carro: sombra, pneus, carroceria com quina redonda, vidro, faixa neon e lanternas. `p` é o chão.
func _carro(p: Vector2, e: float, cor: Color, alto: float, vira: float, e_policia: bool) -> void:
	if e < 5.0:
		draw_rect(Rect2(p - Vector2(0.9, alto) * e, Vector2(1.8, alto) * e), cor)
		return
	var l := 0.95 * e
	_caixa(Rect2(p.x - l * 1.12, p.y - 0.10 * e, l * 2.24, 0.20 * e), Color(cor, 0.35), 0.10 * e)
	_caixa(Rect2(p.x - l * 1.0, p.y - 0.06 * e, l * 2.0, 0.13 * e), Color(0, 0, 0, 0.55), 0.06 * e)  # luz de baixo, como na garagem
	for s in [-1.0, 1.0]:
		_caixa(Rect2(p.x + s * l * 0.78 - 0.17 * e, p.y - 0.42 * e, 0.34 * e, 0.44 * e), Color("#111318"), 0.08 * e)
	var tomba := vira * 0.10 * e
	var topo := p.y - alto * e
	draw_colored_polygon(PackedVector2Array([Vector2(p.x - l * 0.72 + tomba, topo), Vector2(p.x + l * 0.72 + tomba, topo),
		Vector2(p.x + l * 0.95, p.y - 0.62 * e), Vector2(p.x - l * 0.95, p.y - 0.62 * e)]), cor.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(p.x - l * 0.60 + tomba, topo + 0.09 * e), Vector2(p.x + l * 0.60 + tomba, topo + 0.09 * e),
		Vector2(p.x + l * 0.76, p.y - 0.70 * e), Vector2(p.x - l * 0.76, p.y - 0.70 * e)]), Color("#14161c").lerp(Color("#7dd3fc"), 0.25))
	_caixa(Rect2(p.x - l, p.y - 0.74 * e, l * 2.0, 0.52 * e), cor, 0.13 * e)
	_caixa(Rect2(p.x - l * 0.9, p.y - 0.33 * e, l * 1.8, 0.17 * e), Color("#14161c"), 0.06 * e)
	draw_rect(Rect2(p.x - l * 0.86, p.y - 0.70 * e, l * 1.72, 0.05 * e), cor.lightened(0.45))
	for s in [-1.0, 1.0]:
		_caixa(Rect2(p.x + s * l * 0.70 - 0.22 * e, p.y - 0.58 * e, 0.44 * e, 0.15 * e), Color("#ff3348"), 0.05 * e)
	if e > 40.0:
		_caixa(Rect2(p.x - 0.24 * e, p.y - 0.56 * e, 0.48 * e, 0.14 * e), Color("#f4f6f8"), 0.03 * e)
	if e_policia:
		var pisca := int(Time.get_ticks_msec() / 160.0) % 2 == 0
		for s in [-1.0, 1.0]:
			var acesa: bool = (s > 0.0) == pisca
			draw_rect(Rect2(p.x + (0.0 if s > 0.0 else -0.42 * e), topo - 0.13 * e, 0.42 * e, 0.13 * e), (Color("#ff2233") if s < 0.0 else Color("#2d6bff")) if acesa else Color("#2a2f45"))


func _caixa(r: Rect2, cor: Color, raio: float) -> void:
	_quina.bg_color = cor
	_quina.set_corner_radius_all(int(raio))
	draw_style_box(_quina, r)


## A Viatura vem de trás: aparece no espelho lá em cima, crescendo.
func _retrovisor(w: float) -> void:
	var r := Rect2(w / 2.0 - 130.0, 74.0, 260.0, 78.0)
	_caixa(r.grow(5.0), Color("#ff2233") if perseguido > 0.0 and int(tempo * 6.0) % 2 == 0 else Color("#8a93a8"), 14.0)
	_caixa(r, Color("#1d1342"), 10.0)
	draw_colored_polygon(PackedVector2Array([Vector2(w / 2.0 - 14, r.position.y + 14), Vector2(w / 2.0 + 14, r.position.y + 14), Vector2(w / 2.0 + 116, r.end.y), Vector2(w / 2.0 - 116, r.end.y)]), Color("#2a2f45"))
	var perto := clampf(1.0 - (-policia["z"] - 4.6) / 45.0, 0.0, 1.0)
	var e := lerpf(7.0, 34.0, perto * perto)
	_carro(Vector2(w / 2.0 - clampf(policia["x"] - x, -4.0, 4.0) * e * 0.5, lerpf(r.position.y + 22.0, r.end.y - 5.0, perto)), e, Color("#eef2ff"), 1.35, 0.0, true)
	if perseguido > 0.0:
		var q := Rect2(r.position.x, r.end.y + 10.0, r.size.x, 8.0)
		_caixa(q, Color("#10142e"), 4.0)
		_caixa(Rect2(q.position, Vector2(q.size.x * perseguido / PRISAO, 8.0)), Color("#ff3348"), 4.0)


func _riscos(w: float, h: float, horizonte: float) -> void:
	var c := Vector2(w / 2.0, horizonte)
	for i in 14:
		var a := TAU * i / 14.0 + 0.2
		var f := fmod(andou * 0.012 + i * 0.37, 1.0)
		var d := Vector2(cos(a) * w * 0.62, sin(a) * h * 0.62)
		draw_line(c + d * (0.55 + f * 0.4), c + d * (0.68 + f * 0.5), Color(0.8, 0.95, 1.0, 0.35 * f), 3.0)


func _placar(w: float, h: float) -> void:
	var fonte := get_theme_default_font()
	var claro := Color("#f4f6f8")
	_texto(fonte, Vector2(20, 36), Dados.t("asfalto_hud_pontos", {"n": milhar(int(pontos))}), 28, claro, HORIZONTAL_ALIGNMENT_LEFT)
	if combo > 1:
		_texto(fonte, Vector2(20, 70), Dados.t("asfalto_hud_combo", {"n": combo}), 24, NEON[2], HORIZONTAL_ALIGNMENT_LEFT)
	_texto(fonte, Vector2(w / 2.0 - 200, 48), str(ceili(tempo)), 44, NEON[1] if tempo < 10.0 else claro, HORIZONTAL_ALIGNMENT_CENTER)
	_texto(fonte, Vector2(w - 420, 40), Dados.t("asfalto_hud_kmh", {"n": roundi(velocidade * 3.6)}), 32, NEON[0], HORIZONTAL_ALIGNMENT_RIGHT)
	var b := Rect2(w - 220, 54, 200, 14)
	_caixa(b.grow(3.0), Color("#10142e", 0.8), 9.0)
	if nitro > 0.03:
		_caixa(Rect2(b.position, Vector2(b.size.x * nitro, b.size.y)), NEON[4] if not _usando else Color.WHITE, 7.0)
	_texto(fonte, Vector2(w - 420, 92), Dados.t("asfalto_nitro"), 18, NEON[4], HORIZONTAL_ALIGNMENT_RIGHT)
	if estado == "contagem":
		_texto(fonte, Vector2(w / 2.0 - 200, h * 0.40), str(maxi(1, ceili(_contagem))), 110, NEON[2], HORIZONTAL_ALIGNMENT_CENTER)
		_texto(fonte, Vector2(w / 2.0 - 500, h * 0.49), Dados.t("asfalto_controles_toque" if Jogo.usar_toque() else "asfalto_controles"), 22, claro, HORIZONTAL_ALIGNMENT_CENTER, 1000.0)
	elif _aviso_t > 0.0 and estado == "correndo":
		_texto(fonte, Vector2(w / 2.0 - 400, h * 0.36 - (1.3 - _aviso_t) * 14.0), _aviso, 32, Color(NEON[2], minf(1.0, _aviso_t * 3.0)), HORIZONTAL_ALIGNMENT_CENTER, 800.0)


func _texto(fonte: Font, onde: Vector2, t: String, tam: int, cor: Color, lado: HorizontalAlignment, larg := 400.0) -> void:
	var tt := Tema.tamanho(tam)
	draw_string_outline(fonte, onde, t, lado, larg, tt, 8, Color("#0b0a24", cor.a))
	draw_string(fonte, onde, t, lado, larg, tt, cor)
