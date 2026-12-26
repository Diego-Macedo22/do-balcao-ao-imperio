class_name MiniOrdenar
extends MiniOficina
## Pôr em ordem: arrasta um em cima do outro pra trocar de lugar. cfg: modelo, n, rotulos ([textos na ordem certa]) ou "volumes" (1..n),
## cores (degradê de lombadas), paleta.

var _itens: Array = []  # {no, k (ordem certa)}
var _na_mao := -1
var _trocas := 0
var _minimo := 0
var _passo_x := 0.09


func comecar() -> void:
	arrasta = true
	var rot: Array = cfg.get("rotulos", [])
	var n: int = rot.size() if not rot.is_empty() else int(cfg.get("n", 6)) + roundi(dif() * 2.0)
	_passo_x = minf(0.74 / n, 0.12)
	add_child(Forma.caixa(Vector3(_passo_x * n + 0.05, 0.02, 0.20), Color("#C79A63"), centro() + Vector3(0, -0.008, 0)))
	var ordem := range(n)
	while true:
		ordem.shuffle()
		_minimo = _ciclos(ordem)
		if _minimo >= n / 2:
			break
	var pal: Array = cfg.get("paleta", ["#D9382E", "#F2B33D", "#2F6FD6", "#1F7A4D", "#8C4FB0", "#E07A2F", "#2AA7A0", "#C2417C", "#50565F", "#7A4A2E"])
	for i in n:
		var k: int = ordem[i]
		var no := Node3D.new()
		var m := Forma.peca(str(cfg.get("modelo", "manga_volume")), Color(str(pal[(k if rot.is_empty() else i) % pal.size()])), Color("#FFF8EE"))
		var b := Forma.medida(m)
		if b.size.y > b.size.x * 1.5 and cfg.get("deitar", true):
			m.rotation.x = -PI / 2.0  # em pé na estante: de cima mostra a lombada
			b = m.transform * b
		var f := minf(_passo_x * 0.86 / b.size.x, 0.17 / b.size.z)
		m.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * f), Vector3(-b.get_center().x, -b.position.y, -b.get_center().z) * f) * m.transform
		no.add_child(m)
		var l := letreiro(str(rot[k]) if not rot.is_empty() else str(k + 1), 74 if rot.is_empty() else 52)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.rotation.x = -PI / 2.0
		l.position = Vector3(0, b.size.y * f + 0.004, 0.02)
		no.add_child(l)
		no.position = _casa(i, n)
		add_child(no)
		_itens.append({"no": no, "k": k})


static func _ciclos(o: Array) -> int:
	var c := 0
	var a := o.duplicate()
	for i in a.size():
		while a[i] != i:
			var j: int = a[i]
			a[i] = a[j]
			a[j] = j
			c += 1
	return c


func _casa(i: int, n: int) -> Vector3:
	return centro() + Vector3((i - (n - 1) / 2.0) * _passo_x, 0.004, 0)


func _em_cima() -> int:
	var n := _itens.size()
	if absf(ponta.z - centro().z) > 0.17:
		return -1
	var i := roundi((ponta.x - centro().x) / _passo_x + (n - 1) / 2.0)
	return i if i >= 0 and i < n else -1


func progresso() -> float:
	var c := 0
	for i in _itens.size():
		c += int(_itens[i]["k"] == i)
	return float(c) / maxf(_itens.size(), 1.0)


func apertar() -> void:
	_na_mao = _em_cima()
	if _na_mao >= 0:
		Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if _na_mao < 0:
		return
	var para := _em_cima()
	if para >= 0 and para != _na_mao:
		var t: Dictionary = _itens[para]
		_itens[para] = _itens[_na_mao]
		_itens[_na_mao] = t
		_trocas += 1
		Visuais.tocar("repor", -8.0)
		if _itens[para]["k"] == para:
			recado("✔", _casa(para, _itens.size()) + Vector3(0, 0.08, 0), cor_nota("perfeito"), 40, 0.5)
	_na_mao = -1
	if progresso() >= 1.0:
		erros = maxi(_trocas - _minimo - 1, 0)
		fim(nota_por(6.0 + _itens.size() * 2.6, 0.12), 0.8)


func andar(delta: float) -> void:
	for i in _itens.size():
		var no: Node3D = _itens[i]["no"]
		var p := _casa(i, _itens.size())
		if i == _na_mao:
			p = Vector3(ponta.x, centro().y + 0.07, ponta.z)
		no.position = no.position.lerp(p, minf(delta * 16.0, 1.0))


func demo() -> Array:
	for i in _itens.size():
		if _itens[i]["k"] != i:
			return demo_arrastar(_casa(i, _itens.size()), _casa(int(_itens[i]["k"]), _itens.size()), 0.8)
	return []
