class_name PratoNaMesa
extends StaticBody3D
## O que o cliente pediu, servido na mesa dele: o lanche (com fritas e extra) no prato e a bebida do
## lado. Ele come aos poucos e sobra a louça suja (prato, e o copo/xícara se tinha bebida). Recolher é
## um clique: a louça vai pra cozinha e volta lavada sozinha (o Diego não quer lavar louça).
## Ocupa quadradinhos da mesa (grupo Superficie.GRUPO, meta "pegada").

const MODELO_PRATO := "foto3_jardim/prato"  # prato raso do Duet (até a Marin mandar o dela)
const ESCALA_LANCHE := 0.62
const LADO := 0.15  # com bebida, o prato vai pra um quadrado e o copo pro outro

var loja: Node = null
var lanche: Dictionary = {}
var cliente: Node = null  # quem está comendo (null depois que vira louça)
var sujo := false
var comido := 0.0  # 0 = intacto, 1 = acabou
var _comida: Node3D  # o que some enquanto ele come
var _visual: Node3D
var _mordidas := 0


func preparar(p_loja: Node, p_lanche: Dictionary, p_cliente: Node) -> void:
	loja = p_loja
	lanche = p_lanche
	cliente = p_cliente
	add_to_group(Superficie.GRUPO)
	set_meta("pegada", pegada(lanche))
	collision_layer = 0  # cheio não é interagível (é do cliente); sujo vira 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	var p := pegada(lanche)
	caixa.size = Vector3(p.x, 0.25, p.y)
	forma.shape = caixa
	forma.position.y = 0.12
	add_child(forma)
	_montar(false)
	scale = Vector3.ONE * 0.7
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Quanto da mesa ocupa: 1 quadrado só o prato; 2 com bebida.
static func pegada(p_lanche: Dictionary) -> Vector2:
	return Vector2(Superficie.CELULA * 2.0, Superficie.CELULA) if str(p_lanche.get("bebida", "")) != "" \
		else Vector2(Superficie.CELULA, Superficie.CELULA)


func _tem_bebida() -> bool:
	return str(lanche.get("bebida", "")) != ""


