class_name BancadaPizza
extends ObjetoLoja
## Bancada de massa do Duet: onde a pizza é montada (abre a massa, molho com a concha, queijo e as
## coberturas, que a faquinha corta e joga por cima), vai pra pá e pro forno, e volta assada pra
## ganhar orégano, passar a carretilha e ir pro cliente. Mão vazia abre a tela da pizza.

const ESCALA := 0.85  # a bancada do Duet entra no jogo com 0,85 (data/construcao.json)
const LUGAR_PIZZA := Vector3(0.17, 0.905, 0.08) * ESCALA  # em cima do papel do modelo
const LUGAR_CORTE := Vector3(0.53, 0.9, 0.12) * ESCALA  # à direita da pizza: a faquinha pica aqui
const LUGAR_BEBIDA := Vector3(-0.6, 0.9, 0.27) * ESCALA
const TEMPO_ANIM := 0.75

var pizza: Dictionary = {}  # {} = bancada vazia (ver PizzaVisual)
var bebida := ""
var animando := false
var _visual_pizza: Node3D
var _bebida_visual: Node3D
var _rng := RandomNumberGenerator.new()
# minigame de mira (Mira): molho e queijo caem onde o dedo soltar
const ESCALA_MIRA := 2.0  # a pizza é grande: folga em dobro
const MIRAVEIS := ["molho_tomate", "queijo"]
var proximo_desvio := Vector2.INF
var ultima_mira := ""


func preparar() -> void:
	_rng.randomize()
	Jogo.liberar_pizza_basica()
	var t := TrilhoTickets.criar(loja, minf(tamanho.x - 0.1, 0.9), func(p): return PizzaVisual.eh_receita(p.receita))
	add_child(t)
	t.position = Vector3(0, tamanho.y + TrilhoTickets.ALTURA_BARRA, -tamanho.z / 2.0 + 0.06)


# --- Interação --------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing == "":
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(str(j.segurando["ingrediente"]))})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.segura("pizza"):
		if not pizza.is_empty():
			return Dados.t("acao_bancada_pizza_ocupada")
		return Dados.t("acao_pizza_na_bancada")
	if j.segura("bebida"):
		if bebida != "":
			return Dados.t("acao_ja_tem_bebida")
		return Dados.t("acao_bebida_na_pizza", {"bebida": MaquinaBebida.nome(str(j.segurando.get("sabor", ""))).to_lower()})
	if j.mao_vazia() or j.bandeja_com_espaco():
		return Dados.t("acao_montar_pizza")
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing != "":
			j.usar_caixa(ing)
			Jogo.repor_estacao(ing)
			Visuais.tocar("repor")
	elif j.segura("pizza"):
		if pizza.is_empty():
			receber(j.esvaziar_mao())
	elif j.segura("bebida"):
		if bebida == "":
			por_bebida(str(j.esvaziar_mao().get("sabor", "")))
			Visuais.tocar("repor")
	elif j.mao_vazia() or j.bandeja_com_espaco():
		loja.abrir_pizza(self)


# --- Regras (tela, jogador e testes) -----------------------------------------------------

func crua() -> bool:
	return not pizza.is_empty() and str(pizza.get("ponto", "cru")) == "cru" and float(pizza.get("forno_t", 0.0)) <= 0.0


func assada() -> bool:
	return not pizza.is_empty() and str(pizza.get("ponto", "cru")) != "cru"


func tem(ing: String) -> bool:
	return not pizza.is_empty() and (pizza.get("coberturas", []) as Array).has(ing)


## Dá pra pôr esse ingrediente agora? (massa só na bancada vazia; o resto só na pizza crua)
func pode(ing: String) -> bool:
	if animando or not Jogo.tem_na_estacao(ing):
		return false
	if ing == "massa":
		return pizza.is_empty()
	if not crua():
		return false
	if ing in ["molho_tomate", "queijo"]:
		return not tem(ing)
	return true


## Momento de mira: molho e queijo (cada um uma vez), com a massa já aberta.
func aceita_mira(ing: String) -> bool:
	return ing in MIRAVEIS and not pizza.is_empty() and pode(ing) and not animando


