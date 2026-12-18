class_name Fritadeira
extends ObjetoLoja
## Fritadeira da lanchonete: um cesto (a da Marin) ou dois (a dupla, "cestos" em data/construcao.json).
## Cada cesto frita uma coisa: palitos de batata (cortados na bancada) ou um filé de peixe empanado
## (sai do estoque). O cesto desce no vão de óleo, a comida muda de cor lá dentro (o óleo é
## translúcido) e, no ponto, há `margem` segundos pra tirar antes de queimar
## (data/ramos.json → fritadeira; o peixe tem os tempos dele). Continua fritando com o jogador longe.
##
## A dupla é montada em código com vãos fundos de verdade enquanto a Marin não manda o modelo novo
## (com Empties `vao0`/`vao1` ela passa a usar o dela).

const DESCIDA := 0.09  # o cesto da fritadeira simples afunda no óleo
const ESCALA_BATATA := 1.6  # os palitos da Marin têm 20 cm; o cesto, 44
const COR_CRUA := Color("#F2DFA0")
const COR_PRONTA := Color("#E8A93A")
const COR_QUEIMADA := Color("#3A2614")
const LUZ_DESLIGADA := Color("#5A5A5A")
const LUZ_FRITANDO := Color("#FF9A2E")
# fritadeira dupla em código: vão de 40 × 42 cm e 30 cm de fundo, óleo a 11 cm da borda
const VAO := Vector3(0.4, 0.3, 0.42)
const OLEO_ABAIXO := 0.11
const CESTO := Vector3(0.34, 0.16, 0.34)
const INOX := Color("#C3C9CF")
const INOX_ESCURO := Color("#7E868E")

## Um por cesto: {piv, descida, fundo (y no cesto), fritando, item ("batata"|"peixe"), dono, segundos,
## avisou, conteudo, etiqueta, luz, bolhas, fumaca}
var cestos: Array[Dictionary] = []


func preparar() -> void:
	var n := int(Dados.peca(id_peca).get("cestos", 1))
	if n >= 2 and visual.find_child("vao0", true, false) != null:
		_usar_modelo_com_vaos(n)
	elif n >= 2:
		_montar_dupla(n)
	else:
		_usar_modelo_simples()
	for c in cestos:
		_pintar_luz(c, LUZ_DESLIGADA)


## A fritadeira da Marin: o cesto, a grade e o cabo descem juntos.
func _usar_modelo_simples() -> void:
	var piv := Node3D.new()
	piv.name = "Cesto"
	visual.add_child(piv)
	for no in visual.find_children("*", "Node3D", false, false):
		var nome := str(no.name)
		if nome.begins_with("cesto") or nome.begins_with("grade") or nome.begins_with("cabo_cesto"):
			no.reparent(piv, false)
	var oleo := visual.find_child("oleo", true, false) as Node3D
	var oleo_y := oleo.position.y + 0.03 if oleo != null else tamanho.y - 0.1
	var fundo := oleo_y + 0.03
	var grade := piv.find_child("grade*", false, false) as Node3D
	if grade != null:
		fundo = grade.position.y + 0.005  # por cima da grade: mesmo afundados, os palitos aparecem
	var c := _novo_cesto(piv, DESCIDA, fundo, Vector3(0, oleo_y, 0), Vector3(0.22, 0.01, 0.2))
	c["luz"] = visual.find_child("luz", true, false)
	c["etiqueta"].position = Vector3(0, tamanho.y + 0.25, 0.05)


