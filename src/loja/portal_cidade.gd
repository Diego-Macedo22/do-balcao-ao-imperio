class_name PortalCidade
extends RefCounted
## De dentro da loja a cidade só aparece pelo vão da porta (e, com 2º andar, pelo buraco da escada).
## Guarda as caixas da cidade em árvore (pedaço > quadra > célula) e, com a câmera lá dentro, deixa na
## camada CAMADA só o que passa pela pirâmide câmera → vão; o resto vai pra camada OCULTA.
## A câmera de dentro não enxerga OCULTA, nem a cidade toda quando o vão está fora da tela.
## Todas as outras câmeras (rua, obra, mapa, de cima...) enxergam as duas camadas: pra elas nada muda.
## Custo: câmera parada, nada; girando, só os cantos do vão; andando, refaz a cada PASSO metros.

const CAMADA := 1 << 17  # camada de render 18
const OCULTA := 1 << 18  # camada de render 19
const LONGE_DA_LUZ := 1 << 16  # camada de render 17: a rua viva e o chão do horizonte, que também não levam lâmpada de dentro
const SEM_LAMPADA := CAMADA | OCULTA | LONGE_DA_LUZ
const PASSO := 0.1  # metros que a câmera anda até refazer (a pirâmide leva essa folga)
const MUITO_PERTO := 0.6  # colado no vão: não corta pelos lados, só o que está atrás da parede



## Lâmpada de dentro da loja não ilumina a cidade. Pro motor, a lâmpada pesa em todo pixel da malha que a caixa dela toca: a areia
## inteira, o mar e cada pedestre faziam a conta de quatro lâmpadas que não chegavam até eles.
static func so_na_loja(luz: Light3D) -> void:
	luz.light_cull_mask &= ~SEM_LAMPADA


var recontas := 0  # quantas vezes refez (pro teste)

var _centro := PackedVector3Array()
var _meia := PackedVector3Array()
var _fim := PackedInt32Array()  # índice logo depois do último filho
var _nos: Array = []  # Array de GeometryInstance3D por caixa
var _visto := PackedByteArray()

var _vaos: Array[PackedVector3Array] = []  # cada vão: 4 cantos em volta
var _planos: Array[PackedVector4Array] = []  # por vão: planos (normal pra fora, distância)
var _calculado_em := Vector3.INF
var _camera: Camera3D
var _ultima := Transform3D()
var _ultimo_fov := 0.0


## Uma caixa (no espaço do mundo) e o que é desenhado nela. Os filhos vêm logo depois; feche com `fechar`.
func abrir(caixa: AABB, nos: Array) -> int:
	_centro.append(caixa.get_center())
	_meia.append(caixa.size / 2.0)
	_fim.append(_fim.size() + 1)
	_nos.append(nos)
	_visto.append(1)
	for n: GeometryInstance3D in nos:
		n.layers = CAMADA
	return _fim.size() - 1


func fechar(i: int) -> void:
	_fim[i] = _fim.size()


func definir_vaos(vaos: Array[PackedVector3Array]) -> void:
	_vaos = vaos
	_calculado_em = Vector3.INF
	_ultimo_fov = 0.0


## Câmera fora da loja (ou qualquer câmera especial): vê a cidade inteira.
func tudo(cam: Camera3D) -> void:
	if cam.cull_mask & (CAMADA | OCULTA) != CAMADA | OCULTA:
		cam.cull_mask |= CAMADA | OCULTA
	_camera = null


func pelo_vao(cam: Camera3D) -> void:
	var xf := cam.global_transform
	if cam == _camera and xf == _ultima and cam.fov == _ultimo_fov:
		return
	_camera = cam
	_ultima = xf
	_ultimo_fov = cam.fov
	var mascara := cam.cull_mask & ~(CAMADA | OCULTA)
	if _vao_na_tela(cam, xf):
		mascara |= CAMADA
		if xf.origin.distance_squared_to(_calculado_em) > PASSO * PASSO:
			_calculado_em = xf.origin
			_refazer(xf.origin)
	if cam.cull_mask != mascara:
		cam.cull_mask = mascara


