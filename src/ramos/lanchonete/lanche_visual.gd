class_name LancheVisual
extends RefCounted
## Pilha de ingredientes (de baixo pra cima) com os modelos da Marin, ou discos coloridos.
## Cada peça é empilhada pela altura real do modelo (a Marin fez tudo grande, estilo Overcooked).
## O pão aparece cortado: a base (pao_baixo) embaixo e, com o lanche fechado, a tampa (pao_cima) em cima.

## Na pilha, o ingrediente aparece já cortado/fatiado.
const MODELO_NA_PILHA := {"pao": "pao_baixo", "tomate": "tomate_fatia", "cebola": "cebola_fatia",
	"asinha": "asinha_pronto", "balde": "balde_asinhas_vazio"}
## Quanto cada um "afunda" no de baixo (folha e queijo são molinhos).
const ENCAIXE := {"alface": 0.45, "queijo": 0.5, "bacon": 0.4, "presunto": 0.4}


## Fechado é compacto: as camadas se assentam umas nas outras (lanche caprichado, não jogado), mas
## a altura continua somando — lanche com muita coisa fica grande mesmo.
const ASSENTAR := 0.22


## Lanche pronto (mão, bandeja, balcão, mesa): hambúrguer fechado ou a pizza (PizzaVisual).
static func criar_do(lanche: Dictionary) -> Node3D:
	if lanche.has("embalagem"):
		return EmbalagemVisual.do_lanche(lanche)
	if PizzaVisual.eh_lanche_pizza(lanche):
		return PizzaVisual.criar(lanche)
	if PratosChef.eh_lanche(lanche):
		return PratosChef.visual(lanche)
	if Pratos.prato(lanche.get("ingredientes", [])) != "":
		return Pratos.criar_do(lanche)
	return criar(lanche.get("ingredientes", []), Jogo.ramo, true)


static func criar(ingredientes: Array, ramo: String, fechado: bool = false) -> Node3D:
	if Pratos.prato(ingredientes) != "":
		return Pratos.criar(ingredientes, fechado)  # cachorro-quente, balde de asinhas, pastel
	var raiz := Node3D.new()
	raiz.name = "Lanche"
	var y := 0.0
	var largura := 0.0  # do pão (molho, ovo e picles se ajustam a ele)
	var lista := ingredientes.duplicate()
	if fechado and lista.has("pao"):
		lista.append("pao_cima")
	for ing in lista:
		var peca := _peca(str(ing), ramo, largura)
		var caixa := _caixa(peca)
		if largura <= 0.0:
			largura = maxf(caixa.size.x, caixa.size.z) * peca.scale.x
		peca.position.y = y - caixa.position.y
		raiz.add_child(peca)
		var encaixe := float(ENCAIXE.get(str(ing), 0.15))
		if fechado:
			encaixe = minf(encaixe + ASSENTAR, 0.7)
		y += caixa.size.y * (1.0 - encaixe)
	return raiz


static func _peca(ing: String, ramo: String, largura_pao: float = 0.0) -> Node3D:
	var id: String = MODELO_NA_PILHA.get(ing, ing)
	var dados: Dictionary = Dados.produtos.get(ing, Dados.produtos.get("pao", {}) if ing == "pao_cima" else {})
	var altura := float(dados.get("altura", 0.02))
	var largura := 0.11 if ing != "alface" else 0.125
	var base := largura_pao if largura_pao > 0.0 else largura
	var cor := Color(str(dados.get("cor_placeholder", "#999999")))
	if ing in Dados.progressao.get("molhos", []):
		return _disco(cor, base * 0.86, 0.012)  # calda espalhada (o modelo do molho é a bisnaga)
	if ing == "ovo" and not ResourceLoader.exists(Visuais.caminho("produto", "ovo", ramo)):  # sem modelo: clara e gema
		var ovo := _disco(cor, base * 0.9, 0.012)
		var gema := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = base * 0.17
		s.height = base * 0.17
		gema.mesh = s
		gema.material_override = Visuais.material(Color("#F2B233"))
		gema.position.y = 0.012
		ovo.add_child(gema)
		return ovo
	if ing == "picles" and not ResourceLoader.exists(Visuais.caminho("produto", "picles", ramo)):
		var raiz := Node3D.new()
		for k in 4:  # rodelinhas espalhadas
			var r := _disco(cor, base * 0.28, 0.008)
			r.position = Vector3(cos(k * TAU / 4 + 0.4), 0, sin(k * TAU / 4 + 0.4)) * base * 0.24
			raiz.add_child(r)
		return raiz
	if ing == "carne":  # no lanche a carne já passou pela chapa
		return Visuais.carne("", Vector3(largura, altura, largura), Chapa.COR_CRUA, Chapa.COR_PRONTA, Chapa.COR_QUEIMADA)
	if Proteina.eh(ing):  # frango, linguiça e peixe já fritos, do tamanho do pão
		var v := Proteina.visual(ing, "ponto")
		v.scale = Vector3.ONE * (base / 0.2 * 1.05)
		return v
	if ing in ["ovo", "picles"]:  # modelos da Marin: acompanham a largura do pão
		largura = base * (0.92 if ing == "ovo" else 0.8)
	if id == ing:  # não muda de forma na pilha: o ingrediente como ele é (os da pizza e da Estação do Chef têm outro nome)
		return Visuais.modelo_ingrediente(ing, Vector3(largura, altura, largura))
	var peca := Visuais.modelo("produto", id, ramo, Vector3(largura, altura, largura),
		{"forma": "cilindro", "cor": Color(str(dados.get("cor_placeholder", "#999999")))})
	return peca


