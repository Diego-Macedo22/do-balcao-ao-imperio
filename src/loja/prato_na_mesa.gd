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
	var x_prato := -LADO if _tem_bebida() else 0.0
	if LancheVisual.eh_combo(lanche) and _tem_bebida() and not p_sujo:
		# combo chega na bandeja, embaixo do prato e do copo. A bandeja não é louça (decisão do Diego):
		# quando o cliente termina ela volta pro lugar e é reutilizada; só prato e copo vão pra pia
		var b := LancheVisual.bandeja()
		b.scale = Vector3(1.45, 1.0, 1.0)
		b.position.y = -0.014
		_visual.add_child(b)
		_visual.position.y = 0.014
	if p_sujo:
		var prato_sujo := Visuais.modelo("produto", "prato_sujo", Jogo.ramo, Vector3(0.26, 0.03, 0.26), {"cor": Color("#F4F1EA")})
		if prato_sujo.name == "Placeholder":
			prato_sujo.free()
			prato_sujo = _prato_sujo_provisorio()
		prato_sujo.position.x = x_prato
		_visual.add_child(prato_sujo)
		if _tem_bebida():
			var sabor := str(lanche["bebida"])
			var id_copo := "xicara_suja" if sabor == "cafe" else "copo_sujo"
			var copo: Node3D = null
			if Visuais.existe("produto", id_copo, Jogo.ramo):
				copo = Visuais.modelo("produto", id_copo, Jogo.ramo, Vector3(0.15, 0.3, 0.15))
			else:
				copo = MaquinaBebida.copo(sabor, 0.0)  # vazio, até a Marin mandar o sujo
			copo.scale *= 0.62
			copo.position.x = LADO
			_visual.add_child(copo)
		return
	var prato := Visuais.modelo("restaurantes", MODELO_PRATO, "", Vector3(0.26, 0.03, 0.26), {"forma": "cilindro", "cor": Color("#F4F1EA")})
	prato.position.x = x_prato
	_visual.add_child(prato)
	_comida = Node3D.new()
	_comida.name = "Comida"
	_comida.position = Vector3(x_prato, 0.02, 0)
	_visual.add_child(_comida)
	var l := LancheVisual.criar_do(lanche)
	l.scale = Vector3.ONE * ESCALA_LANCHE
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


## O cliente comendo: a comida diminui; a bebida vai baixando junto.
func comer(fracao: float) -> void:
	if sujo:
		return
	comido = clampf(fracao, 0.0, 1.0)
	if _comida != null:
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
	_montar(true)
	collision_layer = 2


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
	j.segurar({"tipo": "louca", "n": n + 1})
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
