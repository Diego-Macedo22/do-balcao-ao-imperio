class_name MiniBisnaga
extends MiniJogo
## Riscar o molho no cachorro-quente: segura pra apertar a bisnaga e segue o desenho de ponta a ponta. Cada molho tem
## o seu desenho (RiscoMolho). Parar num lugar só faz poça. No teclado a bisnaga anda sozinha e as setas só guiam.

const PASSO := 0.0035  # um ponto do traço a cada tanto andado
const MAX_PONTOS := 220
const VEL_X := 0.062  # teclado: a bisnaga anda sozinha
const VEL_Z := 0.10

var molho := "ketchup"
var _onde := Vector3.ZERO  # o lanche, no espaço da bancada
var _tracos: Array = []
var _risco: MeshInstance3D
var _bolinhas: Array = []
var _bisnaga: Node3D
var _bico: MeshInstance3D
var _cobriu := 0.0
var _som := 0.0
var _suja := false


func plano() -> float:
	return RiscoMolho.TOPO


func largura() -> float:
	return 0.40


func vista() -> Array:
	return [_onde + Vector3(0, 0.40, 0.17), _onde + Vector3(0, 0.03, -0.008), 40.0]


func titulo() -> String:
	return Dados.t("bisnaga_titulo", {"ing": Dados.nome_ingrediente(molho).to_lower()})


func dica() -> String:
	return Dados.t("bisnaga_dica_teclas" if por_tecla else "bisnaga_dica")


func progresso() -> float:
	return _cobriu


func texto_confirmar() -> String:
	return Dados.t("chef_ok")


func pode_confirmar() -> bool:
	return not terminou and not apertado and _cobriu > 0.15


func acima_do_dedo() -> float:
	return 64.0


func limites() -> Rect2:
	return Rect2(-0.15, -0.05, 0.3, 0.1)


## Antes de entrar no palco: fica no lugar e no tamanho do lanche (que muda com a vista, ver Perspectiva).
func mirar(bancada: BancadaMontagem, p_molho: String) -> MiniBisnaga:
	molho = p_molho
	_onde = bancada._no_tampo(BancadaMontagem.LUGAR_PILHA)
	position = _onde
	if bancada._pilha_visual != null:
		scale = bancada._pilha_visual.scale
	return self


func comecar() -> void:
	for p in RiscoMolho.guia(molho, 34):
		var d := CylinderMesh.new()
		d.top_radius = 0.0016
		d.bottom_radius = 0.0016
		d.height = 0.0004
		d.radial_segments = 10
		var b := marca(d, Color.WHITE, 3)
		var fundo := marca(d.duplicate() as CylinderMesh, Color("#4A3428"), 2)  # contorno: aparece no pão claro também
		fundo.scale = Vector3(1.7, 0.5, 1.7)
		b.add_child(fundo)
		b.position = Vector3(p.x, RiscoMolho.altura(p.y) + 0.004, p.y)
		add_child(b)
		_bolinhas.append(b)
	_bisnaga = Node3D.new()
	var v := Visuais.modelo("produto", molho, Jogo.ramo, Vector3(0.05, 0.16, 0.05), {"forma": "cilindro"})
	var c := Vitrine.caixa_de(v)
	v.scale *= 0.12 / maxf(c.size.y, 0.001)
	v.position.y = -(c.position.y + c.size.y) * v.scale.y  # o bico na origem
	_bisnaga.add_child(v)
	_bisnaga.rotation = Vector3(-(PI - 0.75), 0, 0)  # de cabeça pra baixo, tombada pra trás: não tapa o desenho
	add_child(_bisnaga)
	_bico = anel(0.005, 0.0016, Color("#FFD23F"), 6)
	add_child(_bico)
	ponta = Vector3(-RiscoMolho.MEIO, RiscoMolho.TOPO, 0)


