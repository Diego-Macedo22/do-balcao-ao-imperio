class_name MiniMaquina
extends MiniCostura
## A máquina de costura: segurar é o pedal (quanto mais segura, mais ela corre) e arrastar de lado guia o pano, que passa por baixo da
## agulha parada. Na reta dá pra correr; na curva é aliviar o pé, senão a costura sai do risco.
## cfg: caminho ("reta", "barra", "curva", "onda"), comp (m de costura), roupa (a peça pronta no fim), ponto ("reto", "zigue").

const JANELA := 0.20  # meia altura do pano que se vê
const LARG := 0.50

var _s := 0.0  # m já costurados
var _v := 0.0  # m/s
var _o := 0.0  # quanto o pano foi puxado de lado
var _pega := 0.0
var _comp := 1.2
var _maq: Node3D
var _agulha: Node3D
var _volante: Node3D
var _listras: Array = []
var _riscos: Array = []  # {no, s}
var _pontos: Array = []
var _ult := 0.0
var _soma := 0.0
var _n := 0
var _fora_t := 0.0
var _som := 0.0
var _gira := 0.0
var _pano: Node3D


func _preparar() -> void:
	_comp = float(cfg.get("comp", 1.1)) * lerpf(1.0, 1.2, dif())
	_pano = trabalho(Node3D.new())
	_pano.position = centro()
	_pano.add_child(Forma.caixa(Vector3(LARG, 0.004, JANELA * 2.0), cor_pano(), Vector3(0, 0.0, 0), 0.05))
	for k in 9:
		var l := Forma.caixa(Vector3(LARG, 0.0008, 0.0025), cor_pano().darkened(0.10), Vector3.ZERO, 0.05)
		_pano.add_child(l)
		_listras.append(l)
	var s := 0.0
	while s < _comp:
		var a := Vector3(_linha(s), 0.0032, 0)
		var b := Vector3(_linha(s + 0.016), 0.0032, -0.016)
		var r := fio(a, b, Color("#FFFFFF") if cor_pano().get_luminance() < 0.6 else Color("#4A3428"), 0.0045)
		_pano.add_child(r)
		_riscos.append({"no": r, "s": s + 0.008})
		s += 0.028
	_o = -_linha(0.0)
	_maq = trabalho(viva("cost_maquina", Color("#C9607F"), Color("#F6F1E7")))
	_maq.position = centro()
	_agulha = _maq.find_child("Agulha", true, false)
	_volante = _maq.find_child("Volante", true, false)
	_arrumar()


## Onde o risco passa, de lado, depois de `s` metros de costura.
func _linha(s: float) -> float:
	var u := s / _comp
	match str(cfg.get("caminho", "curva")):
		"reta": return 0.006 * sin(u * 5.0)
		"barra": return 0.022 * sin(u * 7.0)
		"onda": return 0.060 * sin(u * 15.0) * smoothstep(0.0, 0.15, u)
	# reta, curva da cintura, reta e a cava
	return 0.085 * smoothstep(0.22, 0.42, u) - 0.15 * smoothstep(0.60, 0.80, u)


func _curva(s: float) -> float:
	return absf(_linha(s + 0.05) - _linha(s)) / 0.05


func plano() -> float:
	return centro().y + 0.006


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.66, 0.52), CENTRO + Vector3(0, 0.02, 0.0), 42.0]


func dica() -> String:
	if _fase != "escolha" and _curva(_s + 0.05) > 0.35 and _v > 0.10:
		return Dados.t("cst_curva")
	return super()


func progresso() -> float:
	return clampf(_s / _comp, 0.0, 1.0) if _fase != "escolha" else -1.0


func apertar() -> void:
	_pega = ponta.x - _o


func _maxima() -> float:
	return lerpf(0.20, 0.26, dif())


