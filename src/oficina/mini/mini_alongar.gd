class_name MiniAlongar
extends MiniOficina
## Alongamento: ache a ponta do tamanho de cada unha, encaixe e lixe pra lá e pra cá até a linha. Passou da linha, encurtou.
## cfg: pele, cor (da ponta), forma ("quadrada", "amendoada", "bailarina", "stiletto"), n.

const PASSO := 0.155
const CURTA := 0.080  # a unha de verdade
const LARGURAS := [0.078, 0.098, 0.118]

var _bases: Array = []
var _tam: Array = []  # tamanho (0..2) que cada unha pede
var _band: Array = []  # {no, casa, tam}
var _pego := -1
var _vez := 0
var _posta := false
var _comp := 0.0
var _alvo := 0.0
var _ponta_no: MeshInstance3D
var _linha: MultiMeshInstance3D
var _lixa: Node3D
var _po: MultiMeshInstance3D
var _ant := Vector3.ZERO
var _som := 0.0
var _notas: Array = []
var _anel: MeshInstance3D
var _refeito := 0.0


func _n() -> int:
	return int(cfg.get("n", 3)) + int(dif() > 0.5)


func _forma() -> String:
	return str(cfg.get("forma", "quadrada"))


func comecar() -> void:
	var larg := []
	for k in _n():
		_tam.append([2, 0, 1, 2][k] if _rng.randf() < 0.5 else [0, 2, 1, 0][k])
		larg.append(LARGURAS[_tam[k]])
	_bases = BonecoSalao.dedos(self, centro() + Vector3(-0.075, 0, 0.030), larg, PASSO, Color(str(cfg.get("pele", "#D9986C"))))
	for k in _n():
		var u := BonecoSalao.unha(larg[k], CURTA, "redonda", Color("#F6D9CC"))
		u.position = _bases[k]
		add_child(u)
	add_child(Forma.caixa(Vector3(0.150, 0.010, 0.420), BonecoSalao.CREME, centro() + Vector3(0.345, 0.0, 0.03), 0.4))  # a bandeja das pontas
	add_child(Forma.caixa(Vector3(0.135, 0.004, 0.405), BonecoSalao.MENTA, centro() + Vector3(0.345, 0.006, 0.03), 0.2))
	for i in 3:
		var no := BonecoSalao.unha(LARGURAS[i], 0.100, _forma(), _cor(), 0.006)
		var casa := centro() + Vector3(0.345, 0.010, -0.050 + i * 0.130)
		no.position = casa + Vector3(0, 0, 0.050)
		add_child(no)
		_band.append({"no": no, "casa": casa, "tam": i})
	_linha = BonecoSalao.monte(BoxMesh.new(), 9, 0.2)
	_po = BonecoSalao.monte(BonecoSalao.bola_barata(1.0, 6), 14, 0.1)
	add_child(_linha)
	add_child(_po)
	_lixa = Node3D.new()
	_lixa.add_child(Forma.caixa(Vector3(0.200, 0.010, 0.028), Color("#E8896B"), Vector3(0.03, 0.006, 0), 0.1))
	_lixa.add_child(Forma.caixa(Vector3(0.196, 0.003, 0.024), Color("#6B6572"), Vector3(0.03, 0.0125, 0), 0.05))
	_lixa.visible = false
	add_child(_lixa)
	_anel = anel(0.050, 0.007, Color("#FFD23F"), 6)
	add_child(_anel)
	_marcar()


func _cor() -> Color:
	return Color(str(cfg.get("cor", "#FBE3DA")))


func plano() -> float:
	return centro().y + 0.040


func titulo() -> String:
	return "%s (%d/%d)" % [Dados.t("mini_of_alongar_lixa") if _posta else texto(), mini(_vez + 1, _n()), _n()]


func dica() -> String:
	return Dados.t("mini_of_alongar_lixa_dica") if _posta else texto_dica()


## Com a ponta colada, a barra é o quanto já foi lixado.
func progresso() -> float:
	if _posta:
		return clampf((MAIOR - _comp) / (MAIOR - _alvo) * 0.72, 0.0, 1.0)
	return _vez / float(_n())


func faixa_boa() -> Vector2:
	return Vector2(0.66, 0.80) if _posta else Vector2.ZERO


const MAIOR := 0.225


func alvo_da_vez() -> Vector3:
	return _bases[_vez] + Vector3(0, 0.014, -CURTA * 0.75)


func beirada() -> Vector3:
	return _bases[_vez] + Vector3(0, 0.014, -_comp)


func _marcar() -> void:
	_alvo = [0.168, 0.155, 0.175, 0.160][_vez % 4]
	for i in 9:
		if not _posta:
			BonecoSalao.some(_linha, i)
		else:
			BonecoSalao.por(_linha, i, _bases[_vez] + Vector3((i - 4) * 0.018, 0.026, -_alvo), Vector3(0.010, 0.002, 0.004), Color("#FFD23F"))


