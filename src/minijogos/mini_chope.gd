class_name MiniChope
extends MiniMundo
## Tirar na pressão (chope ou mate): segurar abre a torneira e puxar pro lado inclina o copo. Inclinado enche sem espuma;
## de pé faz o colarinho. O jeito é encher deitado e endireitar no fim, com dois dedos de espuma. A barra é a espuma.

const VAZAO := 0.26  # copo por segundo
const BOA := Vector2(0.38, 0.72)  # da barra; ela vai até 0.45 de copo
const TETO := 0.45
const ALTO := 0.142

var _liquido := 0.0
var _espuma := 0.0
var _giro := 0.0  # 0 de pé, 1 deitado
var _tecla := 0.0
var _escorreu := 0.0
var _eixo: Node3D
var _corpo_liq: MeshInstance3D
var _corpo_esp: MeshInstance3D
var _filete: MeshInstance3D
var _pinga := 0.0


func plano() -> float:
	return centro().y + 0.1


func largura() -> float:
	return 0.46


func vista() -> Array:
	return [centro() + Vector3(0.02, 0.27, 0.5), centro() + Vector3(0.02, 0.135, 0), 40.0]


func limites() -> Rect2:
	return Rect2(centro().x - 0.14, centro().z - 0.08, 0.28, 0.16)


## Colarinho agora, na barra.
func progresso() -> float:
	return clampf(_espuma / TETO, 0.0, 1.0)


func faixa_boa() -> Vector2:
	return BOA


func demo() -> Array:
	var c := centro() + Vector3(0, 0.1, 0)
	return [[0.01, c, false], [0.4, c + Vector3(0.09, 0, 0), false], [0.2, c + Vector3(0.09, 0, 0), true], [1.3, c + Vector3(0.09, 0, 0), true], [0.4, c, true], [0.7, c, true], [0.4, c, false]]


func comecar() -> void:
	gastar(str(cfg["ing"]))
	var torre := PratosMundo.peca("torneira_chope")
	torre.position = centro() + Vector3(0, 0, -0.082)
	add_child(torre)
	_eixo = Node3D.new()  # gira pela boca: ela não sai de baixo da torneira
	_eixo.position = centro() + Vector3(0, 0.17, 0)
	add_child(_eixo)
	var copo := PratosMundo.peca("tulipa")
	copo.position.y = -0.165
	_eixo.add_child(copo)
	_corpo_liq = Drinks._parte(ModelosPraia.cil(0.02, 0.03, 0.01, 20), Color(str(cfg["cor"])), Vector3.ZERO, 0.2)
	_corpo_esp = Drinks._parte(ModelosPraia.cil(0.02, 0.03, 0.01, 20), Color("#FFF8E6"), Vector3.ZERO, 0.9)
	_eixo.add_child(_corpo_liq)
	_eixo.add_child(_corpo_esp)
	_filete = Drinks._parte(ModelosPraia.cil(0.0045, 0.0052, 1.0, 8), Color(str(cfg["cor"])), Vector3.ZERO, 0.2)
	add_child(_filete)
	_nivel()


func teclas(v: Vector2, delta: float) -> bool:
	_tecla = clampf(_tecla + v.x * delta * 2.2, 0.0, 1.0)
	return true


func _quer() -> float:
	return _tecla if por_tecla else clampf(absf(ponta.x - centro().x) / 0.085, 0.0, 1.0)


func _faixa(corpo: MeshInstance3D, de: float, ate: float) -> void:
	corpo.visible = ate - de > 0.004
	if not corpo.visible:
		return
	var m := corpo.mesh as CylinderMesh
	m.height = (ate - de) * ALTO
	m.bottom_radius = ModelosPraia.raio_tulipa(de * ALTO)
	m.top_radius = ModelosPraia.raio_tulipa(ate * ALTO)
	corpo.position.y = -0.165 + 0.012 + (de + ate) / 2.0 * ALTO


func _nivel() -> void:
	_faixa(_corpo_liq, 0.0, _liquido)
	_faixa(_corpo_esp, _liquido, _liquido + _espuma)


func andar(delta: float) -> void:
	var abre := apertado and not terminou
	_giro = lerpf(_giro, _quer() if (apertado or por_tecla) and not terminou else 0.0, 1.0 - exp(-11.0 * delta))
	var lado := 1.0 if por_tecla or ponta.x >= centro().x else -1.0
	_eixo.rotation.z = lerpf(_eixo.rotation.z, _giro * 0.72 * lado, 1.0 - exp(-16.0 * delta))
	_filete.visible = abre
	if abre:
		var topo := centro().y + 0.243
		var fundo := centro().y + 0.02 + (_liquido + _espuma) * ALTO * cos(_eixo.rotation.z)
		(_filete.mesh as CylinderMesh).height = maxf(topo - fundo, 0.01)
		_filete.position = Vector3(centro().x, (topo + fundo) / 2.0, centro().z)
		_pinga -= delta
		if _pinga <= 0.0:
			_pinga = 0.22
			Visuais.tocar("ingrediente_agua", -16.0, 0.9 + 0.5 * (_liquido + _espuma))
		var faz := lerpf(0.78, 0.03, clampf(_giro * 1.25, 0.0, 1.0))  # quanto do jato vira espuma
		_liquido += VAZAO * delta * (1.0 - faz)
		_espuma += VAZAO * delta * faz
		var cabe := 1.0 - 0.24 * maxf(_giro - 0.25, 0.0)  # deitado, a borda chega antes: escorre
		if _liquido + _espuma > cabe:
			var sobra := _liquido + _espuma - cabe
			_escorreu += sobra
			_liquido -= sobra
			if _escorreu > 0.02 and _escorreu - sobra <= 0.02:
				recado(texto("_escorre"), centro() + Vector3(0.05, 0.2, 0), Mira.COR_LONGE.lightened(0.3), 30)
	elif _espuma > 0.0 and not terminou:  # parada, a espuma assenta devagar
		var some := minf(_espuma, 0.022 * delta)
		_espuma -= some
		_liquido += some * 0.3
	_nivel()
	if terminou or _liquido + _espuma < 0.985 or _giro > 0.35:
		return
	var p := progresso()
	var n := "perfeito" if p >= BOA.x and p <= BOA.y else ("bom" if p >= BOA.x * 0.5 and p <= BOA.y + 0.22 else "torto")
	if _escorreu > 0.12 and n == "perfeito":
		n = "bom"
	arte()["colarinho"] = snappedf(_espuma, 0.01)
	if n != "perfeito":
		recado(texto("_muita" if p > BOA.y else "_pouca"), centro() + Vector3(0, 0.25, 0), Color("#FFF8EE"), 30)
	nota_final(n, 1.1)