## Meio da massa (onde a marquinha aparece), um pouco acima dela.
func centro_mira() -> Vector3:
	return LUGAR_PIZZA + Vector3(0, PizzaVisual.TOPO_MASSA * PizzaVisual.ESCALA + 0.01, 0)


## O que a tela chama ao tocar num ingrediente.
func escolher(ing: String) -> bool:
	if not pode(ing) or not Jogo.usar_da_estacao(ing):
		return false
	if ing == "massa":
		pizza = {"coberturas": ["massa"], "ponto": "cru", "fatiada": false, "oregano": false,
			"seed": _rng.randi() % 100000, "forno_t": 0.0}
		_animar_massa()
	else:
		(pizza["coberturas"] as Array).append(ing)
		ultima_mira = ""
		if proximo_desvio != Vector2.INF and ing in MIRAVEIS:
			var d := Mira.limitar(proximo_desvio, ESCALA_MIRA)
			ultima_mira = Mira.nota(d, ESCALA_MIRA)
			if not pizza.has("desvios"):
				pizza["desvios"] = {}
				pizza["mira"] = []
			pizza["desvios"][ing] = [d.x, d.y]
			(pizza["mira"] as Array).append(ultima_mira)
			if ultima_mira == "perfeito":
				Jogo.contar("mira_perfeita")
		proximo_desvio = Vector2.INF
		if ing == "molho_tomate":
			_animar_molho()
		elif ing == "queijo":
			_animar_queijo()
		else:
			_animar_cobertura(ing)
	return true


func pode_oregano() -> bool:
	return assada() and not animando and not pizza.get("oregano", false)