func apertar() -> void:
	_ant = ponta
	if terminou or _posta:
		return
	for i in _band.size():
		if perto(_band[i]["casa"], 0.062):
			_pego = i
			Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if _posta:
		if _comp <= _alvo + 0.008:
			_pronta()
		return
	if _pego < 0:
		return
	var b: Dictionary = _band[_pego]
	_pego = -1
	if perto(alvo_da_vez(), 0.070):
		if b["tam"] == _tam[_vez]:
			_colar()
		else:
			errou(alvo_da_vez(), "of_nao_serve")
	(b["no"] as Node3D).position = b["casa"] + Vector3(0, 0, 0.050)


func _colar() -> void:
	_posta = true
	_comp = MAIOR
	Visuais.tocar("encaixe_bom", -7.0)
	_marcar()
	_refazer()


func _refazer() -> void:
	if is_instance_valid(_ponta_no):
		_ponta_no.queue_free()
	_ponta_no = BonecoSalao.unha(LARGURAS[_tam[_vez]] * 1.02, _comp, _forma(), _cor(), 0.007)
	_ponta_no.position = _bases[_vez]
	add_child(_ponta_no)


func _pronta() -> void:
	var erro := absf(_comp - _alvo)
	var n := clampf(1.15 - erro / lerpf(0.022, 0.015, dif()) * 0.6, 0.0, 1.0)
	_notas.append(n)
	_refazer()
	var z := BonecoSalao.luz(LARGURAS[_tam[_vez]], _comp)
	z.position += _bases[_vez] + Vector3(0, 0.004, 0)
	add_child(z)
	_ponta_no = null
	Visuais.tocar("encaixe_" + nota_de(n), -6.0)
	recado(Dados.t("chef_nota_" + nota_de(n)), _bases[_vez] + Vector3(0, 0.09, -0.10), cor_nota(nota_de(n)), 32, 0.6)
	_posta = false
	_vez += 1
	if _vez >= _n():
		_vez = _n() - 1
		for i in 9:
			BonecoSalao.some(_linha, i)
		var s := 0.0
		for x: float in _notas:
			s += x / _n()
		fim(nota_de(s - erros * 0.10 - maxf(tempo - _n() * 10.0, 0.0) * 0.008), 0.9)
	else:
		_marcar()


func andar(delta: float) -> void:
	_lixa.visible = _posta and not terminou
	_anel.visible = not terminou and not _posta
	if terminou:
		return
	_anel.position = (alvo_da_vez() if _pego >= 0 else alvo_da_vez()) + Vector3(0, 0.012, 0)
	_anel.scale = Vector3(1, 0.15, 1) * (1.0 + 0.10 * sin(tempo * 7.0))
	if _pego >= 0:
		(_band[_pego]["no"] as Node3D).position = ponta + Vector3(0, 0.015, 0.050)
	var d := minf(absf(ponta.x - _ant.x), 0.05)
	_ant = ponta
	if not _posta:
		for i in 14:
			BonecoSalao.some(_po, i)
		return
	# a lixa encosta na ponta que ainda sobra
	var encosta := absf(ponta.x - beirada().x) < 0.13 and absf(ponta.z - beirada().z) < 0.060
	_lixa.position = Vector3(ponta.x, ponta.y - 0.012, beirada().z - 0.012) if encosta and apertado else ponta + Vector3(0, 0.01, 0)
	_som -= delta
	_refeito -= delta
	var lixou := apertado and encosta and d > 0.0008
	for i in 14:
		if not lixou:
			BonecoSalao.some(_po, i)
			continue
		var f := fposmod(tempo * 2.2 + i * 0.07, 1.0)
		BonecoSalao.por(_po, i, beirada() + Vector3(sin(i * 2.4) * 0.05, 0.004 - f * 0.02, -f * 0.045), Vector3.ONE * 0.0035 * (1.0 - f * 0.5), _cor().lightened(0.2))
	if not lixou:
		return
	_comp -= d * lerpf(0.060, 0.080, dif())
	if _som <= 0.0:
		_som = 0.13
		Visuais.tocar("esfregar", -12.0, 1.5)
	if _refeito <= 0.0:
		_refeito = 0.05
		_refazer()
	if _comp < _alvo - 0.022:
		errou(beirada(), "of_curto")
		_pronta()


func demo() -> Array:
	if _posta:
		var b := beirada()
		return demo_passar([b + Vector3(-0.04, 0, 0), b + Vector3(0.04, 0, 0), b + Vector3(-0.04, 0, 0), b + Vector3(0.04, 0, 0)], 1.2)
	return demo_arrastar(_band[_tam[0]]["casa"], alvo_da_vez(), 1.0)


func passo_id() -> String:
	return passo + ("_lixa" if _posta else "")


func jogada() -> Array:
	if not _posta:
		return ["arrastar", _band[_tam[_vez]]["casa"], alvo_da_vez()]
	var b := beirada()
	var falta := maxf(_comp - _alvo, 0.0)
	var vai := minf(falta / lerpf(0.060, 0.080, dif()) / 4.0, 0.05)  # quatro idas e vindas, e chega mais perto a cada rodada
	return ["passar", [b + Vector3(-vai, 0, 0), b + Vector3(vai, 0, 0), b + Vector3(-vai, 0, 0), b + Vector3(vai, 0, 0)]]
