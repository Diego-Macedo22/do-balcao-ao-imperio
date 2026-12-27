class_name MiniCortePizza
extends MiniJogo
## Cortar a pizza: o jogador escolhe onde a carretilha encosta, puxa na direção que quiser e solta; ela atravessa a
## pizza inteira naquela reta e os pedaços se separam de verdade. Repete até ter o número que o cliente pediu.
## Mouse/dedo: arrasta por cima da pizza. Teclado/controle: ←→ anda pela borda, ↑↓ gira a direção, Espaço/A corta.

const R := CortePizza.RAIO * PizzaVisual.ESCALA  # da pizza média
var raio: float:  # a da vez: P, M ou G
	get: return R * (Embalagens.fator(bancada.pizza) if bancada != null else 1.0)
const COR_RETA := Color("#FFF8EE")

var bancada: BancadaPizza
var quer := 0  # pedaços que o cliente pediu (0 = não disse)
var numero := 0  # do pedido
var _pedacos: Node3D
var _nos: Array = []
var _de := Vector2.INF  # onde encostou (em raios)
var _reta: Array = []
var _linha: MeshInstance3D
var _arrastado: MeshInstance3D
var _bola: MeshInstance3D
var _seta: MeshInstance3D
var _roda: Node3D
var _marcas: Node3D
var _conta: Label3D
var _ocupado := false
var _ang := PI * 0.5  # teclado: onde na borda
var _vira := 0.0  # teclado: quanto a direção foge do meio
var _fila: Array = []  # riscou o próximo com a carretilha ainda andando: corta em seguida
var _ruim := ""  # por que esse corte não vale


func plano() -> float:
	return BancadaPizza.LUGAR_PIZZA.y + 0.012


func largura() -> float:
	return 0.46


func vista() -> Array:
	var c := BancadaPizza.LUGAR_PIZZA
	return [c + Vector3(0, 0.56, 0.21), c + Vector3(-0.005, 0, -0.014), 40.0]


func titulo() -> String:
	return Dados.t("corte_titulo", {"n": quer}) if quer > 0 else Dados.t("corte_titulo_livre")


func dica() -> String:
	if terminou:
		return ""
	if _ruim != "" and _de != Vector2.INF:
		return Dados.t(_ruim)
	var n := _nos.size()
	if quer > 0 and n == quer:
		return Dados.t("corte_dica_pronto")
	if quer > 0 and n > quer:
		return Dados.t("corte_dica_passou", {"n": n})
	return Dados.t("corte_dica_teclas" if por_tecla else "corte_dica", {"n": n})


func progresso() -> float:
	return clampf(float(_nos.size() if _nos.size() > 1 else 0) / quer, 0.0, 1.0) if quer > 0 else -1.0


func texto_confirmar() -> String:
	return Dados.t("corte_confirmar")


func pode_confirmar() -> bool:
	return not terminou and not _ocupado and _nos.size() > 1


func comecar() -> void:
	bancada = movel as BancadaPizza
	if bancada._visual_pizza != null:
		bancada._visual_pizza.visible = false
	_pedacos = Node3D.new()
	_pedacos.position = BancadaPizza.LUGAR_PIZZA
	_pedacos.scale = Vector3(PizzaVisual.escala(bancada.pizza), PizzaVisual.ESCALA, PizzaVisual.escala(bancada.pizza))
	add_child(_pedacos)
	var barra := BoxMesh.new()
	barra.size = Vector3(1, 0.0008, 0.0035)
	_linha = marca(barra, Color(COR_RETA, 0.55), 4)
	var barra2 := BoxMesh.new()
	barra2.size = Vector3(1, 0.0008, 0.006)
	_arrastado = marca(barra2, COR_RETA, 5)
	var disco := CylinderMesh.new()
	disco.top_radius = 0.007
	disco.bottom_radius = 0.007
	disco.height = 0.001
	_bola = marca(disco, COR_RETA, 6)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.011
	cone.height = 0.022
	cone.radial_segments = 12
	_seta = marca(cone, COR_RETA, 6)
	for m in [_linha, _arrastado, _bola, _seta]:
		m.visible = false
		add_child(m)
	_roda = Node3D.new()
	var car := Visuais.modelo("loja", "carretilha", PizzaVisual.RAMO, Vector3(0.02, 0.14, 0.18), {"cor": Color("#C9CED3")})
	car.scale = Vector3.ONE * PizzaVisual.ESCALA
	_roda.add_child(car)
	add_child(_roda)
	_roda.position = BancadaPizza.LUGAR_PIZZA + Vector3(raio + 0.06, 0.012, 0)
	_marcas = Node3D.new()
	_marcas.position = BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.008, 0)
	add_child(_marcas)
	_conta = letreiro("", 34)
	_conta.position = BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.03, raio + 0.035)
	add_child(_conta)
	_por_pedacos({})


