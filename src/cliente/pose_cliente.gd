class_name PoseCliente
extends SkeletonModifier3D
## O corpo do cliente por cima da animação do modelo (Kenney/Marin): cabeça, tronco, braços e pé andam atrás
## de alvos com uma mola, então todo gesto entra e sai macio e passa um tiquinho do ponto, como gente.
## Quem decide os gestos é o AnimadorCliente; aqui só tem a conta. Medidas no espaço do esqueleto (+Z = frente).

const BRACO := 0.215  # do ombro até o meio da mão
const OMBRO := Vector3(0.1, 0.287, -0.018)
const BOCA := Vector3(0, 0.074, 0.166)  # no osso da cabeça
const FOLGA_ROSTO := 0.052  # meia mão: o meio da mão nunca chega mais perto do rosto que isso
const BOCHECHA := Vector3(0.098, 0.062, 0.146)
## Rapidez da mola de cada canal (maior = mais seco).
const RAPIDEZ := {"mastiga": 26.0, "boca": 24.0, "pe": 22.0, "bochecha": 12.0, "desloca": 6.0, "cab_y": 8.5}
const RAPIDEZ_PADRAO := 10.0
const TEMPO_PEGAR := 0.16  # do prato até a mão (s)
const AMORTECE := 0.82  # < 1: passa um pouco do ponto e volta

## Alvos (graus, menos boca/bochecha/mastiga de 0 a 1 e desloca em metros do esqueleto).
## cab_x: + olha pra baixo. cab_y/tronco_y: + vira pra esquerda dele. cab_z/tronco_z: tomba. pe: bate o pé.
var alvo := {"cab_x": 0.0, "cab_y": 0.0, "cab_z": 0.0, "tronco_x": 0.0, "tronco_y": 0.0, "tronco_z": 0.0,
	"desloca": 0.0, "boca": 0.0, "bochecha": 0.0, "mastiga": 0.0, "pe": 0.0, "peso_d": 0.0, "peso_e": 0.0}
## Pra onde cada braço aponta, do ombro (direito = -X).
var alvo_braco := {"d": Vector3(-0.4, -1, 0.2), "e": Vector3(0.4, -1, 0.2)}
var lado_bochecha := 1.0

var _x := {}
var _v := {}
var _braco := {"d": Vector3(-0.4, -1, 0.2), "e": Vector3(0.4, -1, 0.2)}
var _vb := {"d": Vector3.ZERO, "e": Vector3.ZERO}
var _boca: MeshInstance3D
var _bochecha: MeshInstance3D
## Coisas na mão: nó (filho do esqueleto) -> {"mao": "d"/"e"/"2", "frente": m, "cima": m, "gira": graus}
var _na_mao := {}
var maos := {"d": Vector3.ZERO, "e": Vector3.ZERO}  # onde as mãos ficaram neste quadro
var ombro_y := OMBRO.y
var _bracos_ossos := {"d": -1, "e": -1}
var _cabeca := -1
var _tronco := -1
var _pe := -1


func _init() -> void:
	name = "PoseCliente"
	for k in alvo:
		_x[k] = 0.0
		_v[k] = 0.0


func zerar() -> void:
	for k in alvo:
		alvo[k] = 0.0


## Anda as molas. Chamado pelo animador (respeita a pausa e a velocidade do jogo).
func avancar(delta: float) -> void:
	var passos := clampi(ceili(delta / 0.02), 1, 12)
	var dt := minf(delta / passos, 0.02)
	for _i in passos:
		for k in alvo:
			var w: float = RAPIDEZ.get(k, RAPIDEZ_PADRAO)
			_v[k] += ((alvo[k] - _x[k]) * w * w - _v[k] * 2.0 * AMORTECE * w) * dt
			_x[k] += _v[k] * dt
		for l in _braco:
			_vb[l] += (((alvo_braco[l] as Vector3).normalized() - _braco[l]) * 121.0 - _vb[l] * 2.0 * AMORTECE * 11.0) * dt
			_braco[l] += _vb[l] * dt
	for no in _na_mao.keys():
		var h: Dictionary = _na_mao[no]
		h["na_mao"] = move_toward(float(h["na_mao"]), 0.0 if h["volta"] else 1.0, delta / TEMPO_PEGAR)
		if h["volta"] and h["na_mao"] <= 0.0:
			_na_mao.erase(no)
			if is_instance_valid(no):
				no.queue_free()
			(h["fim"] as Callable).call()