func _montar(p_sujo: bool) -> void:
	if _visual != null:
		_visual.queue_free()
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)
	Perspectiva.marcar(_visual, 1.3)
	var x_prato := -LADO if _tem_bebida() else 0.0
	if LancheVisual.eh_combo(lanche) and _tem_bebida() and not p_sujo:
		# combo chega na bandeja, embaixo do prato e do copo. A bandeja não é louça (decisão do Diego):
		# quando o cliente termina ela volta pro lugar e é reutilizada; só prato e copo vão pra pia
		var b := LancheVisual.bandeja()
		b.scale = Vector3(1.45, 1.0, 1.0)
		b.position.y = -0.014
		_visual.add_child(b)
		_visual.position.y = 0.014
	if p_sujo and de_vidro() == 1:
		var vazio := Pia.copo_sujo()
		vazio.scale = Vector3.ONE * PratosChef.ESCALA * ESCALA_LANCHE
		vazio.position.x = x_prato
		_visual.add_child(vazio)
		return
	if p_sujo:
		var prato_sujo := Visuais.modelo("produto", "prato_sujo", Jogo.ramo, Vector3(0.26, 0.03, 0.26), {"cor": Color("#F4F1EA")})
		if prato_sujo.name == "Placeholder":
			prato_sujo.free()
			prato_sujo = _prato_sujo_provisorio()
		prato_sujo.position.x = x_prato
		_visual.add_child(prato_sujo)
		if _tem_bebida():
			var sabor := str(lanche["bebida"])
			var id_copo := modelo_copo_sujo(sabor)
			var copo: Node3D = null
			if Visuais.existe("produto", id_copo, Jogo.ramo):
				copo = Visuais.modelo("produto", id_copo, Jogo.ramo, Vector3(0.15, 0.3, 0.15))
			else:
				copo = MaquinaBebida.copo(sabor, 0.0)  # vazio, até a Marin mandar o sujo
			copo.scale *= 0.62
			copo.position.x = LADO
			_visual.add_child(copo)
		return
	var pizza := PizzaVisual.eh_lanche_pizza(lanche)
	var prato := PizzaVisual.suporte() if pizza else Visuais.modelo("restaurantes", MODELO_PRATO, "", Vector3(0.26, 0.03, 0.26), {"forma": "cilindro", "cor": Color("#F4F1EA")})
	if pizza:
		prato.scale *= PizzaVisual.NA_MESA
	prato.position.x = x_prato
	_visual.add_child(prato)
	_comida = Node3D.new()
	_comida.name = "Comida"
	_comida.position = Vector3(x_prato, PizzaVisual.ALTURA_SUPORTE * PizzaVisual.NA_MESA if pizza else 0.02, 0)
	_visual.add_child(_comida)
	var l := LancheVisual.criar_do(lanche)
	l.scale = Vector3.ONE * (PizzaVisual.NA_MESA if pizza else ESCALA_LANCHE)
	_comida.add_child(l)
	if str(lanche.get("fritas", "")) != "":
		var f := Fritadeira.porcao_visual(str(lanche["fritas"]))
		f.scale = Vector3.ONE * 0.45
		f.position = Vector3(0.08, 0, -0.07)
		_comida.add_child(f)
	if str(lanche.get("extra", "")) != "":
		var e := Extras.visual(str(lanche["extra"]))
		if e != null:
			e.scale *= 0.7
			e.position = Vector3(-0.08, 0, -0.07)
			_comida.add_child(e)
	if _tem_bebida():
		var c := MaquinaBebida.copo(str(lanche["bebida"]))
		c.scale = Vector3.ONE * 0.62
		c.position.x = LADO
		c.name = "Bebida"
		_visual.add_child(c)


## Louça suja de quem tomou `sabor`.
static func modelo_copo_sujo(sabor: String) -> String:
	return "xicara_suja" if sabor == "cafe" else "copo_sujo"


## Prato com farelo, mancha de molho e guardanapo amassado, feito no código até a Marin mandar o `prato_sujo`.
func _prato_sujo_provisorio() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PratoSujo"
	raiz.add_child(Visuais.modelo("restaurantes", MODELO_PRATO, "", Vector3(0.26, 0.03, 0.26), {"forma": "cilindro", "cor": Color("#F4F1EA")}))
	var rng := RandomNumberGenerator.new()
	rng.seed = get_instance_id()
	var mancha := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.045
	disco.bottom_radius = 0.045
	disco.height = 0.004
	mancha.mesh = disco
	mancha.material_override = Visuais.material(Color("#B8432F"))
	mancha.position = Vector3(rng.randf_range(-0.04, 0.04), 0.022, rng.randf_range(-0.04, 0.04))
	mancha.scale = Vector3(1.4, 1, 0.8)
	raiz.add_child(mancha)
	for i in 6:
		var farelo := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * rng.randf_range(0.01, 0.02)
		farelo.mesh = b
		farelo.material_override = Visuais.material(Color("#C98B3E"))
		farelo.position = Vector3(rng.randf_range(-0.08, 0.08), 0.026, rng.randf_range(-0.08, 0.08))
		farelo.rotation.y = rng.randf() * TAU
		raiz.add_child(farelo)
	var guardanapo := MeshInstance3D.new()
	var g := SphereMesh.new()
	g.radius = 0.03
	g.height = 0.04
	guardanapo.mesh = g
	guardanapo.material_override = Visuais.material(Color("#F7F7F2"))
	guardanapo.position = Vector3(0.06, 0.035, 0.05)
	guardanapo.scale = Vector3(1.2, 0.8, 1.0)
	raiz.add_child(guardanapo)
	return raiz