## Modelo da Marin com vãos: Empties `vao0..` na boca de cada vão e `cesto0..` (o cesto erguido),
## `oleo0..`, `luz0..`. O cesto desce até a borda ficar na linha do óleo. Tudo dentro do visual,
## pra acompanhar a escala da peça (data/construcao.json → "escala").
func _usar_modelo_com_vaos(n: int) -> void:
	var xf := visual.transform
	var s := visual.scale
	for i in n:
		var vao := visual.find_child("vao%d" % i, true, false) as Node3D
		var cesto := visual.find_child("cesto%d" % i, true, false) as Node3D
		if vao == null or cesto == null:
			continue
		# as peças do cesto já vêm com posição e tamanho no espaço do modelo (o Empty tem escala 0,1 de sobra)
		cesto.transform = Transform3D.IDENTITY
		var caixa := Fogao._caixa_de(cesto, [])
		var centro := Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
		var piv := Node3D.new()  # sobe e desce
		piv.name = "Cesto%d" % i
		piv.position = centro
		cesto.get_parent().add_child(piv)
		var gira := Node3D.new()  # o cabo vem pra trás (-Z): meia volta, pra ficar do lado de quem frita
		gira.rotation.y = PI
		piv.add_child(gira)
		cesto.get_parent().remove_child(cesto)
		gira.add_child(cesto)
		cesto.position = -centro
		var oleo := Fogao._caixa_de(visual, ["oleo%d" % i])
		var oleo_y := oleo.end.y if oleo.size != Vector3.ZERO else vao.position.y - OLEO_ABAIXO
		var malha_oleo := visual.find_child("oleo%d" % i, true, false) as MeshInstance3D
		if malha_oleo != null:  # translúcido: dá pra ver a comida mudando de cor lá dentro
			malha_oleo.material_override = _material_oleo()
			malha_oleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# a borda do cesto (sem o cabo) para na linha do óleo; o cabo fica de fora
		var paredes: Array = []
		for peca in cesto.get_children():
			if not str(peca.name).ends_with("_cabo"):
				paredes.append(str(peca.name))
		var borda := Fogao._caixa_de(cesto, paredes)
		var descida := borda.end.y - oleo_y - 0.005
		var c := _novo_cesto(piv, descida, 0.012 + 0.0, xf * Vector3(vao.position.x, oleo_y, vao.position.z),
			Vector3(VAO.x * 0.4, 0.01, VAO.z * 0.4))
		c["comp"] = Vector3(1.0 / s.x, 1.0 / s.y, 1.0 / s.z)  # a comida não deforma com a escala da peça
		c["luz"] = visual.find_child("luz%d" % i, true, false)
		var topo := xf * vao.position
		c["etiqueta"].position = Vector3(topo.x, topo.y + 0.38 + 0.08 * (i % 2), topo.z + 0.05)


func _novo_cesto(piv: Node3D, descida: float, fundo: float, pos_oleo: Vector3, area: Vector3) -> Dictionary:
	var etiqueta := Label3D.new()
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.pixel_size = 0.0018
	etiqueta.font_size = 30
	etiqueta.outline_size = 9
	etiqueta.no_depth_test = true
	etiqueta.visible = false
	add_child(etiqueta)
	var bolhas := _bolhas(area)
	bolhas.position = pos_oleo
	add_child(bolhas)
	var c := {"piv": piv, "descida": descida, "fundo": fundo, "fritando": false, "item": "", "dono": null,
		"segundos": 0.0, "avisou": false, "conteudo": null, "etiqueta": etiqueta, "luz": null,
		"bolhas": bolhas, "fumaca": null, "oleo_y": pos_oleo.y}
	cestos.append(c)
	return c


# --- Fritadeira dupla em código ---------------------------------------------------------