func valor(canal: String) -> float:
	return _x[canal]


## Segura um nó na mão ("d", "e" ou "2" = as duas). frente/cima: afastamento a partir da mão.
## `de` (mundo): de onde ele sai; escorrega de lá até a mão em vez de aparecer nela.
func segurar(no: Node3D, mao: String, de: Vector3, frente := 0.03, cima := 0.0, gira := 0.0) -> void:
	if no.get_parent() == null:
		get_skeleton().add_child(no)
	_na_mao[no] = {"mao": mao, "frente": frente, "cima": cima, "gira": gira, "base": no.transform.basis,
		"mesa": get_skeleton().to_local(de), "na_mao": 0.0, "volta": false, "fim": Callable()}


## Devolve pro lugar escorregando e, chegando, some e avisa.
func devolver(no: Node3D, pra: Vector3, fim: Callable) -> void:
	if not _na_mao.has(no):
		return
	var h: Dictionary = _na_mao[no]
	h["mesa"] = get_skeleton().to_local(pra)
	h["volta"] = true
	h["fim"] = fim


func largar(no) -> void:
	_na_mao.erase(no)
	if is_instance_valid(no):
		no.queue_free()


func largar_tudo() -> void:
	for no in _na_mao.keys():
		largar(no)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if _tronco < 0:
		_tronco = sk.find_bone("torso")
		_cabeca = sk.find_bone("head")
		_pe = sk.find_bone("leg-right")
		_bracos_ossos = {"d": sk.find_bone("arm-right"), "e": sk.find_bone("arm-left")}
		if _tronco < 0 or _cabeca < 0 or _bracos_ossos["d"] < 0:
			active = false
			return
	ombro_y = sk.get_bone_global_pose(_bracos_ossos["d"]).origin.y  # antes de dobrar: os modelos sentados mudam de altura
	_girar(sk, _tronco, _x["tronco_x"], _x["tronco_y"], _x["tronco_z"])
	sk.set_bone_pose_position(_tronco, sk.get_bone_pose_position(_tronco) + Vector3(_x["desloca"], 0, 0))
	_girar(sk, _cabeca, _x["cab_x"], _x["cab_y"], _x["cab_z"])
	var m: float = _x["mastiga"]
	if absf(m) > 0.01:
		sk.set_bone_pose_scale(_cabeca, sk.get_bone_pose_scale(_cabeca) * Vector3(1.0 + 0.032 * m, 1.0 - 0.042 * m, 1.0 + 0.016 * m))
	if _pe >= 0 and absf(_x["pe"]) > 0.1:
		_girar(sk, _pe, -float(_x["pe"]), 0.0, 0.0)
	ombro_y = minf(ombro_y, sk.get_bone_global_pose(_bracos_ossos["d"]).origin.y)
	var base_t := sk.get_bone_global_pose(_tronco).basis.get_rotation_quaternion()
	for l in _bracos_ossos:
		var b: int = _bracos_ossos[l]
		var peso := clampf(_x["peso_" + l], 0.0, 1.0)
		if b < 0:
			continue
		if peso > 0.01:
			var eixo := Vector3(-1, 0, 0) if l == "d" else Vector3(1, 0, 0)
			var quer := base_t.inverse() * Quaternion(eixo, (_braco[l] as Vector3).normalized())
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(quer.normalized(), peso))
		if peso > 0.01:
			_afastar_do_rosto(sk, b, l)
		var g := sk.get_bone_global_pose(b)
		maos[l] = g.origin + g.basis.orthonormalized() * Vector3(-1 if l == "d" else 1, 0, 0) * BRACO
	_rosto(sk)
	for no in _na_mao.keys():
		if not is_instance_valid(no):
			_na_mao.erase(no)
			continue
		var h: Dictionary = _na_mao[no]
		var p: Vector3 = (maos["d"] + maos["e"]) / 2.0 if h["mao"] == "2" else maos[h["mao"]]
		var ombro := Vector3(0.0 if h["mao"] == "2" else (-OMBRO.x if h["mao"] == "d" else OMBRO.x), ombro_y, OMBRO.z)
		var pra_fora := (p - ombro).normalized()
		no.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(float(h["gira"]))) * (h["base"] as Basis),
			(h["mesa"] as Vector3).lerp(p + pra_fora * float(h["frente"]) + Vector3.UP * float(h["cima"]), smoothstep(0.0, 1.0, float(h["na_mao"]))))


