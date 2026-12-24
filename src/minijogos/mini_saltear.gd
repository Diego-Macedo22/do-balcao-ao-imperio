class_name MiniSaltear
extends MiniMundo
## Wok e frigideira: os ingredientes entram na ordem e a comida se joga pro alto quando o calor está no verde (cedo não
## doura, tarde gruda). No pesto não há fogo: é só o ritmo. Na carbonara o fogo está desligado e a gema só entra
## quando a panela esfria até o verde, senão vira ovo mexido.

const CERTO := Vector2(0.5, 0.82)
const GEMA := Vector2(0.34, 0.62)

var _i := 0  # próximo ingrediente
var _saltos := 0
var _calor := 0.0
var _notas: Array = []
var _pode_por := true  # um salto entre um ingrediente e outro
var _vaso: Node3D
var _comida: Node3D
var _solta: Array = []  # o que já entrou, aos pedaços
var _aneis: Array = []
var _itens: Array = []  # {ing, base, no, posto}
var _anel: MeshInstance3D
var _marca: MeshInstance3D
var _fogo: MeshInstance3D
var _voo := 0.0
var _sel := 0


func _modo() -> String:
	return str(cfg["modo"])


func _lista() -> Array:
	return cfg["itens"]


func centro() -> Vector3:
	return EstacaoChef.PRATO + Vector3(0, 0.004, 0) if cfg.get("prato", 0) else EstacaoChef.BOCA


func plano() -> float:
	return centro().y + 0.03


func largura() -> float:
	return 0.98 if not cfg.get("prato", 0) else 0.7


func vista() -> Array:
	return [Vector3(-0.03, 1.60, 0.56), Vector3(-0.03, 0.82, 0.0), 42.0] if not cfg.get("prato", 0) else [Vector3(0.18, 1.36, 0.44), Vector3(0.18, 0.80, 0.0), 42.0]


func _esfriando() -> bool:
	return _modo() == "esfria" and _i == 0


func progresso() -> float:
	return _calor


func faixa_boa() -> Vector2:
	return GEMA if _esfriando() else CERTO


func dica() -> String:
	if _esfriando():
		return texto("_dica_esfria")
	if _falta_por():
		return Dados.t("mini_saltear_ponha", {"ing": Dados.nome_ingrediente(_lista()[_i]).to_lower()})
	return texto_dica()


func _falta_por() -> bool:
	return _i < _lista().size() and _pode_por


func comecar() -> void:
	_calor = 1.0 if _modo() == "esfria" else 0.0
	_vaso = Node3D.new()
	_vaso.position = centro()
	add_child(_vaso)
	var v := PratosMundo.peca(str(cfg["vaso"]))
	_vaso.add_child(v)
	_altura = 0.03 if _modo() == "wok" else 0.013
	if _modo() == "wok":
		_fogo = marca(_chama(), Color("#FF9A3C", 0.6), 1)
		_fogo.position = centro() + Vector3(0, 0.0, 0)
		add_child(_fogo)
	if _modo() != "wok":
		_mostrar_comida(str(cfg["comida"][0]))
	var ings := _lista()
	var x0 := 0.05 if not cfg.get("prato", 0) else -0.02
	for k in ings.size():
		var base := Vector3(x0 + 0.17 * (k % 3), 0.785, -0.10 + 0.21 * (k / 3))
		if ings.size() == 1:
			base = Vector3(0.12 if not cfg.get("prato", 0) else 0.03, 0.785, 0.0)
		var no := Node3D.new()
		no.position = base
		var pote := Visuais.modelo("loja", "pote_ingrediente", Jogo.ramo, Vector3(0.111, 0.032, 0.111), {"cor": Color("#F4E6D0"), "forma": "cilindro"})
		no.add_child(pote)
		var m := PratosChef.modelo(ings[k])
		var c := Vitrine.caixa_de(m)
		m.scale *= minf(1.0, 0.09 / maxf(maxf(c.size.x, c.size.z), 0.001))
		m.position.y = 0.012
		no.add_child(m)
		add_child(no)
		var r := letreiro(Dados.nome_ingrediente(ings[k]), 28)
		r.position = base + Vector3(0, 0.03, 0.075)
		add_child(r)
		_itens.append({"ing": ings[k], "base": base, "no": no, "rotulo": r, "posto": false})
	_anel = anel(_raio(), 0.012, Mira.COR_BOM, 4)
	_anel.position = centro() + Vector3(0, _borda(), 0)
	add_child(_anel)
	_marca = anel(0.066, 0.007, Color("#FFD23F"), 4)
	add_child(_marca)


var _altura := 0.013


func _raio() -> float:
	return 0.145 if cfg.get("prato", 0) else (0.205 if _modo() == "wok" else 0.185)


func _borda() -> float:
	return 0.10 if _modo() == "wok" or cfg.get("prato", 0) else 0.05


static func _chama() -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.15
	c.bottom_radius = 0.06
	c.height = 0.03
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 18
	return c


func _mostrar_comida(id: String) -> void:
	if _comida != null:
		_comida.queue_free()
	for s in _solta:
		s.queue_free()
	_solta.clear()
	_comida = PratosMundo.peca(id)
	_comida.scale *= float(cfg.get("e", 1.15))
	_comida.position.y = _altura
	_vaso.add_child(_comida)


func teclas(v: Vector2, delta: float) -> bool:
	var pontos: Array = [centro()] + _itens.map(func(i): return i["base"])
	ponta = pontos[_sel]
	_sel = escolher(v, delta, _sel, pontos)
	ponta = pontos[_sel]
	return true


