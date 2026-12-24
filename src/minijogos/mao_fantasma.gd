class_name MaoFantasma
extends Control
## A mão que mostra o gesto do minijogo por cima da comida: aparece na primeira vez de cada gesto (ou quando o jogador
## fica parado) e some assim que ele começa. Segue o roteiro de MiniJogo.demo(): [[segundos, ponto, apertado], ...].
## No teclado mostra a tecla da vez embaixo da mão.

const TAM := 92.0
const DEDO := Vector2(0.435, 0.12)  # a ponta do dedo no desenho
const ESPERA_AJUDA := 7.0  # parado esse tempo, a mão volta

var palco: PalcoMini
var _mao: TextureRect
var _onda: Panel
var _tecla: PanelContainer
var _rotulo: Label
var _roteiro: Array = []
var _t := -0.7  # um respiro: a câmera ainda está chegando
var _parado := 0.0
var _ativa := false
var _apertou := false


func _ready() -> void:
	name = "MaoFantasma"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_onda = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#FFD23F", 0.25)
	sb.border_color = Color("#FFD23F")
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(40)
	_onda.add_theme_stylebox_override("panel", sb)
	_onda.size = Vector2(64, 64)
	_onda.pivot_offset = _onda.size / 2.0
	_onda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_onda)
	_mao = TextureRect.new()
	_mao.texture = Visuais.icone("mao_gesto")
	_mao.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mao.size = Vector2(TAM, TAM)
	_mao.pivot_offset = Vector2(TAM, TAM) * DEDO
	_mao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mao)
	_tecla = PanelContainer.new()
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color("#FFF8EE")
	tb.border_color = Color("#4A3428")
	tb.set_border_width_all(3)
	tb.border_width_bottom = 7
	tb.set_corner_radius_all(10)
	tb.set_content_margin_all(8)
	_tecla.add_theme_stylebox_override("panel", tb)
	_tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo = Tema.rotulo("", 20)
	_rotulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tecla.add_child(_rotulo)
	add_child(_tecla)
	modulate.a = 0.0
	_ativa = not Jogo.gestos_vistos.has(palco.mini.passo_id())


func _process(delta: float) -> void:
	var m := palco.mini
	if m == null or not is_instance_valid(m) or m.terminou:
		visible = false
		return
	# mexeu de verdade: a mão sai da frente
	var agiu := m.apertado or (m.por_tecla and Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras").length() > 0.15)
	if agiu:
		_parado = 0.0
		if _ativa and _t > 0.0:
			_ativa = false
	else:
		_parado += delta
		if not _ativa and _parado > ESPERA_AJUDA and bool(Dados.cfg("tutorial", true)):
			_ativa = true
			_t = 0.0
	modulate.a = move_toward(modulate.a, 1.0 if _ativa and _t > 0.0 else 0.0, delta * 5.0)
	if not _ativa:
		return
	_t += delta
	if _t < 0.0:
		return
	if _roteiro.is_empty():
		_roteiro = m.demo()
		if _roteiro.is_empty():
			_ativa = false
			modulate.a = 0.0
			return
	var total := 0.0
	for q in _roteiro:
		total += float(q[0])
	var no_laco := fmod(_t, total + 0.6)
	if no_laco < delta and _t > total:
		_roteiro = m.demo()  # a cada volta, o que falta fazer agora
		if _roteiro.is_empty():
			return
	var de: Array = _roteiro[0]
	var ponto: Vector3 = de[1]
	var preso := false
	var corre := no_laco
	for k in _roteiro.size():
		var q: Array = _roteiro[k]
		preso = bool(q[2])
		if corre <= float(q[0]):
			var a: Vector3 = _roteiro[maxi(k - 1, 0)][1]
			ponto = a.lerp(q[1], smoothstep(0.0, 1.0, corre / maxf(float(q[0]), 0.01)))
			break
		corre -= float(q[0])
		ponto = q[1]
		if k == _roteiro.size() - 1:
			preso = false
	var na_tela := palco._cam.unproject_position(m.to_global(ponto))
	_mao.position = na_tela - _mao.pivot_offset + (Vector2.ZERO if preso else Vector2(8, 12))
	_mao.scale = _mao.scale.lerp(Vector2.ONE * (0.86 if preso else 1.0), 1.0 - exp(-18.0 * delta))
	_onda.position = na_tela - _onda.size / 2.0
	_onda.visible = preso
	if preso and not _apertou:
		_onda.scale = Vector2.ONE * 0.3
	_apertou = preso
	_onda.scale = _onda.scale.lerp(Vector2.ONE, 1.0 - exp(-9.0 * delta))
	var tecla := m.demo_tecla(preso) if m.por_tecla else ""
	_tecla.visible = tecla != ""
	if tecla != "":
		_rotulo.text = tecla
		_tecla.size = _tecla.get_combined_minimum_size()
		_tecla.position = na_tela + Vector2(-_tecla.size.x / 2.0 + 14.0, TAM + 10.0)


## O gesto foi feito até o fim: na próxima vez a mão só aparece se o jogador parar.
func aprendeu() -> void:
	Jogo.gestos_vistos[palco.mini.passo_id()] = true
