class_name MiniCrocante
extends MiniJogo
## Bacon: quatro tiras no fogo, cada uma no seu tempo. Tirar cada uma quando estiver crocante (anel verde), antes
## de queimar. Teclado/controle: ↑↓ escolhe a tira, Espaço/A tira.

var _nos: Array = []
var _aneis: Array = []
var _modelos: Array = []
var _notas: Array = []
var _cesta: Node3D
var _sel := 0
var _repete := 0.0


func plano() -> float:
	return 0.82


func largura() -> float:
	return 0.5


func vista() -> Array:
	return [Vector3(-0.12, 1.45, 0.52), Vector3(-0.12, 0.81, 0.02), 40.0]


func titulo() -> String:
	return Dados.t("chef_crocante")


func dica() -> String:
	return Dados.t("chef_crocante_dica_teclas" if por_tecla else "chef_crocante_dica")


func progresso() -> float:
	return float(_tiras().filter(func(t): return t["fora"] != "").size()) / _tiras().size()


func _tiras() -> Array:
	return movel.preparo["tiras"]


func comecar() -> void:
	add_child(EstacaoChef._no_fogao("frigideira_grande"))
	_cesta = PratosChef.louca("bacon")
	_cesta.position = EstacaoChef.PRATO
	add_child(_cesta)
	for k in _tiras().size():
		var no := Node3D.new()
		add_child(no)
		_nos.append(no)
		_modelos.append("")
		var barra := BoxMesh.new()
		barra.size = Vector3(1, 0.001, 0.007)
		var a := marca(barra, Mira.COR_BOM, 4)
		add_child(a)
		_aneis.append(a)
		if _tiras()[k]["fora"] != "":
			_na_cesta(k)
			_notas.append(_tiras()[k]["nota"])


func _na_cesta(k: int) -> void:
	_nos[k].position = _lugar_cesta(k)
	_nos[k].rotation.y = -0.25 + 0.17 * k
	_por_modelo(k)
	_aneis[k].visible = false


func _lugar_cesta(k: int) -> Vector3:
	return EstacaoChef.PRATO + Vector3(-0.005 + 0.004 * k, 0.012 + 0.007 * k, -0.03 + 0.02 * k)


func _por_modelo(k: int) -> void:
	var m := EstacaoChef.modelo_do_tempo(_tiras()[k]["t"], movel.tempo_tira(), movel.margem_tira())
	if m == _modelos[k]:
		return
	_modelos[k] = m
	for f in _nos[k].get_children():
		f.queue_free()
	_nos[k].add_child(PratosChef.modelo("bacon", m))


func teclas(v: Vector2, delta: float) -> bool:
	_repete -= delta
	if absf(v.y) < 0.4:
		_repete = 0.0
	elif _repete <= 0.0:
		_repete = 0.22
		for i in _tiras().size():
			_sel = posmod(_sel + (1 if v.y > 0 else -1), _tiras().size())
			if _tiras()[_sel]["fora"] == "":
				break
	if _tiras()[_sel]["fora"] != "":
		for k in _tiras().size():
			if _tiras()[k]["fora"] == "":
				_sel = k
				break
	ponta = EstacaoChef.BOCA + EstacaoChef.lugar_tira(_sel)
	return true


func apertar() -> void:
	var melhor := -1
	var d := 0.034
	for k in _tiras().size():
		var p := EstacaoChef.BOCA + EstacaoChef.lugar_tira(k)
		if _tiras()[k]["fora"] == "" and absf(ponta.x - p.x) < 0.14 and absf(ponta.z - p.z) < d:
			d = absf(ponta.z - p.z)
			melhor = k
	if melhor >= 0:
		tirar(melhor)


func tirar(k: int) -> void:
	var t: Dictionary = _tiras()[k]
	var tempo: float = movel.tempo_tira()
	var ponto := EstacaoChef.ponto_de(t["t"], tempo, movel.margem_tira())
	var n: String = "perfeito" if ponto == "ponto" and t["t"] >= tempo else ("bom" if ponto == "ponto" else "torto")
	t["fora"] = ponto
	t["nota"] = n
	_notas.append(n)
	movel.preparo["pontos"].append(ponto)
	movel.preparo["montagem"].append("bacon")
	_aneis[k].visible = false
	recado(Dados.t({"perfeito": "chef_crocante_ok", "bom": "chef_crocante_quase", "torto": "chef_crocante_cru" if ponto == "cru" else "chef_crocante_queimou"}[n]),
		EstacaoChef.BOCA + EstacaoChef.lugar_tira(k) + Vector3(0, 0.05, 0), cor_nota(n), 32)
	Visuais.tocar("tira_no_ponto" if n != "torto" else "erro_pedido", -5.0)
	var no: Node3D = _nos[k]
	var de := no.position
	var ate := _lugar_cesta(k)
	var tw := create_tween()
	tw.tween_method(func(x: float): no.position = de.lerp(ate, x) + Vector3(0, sin(x * PI) * 0.14, 0), 0.0, 1.0, 0.32)
	tw.parallel().tween_property(no, "rotation:y", -0.25 + 0.17 * k, 0.32)
	tw.tween_callback(func(): Visuais.tocar("ingrediente_prato", -10.0))
	if _notas.size() == _tiras().size():
		var v := 0.0
		for q in _notas:
			v += NOTAS.find(q) / 2.0
		fim(nota_de(v / _notas.size()), 1.0)


func andar(_delta: float) -> void:
	for k in _tiras().size():
		var t: Dictionary = _tiras()[k]
		if t["fora"] != "":
			continue
		_por_modelo(k)
		var chia := sin(Time.get_ticks_msec() / 45.0 + k * 2.0) * 0.0012
		var p := EstacaoChef.BOCA + EstacaoChef.lugar_tira(k)
		_nos[k].position = p + Vector3(0, absf(chia), chia)
		var tempo: float = movel.tempo_tira()
		var margem: float = movel.margem_tira()
		var f := clampf(t["t"] / tempo, 0.0, 1.0)
		var cor := Color("#9FB4C7").lerp(Mira.COR_BOM, f)
		if t["t"] >= tempo + margem:
			cor = Mira.COR_LONGE
		elif t["t"] >= tempo:
			cor = Mira.COR_PERFEITO if t["t"] < tempo + margem * 0.7 else Color("#F2A33B")
		var b: MeshInstance3D = _aneis[k]
		b.scale = Vector3(0.2 * f, 1, 1.0 if t["t"] < tempo else 1.5)
		b.position = p + Vector3(-0.1 + 0.1 * f, 0.022, 0.024)
		pintar(b, cor)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	for k in _tiras().size():
		var t: Dictionary = _tiras()[k]
		if t["fora"] == "" and EstacaoChef.ponto_de(t["t"], movel.tempo_tira(), movel.margem_tira()) == "ponto":
			return demo_toque(EstacaoChef.BOCA + EstacaoChef.lugar_tira(k))
	return []