func _montar_dupla(n: int) -> void:
	visual.visible = false
	var corpo := Node3D.new()
	corpo.name = "Corpo"
	add_child(corpo)
	var t := tamanho
	var topo := t.y
	var base_vao := topo - VAO.y
	var inox := Visuais.material(INOX)
	var escuro := Visuais.material(INOX_ESCURO)
	# gabinete até o fundo dos vãos
	_caixa(corpo, Vector3(t.x, base_vao, t.z), Vector3(0, base_vao / 2.0, 0), inox)
	# os vãos ficam entre as faixas da frente/fundo e as paredes dos lados e do meio
	var z_vao := -0.02
	var frente := t.z / 2.0 - (z_vao + VAO.z / 2.0)
	var fundo := (z_vao - VAO.z / 2.0) + t.z / 2.0
	_caixa(corpo, Vector3(t.x, VAO.y, frente), Vector3(0, base_vao + VAO.y / 2.0, t.z / 2.0 - frente / 2.0), inox)
	_caixa(corpo, Vector3(t.x, VAO.y, fundo), Vector3(0, base_vao + VAO.y / 2.0, -t.z / 2.0 + fundo / 2.0), inox)
	var xs: Array[float] = []
	var passo := t.x / float(n)
	for i in n:
		xs.append(-t.x / 2.0 + passo * (i + 0.5))
	# paredes: dos lados de fora e entre os vãos
	var cortes: Array[float] = [-t.x / 2.0]
	for x in xs:
		cortes.append(x - VAO.x / 2.0)
		cortes.append(x + VAO.x / 2.0)
	cortes.append(t.x / 2.0)
	for k in range(0, cortes.size(), 2):
		var largura := cortes[k + 1] - cortes[k]
		if largura > 0.001:
			_caixa(corpo, Vector3(largura, VAO.y, VAO.z), Vector3((cortes[k] + cortes[k + 1]) / 2.0,
				base_vao + VAO.y / 2.0, z_vao), inox)
	# encosto de trás com as luzinhas, e a borda dobrada em volta dos vãos
	_caixa(corpo, Vector3(t.x, 0.2, 0.05), Vector3(0, topo + 0.1, -t.z / 2.0 + 0.025), inox)
	for i in n:
		var x := xs[i]
		# por dentro do vão: fundo escuro e o óleo translúcido (dá pra ver a comida mudando de cor)
		_caixa(corpo, Vector3(VAO.x, 0.01, VAO.z), Vector3(x, base_vao + 0.005, z_vao), Visuais.material(Color("#3A3229")))
		var oleo_y := topo - OLEO_ABAIXO
		var oleo := _caixa(corpo, Vector3(VAO.x - 0.004, oleo_y - base_vao - 0.01, VAO.z - 0.004),
			Vector3(x, (oleo_y + base_vao + 0.01) / 2.0, z_vao), _material_oleo())
		oleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_borda_vao(corpo, Vector3(x, topo, z_vao), escuro)
		var luz := _caixa(corpo, Vector3(0.05, 0.05, 0.02), Vector3(x, topo + 0.12, -t.z / 2.0 + 0.055), escuro)
		var botao := MeshInstance3D.new()
		var cb := CylinderMesh.new()
		cb.top_radius = 0.03
		cb.bottom_radius = 0.035
		cb.height = 0.035
		botao.mesh = cb
		botao.material_override = Visuais.material(Color("#2A2A2E"))
		botao.rotation.x = PI / 2.0
		botao.position = Vector3(x, base_vao * 0.62, t.z / 2.0 + 0.017)
		corpo.add_child(botao)
		# o cesto: pivô na borda do vão; erguido, o fundo fica logo acima da borda
		var piv := Node3D.new()
		piv.name = "Cesto%d" % i
		piv.position = Vector3(x, topo + 0.03, z_vao)
		add_child(piv)
		piv.add_child(_cesto_de_arame())
		var descida := CESTO.y + 0.11  # abaixado: a borda do cesto fica na linha do óleo
		var c := _novo_cesto(piv, descida, 0.012, Vector3(x, oleo_y, z_vao), Vector3(VAO.x * 0.4, 0.01, VAO.z * 0.4))
		c["luz"] = luz
		c["etiqueta"].position = Vector3(x, topo + 0.42 + 0.08 * (i % 2), z_vao + 0.05)


func _material_oleo() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.93, 0.68, 0.18, 0.42)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.15
	m.metallic_specular = 0.8
	return m


## Borda dobrada (4 frisos) em volta da boca do vão.
func _borda_vao(pai: Node3D, centro: Vector3, mat: Material) -> void:
	var e := 0.02
	for lado: float in [-1.0, 1.0]:
		_caixa(pai, Vector3(VAO.x + e * 2.0, 0.012, e), centro + Vector3(0, 0.006, lado * (VAO.z / 2.0 + e / 2.0)), mat)
		_caixa(pai, Vector3(e, 0.012, VAO.z), centro + Vector3(lado * (VAO.x / 2.0 + e / 2.0), 0.006, 0), mat)