static func _disco(cor: Color, diametro: float, altura: float) -> Node3D:
	var raiz := Node3D.new()
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = diametro / 2.0
	c.bottom_radius = diametro / 2.0
	c.height = altura
	c.radial_segments = 24
	mi.mesh = c
	mi.material_override = Visuais.material(cor)
	mi.position.y = altura / 2.0
	raiz.add_child(mi)
	return raiz


## Caixa que envolve o modelo (no espaço dele), pra empilhar certinho.
static func _caixa(no: Node3D) -> AABB:
	var total := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var a := _transform_ate(m, no) * m.get_aabb()
		total = a if primeiro else total.merge(a)
		primeiro = false
	return total


static func _transform_ate(n: Node3D, raiz: Node3D) -> Transform3D:
	var t := Transform3D()
	var atual: Node = n
	while atual != null and atual != raiz:
		t = (atual as Node3D).transform * t
		atual = atual.get_parent()
	return t


# --- Bandeja do combo (pedido do Diego, 18/12) ---------------------------------------------------
## Lanche com acompanhamento (fritas, bebida ou extra) vai numa bandeja de lanchonete: o jogador
## leva tudo junto, o lanche fica na janela em cima dela e ela vai pra mesa. Modelo do Duet
## `produtos/lanchonete/bandeja_lanche.glb` (origem no centro do fundo, ~0,42 × 0,30); até chegar,
## uma bandeja feita aqui (plástico vermelho-tijolo de borda arredondada, com o papel forrando).
const BANDEJA_TAM := Vector3(0.42, 0.025, 0.30)
## Lugares em cima da bandeja (x, z), no tamanho de 1 (o chamador escala o conjunto).
const NA_BANDEJA := {"lanche": Vector2(-0.075, 0.01), "fritas": Vector2(0.11, -0.065), "bebida": Vector2(0.12, 0.075), "extra": Vector2(-0.12, -0.09)}


static func eh_combo(lanche: Dictionary) -> bool:
	if lanche.has("embalagem"):  # vai tudo no pacote, sem bandeja
		return false
	return str(lanche.get("fritas", "")) != "" or str(lanche.get("bebida", "")) != "" or str(lanche.get("extra", "")) != ""


static func bandeja() -> Node3D:
	var v := Visuais.modelo("produto", "bandeja_lanche", "lanchonete", BANDEJA_TAM, {"cor": Color("#C4553F")})
	if v.name != "Placeholder":
		return v
	v.free()
	var raiz := Node3D.new()
	raiz.name = "Bandeja"
	var plastico := StandardMaterial3D.new()
	plastico.albedo_color = Color("#C4553F")
	plastico.roughness = 0.55
	var fundo := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(BANDEJA_TAM.x - 0.02, 0.012, BANDEJA_TAM.z - 0.02)
	fundo.mesh = bm
	fundo.material_override = plastico
	fundo.position.y = 0.006
	raiz.add_child(fundo)
	# bordinha: quatro tubinhos arredondados (cápsulas deitadas)
	for b in [[Vector3(0, 0.014, BANDEJA_TAM.z / 2 - 0.01), BANDEJA_TAM.x, 0.0], [Vector3(0, 0.014, -BANDEJA_TAM.z / 2 + 0.01), BANDEJA_TAM.x, 0.0],
			[Vector3(BANDEJA_TAM.x / 2 - 0.01, 0.014, 0), BANDEJA_TAM.z, PI / 2], [Vector3(-BANDEJA_TAM.x / 2 + 0.01, 0.014, 0), BANDEJA_TAM.z, PI / 2]]:
		var mi := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.011
		cap.height = float(b[1])
		cap.radial_segments = 8
		cap.rings = 2
		mi.mesh = cap
		mi.material_override = plastico
		mi.rotation = Vector3(0, float(b[2]), PI / 2)
		mi.position = b[0]
		raiz.add_child(mi)
	var papel := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(BANDEJA_TAM.x * 0.78, BANDEJA_TAM.z * 0.8)
	papel.mesh = pm
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color("#F6E9CF")
	mp.roughness = 0.95
	papel.material_override = mp
	papel.position.y = 0.0125
	papel.rotation.y = 0.05
	raiz.add_child(papel)
	return raiz


## A bandeja montada: lanche, fritas, bebida e extra cada um no seu lugar. `lanche_escala` é o tamanho do
## lanche (os modelos da Marin são grandes); o resto segue a mesma conta.
static func combo(lanche: Dictionary, lanche_escala := 0.55) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Combo"
	raiz.add_child(bandeja())
	var topo := 0.014
	var l := criar_do(lanche)
	l.scale = Vector3.ONE * lanche_escala
	l.position = Vector3(NA_BANDEJA["lanche"].x, topo, NA_BANDEJA["lanche"].y)
	raiz.add_child(l)
	if str(lanche.get("fritas", "")) != "":
		var f := Fritadeira.porcao_visual(str(lanche["fritas"]))
		f.scale *= 0.6
		f.position = Vector3(NA_BANDEJA["fritas"].x, topo, NA_BANDEJA["fritas"].y)
		f.name = "Fritas"
		raiz.add_child(f)
	if str(lanche.get("bebida", "")) != "":
		var c := MaquinaBebida.copo(str(lanche["bebida"]))
		c.scale = Vector3.ONE * 0.55
		c.position = Vector3(NA_BANDEJA["bebida"].x, topo, NA_BANDEJA["bebida"].y)
		c.name = "Bebida"
		raiz.add_child(c)
	if str(lanche.get("extra", "")) != "":
		var e := Extras.visual(str(lanche["extra"]))
		if e != null:
			e.scale *= 0.55
			e.position = Vector3(NA_BANDEJA["extra"].x, topo, NA_BANDEJA["extra"].y)
			raiz.add_child(e)
	return raiz