## Troca as malhas pelos pedaços de agora; os que nasceram saem de onde o antigo estava e se afastam.
func _por_pedacos(antes: Dictionary) -> void:
	for n in _nos:
		n.queue_free()
	_nos.clear()
	var lista := CortePizza.pedacos(bancada.pizza, str(bancada.pizza.get("ponto", "pronto")))
	var k := CortePizza.afastar(lista.size()) if lista.size() > 1 else 0.0
	for p in lista:
		var no := CortePizza.no_do_pedaco(p)
		_pedacos.add_child(no)
		_nos.append(no)
		var alvo := Vector3(p["meio"].x, 0, p["meio"].y) * k
		if antes.is_empty():
			no.position = alvo
		else:
			var tw := no.create_tween()
			tw.tween_property(no, "position", alvo * 1.7, 0.09).set_ease(Tween.EASE_OUT)
			tw.tween_property(no, "position", alvo, 0.14).set_trans(Tween.TRANS_SINE)
	_conta.text = Dados.t("corte_conta", {"n": lista.size(), "quer": quer}) if quer > 0 else Dados.t("corte_conta_livre", {"n": lista.size()})
	if lista.size() <= 1:
		_conta.text = Dados.t("corte_inteira")
	_conta.modulate = Mira.COR_PERFEITO.lightened(0.3) if quer > 0 and lista.size() == quer else (Mira.COR_LONGE.lightened(0.3) if quer > 0 and lista.size() > quer else Color("#FFF8EE"))
	_por_marcas()


## Depois do primeiro corte, risquinhos na borda mostram onde os outros dariam pedaços iguais.
func _por_marcas() -> void:
	for m in _marcas.get_children():
		m.queue_free()
	var c := CortePizza.cortes(bancada.pizza)
	if quer < 4 or c.is_empty() or _nos.size() >= quer:
		return
	var primeiro := Vector2(c[0][2] - c[0][0], c[0][3] - c[0][1]).angle()
	for k in quer:
		var ang := primeiro + k * TAU / quer
		var d := Vector2.from_angle(ang)
		var ja := c.any(func(r): return minf(absf(angle_difference(Vector2(r[0], r[1]).angle(), ang)), absf(angle_difference(Vector2(r[2], r[3]).angle(), ang))) < 0.12)
		if ja:
			continue
		var b := BoxMesh.new()
		b.size = Vector3(0.018, 0.001, 0.005)
		var m := marca(b, Mira.COR_PERFEITO, 4)
		m.position = Vector3(d.x, 0, d.y) * (raio + 0.018)
		m.rotation.y = -ang
		_marcas.add_child(m)


func _em_raios(p: Vector3) -> Vector2:
	var c := BancadaPizza.LUGAR_PIZZA
	return Vector2(p.x - c.x, p.z - c.z) / raio


func _no_tampo(p: Vector2) -> Vector3:
	return BancadaPizza.LUGAR_PIZZA + Vector3(p.x * raio, 0.022, p.y * raio)


func teclas(v: Vector2, delta: float) -> bool:
	if _ocupado:
		return true
	_ang += v.x * delta * 1.6
	_vira = clampf(_vira + v.y * delta * 1.1, -1.2, 1.2)
	_de = Vector2.from_angle(_ang)
	_ver_reta(_de, _de + Vector2.from_angle(_ang + PI + _vira) * 1.5)
	return true


func apertar() -> void:
	if por_tecla:
		if not _ocupado:
			_cortar()
		return
	var p := _em_raios(ponta)
	if p.length() > 1.5:
		return
	_de = p
	_reta = []


func soltar() -> void:
	if por_tecla or _de == Vector2.INF:
		return
	if _ocupado:
		_fila = [_de, _em_raios(ponta)]
		_de = Vector2.INF
		return
	_ver_reta(_de, _em_raios(ponta))
	_cortar()
	_de = Vector2.INF


func _ver_reta(de: Vector2, ate: Vector2) -> void:
	_reta = CortePizza.reta(de, ate)
	_ruim = ""
	if de.distance_to(ate) < 0.45:
		_ruim = "corte_curto"
	elif _reta.is_empty():
		_ruim = "corte_fora"
	else:
		var r := bancada.testar_corte(_reta)
		if r != "":
			_ruim = r