## Cesto de arame: fundo em grade, paredes de varetas, aro em cima e o cabo comprido pra frente.
func _cesto_de_arame() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Arame"
	var arame := Visuais.material(Color("#D9DEE3"))
	var c := CESTO
	var fio := 0.008
	for k in 7:  # grade do fundo
		var z := -c.z / 2.0 + c.z * k / 6.0
		_caixa(raiz, Vector3(c.x, fio, fio), Vector3(0, 0.0, z), arame)
		var x := -c.x / 2.0 + c.x * k / 6.0
		_caixa(raiz, Vector3(fio, fio, c.z), Vector3(x, 0.0, 0), arame)
	for y: float in [c.y * 0.5, c.y]:  # aro do meio e de cima
		for lado: float in [-1.0, 1.0]:
			_caixa(raiz, Vector3(c.x, fio * 1.5, fio * 1.5), Vector3(0, y, lado * c.z / 2.0), arame)
			_caixa(raiz, Vector3(fio * 1.5, fio * 1.5, c.z), Vector3(lado * c.x / 2.0, y, 0), arame)
	for k in 5:  # varetas em pé
		var f := -0.5 + k / 4.0
		for lado: float in [-1.0, 1.0]:
			_caixa(raiz, Vector3(fio, c.y, fio), Vector3(f * c.x, c.y / 2.0, lado * c.z / 2.0), arame)
			_caixa(raiz, Vector3(fio, c.y, fio), Vector3(lado * c.x / 2.0, c.y / 2.0, f * c.z), arame)
	# cabo: sobe do aro da frente, passa por cima da borda e termina num pegador escuro
	var sobe := MeshInstance3D.new()
	var bs := BoxMesh.new()
	bs.size = Vector3(0.014, 0.014, 0.24)
	sobe.mesh = bs
	sobe.material_override = arame
	sobe.rotation.x = -0.72
	sobe.position = Vector3(0, c.y + 0.08, c.z / 2.0 + 0.09)
	raiz.add_child(sobe)
	var pegador := MeshInstance3D.new()
	var cp := CapsuleMesh.new()
	cp.radius = 0.016
	cp.height = 0.15
	pegador.mesh = cp
	pegador.material_override = Visuais.material(Color("#2A2A2E"))
	pegador.rotation.x = PI / 2.0
	pegador.position = Vector3(0, c.y + 0.16, c.z / 2.0 + 0.25)
	raiz.add_child(pegador)
	return raiz