## Pro AnimadorCliente: onde estão a comida e a bebida, e uma cópia de cada pra ele segurar.
func ponto_comida() -> Vector3:
	return _comida.global_position + Vector3.UP * 0.05 if is_instance_valid(_comida) else global_position


func ponto_bebida() -> Vector3:
	var copo := _visual.find_child("Bebida", false, false) as Node3D
	return copo.global_position + Vector3.UP * 0.08 if copo != null else global_position


func copia_da_comida() -> Node3D:
	if sujo or _comida == null:
		return null
	var raiz := Node3D.new()
	var tipo := "pizza" if PizzaVisual.eh_lanche_pizza(lanche) else Pratos.prato(lanche.get("ingredientes", []))
	if tipo == "pizza":
		raiz.add_child(_fatia_de_verdade() if _fatias() > 1 else _fatia())
	elif PratosChef.eh_lanche(lanche):
		raiz.add_child(PratosChef.garfada(lanche))
	elif tipo == "asinhas":
		raiz.add_child(Pratos.peca("asinha"))
	else:
		var l := LancheVisual.criar_do(lanche)
		l.scale *= ESCALA_LANCHE
		raiz.add_child(l)
	raiz.scale = Vector3.ONE * pow(0.86, _mordidas)
	return raiz


func copia_da_bebida() -> Node3D:
	if sujo or not _tem_bebida():
		return null
	var raiz := Node3D.new()
	var c := MaquinaBebida.copo(str(lanche["bebida"]), 1.0 - comido)
	c.scale = Vector3.ONE * 0.62
	raiz.add_child(c)
	return raiz


## O próximo pedaço da pizza dele, com a ponta pra boca.
func _fatia_de_verdade() -> Node3D:
	var lista := CortePizza.pedacos(lanche, str(lanche.get("ponto", "pronto")))
	var p: Dictionary = lista[mini(int(lanche.get("comidos", 0)), lista.size() - 1)]
	var raiz := Node3D.new()
	var no := CortePizza.no_do_pedaco(p)
	var m: Vector2 = p["meio"]
	no.position = Vector3(-m.x, 0, -m.y)
	raiz.add_child(no)
	raiz.rotation.y = atan2(m.x, m.y) * -1.0
	raiz.scale = Vector3.ONE * PizzaVisual.ESCALA * PizzaVisual.NA_MESA
	var fora := Node3D.new()
	fora.add_child(raiz)
	return fora


## Fatia de pizza pra segurar: massa, queijo e duas rodelas.
static func _fatia() -> Node3D:
	var raiz := Node3D.new()
	for f in [[0.0, 0.016, 0.22, Color("#D9A05B")], [0.013, 0.010, 0.19, Color("#F2C04E")]]:
		var mi := MeshInstance3D.new()
		var p := PrismMesh.new()
		p.size = Vector3(float(f[2]) * 0.8, float(f[2]), float(f[1]))
		mi.mesh = p
		mi.material_override = Visuais.material(f[3])
		mi.rotation.x = PI / 2.0  # deitada, com a ponta pra quem come
		mi.rotation.y = PI
		mi.position.y = float(f[0])
		raiz.add_child(mi)
	for q in [Vector3(-0.034, 0.020, 0.052), Vector3(0.032, 0.020, 0.040), Vector3(0, 0.020, -0.012)]:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.021
		c.bottom_radius = 0.021
		c.height = 0.005
		c.radial_segments = 10
		mi.mesh = c
		mi.material_override = Visuais.material(Color("#C8413B"))
		mi.position = q
		raiz.add_child(mi)
	return raiz


## A comida (o lanche, não as fritas) ou o copo está na mão dele: some da mesa.
func na_mao(o_que: String, sim: bool) -> void:
	if sujo or _visual == null:
		return
	if o_que != "bebida" and _comida != null and _comida.get_child_count() > 0 and _inteira():
		(_comida.get_child(0) as Node3D).visible = not sim
	if o_que != "comida":
		var copo := _visual.find_child("Bebida", false, false) as Node3D
		if copo != null:
			copo.visible = not sim


