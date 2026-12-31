class_name MiniPonto
extends MiniOficina
## Segurar até o ponto e soltar no verde: a prensa da estampa, a pistola de calor na tela, a vulcanização do pneu, a tinta do cabelo.
## Cada rodada tem o seu verde e a sua pressa. Passou, queima. cfg: n (rodadas), ferramenta ("prensa", "pistola", "vapor"), modelo/conjunto/roupa, cores.

var _v := 0.0
var _vel := 0.0
var _i := 0
var _alvos: Array = []
var _notas: Array = []
var _espera := 0.0
var _seg := false
var _tool: Node3D
var _alto := 0.0
var _base: Node3D
var _fumaca := 0.0


func comecar() -> void:
	var n := int(cfg.get("n", 3)) + int(dif() > 0.6)
	for k in n:
		_alvos.append({"a": _rng.randf_range(0.48, 0.84), "r": _rng.randf_range(0.42, 0.62) * lerpf(0.9, 1.45, dif())})
	if cfg.has("roupa"):
		_base = Tecido.peca_aberta(str(cfg["roupa"]), cores()[0], cores()[1])
	elif cfg.has("conjunto") or cfg.has("base"):
		_base = MontagemOficina.montar(cfg, true)
	else:
		_base = Forma.caixa(Vector3(0.30, 0.03, 0.22), cores()[0], Vector3(0, 0.015, 0))
	_base.position += centro()
	add_child(_base)
	_alto = 0.05
	_tool = Node3D.new()
	add_child(_tool)
	match str(cfg.get("ferramenta", "prensa")):
		"prensa":
			_tool.add_child(Forma.caixa(Vector3(0.26, 0.022, 0.20), Color("#C6CCD2"), Vector3(0, 0.011, 0), 0.8))
			_tool.add_child(Forma.caixa(Vector3(0.24, 0.035, 0.18), Color("#D9382E"), Vector3(0, 0.04, 0), 0.5))
			_tool.add_child(Forma.caixa(Vector3(0.16, 0.022, 0.026), Color("#2A2D33"), Vector3(0, 0.085, 0.05), 0.4))
		"vapor":
			_tool.add_child(Forma.cilindro(0.055, 0.05, Color("#F6F1E7"), Vector3(0, 0.03, 0), 0.5, 0.04))
			_tool.add_child(Forma.cilindro(0.016, 0.14, Color("#4BA3A0"), Vector3(0, 0.12, 0), 0.5))
		_:
			var p := Forma.cilindro(0.026, 0.12, Color("#F2B33D"), Vector3(0, 0.09, 0), 0.5)
			_tool.add_child(p)
			_tool.add_child(Forma.cilindro(0.014, 0.035, Color("#50565F"), Vector3(0, 0.02, 0), 0.7, 0.022))
	_tool.position = centro() + Vector3(0, 0.16, 0)


func titulo() -> String:
	return "%s (%d/%d)" % [texto(), mini(_i + 1, _alvos.size()), _alvos.size()]


func progresso() -> float:
	return clampf(_v, 0.0, 1.0)


func _folga() -> float:
	return lerpf(0.10, 0.062, dif())


func faixa_boa() -> Vector2:
	if terminou or _i >= _alvos.size():
		return Vector2.ZERO
	return Vector2(_alvos[_i]["a"] - _folga(), minf(_alvos[_i]["a"] + _folga(), 1.0))


func apertar() -> void:
	if _espera <= 0.0 and not terminou:
		_seg = true


func soltar() -> void:
	if not _seg:
		return
	_seg = false
	if _v < 0.12:
		return  # só encostou
	var d := absf(_v - float(_alvos[_i]["a"]))
	_marcar("perfeito" if d <= _folga() * 0.55 else ("bom" if d <= _folga() * 1.3 else "torto"))


func _marcar(n: String) -> void:
	_notas.append(n)
	recado(Dados.t("mira_" + n), centro() + Vector3(0, 0.16, 0), cor_nota(n), 40)
	Visuais.tocar("bip_caixa" if n != "torto" else "encaixe_torto", -5.0)
	_i += 1
	_espera = 0.7
	if _i >= _alvos.size():
		fim(media(_notas), 0.9)


func andar(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		_v = maxf(_v - delta * 2.4, 0.0)
	elif _seg and not terminou:
		_v += delta * float(_alvos[_i]["r"]) * (0.7 + 0.6 * _v)  # acelera no fim: é ali que se perde
		_fumaca -= delta
		if _fumaca <= 0.0:
			_fumaca = 0.35
			Visuais.tocar("chapa_chiando", -18.0, 1.2)
		if _v >= 1.0:
			_seg = false
			erros += 1
			recado(Dados.t("of_queimou"), centro() + Vector3(0, 0.12, 0), cor_nota("torto"), 38)
			_marcar("torto")
	else:
		_v = maxf(_v - delta * 0.8, 0.0)
	var y := 0.035 if _seg else 0.16
	_tool.position = _tool.position.lerp(centro() + Vector3(clampf(ponta.x, -0.2, 0.2) if str(cfg.get("ferramenta", "prensa")) != "prensa" else 0.0, y, 0), minf(delta * 14.0, 1.0))


func demo() -> Array:
	return demo_segurar(centro(), 1.3)


func jogada() -> Array:
	if _espera > 0.0 or _i >= _alvos.size():
		return ["esperar"]
	return ["segurar", centro(), func(): return _v >= float(_alvos[_i]["a"]) - 0.015]