## Algum vão tem pedaço dentro do campo de visão? (planos da câmera, com 5% de folga)
func _vao_na_tela(cam: Camera3D, xf: Transform3D) -> bool:
	if cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return true
	var tela := cam.get_viewport().get_visible_rect().size
	var aspecto := tela.x / maxf(1.0, tela.y)
	var ty := tan(deg_to_rad(cam.fov) / 2.0) * 1.05
	var tx := ty * aspecto
	if cam.keep_aspect == Camera3D.KEEP_WIDTH:
		tx = ty
		ty = tx / aspecto
	for vao in _vaos:
		var tras := 0
		var esq := 0
		var dir := 0
		var baixo := 0
		var cima := 0
		for p in vao:
			var l := (p - xf.origin) * xf.basis  # no espaço da câmera (frente = -Z)
			tras += int(l.z > 0.0)
			esq += int(l.x < l.z * tx)
			dir += int(l.x > -l.z * tx)
			baixo += int(l.y < l.z * ty)
			cima += int(l.y > -l.z * ty)
		if maxi(tras, maxi(maxi(esq, dir), maxi(baixo, cima))) < vao.size():
			return true
	return false


func _refazer(olho: Vector3) -> void:
	recontas += 1
	_planos.clear()
	for vao in _vaos:
		_planos.append(_piramide(olho, vao))
	var i := 0
	var n := _fim.size()
	while i < n:
		if _passa(_centro[i], _meia[i]):
			if _visto[i] == 0:
				_visto[i] = 1
				for no: GeometryInstance3D in _nos[i]:
					no.layers = CAMADA
			i += 1
			continue
		if _visto[i] == 1:  # some junto com os filhos (pai escondido = filhos já escondidos)
			for k in range(i, _fim[i]):
				if _visto[k] == 1:
					_visto[k] = 0
					for no: GeometryInstance3D in _nos[k]:
						no.layers = OCULTA
		i = _fim[i]


func _passa(c: Vector3, m: Vector3) -> bool:
	for planos in _planos:
		var fora := false
		for p in planos:
			if p.x * c.x + p.y * c.y + p.z * c.z - p.w > absf(p.x) * m.x + absf(p.y) * m.y + absf(p.z) * m.z:
				fora = true
				break
		if not fora:
			return true
	return false


## Planos da pirâmide olho → vão (aumentado pra continuar certo até a câmera andar PASSO), só do vão pra lá.
static func _piramide(olho: Vector3, vao: PackedVector3Array) -> PackedVector4Array:
	var r := PackedVector4Array()
	var meio := (vao[0] + vao[1] + vao[2] + vao[3]) / 4.0
	var n := (vao[1] - vao[0]).cross(vao[2] - vao[0]).normalized()
	if n.dot(olho - meio) < 0.0:
		n = -n
	r.append(Vector4(n.x, n.y, n.z, n.dot(meio)))  # do lado de cá do vão não conta
	var d := n.dot(olho - meio)
	if d < MUITO_PERTO:
		return r
	var lado := 0.0  # o quanto o vão está de lado: visto raspando, um passo muda mais a vista
	for p in vao:
		lado = maxf(lado, ((p - olho) + n * d).length())
	var folga := PASSO * (1.0 + lado / (d - PASSO))
	var a := (vao[1] - vao[0]).normalized() * folga
	var b := (vao[3] - vao[0]).normalized() * folga
	var q := [vao[0] - a - b, vao[1] + a - b, vao[2] + a + b, vao[3] - a + b]
	for i in 4:
		var pn: Vector3 = (q[i] - olho).cross(q[(i + 1) % 4] - olho).normalized()
		if pn.dot(meio - olho) > 0.0:
			pn = -pn
		r.append(Vector4(pn.x, pn.y, pn.z, pn.dot(olho)))
	return r