func _caixa(pai: Node3D, t: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi


func _bolhas(area: Vector3) -> CPUParticles3D:
	var b := CPUParticles3D.new()
	b.amount = 24
	b.lifetime = 0.5
	b.emitting = false
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	b.emission_box_extents = area
	b.direction = Vector3.UP
	b.spread = 15.0
	b.initial_velocity_min = 0.1
	b.initial_velocity_max = 0.25
	b.gravity = Vector3.ZERO
	b.scale_amount_min = 0.5
	b.scale_amount_max = 1.0
	var esfera := SphereMesh.new()
	esfera.radius = 0.012
	esfera.height = 0.024
	esfera.radial_segments = 6
	esfera.rings = 3
	b.mesh = esfera
	b.material_override = Visuais.material(Color("#FFF4C8"))
	return b


## Porção de fritas pra mostrar (mão, bancada, junto do lanche): queimada fica preta, crua clarinha.
static func porcao_visual(ponto_fritas: String) -> Node3D:
	var v := Visuais.modelo("produto", "porcao_fritas", Jogo.ramo, Vector3(0.2, 0.3, 0.12),
		{"cor": COR_PRONTA, "cru": true})
	var cor := COR_PRONTA
	match ponto_fritas:
		"queimado": cor = COR_QUEIMADA
		"cru": cor = COR_CRUA
		_: return v
	for mi in v.find_children("frita*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = Visuais.material(cor)
	return v


# --- Regras ------------------------------------------------------------------------

func limites(item := "batata") -> Dictionary:
	var l: Dictionary = Dados.ramo(Jogo.ramo).get("fritadeira", {})
	if item != "batata" and l.has(item):
		return l[item]
	return l


func tempo_fritar(item := "batata") -> float:
	return float(limites(item).get("tempo", 12.0))


func margem(item := "batata") -> float:
	return float(limites(item).get("margem", 8.0))


static func ponto_de(s: float, tempo: float, margem_s: float) -> String:
	if s > tempo + margem_s:
		return "queimado"
	if s >= tempo:
		return "ponto"
	return "cru"


func ponto(i := 0) -> String:
	var c := cestos[i]
	return ponto_de(float(c["segundos"]), tempo_fritar(c["item"]), margem(c["item"]))


## Cesto do jogador no óleo (fritando, não queimado) que dá pra erguer; -1 se nenhum.
func cesto_pra_levantar() -> int:
	for i in cestos.size():
		var c := cestos[i]
		if c["fritando"] and c["dono"] == null and not c.get("erguido", false) and ponto(i) != "queimado":
			return i
	return -1


func _erguido_cru() -> int:
	for i in cestos.size():
		var c := cestos[i]
		if c["fritando"] and c["dono"] == null and c.get("erguido", false) and ponto(i) == "cru":
			return i
	return -1


## Ergue o cesto do óleo (para de fritar, a comida espera no ponto em que está) ou baixa de novo.
func erguer(i: int, subir: bool) -> void:
	var c := cestos[i]
	c["erguido"] = subir
	var piv: Node3D = c["piv"]
	var tw := piv.create_tween()
	tw.tween_property(piv, "position:y", _y_erguido(c) - (0.0 if subir else float(c["descida"])), 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	(c["bolhas"] as CPUParticles3D).emitting = not subir
	Visuais.tocar("pegar" if subir else "fritando", -4.0)
	if subir:
		Eventos.avisar(Dados.t("aviso_cesto_erguido"), "info")


func cesto_livre() -> int:
	for i in cestos.size():
		if not cestos[i]["fritando"]:
			return i
	return -1


## Cesto de `dono` (null = jogador) fritando `item` ("" = qualquer coisa); -1 se não tem.
func cesto_de(dono: Node, item := "") -> int:
	for i in cestos.size():
		var c := cestos[i]
		if c["fritando"] and c["dono"] == dono and (item == "" or c["item"] == item):
			return i
	return -1


## O cesto do jogador que mais precisa dele: o mais perto de queimar entre os prontos; depois os queimados.
func mais_urgente(dono: Node = null) -> int:
	var melhor := -1
	for i in cestos.size():
		var c := cestos[i]
		if not c["fritando"] or c["dono"] != dono or ponto(i) == "cru":
			continue
		if melhor < 0 or _resta(i) < _resta(melhor):
			melhor = i
	return melhor


func _resta(i: int) -> float:
	var c := cestos[i]
	return tempo_fritar(c["item"]) + margem(c["item"]) - float(c["segundos"])


func fritando_algo() -> bool:
	return cestos.any(func(c): return c["fritando"])


func pode_peixe() -> bool:
	return Jogo.ingredientes_em_uso().has("peixe")


## Mão vazia na fritadeira: o que entra do estoque (peixe ou asinhas). Vai o que os pedidos pedem.
func item_para_por() -> String:
	var opcoes: Array = []
	for ing in ["asinha", "peixe"]:
		if Jogo.ingredientes_em_uso().has(ing) and Jogo.tem_na_estacao(ing):
			opcoes.append(ing)
	if opcoes.size() <= 1:
		return "" if opcoes.is_empty() else str(opcoes[0])
	if loja != null:
		for p in loja.tickets:
			var quer: Array = (p as Pedido).esperado(Dados.ramo(Jogo.ramo))
			for ing in opcoes:
				if quer.has(ing) and cesto_de(null, ing) < 0:
					return str(ing)
	return str(opcoes[0])


## Nome do que está no cesto, pros textos ("fritas", "peixe", "asinhas", "pastel").
static func nome_item(item: String) -> String:
	return Dados.t("frito_" + (item if item != "" else "batata"))


# --- Interação ---------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		if not j.caixas().any(_da_fritadeira):
			return Dados.t("acao_so_batata")
		var ing := j.caixa_para(_da_fritadeira)
		if ing == "":
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(str(j.caixas().filter(_da_fritadeira)[0]))})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.segura("batata_palito"):
		if cesto_livre() < 0:
			return Dados.t("fritadeira_ocupada")
		return Dados.t("acao_por_palitos")
	if j.segura("pastel_cru"):
		return Dados.t("fritadeira_ocupada") if cesto_livre() < 0 else Dados.t("acao_fritar_pastel")
	var lev := cesto_pra_levantar()
	if not j.mao_vazia():
		# mão ocupada: dá pra erguer o cesto (para de fritar e espera) e voltar depois
		return Dados.t("acao_levantar_cesto") if lev >= 0 else Dados.t("acao_mao_cheia")
	var u := mais_urgente()
	if u >= 0:
		var it := str(cestos[u]["item"])
		if it in ["asinha", "pastel"]:
			return Dados.t("acao_tirar_frito_queimado" if ponto(u) == "queimado" else "acao_tirar_frito", {"item": nome_item(it)})
		var peixe: bool = it == "peixe"
		if ponto(u) == "queimado":
			return Dados.t("acao_tirar_peixe_queimado" if peixe else "acao_tirar_fritas_queimadas")
		return Dados.t("acao_tirar_peixe" if peixe else "acao_tirar_fritas")
	var por := item_para_por()
	if por == "asinha" and cesto_livre() >= 0:
		return Dados.t("acao_por_asinhas", {"n": int(Jogo.estoque_estacao.get("asinha", 0))})
	if por == "peixe" and cesto_livre() >= 0:
		return Dados.t("acao_por_peixe", {"n": int(Jogo.estoque_estacao.get("peixe", 0))})
	if _erguido_cru() >= 0:
		return Dados.t("acao_baixar_cesto")
	if cesto_de(null) >= 0:
		return Dados.t("fritadeira_fritando")
	if cesto_livre() < 0:
		var c := cestos[0]
		if c["dono"] != null:
			return Dados.t("fritadeira_do_cozinheiro", {"nome": c["dono"].nome()})
		return Dados.t("fritadeira_ocupada")
	return Dados.t("acao_corte_batata_antes")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := j.caixa_para(_da_fritadeira)
		if ing != "":
			j.usar_caixa(ing)
			Jogo.repor_estacao(ing)
			Visuais.tocar("repor")
		return
	if j.segura("batata_palito"):
		if por_batata(null, false):
			j.esvaziar_mao()
		return
	if j.segura("pastel_cru"):
		if por_pastel(j.segurando):
			j.esvaziar_mao()
		return
	var lev := cesto_pra_levantar()
	if not j.mao_vazia():
		if lev >= 0:
			erguer(lev, true)
		return
	var u := mais_urgente()
	if u < 0 and _erguido_cru() >= 0:
		erguer(_erguido_cru(), false)
		return
	if u >= 0:
		var item := tirar(u)
		if not item.is_empty():
			j.segurar(item)
		return
	var por := item_para_por()
	if por == "asinha":
		por_asinhas()
	elif por == "peixe":
		por_peixe()


# --- Ações (jogador, testes e quem mais usar) --------------------------------------

## Põe palitos num cesto livre. Quem chama já cortou a batata na bancada (usar_estoque false); com
## usar_estoque true, a batata sai direto do estoque (testes).
func por_batata(p_dono: Node = null, usar_estoque := true) -> bool:
	return _por("batata", p_dono, usar_estoque)


## Filé de peixe empanado, direto do estoque, num cesto livre.
func por_peixe(p_dono: Node = null) -> bool:
	return _por("peixe", p_dono, true)


## Porção de asinhas (uma unidade do estoque = um balde), direto do estoque.
func por_asinhas(p_dono: Node = null) -> bool:
	return _por("asinha", p_dono, true)


## Pastel fechado na bancada (o item cru da mão guarda o recheio e a mira).
func por_pastel(cru: Dictionary, p_dono: Node = null) -> bool:
	return _por("pastel", p_dono, false, cru)


func _por(item: String, p_dono: Node, usar_estoque: bool, dados: Dictionary = {}) -> bool:
	var i := cesto_livre()
	if i < 0 or (usar_estoque and not Jogo.usar_da_estacao(item)):
		return false
	var c := cestos[i]
	c["fritando"] = true
	c["erguido"] = false
	c["item"] = item
	c["dono"] = p_dono
	c["segundos"] = 0.0
	c["avisou"] = false
	c["dados"] = dados.duplicate(true)
	c["estado"] = "cru"
	var no: Node3D
	if item in ["asinha", "pastel"]:
		no = _visual_frito(item, "cru")
	elif item == "peixe":
		no = Proteina.criar("peixe")
		no.rotation.y = randf_range(-0.3, 0.3)
	else:
		no = Visuais.modelo("produto", "batata_palito", Jogo.ramo, Vector3(0.28, 0.05, 0.24),
			{"cor": COR_CRUA, "cru": true})
		if no.name != "Placeholder":
			no.scale = Vector3.ONE * (ESCALA_BATATA if float(c["descida"]) <= DESCIDA else 1.4)
	if c.has("comp"):
		no.scale *= c["comp"]
	no.position = Vector3(0, float(c["fundo"]), 0)
	(c["piv"] as Node3D).add_child(no)
	c["conteudo"] = no
	var piv: Node3D = c["piv"]
	var tw := piv.create_tween()
	tw.tween_property(piv, "position:y", _y_erguido(c) - float(c["descida"]), 0.45) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): (c["bolhas"] as CPUParticles3D).emitting = c["fritando"])
	c["etiqueta"].visible = true
	_pintar(i)
	Visuais.tocar("fritando")
	return true