func _fatias() -> int:
	return CortePizza.contar(CortePizza.cortes(lanche)) if PizzaVisual.eh_lanche_pizza(lanche) else 0


## Pizza e balde ficam na mesa: ele pega só um pedaço.
func _inteira() -> bool:
	return not PizzaVisual.eh_lanche_pizza(lanche) and not PratosChef.eh_lanche(lanche) and Pratos.prato(lanche.get("ingredientes", [])) != "asinhas"


func mordido() -> void:
	_mordidas += 1


## O cliente comendo: a comida diminui; a bebida vai baixando junto.
func comer(fracao: float) -> void:
	if sujo:
		return
	comido = clampf(fracao, 0.0, 1.0)
	if _comida != null and _fatias() > 1:  # pizza cortada: somem os pedaços, um a um
		var foram := mini(int(comido * _fatias()), _fatias() - 1)
		if foram != int(lanche.get("comidos", 0)):
			lanche["comidos"] = foram
			var velha := _comida.get_child(0) as Node3D
			var nova := PizzaVisual.criar(lanche)
			nova.scale = velha.scale
			_comida.add_child(nova)
			_comida.move_child(nova, 0)
			_comida.remove_child(velha)
			velha.queue_free()
	elif PratosChef.eh_lanche(lanche) and _comida != null:  # a louça fica, a comida acaba
		var c := _comida.find_child("Comida", true, false) as Node3D
		if c != null:
			c.scale = Vector3(1.0 - comido * 0.5, 1.0 - comido * 0.7, 1.0 - comido * 0.5)
	elif _comida != null:
		_comida.scale = Vector3.ONE * maxf(0.05, 1.0 - comido * 0.85)
	var copo := _visual.find_child("Bebida", false, false) as Node3D
	if copo != null:
		var liquido := copo.find_child("bebida", true, false) as Node3D
		var alt: Vector2 = copo.get_meta("altura_liquido", Vector2(0.03, 0.2))
		if liquido != null:
			liquido.position.y = lerpf(alt.y, alt.x, comido)


## Acabou de comer: sobra a louça suja, e agora dá pra recolher.
func sujar() -> void:
	if sujo:
		return
	sujo = true
	cliente = null
	if loja is LojaQuiosque and (loja as LojaQuiosque).virou_lixo(self):
		return
	_montar(true)
	collision_layer = 2


## 1 se o que sobrou é copo de vidro do bar.
func de_vidro() -> int:
	return int(bool(lanche.get("vidro", false)))


func acao(j: Jogador) -> String:
	if not sujo:
		return ""
	if _tem_pia() and not _cabe_na_mao(j):
		return Dados.t("acao_mao_cheia")
	return Dados.t("acao_recolher_louca")


## Com pia na loja, a louça vai pra mão (empilha até 4) e o jogador leva pra lavar.
func interagir(j: Jogador) -> void:
	if not sujo:
		return
	if not _tem_pia():
		recolher()
		return
	if not _cabe_na_mao(j):
		return
	var n := int(j.segurando.get("n", 0)) if j.segura("louca") else 0
	if loja != null:
		loja.pratos_na_mesa.erase(self)
	j.segurar({"tipo": "louca", "n": n + 1, "copos": (int(j.segurando.get("copos", 0)) if n > 0 else 0) + de_vidro()})
	Visuais.tocar("pratos_louca", -6.0)
	queue_free()


func _tem_pia() -> bool:
	return loja != null and loja.get("pia") != null and is_instance_valid(loja.pia)


func _cabe_na_mao(j: Jogador) -> bool:
	return j.mao_vazia() or (j.segura("louca") and int(j.segurando.get("n", 1)) < Pia.MAX_NA_MAO)


## Um clique: some da mesa e vai pra cozinha (volta lavada).
func recolher() -> void:
	if loja != null and loja.has_method("louca_recolhida"):
		loja.louca_recolhida(self)
	else:
		queue_free()