func apertar() -> void:
	for k in _itens.size():
		var i: Dictionary = _itens[k]
		if not i["posto"] and Vector2(ponta.x - i["base"].x, ponta.z - i["base"].z).length() < 0.08:
			_por(k)
			return
	if Vector2(ponta.x - centro().x, ponta.z - centro().z).length() < _raio() + 0.03:
		if por_tecla and (_falta_por() or _esfriando()):  # no teclado, Espaço faz o que está na vez
			_por(_i)
		else:
			_saltar()


func _por(k: int) -> void:
	var i: Dictionary = _itens[k]
	if k != _i:
		recado(Dados.t("mini_saltear_antes", {"ing": Dados.nome_ingrediente(_lista()[_i]).to_lower()}), i["base"] + Vector3(0, 0.1, 0), Mira.COR_BOM, 30)
		Visuais.tocar("erro_pedido", -10.0)
		return
	if not _pode_por:
		recado(Dados.t("mini_saltear_salte"), centro() + Vector3(0, 0.16, 0), Mira.COR_BOM, 34)
		return
	if _esfriando():
		var n := "perfeito" if _calor >= GEMA.x and _calor <= GEMA.y else ("bom" if _calor < GEMA.x or _calor < GEMA.y + 0.1 else "torto")
		_notas.append(n)
		if n == "torto":
			_notas.append("torto")  # a gema talhou: pesa mais
		recado(texto("_" + {"perfeito": "cremoso", "bom": "morno", "torto": "talhou"}[n]), centro() + Vector3(0, 0.18, 0), cor_nota(n), 38)
		_calor = 0.0
	gastar(i["ing"])
	i["posto"] = true
	i["rotulo"].visible = false
	_i += 1
	_sel = 0
	_pode_por = false
	Visuais.tocar("wok_chia" if _modo() in ["wok", "fogo"] else "ingrediente_prato", -5.0)
	var no: Node3D = i["no"].get_child(1)
	no.reparent(_vaso)
	_solta.append(no)
	var a := _i * 2.2
	pular(no, Vector3(cos(a) * 0.05, _altura + 0.005, sin(a) * 0.05), 0.3, 0.12)
	if _i == _lista().size():
		get_tree().create_timer(0.35).timeout.connect(func():
			if is_inside_tree() and not terminou:
				_mostrar_comida(str(cfg["comida"][1])))


func _saltar() -> void:
	if _voo > 0.0 or _i == 0 and _modo() != "fogo":
		return
	var n := "perfeito" if _calor >= CERTO.x and _calor <= CERTO.y else ("bom" if _calor >= CERTO.x - 0.16 and _calor <= CERTO.y + 0.12 else "torto")
	_notas.append(n)
	var fala := "mini_saltear_ok" if n == "perfeito" else ("mini_saltear_cedo" if _calor < CERTO.x else "mini_saltear_tarde")
	recado(Dados.t(fala), centro() + Vector3(0, 0.2, 0), cor_nota(n), 36)
	_girar()


func _girar() -> void:
	_saltos += 1
	_calor = 0.0
	_voo = 1.0
	_pode_por = true
	Visuais.tocar("wok_salto", -4.0)
	Efeitos.rajada(self, to_global(centro() + Vector3(0, 0.08, 0)), Color("#FFB347") if _modo() in ["wok", "fogo"] else Color(str(Dados.produtos.get(_lista()[0], {}).get("cor_placeholder", "#FFFFFF"))), 12, 0.010, 0.5, 1.0, 0.4)
	if _i >= _lista().size() and _saltos >= int(cfg["saltos"]):
		nota_final(media(_notas), 1.0)


func andar(delta: float) -> void:
	_voo = move_toward(_voo, 0.0, delta * 2.4)
	var v := sin(_voo * PI)
	_vaso.rotation.x = -0.28 * v
	_vaso.position = centro() + Vector3(0, 0.03 * v, 0.03 * v)
	for c in ([_comida] if _comida != null else []) + (_solta if _voo > 0.0 else []):
		if is_instance_valid(c):
			c.position.y = _altura + 0.11 * v
			c.rotation.x = -TAU * (1.0 - _voo) if _voo > 0.0 else 0.0
	if _fogo != null:
		_fogo.scale = Vector3.ONE * (1.0 + 0.08 * sin(Time.get_ticks_msec() / 40.0)) + Vector3(0, 0.6 * _calor, 0)
	if terminou:
		_marca.visible = false
		_anel.visible = false
		return
	_marca.visible = _falta_por() and not _esfriando() or _esfriando()
	if _i < _itens.size():
		_marca.position = _itens[_i]["base"] + Vector3(0, 0.04, 0)
		_marca.scale = Vector3(1, 0.15, 1) * (1.0 + 0.05 * sin(Time.get_ticks_msec() / 130.0))
	if _esfriando():
		_calor = maxf(_calor - delta * 0.15, 0.0)
	elif _i > 0 or _modo() == "fogo":
		_calor = minf(_calor + delta * {"wok": 0.42, "fogo": 0.38}.get(_modo(), 0.46), 1.0)
		if _calor >= 1.0 and _modo() in ["wok", "fogo"]:
			_notas.append("torto")
			recado(Dados.t("mini_saltear_queima"), centro() + Vector3(0, 0.2, 0), Mira.COR_LONGE.lightened(0.3), 38)
			Visuais.tocar("erro_pedido", -8.0)
			_girar()
			return
	var f := faixa_boa()
	pintar(_anel, Mira.COR_PERFEITO if _calor >= f.x and _calor <= f.y else (Mira.COR_LONGE if _calor > f.y else Mira.COR_BOM))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	if (_esfriando() and _calor > faixa_boa().y) or (_falta_por() and _i >= _itens.size()):
		return []
	return demo_toque(_itens[_i]["base"] if _falta_por() else centro())