## Asinhas (porção) ou pastel no cesto, no modelo do ponto.
func _visual_frito(item: String, estado: String) -> Node3D:
	var no: Node3D
	if item == "asinha":
		no = Pratos.porcao_asinhas(Pratos.ASINHAS_NO_BALDE, estado)
	else:
		no = Pratos.modelo("pastel_" + estado)
	no.rotation.y = randf_range(-0.3, 0.3)
	return no


func _y_erguido(c: Dictionary) -> float:
	if not c.has("y0"):
		c["y0"] = (c["piv"] as Node3D).position.y
	return float(c["y0"])


## Ergue o cesto e devolve o que fritou: {"tipo": "fritas", "ponto"} ou, peixe,
## {"tipo": "carne", "ponto", "ingrediente": "peixe"}. Cru não sai. Sem índice: o mais urgente do jogador.
func tirar(i := -1) -> Dictionary:
	if i < 0:
		i = mais_urgente()
	if i < 0 or i >= cestos.size() or not cestos[i]["fritando"] or ponto(i) == "cru":
		return {}
	var c := cestos[i]
	var p := ponto(i)
	var item := str(c["item"])
	c["fritando"] = false
	c["erguido"] = false
	c["dono"] = null
	c["segundos"] = 0.0
	c["item"] = ""
	if c["conteudo"] != null:
		(c["conteudo"] as Node).queue_free()
		c["conteudo"] = null
	if c["fumaca"] != null:
		(c["fumaca"] as Node).queue_free()
		c["fumaca"] = null
	var piv: Node3D = c["piv"]
	var tw := piv.create_tween()
	tw.tween_property(piv, "position:y", _y_erguido(c), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	(c["bolhas"] as CPUParticles3D).emitting = false
	c["etiqueta"].visible = false
	_pintar_luz(c, LUZ_DESLIGADA)
	if item == "peixe":
		return {"tipo": "carne", "ponto": p, "ingrediente": "peixe"}
	if item == "asinha":
		return {"tipo": "asinhas", "ponto": p, "n": Pratos.ASINHAS_NO_BALDE}
	if item == "pastel":
		# frito: vira lanche pronto pro cliente (o ponto conta como o da carne)
		var dados: Dictionary = c.get("dados", {})
		var lanche := {"tipo": "lanche", "ingredientes": (dados.get("ingredientes", ["massa_pastel"]) as Array).duplicate(),
			"pontos_carne": [p], "ponto": p, "fritas": "", "bebida": "", "extra": ""}
		if dados.has("mira"):
			lanche["mira"] = dados["mira"]
		return lanche
	return {"tipo": "fritas", "ponto": p}


# --- Fritando --------------------------------------------------------------------------

func _process(delta: float) -> void:
	for i in cestos.size():
		var c := cestos[i]
		if not c["fritando"] or c.get("erguido", false):
			continue
		var antes := ponto(i)
		c["segundos"] = float(c["segundos"]) + delta
		var agora := ponto(i)
		if agora == "queimado" and antes != "queimado":
			_queimou(i)
		if agora == "ponto" and antes == "cru":
			Visuais.tocar("apito_pronto", -6.0)
		var t := tempo_fritar(c["item"])
		if not c["avisou"] and agora == "ponto" and float(c["segundos"]) > t + margem(c["item"]) - 3.0 \
				and not (loja != null and loja.montagem_aberta()):
			c["avisou"] = true
			var aviso := Dados.t("aviso_frito_queimando", {"item": nome_item(c["item"])}) if c["item"] in ["asinha", "pastel"] \
				else Dados.t("aviso_peixe_queimando" if c["item"] == "peixe" else "aviso_fritas_queimando")
			Eventos.avisar(aviso, "ruim")
		_pintar(i)


static func cor_da_batata(s: float, tempo: float, margem_s: float) -> Color:
	if s < tempo:
		return COR_CRUA.lerp(COR_PRONTA, s / tempo)
	if s <= tempo + margem_s:
		return COR_PRONTA.lerp(COR_PRONTA.darkened(0.3), (s - tempo) / margem_s)
	return COR_QUEIMADA


func _pintar(i: int) -> void:
	var c := cestos[i]
	var item := str(c["item"])
	var t := tempo_fritar(item)
	var m := margem(item)
	var s := float(c["segundos"])
	if c["conteudo"] != null and item in ["asinha", "pastel"]:
		var estado := Pratos.ponto_do_modelo(ponto(i))
		if estado != str(c.get("estado", "cru")):  # troca pelo modelo do ponto (Duet: cru, pronto, queimado)
			c["estado"] = estado
			var velho: Node3D = c["conteudo"]
			var novo := _visual_frito(item, estado)
			novo.transform = velho.transform
			velho.get_parent().add_child(novo)
			velho.queue_free()
			c["conteudo"] = novo
	elif c["conteudo"] != null:
		if item == "peixe":
			var cor := Proteina.cor_do_lado("peixe", s, t, m)
			Proteina.pintar(c["conteudo"], cor, cor)
		else:
			var cor := Chapa._arredondar(cor_da_batata(s, t, m))
			for mi in (c["conteudo"] as Node).find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = Visuais.material(cor)
	var et: Label3D = c["etiqueta"]
	match ponto(i):
		"queimado":
			et.text = Dados.t("fritas_queimou")
			et.modulate = Tema.ALERTA
			_pintar_luz(c, Tema.ALERTA)
		"ponto":
			var pronto_txt := Dados.t("frito_pronto", {"item": nome_item(item)}) if item in ["asinha", "pastel"] \
				else Dados.t("peixe_pronto" if item == "peixe" else "fritas_prontas")
			et.text = pronto_txt + " " + Chapa._barra(1.0 - (s - t) / m)
			et.modulate = Tema.SUCESSO
			_pintar_luz(c, Tema.SUCESSO)
		_:
			et.text = Chapa._barra(s / t)
			et.modulate = Color.WHITE
			_pintar_luz(c, LUZ_FRITANDO)


func _pintar_luz(c: Dictionary, cor: Color) -> void:
	var luz := c.get("luz") as MeshInstance3D
	if luz != null:
		var mat := Visuais.material(cor)
		if luz.material_override != mat:
			luz.material_override = mat


func _queimou(i: int) -> void:
	var c := cestos[i]
	var f := CPUParticles3D.new()
	f.amount = 16
	f.lifetime = 1.4
	f.direction = Vector3.UP
	f.spread = 20.0
	f.initial_velocity_min = 0.2
	f.initial_velocity_max = 0.4
	f.gravity = Vector3(0, 0.1, 0)
	f.scale_amount_min = 0.6
	f.scale_amount_max = 1.4
	var esfera := SphereMesh.new()
	esfera.radius = 0.04
	esfera.height = 0.08
	f.mesh = esfera
	f.material_override = Visuais.material(Color("#555555"))
	var bolhas: Node3D = c["bolhas"]
	f.position = bolhas.position + Vector3(0, 0.05, 0)
	add_child(f)
	c["fumaca"] = f
	Eventos.avisar(Dados.t("aviso_peixe_queimou" if c["item"] == "peixe" else "aviso_fritas_queimaram"), "ruim")


## Caixas que a fritadeira guarda (o resto vai pras outras estações).
func _da_fritadeira(ing: String) -> bool:
	return ing == "batata" or ing == "peixe" or ing == "asinha"
