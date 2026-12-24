class_name MiniFatiar
extends MiniMundo
## Cortar em pedaços iguais: a faca anda em cima e cada toque é um corte. As marquinhas da tábua mostram onde.
## A largura de cada pedaço vai pro prato: corte torto aparece.

const L := 0.20

var _cortes: Array = []  # x de cada corte, a partir do meio
var _notas: Array = []
var _peca: Node3D
var _faca: Node3D
var _marcas: Array = []
var _linha: MeshInstance3D
var _golpe := 0.0


func _n() -> int:
	return int(cfg["pecas"])


func plano() -> float:
	return centro().y + 0.06


func largura() -> float:
	return 0.36


func vista() -> Array:
	return [centro() + Vector3(0, 0.36, 0.28), centro() + Vector3(0, 0.03, 0.01), 40.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - L / 2.0, c.z - 0.02, L, 0.04)


func progresso() -> float:
	return float(_cortes.size()) / (_n() - 1)


func ideal(k: int) -> float:
	return -L / 2.0 + L * (k + 1) / _n()


func comecar() -> void:
	var tab := PratosMundo.peca("loja:tabua")
	var c := Vitrine.caixa_de(tab)
	tab.scale *= 0.34 / maxf(c.size.x, 0.001)
	tab.position = centro() - Vector3(0, c.position.y * tab.scale.y, 0)
	add_child(tab)
	_topo = c.size.y * tab.scale.y
	for k in _n() - 1:
		var b := BoxMesh.new()
		b.size = Vector3(0.0022, 0.0008, 0.022)
		var m := marca(b, Color("#FFF8EE"), 4)
		m.position = centro() + Vector3(ideal(k), _topo + 0.001, 0.045)
		add_child(m)
		_marcas.append(m)
	var lb := BoxMesh.new()
	lb.size = Vector3(0.0016, 0.0008, 0.10)
	_linha = marca(lb, Color("#FFD23F"), 6)
	add_child(_linha)
	_faca = Node3D.new()
	var f := PratosMundo.peca("loja:faca_sushi")
	var cf := Vitrine.caixa_de(f)
	if cf.size.x > cf.size.z:  # a lâmina aponta pro fundo
		f.rotation.y = PI / 2.0
	_faca.add_child(f)
	add_child(_faca)
	_desenhar()


var _topo := 0.02


func _larguras() -> Array:
	var xs: Array = [-L / 2.0] + _cortes + [L / 2.0]
	xs.sort()
	return range(xs.size() - 1).map(func(k): return xs[k + 1] - xs[k])


func _desenhar() -> void:
	if _peca != null:
		_peca.queue_free()
	if str(cfg["alvo"]) == "rolo":
		_peca = ArteComida.rolo_deitado(PratosMundo.receita(rid())["rolo"], _larguras(), 0.0025, 1.0 + 0.10 * (1.0 - float(arte().get("firme", 1.0))))
	else:
		_peca = Node3D.new()
		var x := -L / 2.0 - 0.00125 * _cortes.size()
		for l in _larguras():
			var v := PratosMundo.peca(str(cfg.get("bloco", "salmao_bloco")))
			var c := Vitrine.caixa_de(v)
			v.scale.x *= l / maxf(c.size.x, 0.001)
			v.position = Vector3(x + l / 2.0, 0, 0)
			x += l + 0.0025
			_peca.add_child(v)
	_peca.position = centro() + Vector3(0, _topo, 0)
	add_child(_peca)


func teclas(v: Vector2, delta: float) -> bool:
	ponta.x = clampf(ponta.x + v.x * 0.13 * delta, centro().x - L / 2.0, centro().x + L / 2.0)
	ponta.z = centro().z
	ponta.y = plano()
	return true


func apertar() -> void:
	var x := ponta.x - centro().x
	var esp := L / _n()
	if absf(x) > L / 2.0 - esp * 0.25 or _cortes.any(func(c): return absf(c - x) < esp * 0.35):
		recado(texto("_ja"), centro() + Vector3(x, 0.09, 0), Mira.COR_BOM, 28)
		return
	# qual marca ele queria? a livre mais perto
	var k := -1
	for i in _marcas.size():
		if _marcas[i].visible and (k < 0 or absf(ideal(i) - x) < absf(ideal(k) - x)):
			k = i
	var erro := absf(ideal(k) - x) / esp
	var n := "perfeito" if erro < 0.16 else ("bom" if erro < 0.34 else "torto")
	_marcas[k].visible = false
	_cortes.append(x)
	_notas.append(n)
	_golpe = 1.0
	Visuais.tocar("faca_corte_unico", -4.0)
	recado(Dados.t("mira_" + n), centro() + Vector3(x, 0.09, 0), cor_nota(n), 32)
	_desenhar()
	if _cortes.size() == _n() - 1:
		arte()["pecas"] = _larguras().map(func(l): return snappedf(l, 0.0001))
		nota_final(media(_notas), 1.0)


func andar(delta: float) -> void:
	_golpe = move_toward(_golpe, 0.0, delta * 6.0)
	var x := clampf(ponta.x - centro().x, -L / 2.0 - 0.02, L / 2.0 + 0.02)
	_faca.position = centro() + Vector3(x, _topo + 0.055 - 0.045 * sin(_golpe * PI), 0.03)
	_faca.visible = not terminou
	_linha.visible = not terminou
	_linha.position = centro() + Vector3(x, _topo + 0.06, 0.0)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_toque(centro() + Vector3(ideal(_cortes.size()), 0, 0)) if _cortes.size() < _n() - 1 else []