func andar(delta: float) -> void:
	if _fase == "escolha" or terminou:
		return
	if apertado:
		_v = move_toward(_v, _maxima(), delta * 0.10)
		_o = lerpf(_o, clampf(ponta.x - _pega, -0.2, 0.2), minf(delta * 14.0, 1.0))
	else:
		_v = move_toward(_v, 0.0, delta * 0.35)
	if _v > 0.001:
		_s += _v * delta
		_o += _rng.randf_range(-1.0, 1.0) * _v * 0.0022  # o pano treme mais quando ela corre
		if _s - _ult >= 0.012:
			_ult = _s
			_ponto()
		_som -= delta
		if _som <= 0.0:
			_som = 0.10
			Visuais.tocar("carretilha_corte", -18.0, 0.8 + _v * 4.0)
	_gira += _v * delta * 260.0
	if _agulha != null:
		_agulha.position.y = 0.012 * sin(_gira * 1.0)
	if _volante != null:
		_volante.rotation.x = _gira * 0.5
	_arrumar()
	if _s >= _comp:
		_pronta()


## Um ponto cai onde a agulha está: o risco pode estar ali ou não.
func _ponto() -> void:
	var fora := absf(_linha(_s) + _o)
	_soma += fora
	_n += 1
	var x := -_o
	var zigue := str(cfg.get("ponto", "")) == "zigue" or (escolheu.size() > 1 and str(escolheu[1]) == "ponto_zigue")
	var d := (0.007 if _n % 2 == 0 else -0.007) if zigue else 0.0
	var f := fio(Vector3(x - d, 0.0045, 0.0), Vector3(x + d, 0.0045, -0.010), cor_linha(), esp_linha() + 0.001)
	_pano.add_child(f)
	_pontos.append({"no": f, "s": _s})
	if fora > lerpf(0.022, 0.016, dif()):
		_fora_t += 1.0
		if _fora_t >= 3.0:
			_fora_t = -6.0
			errou(centro() + Vector3(0, 0.02, 0.05), "cst_saiu_risco")
			_v *= 0.4
	else:
		_fora_t = minf(_fora_t, 0.0) + (1.0 if _fora_t < 0.0 else 0.0)


## Tudo que é do pano anda junto: pra trás (longe de quem costura) conforme a agulha come o tecido.
func _arrumar() -> void:
	for k in _listras.size():
		var z := fposmod(k * 0.045 - _s, 0.405) - 0.2025
		_listras[k].position = Vector3(0, 0.0024, z)
	_pano.position.x = centro().x + _o
	for l: Array in [_riscos, _pontos]:
		for r: Dictionary in l:
			var z: float = float(r["s"]) - _s
			r["no"].visible = absf(z) < JANELA - 0.01
			r["no"].position.z = z


func _pronta() -> void:
	var m := _soma / maxf(_n, 1.0)
	var torto := m * 2.0
	mostrar_pronta(str(cfg.get("roupa", "calca")), cor_pano(), cores()[1], func(r: Node3D):
		var qual := str(cfg.get("roupa", "calca"))
		var fim_z: float = {"calca": 0.25, "short": 0.13, "vestido": 0.24, "casaco": 0.24}.get(qual, 0.19)
		var lados: Array = [[0.050, 0.120], [-0.120, -0.050]] if qual in ["calca", "short"] else [[-0.12, 0.12]]
		for l: Array in lados:
			for k in 9:  # a costura na barra, com o capricho que teve
				var x := lerpf(l[0], l[1], k / 9.0)
				var z := fim_z - 0.018 + _rng.randf_range(-torto, torto)
				r.add_child(fio(Vector3(x, 0.006, z), Vector3(x + (l[1] - l[0]) / 9.0 * 0.6, 0.006, z), cor_linha(), 0.005)))
	fim(nota_de(1.0 - erros * 0.13 - maxf(m - 0.006, 0.0) * 22.0 - maxf(tempo - _comp * 22.0, 0.0) * 0.01), 1.3)


func _demo() -> Array:
	return demo_segurar(centro() + Vector3(0, 0, 0.1), 1.8)


func _gesto() -> Array:
	return ["seguir", _guiar]


## O robô guia como gente: olha um pouco à frente e alivia na curva.
func _guiar() -> Array:
	if not apertado:
		return [Vector3(centro().x, plano(), centro().z + 0.10), not terminou and _v < 0.08]
	return [Vector3(_pega - _linha(_s + 0.01), plano(), centro().z + 0.10), not terminou and (_curva(_s + 0.04) < 0.30 or _v < 0.10)]