## O braço do chibi é curto e a cara é grande: quando a mão ia entrar no rosto, o ombro vai pra frente o que faltar.
func _afastar_do_rosto(sk: Skeleton3D, braco: int, l: String) -> void:
	var g := sk.get_bone_global_pose(braco)
	var mao := g.origin + g.basis.orthonormalized() * Vector3(-1 if l == "d" else 1, 0, 0) * BRACO
	var cab := sk.get_bone_global_pose(_cabeca).orthonormalized()
	var p := cab.affine_inverse() * mao
	var falta := (BOCA.z + FOLGA_ROSTO - p.z) * smoothstep(-0.075, -0.015, p.y) * (1.0 - smoothstep(0.19, 0.25, absf(p.x)))
	if falta <= 0.0:
		return
	var tronco := sk.get_bone_global_pose(_tronco).basis.orthonormalized()
	sk.set_bone_pose_position(braco, sk.get_bone_pose_position(braco) + tronco.inverse() * cab.basis.z * minf(falta, 0.11))


func _girar(sk: Skeleton3D, osso: int, x: float, y: float, z: float) -> void:
	if absf(x) + absf(y) + absf(z) < 0.05:
		return
	sk.set_bone_pose_rotation(osso, sk.get_bone_pose_rotation(osso) * Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z))))


## Boca que abre pra morder e bochecha que estufa mastigando: dois pedacinhos presos no osso da cabeça.
func _rosto(sk: Skeleton3D) -> void:
	var ab: float = _x["boca"]
	var bo: float = _x["bochecha"]
	if _boca == null:
		return
	_boca.visible = ab > 0.06
	_bochecha.visible = bo > 0.06
	if not _boca.visible and not _bochecha.visible:
		return
	var g := sk.get_bone_global_pose(_cabeca)
	_boca.transform = g * Transform3D(Basis.from_scale(Vector3(0.036, 0.040 * ab, 0.006)), BOCA)
	_bochecha.transform = g * Transform3D(Basis.from_scale(Vector3(0.042, 0.038, 0.026) * clampf(bo, 0.0, 1.2)),
		BOCHECHA * Vector3(lado_bochecha, 1, 1))


static var _bola: SphereMesh
static var _peles := {}  # malha da cabeça -> material da bochecha
static var _escuro: StandardMaterial3D


func preparar_rosto(cabeca: MeshInstance3D) -> void:
	if _boca != null or cabeca == null:
		return
	if _bola == null:
		_bola = SphereMesh.new()
		_bola.radius = 1.0
		_bola.height = 2.0
		_bola.radial_segments = 10
		_bola.rings = 5
		_escuro = StandardMaterial3D.new()
		_escuro.albedo_color = Color("#4A1D1C")
		_escuro.roughness = 0.9
	var malha: Mesh = cabeca.get_meta("malha_normal", cabeca.mesh)
	if not _peles.has(malha):
		var pele := StandardMaterial3D.new()
		pele.roughness = 1.0
		pele.albedo_color = Cara.ler(malha, cabeca.get_active_material(0))["pele"]
		_peles[malha] = pele
	_boca = _pedaco(_escuro)
	_bochecha = _pedaco(_peles[malha])


func _pedaco(mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _bola
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	get_skeleton().add_child(mi)
	return mi