func por_oregano() -> bool:
	if not pode_oregano():
		return false
	pizza["oregano"] = true
	_redesenhar()
	var ore := _visual_pizza.find_child("Oregano", true, false) as Node3D
	if ore != null:
		ore.scale = Vector3(0.2, 1, 0.2)
		create_tween().tween_property(ore, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Efeitos.rajada(self, to_global(LUGAR_PIZZA + Vector3(0, 0.16, 0)), Color("#6E8B3D"), 26, 0.018, 0.5, -3.0, 0.6)
	Visuais.tocar("ingrediente_prato", -6.0)
	return true


func pode_cortar() -> bool:
	return assada() and not animando and not pizza.get("fatiada", false)


## Carretilha: três passadas pelo meio (6 fatias). Os traços aparecem conforme ela passa.
func cortar() -> bool:
	if not pode_cortar():
		return false
	pizza["fatiada"] = true
	_redesenhar()
	var cortes: Array = []
	for k in 3:
		var c := _visual_pizza.find_child("Corte%d" % k, true, false) as Node3D
		if c != null:
			c.visible = false
			cortes.append(c)
	animando = true
	var car := Visuais.modelo("loja", "carretilha", PizzaVisual.RAMO, Vector3(0.02, 0.14, 0.18), {"cor": Color("#C9CED3")})
	var no := Node3D.new()
	no.add_child(car)
	car.scale = Vector3.ONE * ESCALA
	add_child(no)
	var centro := LUGAR_PIZZA + Vector3(0, 0.012, 0)
	var r := 0.15
	var tw := create_tween()
	for k in 3:
		var ang := k * PI / 3.0
		var dir := Vector3(cos(ang), 0, -sin(ang))
		var de := centro - dir * r
		var ate := centro + dir * r
		tw.tween_callback(func():
			no.position = de + Vector3(0, 0.03, 0)
			no.rotation.y = ang + PI / 2.0
			Visuais.tocar("faca_corte_unico", -6.0))
		tw.tween_property(no, "position", de, 0.06)
		tw.tween_property(no, "position", ate, 0.26).set_trans(Tween.TRANS_SINE)
		if k < cortes.size():
			tw.tween_callback((cortes[k] as Node3D).show)
		tw.tween_property(no, "position", ate + Vector3(0, 0.04, 0), 0.06)
	tw.tween_callback(func():
		no.queue_free()
		animando = false)
	return true


## Pizza crua vai pra pá (na mão do jogador) e daí pro forno.
func pode_levar() -> bool:
	return not animando and not pizza.is_empty() and str(pizza.get("ponto", "cru")) == "cru"


func para_a_pa() -> Dictionary:
	if not pode_levar():
		return {}
	var item := pizza.duplicate(true)
	item["tipo"] = "pizza"
	_tirar_da_bancada()
	return item


func pode_servir() -> bool:
	return assada() and not animando


## Pizza assada vira "lanche" (o mesmo caminho do hambúrguer: mão, bandeja, cliente, mesa).
func servir() -> Dictionary:
	if not pode_servir():
		return {}
	var cob: Array = pizza.get("coberturas", [])
	var lanche := {"tipo": "lanche", "prato": "pizza", "ingredientes": PizzaVisual.ingredientes(cob),
		"coberturas": cob.duplicate(), "ponto": str(pizza.get("ponto", "pronto")), "fatiada": pizza.get("fatiada", false),
		"oregano": pizza.get("oregano", false), "seed": pizza.get("seed", 1), "pontos_carne": [], "fritas": "",
		"bebida": bebida, "extra": ""}
	_tirar_da_bancada()
	por_bebida("")
	return lanche


## Pizza que voltou do forno (ou crua, pra continuar montando).
func receber(item: Dictionary) -> void:
	pizza = item.duplicate(true)
	pizza.erase("tipo")
	_redesenhar()
	_visual_pizza.position.y += 0.1
	var tw := create_tween()
	tw.tween_property(_visual_pizza, "position", LUGAR_PIZZA, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	Visuais.tocar("prato_colocado", -4.0)


func descartar() -> void:
	pizza = {}
	animando = false
	_redesenhar()
	por_bebida("")


func por_bebida(sabor: String) -> void:
	bebida = sabor
	if _bebida_visual != null:
		_bebida_visual.queue_free()
		_bebida_visual = null
	if bebida == "":
		return
	_bebida_visual = MaquinaBebida.copo(bebida)
	_bebida_visual.scale = Vector3.ONE * 0.75
	_bebida_visual.position = LUGAR_BEBIDA
	add_child(_bebida_visual)


func _tirar_da_bancada() -> void:
	if _visual_pizza != null:
		var v := _visual_pizza
		_visual_pizza = null
		var tw := v.create_tween()
		tw.tween_property(v, "scale", Vector3.ONE * 0.2, 0.15).set_ease(Tween.EASE_IN)
		tw.tween_callback(v.queue_free)
	pizza = {}


# --- Desenho e animações --------------------------------------------------------------------

func _redesenhar() -> void:
	if _visual_pizza != null:
		_visual_pizza.queue_free()
		_visual_pizza = null
	if pizza.is_empty():
		return
	_visual_pizza = PizzaVisual.criar(pizza)
	_visual_pizza.position = LUGAR_PIZZA
	add_child(_visual_pizza)
	Perspectiva.marcar(_visual_pizza, 1.2)


## Bolinha de massa cai, achata e é jogada pro alto girando: volta aberta.
func _animar_massa() -> void:
	animando = true
	var bola := Visuais.modelo("produto", "massa_bola", PizzaVisual.RAMO, Vector3(0.13, 0.075, 0.13), {"forma": "cilindro", "cor": Color("#F1DDB0")})
	var no := Node3D.new()
	no.add_child(bola)
	bola.scale = Vector3.ONE * ESCALA
	no.position = LUGAR_PIZZA + Vector3(0, 0.18, 0)
	no.scale = Vector3.ONE * 0.3
	add_child(no)
	var tw := create_tween()
	tw.tween_property(no, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(no, "position", LUGAR_PIZZA, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Visuais.tocar("prato_colocado", -8.0))
	tw.tween_property(no, "scale", Vector3(1.7, 0.35, 1.7), 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		no.queue_free()
		_redesenhar()
		if _visual_pizza == null:
			return
		Visuais.tocar("whoosh", -6.0)
		var v := _visual_pizza
		v.scale = Vector3.ONE * 0.55
		var t2 := v.create_tween()
		t2.set_parallel(true)
		t2.tween_property(v, "position", LUGAR_PIZZA + Vector3(0, 0.22, 0), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t2.tween_property(v, "rotation:y", TAU * 2.0, 0.44)
		t2.tween_property(v, "scale", Vector3.ONE, 0.3)
		t2.chain().tween_property(v, "position", LUGAR_PIZZA, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t2.chain().tween_callback(func():
			v.rotation.y = 0.0
			Efeitos.rajada(self, to_global(LUGAR_PIZZA + Vector3(0, 0.02, 0)), Color("#F4EAD2"), 14, 0.03, 0.9, -3.0, 0.5)
			Visuais.tocar("prato_colocado", -6.0)
			animando = false))


## A concha espalha o molho em espiral, do centro pra borda.
func _animar_molho() -> void:
	animando = true
	_redesenhar()
	var molho := _visual_pizza.find_child("Molho", true, false) as Node3D
	var concha := Visuais.modelo("loja", "concha_molho", PizzaVisual.RAMO, Vector3(0.08, 0.09, 0.3), {"cor": Color("#C9CED3")})
	var no := Node3D.new()
	no.add_child(concha)
	concha.scale = Vector3.ONE * ESCALA
	concha.position = Vector3(0, 0, 0.11 * ESCALA)  # a ponta (Empty) fica no centro do nó
	add_child(no)
	var raio := 0.105
	var andar := func(t: float):
		var ang := t * TAU * 2.5
		var r := t * raio
		no.position = LUGAR_PIZZA + Vector3(cos(ang) * r, 0.02, sin(ang) * r)
		no.rotation.y = -ang
		if molho != null:
			var s := clampf(0.12 + t * 0.95, 0.12, 1.0)
			molho.scale = Vector3(s, 1, s)
	andar.call(0.0)
	Visuais.tocar("ingrediente_prato", -6.0)
	var tw := create_tween()
	tw.tween_method(andar, 0.0, 1.0, 0.7)
	tw.tween_property(no, "position:y", LUGAR_PIZZA.y + 0.15, 0.12)
	tw.tween_callback(func():
		no.queue_free()
		animando = false)


## Queijo ralado cai em chuvinha e assenta.
func _animar_queijo() -> void:
	animando = true
	_redesenhar()
	var q := _visual_pizza.find_child("Queijo", true, false) as Node3D
	Efeitos.rajada(self, to_global(LUGAR_PIZZA + Vector3(0, 0.2, 0)), Color("#F6E3A0"), 30, 0.014, 0.35, -6.0, 0.45)
	Visuais.tocar("ingrediente_prato", -6.0)
	if q == null:
		animando = false
		return
	var alvo := q.position
	q.position = alvo + Vector3(0, 0.12, 0)
	q.scale = Vector3(0.6, 1, 0.6)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(q, "position", alvo, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_property(q, "scale", Vector3.ONE, 0.3)
	tw.chain().tween_callback(func(): animando = false)


## Cobertura: o inteiro aparece do lado, a faquinha pica três vezes e os pedaços voam pra pizza.
## Azeitona e manjericão (sem inteiro) caem direto de cima.
func _animar_cobertura(ing: String) -> void:
	animando = true
	_redesenhar()
	var rodadas := PizzaVisual.posicoes(pizza)
	var nova := _visual_pizza.find_child("Rodada%d" % (rodadas.size() - 1), true, false) as Node3D
	if nova == null or rodadas.is_empty():
		animando = false
		return
	nova.visible = false
	var xfs: Array = rodadas[-1]["xfs"]
	var inteiro: Array = PizzaVisual.config().get("inteiro", {}).get(ing, [])
	var origem := LUGAR_PIZZA + Vector3(0, 0.25, 0)
	var tw := create_tween()
	var pedaco_de := origem
	if not inteiro.is_empty():
		pedaco_de = LUGAR_CORTE + Vector3(0, 0.03, 0)
		var inteiro_no := _inteiro(str(inteiro[0]), ing, str(inteiro[1]))
		inteiro_no.position = LUGAR_CORTE
		inteiro_no.scale = Vector3.ONE * 0.2
		add_child(inteiro_no)
		var faca := Node3D.new()
		var f := Visuais.modelo("loja", "faquinha", "lanchonete", Vector3(0.45, 0.02, 0.04), {"cor": Color("#C9CED3")})
		f.scale = Vector3.ONE * 0.6
		faca.add_child(f)
		faca.rotation = BancadaMontagem.FACA_EM_PE
		faca.position = LUGAR_CORTE + Vector3(0.11, 0.09, 0)
		faca.visible = false
		add_child(faca)
		tw.tween_property(inteiro_no, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			faca.visible = true
			Visuais.tocar("cortar", -4.0))
		for i in 3:
			var passo := Vector3(0, 0, -0.03 + 0.03 * i)
			tw.tween_property(faca, "position", LUGAR_CORTE + Vector3(0.11, 0.02, 0) + passo, 0.06).set_ease(Tween.EASE_IN)
			tw.tween_callback(func():
				var t2 := inteiro_no.create_tween()
				t2.tween_property(inteiro_no, "scale", Vector3(1.1, 0.8, 1.1), 0.04)
				t2.tween_property(inteiro_no, "scale", Vector3.ONE, 0.06))
			tw.tween_property(faca, "position", LUGAR_CORTE + Vector3(0.11, 0.07, 0) + passo, 0.06).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			faca.queue_free()
			var t3 := inteiro_no.create_tween()
			t3.tween_property(inteiro_no, "scale", Vector3.ONE * 0.05, 0.18).set_ease(Tween.EASE_IN)
			t3.tween_callback(inteiro_no.queue_free))
	var malha := PizzaVisual.malha(PizzaVisual.modelo_cobertura(ing, "cru"))
	var y_rodada := nova.position.y * PizzaVisual.ESCALA
	var voando: Array = []
	tw.tween_callback(func():
		for i in xfs.size():
			var xf: Transform3D = xfs[i]
			var p := MeshInstance3D.new()
			if malha != null:
				p.mesh = malha
			else:
				var c := CylinderMesh.new()
				c.top_radius = 0.012
				c.bottom_radius = 0.012
				c.height = 0.004
				p.mesh = c
				p.material_override = Visuais.material(Color(str(Dados.produtos.get(ing, {}).get("cor_placeholder", "#999999"))))
			p.basis = xf.basis.scaled(Vector3.ONE * PizzaVisual.ESCALA)
			var destino := LUGAR_PIZZA + Vector3(xf.origin.x * PizzaVisual.ESCALA, y_rodada, xf.origin.z * PizzaVisual.ESCALA)
			p.position = pedaco_de
			p.visible = false
			add_child(p)
			voando.append(p)
			var atraso := 0.035 * i
			var t4 := p.create_tween()
			t4.tween_interval(atraso)
			t4.tween_callback(p.show)
			var de := pedaco_de
			t4.tween_method(func(t: float):
				var pos := de.lerp(destino, t)
				pos.y += sin(t * PI) * 0.12
				p.position = pos, 0.0, 1.0, 0.26)
		Visuais.tocar("ingrediente_prato", -8.0))
	tw.tween_interval(0.035 * xfs.size() + 0.3)
	tw.tween_callback(func():
		for p in voando:
			(p as Node).queue_free()
		if is_instance_valid(nova):
			nova.visible = true
		animando = false)


## Inteiro da cobertura (calabresa, pimentão, tomate...) pra faquinha picar.
func _inteiro(ramo: String, ing: String, id_modelo: String) -> Node3D:
	var no := Node3D.new()
	var cor := Color(str(Dados.produtos.get(ing, {}).get("cor_placeholder", "#999999")))
	var v := Visuais.modelo("produto", id_modelo, ramo, Vector3(0.08, 0.05, 0.08), {"forma": "cilindro", "cor": cor})
	no.add_child(v)
	var caixa := Vitrine.caixa_de(v)
	var lado := maxf(maxf(caixa.size.x, caixa.size.z), 0.001) * v.scale.x
	if lado > 0.12:
		v.scale *= 0.12 / lado
	return no