func teclas(v: Vector2, delta: float) -> bool:
	if not apertado:
		if v == Vector2.ZERO and _tracos.is_empty():
			ponta = Vector3(-RiscoMolho.MEIO, RiscoMolho.TOPO, RiscoMolho.guia(molho)[0].y)
		ponta.x += v.x * VEL_Z * delta
	else:
		ponta.x += VEL_X * delta
		if ponta.x > RiscoMolho.MEIO + 0.004:
			apertado = false
			soltar()
	ponta.z = clampf(ponta.z + v.y * VEL_Z * delta, -0.03, 0.03)
	ponta.x = clampf(ponta.x, -0.13, 0.13)
	ponta.y = plano()
	return true


func apertar() -> void:
	_tracos.append([])
	_som = 0.0


func soltar() -> void:
	if not _tracos.is_empty() and (_tracos[-1] as Array).is_empty():
		_tracos.pop_back()
	if _cobriu >= 0.9:
		confirmar()


func _pontos() -> int:
	return _tracos.reduce(func(a, t): return a + t.size(), 0)


func andar(delta: float) -> void:
	var p := Vector2(ponta.x, ponta.z)
	var alto := RiscoMolho.altura(clampf(p.y, -0.017, 0.017))
	_bico.position = Vector3(p.x, alto + 0.003, p.y)
	_bico.visible = not terminou
	_bisnaga.visible = not terminou
	_bisnaga.position = Vector3(p.x, alto + (0.010 if apertado else 0.028), p.y)
	var aperto := 0.82 if apertado and not terminou else 1.0
	_bisnaga.scale = _bisnaga.scale.lerp(Vector3(aperto, 1.0, 1.0 / aperto), 1.0 - exp(-14.0 * delta))
	if not apertado or terminou or _tracos.is_empty():
		return
	_som -= delta
	if _som <= 0.0:
		_som = 0.4
		Visuais.tocar("bisnaga_aperta", -8.0)
	var t: Array = _tracos[-1]
	# rápido demais não deixa buraco: os pontos do caminho entram todos
	var de := Vector2(t[-1].x, t[-1].y) if not t.is_empty() else p
	var n := 1 if t.is_empty() else int(de.distance_to(p) / PASSO)
	for k in n:
		if _pontos() >= MAX_PONTOS:
			break
		var q := de.lerp(p, (k + 1.0) / n)
		if absf(q.x) < 0.14 and absf(q.y) < 0.045:
			t.append(Vector3(q.x, clampf(q.y, -0.026, 0.026), RiscoMolho.GROSSO))
			_suja = true
	if n == 0 and not t.is_empty():  # parado: engorda (poça)
		t[-1].z = minf(t[-1].z + 0.005 * delta, 0.0095)
		_suja = true
	if _suja:
		_desenhar()


func _desenhar() -> void:
	_suja = false
	if _risco != null:
		_risco.queue_free()
	_risco = RiscoMolho.malha(_tracos, molho)
	add_child(_risco)
	_cobriu = RiscoMolho.medir(_tracos, molho)[0]
	var g := RiscoMolho.guia(molho, _bolinhas.size())
	for k in g.size():
		if _bolinhas[k].visible:
			for q in _tracos[-1]:
				if Vector2(q.x, q.y).distance_to(g[k]) < 0.007:
					_bolinhas[k].visible = false
					break


func nota() -> String:
	var m := RiscoMolho.medir(_tracos, molho)
	var gordo := 0.0
	for t in _tracos:
		for q in t:
			gordo += maxf(q.z - RiscoMolho.GROSSO * 1.5, 0.0) * 40.0  # poças
	return nota_de(m[1] * lerpf(0.4, 1.0, m[0]) - minf(gordo, 0.4) + 0.05)


func confirmar() -> void:
	if terminou:
		return
	var n := nota()
	for b in _bolinhas:
		b.visible = false
	(movel as BancadaMontagem).por_molho(molho, _tracos.duplicate(true), n)
	if _risco != null:
		_risco.visible = false  # agora é o do lanche
	recado(Dados.t("bisnaga_nota_" + n), Vector3(0, 0.09, 0), cor_nota(n), 40)
	fim(n, 0.9)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_passar(range(9).map(func(k): return Vector3(_onde.x - 0.05 + 0.0125 * k, plano(), _onde.z + (0.022 if k % 2 == 0 else -0.022))), 1.6)
