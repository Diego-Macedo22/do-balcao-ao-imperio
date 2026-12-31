class_name MiniSequencia
extends MiniOficina
## Repetir a sequência que pisca: configurar o roteador, formatar o computador, alinhar o painel da esteira. Cada rodada tem um passo a mais.
## cfg: rodadas, teclas.

const SINAIS := ["●", "◆", "★", "■", "▲", "♥"]
const CORES := ["#D9382E", "#2F6FD6", "#F2B33D", "#1F9D5C", "#8C4FB0", "#E07A9A"]
const TONS := [0.8, 0.95, 1.1, 1.25, 1.4, 1.55]

var _teclas: Array = []  # {no, mat, p, cor}
var _seq: Array = []
var _rodada := 0
var _pos := 0
var _mostra := 0.0
var _quando := 0
var _mostrando := true
var _pausa := 0.6
var _luzes: Array = []


func _n() -> int:
	return clampi(int(cfg.get("teclas", 4)) + int(dif() > 0.5), 3, 6)


func _rodadas() -> int:
	return int(cfg.get("rodadas", 3)) + int(dif() > 0.75)


func comecar() -> void:
	var c := centro()
	add_child(Forma.caixa(Vector3(0.62, 0.02, 0.36), Color("#3A3D45"), c + Vector3(0, 0.006, 0.02), 0.4))
	add_child(Forma.caixa(Vector3(0.56, 0.006, 0.07), Color("#16324A"), c + Vector3(0, 0.018, -0.105), 0.6))
	var n := _n()
	for k in n:
		var col := k % 3 if n > 4 else k
		var lin := k / 3 if n > 4 else 0
		var larg := 3 if n > 4 else n
		var p := c + Vector3((col - (larg - 1) / 2.0) * 0.14, 0.028, 0.055 if n <= 4 else -0.005 + lin * 0.115)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(CORES[k]).darkened(0.35)
		m.emission_enabled = true
		m.emission = Color(CORES[k])
		m.emission_energy_multiplier = 0.0
		var no := Forma.caixa(Vector3(0.115, 0.03, 0.095), Color.WHITE, p, 0.4)
		no.material_override = m
		add_child(no)
		var l := letreiro(SINAIS[k], 60)
		l.position = p + Vector3(0, 0.03, 0)
		add_child(l)
		_teclas.append({"no": no, "mat": m, "p": p, "aceso": 0.0})
	for r in _rodadas():
		var x := Forma.esfera(0.012, Color("#50565F"), c + Vector3(-0.05 * (_rodadas() - 1) / 2.0 + r * 0.05, 0.026, -0.105))
		add_child(x)
		_luzes.append(x)
	for k in 3:
		_seq.append(_rng.randi() % n)


func plano() -> float:
	return centro().y + 0.04


func progresso() -> float:
	return float(_rodada) / _rodadas()


func titulo() -> String:
	return "%s · %s" % [texto(), Dados.t("of_seq_olhe" if _mostrando else "of_seq_repita")]


func _acender(k: int, forte := 1.0) -> void:
	_teclas[k]["aceso"] = forte
	Visuais.tocar("bip_caixa", -8.0, TONS[k])


func apertar() -> void:
	if terminou or _mostrando:
		return
	for k in _teclas.size():
		if absf(ponta.x - _teclas[k]["p"].x) > 0.065 or absf(ponta.z - _teclas[k]["p"].z) > 0.056:
			continue
		_acender(k)
		if k == _seq[_pos]:
			_pos += 1
			if _pos >= _seq.size():
				_passou()
		else:
			errou(_teclas[k]["p"], "of_seq_errou")
			_pos = 0
			_mostrando = true
			_quando = 0
			_pausa = 0.9
			if erros >= 4:
				fim("torto", 0.8)
		return


func _passou() -> void:
	(_luzes[_rodada] as MeshInstance3D).material_override = Forma.material(Mira.COR_PERFEITO, 0.7)
	_rodada += 1
	_pos = 0
	if _rodada >= _rodadas():
		fim(["perfeito", "bom", "bom", "torto"][mini(erros, 3)], 0.9)
		return
	Visuais.tocar("encaixe_bom", -6.0)
	_seq.append(_rng.randi() % _teclas.size())
	_mostrando = true
	_quando = 0
	_pausa = 0.9


func andar(delta: float) -> void:
	for t: Dictionary in _teclas:
		t["aceso"] = maxf(float(t["aceso"]) - delta * 2.8, 0.0)
		(t["mat"] as StandardMaterial3D).emission_energy_multiplier = float(t["aceso"]) * 1.4
		(t["no"] as Node3D).position.y = t["p"].y - 0.008 * minf(float(t["aceso"]) * 2.0, 1.0)
	if terminou or not _mostrando:
		return
	_pausa -= delta
	if _pausa > 0.0:
		return
	if _quando >= _seq.size():
		_mostrando = false
		return
	_acender(_seq[_quando])
	_quando += 1
	_pausa = lerpf(0.62, 0.42, dif())


func demo() -> Array:
	return demo_toque(_teclas[_seq[0]]["p"])


func jogada() -> Array:
	return ["esperar"] if _mostrando else ["tocar", _teclas[_seq[_pos]]["p"]]