func andar(delta: float) -> void:
	if _ocupado:
		return
	if por_tecla:
		if _de == Vector2.INF:
			teclas(Vector2.ZERO, 0.0)
	elif _de != Vector2.INF:
		_ver_reta(_de, _em_raios(ponta))
	else:
		_ruim = ""
	var ativa := _de != Vector2.INF and not terminou
	for m in [_linha, _arrastado, _bola, _seta]:
		m.visible = ativa and not _reta.is_empty()
	_bola.visible = ativa
	var descanso := BancadaPizza.LUGAR_PIZZA + Vector3(raio + 0.06, 0.012, 0)
	if not ativa:
		_roda.position = _roda.position.lerp(descanso, 1.0 - exp(-10.0 * delta))
		return
	var cor := COR_RETA if _ruim == "" else Mira.COR_LONGE
	_bola.position = _no_tampo(_de.limit_length(1.0))
	pintar(_bola, cor)
	_roda.position = _roda.position.lerp(_no_tampo(_de.limit_length(1.08)) + Vector3(0, 0.012, 0), 1.0 - exp(-24.0 * delta))
	if _reta.is_empty():
		return
	var a := _no_tampo(Vector2(_reta[0], _reta[1]) * 1.08)
	var b := _no_tampo(Vector2(_reta[2], _reta[3]) * 1.08)
	_deitar(_linha, a, b)
	pintar(_linha, Color(cor, 0.6))
	_deitar(_arrastado, _no_tampo(_de.limit_length(1.0)), b if por_tecla else ponta + Vector3(0, 0.01, 0))
	pintar(_arrastado, cor)
	_arrastado.visible = not por_tecla
	pintar(_seta, cor)
	var dir := (b - a).normalized()
	_seta.position = b + dir * 0.008
	_seta.basis = Basis(dir.cross(Vector3.UP).normalized(), dir, Vector3.UP)
	_roda.rotation.y = lerp_angle(_roda.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-18.0 * delta))


static func _deitar(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	mi.position = (a + b) / 2.0
	mi.rotation.y = -atan2(b.z - a.z, b.x - a.x)
	mi.scale.x = maxf(a.distance_to(b), 0.001)


func _cortar() -> void:
	if _ruim != "" or _reta.is_empty():
		if _ruim != "corte_curto" or por_tecla:
			recado(Dados.t(_ruim if _ruim != "" else "corte_fora"), BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.05, 0), Mira.COR_LONGE.lightened(0.3), 30)
			Visuais.tocar("erro_pedido", -8.0)
		return
	var r := _reta.duplicate()
	_ocupado = true
	for m in [_linha, _arrastado, _bola, _seta]:
		m.visible = false
	var a := _no_tampo(Vector2(r[0], r[1]) * 1.06)
	var b := _no_tampo(Vector2(r[2], r[3]) * 1.06)
	var talho_m := BoxMesh.new()
	talho_m.size = Vector3(1, 0.0008, 0.003)
	var talho := marca(talho_m, Color(0.35, 0.19, 0.09), 3)
	add_child(talho)
	var dir := (b - a).normalized()
	_roda.rotation.y = atan2(-dir.x, -dir.z)
	Visuais.tocar("carretilha_corte", -3.0)
	var tw := create_tween()
	tw.tween_property(_roda, "position", a, 0.07)
	tw.tween_method(func(t: float):
		var p := a.lerp(b, t)
		_roda.position = p
		_deitar(talho, a, p), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		talho.queue_free()
		bancada.cortar(r)
		if bancada._visual_pizza != null:
			bancada._visual_pizza.visible = false
		_por_pedacos({"sim": true})
		Visuais.tocar("pizza_separa", -4.0)
		_ocupado = false
		_vira = 0.0
		if por_tecla:
			_de = Vector2.INF
		if not _fila.is_empty():
			var f := _fila
			_fila = []
			_ver_reta(f[0], f[1])
			_cortar()
		if por_tecla and quer > 0:
			_ang += TAU / quer)  # no teclado a carretilha já anda pro próximo lugar


func confirmar() -> void:
	var av := CortePizza.avaliar(bancada.pizza, quer)
	_de = Vector2.INF
	for m in _marcas.get_children():
		m.queue_free()
	# conta os pedaços um a um, pra ver a divisão
	var lista := CortePizza.pedacos(bancada.pizza, str(bancada.pizza.get("ponto", "pronto")))
	var ordem := range(lista.size())
	ordem.sort_custom(func(i, k): return (lista[i]["meio"] as Vector2).angle() < (lista[k]["meio"] as Vector2).angle())
	for i in ordem.size():
		var m: Vector2 = lista[ordem[i]]["meio"] * PizzaVisual.escala(bancada.pizza) * 1.1
		var l := letreiro(str(i + 1), 34)
		l.position = BancadaPizza.LUGAR_PIZZA + Vector3(m.x, 0.025, m.y)
		l.scale = Vector3.ONE * 0.01
		add_child(l)
		create_tween().tween_property(l, "scale", Vector3.ONE, 0.14).set_delay(i * 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var nota := {"perfeito": "perfeito", "bom": "bom"}.get(av["nota"], "torto") as String
	_conta.text = Dados.t("corte_nota_" + str(av["nota"]), {"n": av["n"], "quer": quer})
	_conta.modulate = cor_nota(nota)
	_conta.font_size = 42
	if nota == "perfeito":
		Efeitos.rajada(self, to_global(BancadaPizza.LUGAR_PIZZA + Vector3(0, 0.05, 0)), Color("#FFD23F"), 18, 0.012, 0.4, 0.5, 0.6)
	fim(nota, 0.7 + 0.05 * lista.size())


func largar() -> void:
	if is_instance_valid(bancada) and bancada._visual_pizza != null:
		bancada._visual_pizza.visible = true


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return [] if _ocupado else demo_arrastar(_no_tampo(Vector2(0, 1.15)), _no_tampo(Vector2(0, -1.15)), 0.8)
