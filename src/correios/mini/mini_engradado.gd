class_name MiniEngradado
extends MiniVolume
## Montar a grade de madeira em volta do que é frágil e pesado: cada tábua chega no lugar e um prego espera a martelada. O anel fecha em
## cima dele; bater na hora certa enterra de uma vez, fora da hora entorta.

const FECHA := 1.15  # s do anel

var _tabuas: Array = []
var _grupos: Array = []  # quais tábuas entram em cada martelada
var _i := 0
var _t := 0.0
var _anel: MeshInstance3D
var _mira: MeshInstance3D
var _prego: Node3D
var _notas: Array = []
var _espera := 0.0


func comecar() -> void:
	desenhar({"engradado": false, "selo": ""})
	_tabuas = Volume.tabuas(tamanho())
	_grupos = [[0, 1, 2, 3], [7, 8, 9, 10, 11, 12, 13], [6], [5], [4], [14, 15]]
	_mira = alvo(Vector3.ZERO, 0.05, Color("#FFD23F"))
	_anel = alvo(Vector3.ZERO, 0.05, Color("#FFF8EE"))
	_prego = Node3D.new()
	_prego.add_child(Forma.cilindro(0.008, 0.07, Color("#C9CED4"), Vector3.ZERO, 0.6))
	_prego.add_child(Forma.cilindro(0.018, 0.008, Color("#E4E8EC"), Vector3(0, 0.035, 0), 0.6))
	add_child(_prego)
	_nova()


func _nova() -> void:
	_t = 0.0
	_espera = 0.28
	for k: int in _grupos[_i]:
		var b := Volume.tabua(_tabuas[k], k)
		var ate := b.position
		add_child(b)
		b.position = ate + (Vector3(0, 0.5, 0) if ate.y > tamanho().y else Vector3(ate.x * 0.5, 0.25, signf(ate.z) * 0.5))
		b.create_tween().tween_property(b, "position", ate, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	var q := _onde()
	_mira.position = q
	_anel.position = q
	var topo := q.y > tamanho().y
	_prego.position = q + (Vector3(0, 0.02, 0) if topo else Vector3(0, 0, 0.02))
	_prego.rotation = Vector3.ZERO if topo else Vector3(PI / 2.0, 0, 0)


func _onde() -> Vector3:
	var t: Array = _tabuas[_grupos[_i][0]] if _i != 1 else _tabuas[1]
	var c: Vector3 = t[0]
	var m: Vector3 = t[1]
	var lado := 1.0 if _i % 2 == 0 else -1.0
	match _i:
		0: return Vector3(tamanho().x / 2.0 + 0.03, tamanho().y * 0.62, tamanho().z / 2.0 + 0.05)
		1: return Vector3(-tamanho().x / 2.0 - 0.03, tamanho().y * 0.75, tamanho().z / 2.0 + 0.05)
	return c + Vector3(lado * (m.x / 2.0 - 0.09), 0.012 if c.y > tamanho().y else 0.0, 0.0 if c.y > tamanho().y else 0.014)


func progresso() -> float:
	return float(_i) / _grupos.size()


## 0 = aberto, 1 = em cima do prego.
func _fase() -> float:
	return _t / FECHA


func na_hora() -> bool:
	return _espera <= 0.0 and absf(_fase() - 1.0) < 0.10


func apertar() -> void:
	if terminou or _espera > 0.0:
		return
	if not em_cima(_onde(), 0.10):
		return
	var e := absf(_fase() - 1.0)
	var n := "perfeito" if e < 0.13 else ("bom" if e < 0.30 else "torto")
	_notas.append(n)
	Visuais.tocar("caixa_batendo", -3.0, {"perfeito": 1.5, "bom": 1.3, "torto": 0.8}[n])
	if n == "torto":
		erros += 1
		aviso(Dados.t("vol_prego_torto"), _onde() + Vector3(0, 0.1, 0.05), cor_nota(n), 40)
	else:
		Efeitos.rajada(self, _onde(), Volume.MADEIRA, 6, 0.02, 0.8)
	var resto := _prego.duplicate() as Node3D  # a cabeça fica na madeira
	add_child(resto)
	var fundo := (Vector3(0, -0.04, 0) if _onde().y > tamanho().y else Vector3(0, 0, -0.04)) * (1.0 if n != "torto" else 0.4)
	resto.create_tween().tween_property(resto, "position", resto.position + fundo, 0.06)
	if n == "torto":
		resto.rotation.z = 0.6
	_i += 1
	if _i < _grupos.size():
		_nova()
		return
	_mira.visible = false
	_anel.visible = false
	_prego.visible = false
	var v := 0.0
	for q in _notas:
		v += {"perfeito": 1.0, "bom": 0.8, "torto": 0.4}[q] / _grupos.size()
	fez["engradado"] = true
	fez["cinta"] = v
	fez["selo"] = pacote["destino"]
	fez["material"] = float(fez.get("material", 0.0)) + float(Volume.cfg()["materiais"]["engradado"]["custo"])
	var nota := media(_notas)
	aviso(Dados.t("vol_engradado_" + nota), Vector3(0, tamanho().y + 0.25, 0), cor_nota(nota), 56, 1.1)
	fim(nota, 1.0)


func andar(delta: float) -> void:
	if terminou:
		return
	_espera -= delta
	_mira.visible = _espera <= 0.0
	_anel.visible = _mira.visible
	_prego.visible = _mira.visible
	if _espera > 0.0:
		return
	_t += delta
	if _t > FECHA * 1.35:
		_t = 0.0
	var k := maxf(3.4 - 2.4 * _fase(), 0.6)
	_anel.global_basis = cam().global_basis * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(k, 0.15, k))
	pintar(_anel, Mira.COR_PERFEITO if absf(_fase() - 1.0) < 0.13 else Color("#FFF8EE"))


func demo() -> Array:
	return demo_toque(no_plano(_onde())) if _i == 0 else []


func jogada() -> Array:
	return ["na_hora", no_plano(_onde()), na_hora] if not terminou and _espera <= 0.0 else []
