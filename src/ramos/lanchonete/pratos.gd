class_name Pratos
extends RefCounted
## Pratos montáveis do Duet depois da pizza, feitos na mesma bancada do lanche:
## - cachorro-quente: corta o pão na tábua, a salsicha frita na frigideira, solta a salsicha no corte
##   do pão (mira nos riscos tostados) e as bisnagas põem os molhos por cima (camadas do Duet);
## - balde de asinhas: as asinhas fritam na fritadeira, esperam num potinho e vão uma a uma pro
##   balde (mira na marquinha vermelha do fundo); cheio, vira o balde cheio;
## - pastel: abre a massa, solta o recheio no anel marcado, fecha (vira pastel cru), frita e serve.
## O primeiro ingrediente da pilha (a "base") diz qual prato é. Cada ingrediente da lista vira um
## filho do visual, na mesma ordem, pra o desvio da mira (Mira) cair na camada certa.

const ESCALA := 1.3  # comida do Duet vem na escala real; o hambúrguer do jogo é graúdo (mundo chibi), então acompanha ele
const BASE := {"pao_hotdog": "cachorro", "balde": "asinhas", "massa_pastel": "pastel"}
const DA_ESPERA := ["salsicha", "asinha"]  # vêm prontos do fogo e esperam num potinho da bancada
const MOLHO := {"ketchup": "molho_ketchup", "maionese": "molho_maionese", "mostarda": "molho_mostarda"}
const ASINHAS_NO_BALDE := 4
const ENCAIXE_SALSICHA := Vector3(0, 0.013, 0)
const TOPO_MOLHO := Vector3(0, 0.036, 0)
const LUGAR_RECHEIO := Vector3(0, 0.004, 0.054)
const PLACEHOLDER := {
	"pao_hotdog": [Vector3(0.19, 0.044, 0.06), "#E3B26B"], "pao_hotdog_cortado": [Vector3(0.19, 0.044, 0.06), "#E3B26B"],
	"salsicha_pronto": [Vector3(0.205, 0.023, 0.025), "#B4532F"], "salsicha_cru": [Vector3(0.205, 0.023, 0.025), "#E08A7A"],
	"salsicha_queimado": [Vector3(0.205, 0.023, 0.025), "#3A2416"], "balde_asinhas_vazio": [Vector3(0.18, 0.17, 0.18), "#E4572E"],
	"balde_asinhas_cheio": [Vector3(0.18, 0.215, 0.18), "#E4572E"], "asinha_pronto": [Vector3(0.078, 0.03, 0.05), "#C9772E"],
	"asinha_cru": [Vector3(0.078, 0.03, 0.05), "#F0C2B2"], "asinha_queimado": [Vector3(0.078, 0.03, 0.05), "#33231A"],
	"massa_pastel": [Vector3(0.18, 0.004, 0.22), "#F1DDB0"], "pastel_cru": [Vector3(0.18, 0.03, 0.105), "#F1DDB0"],
	"pastel_pronto": [Vector3(0.18, 0.03, 0.105), "#E2A549"], "pastel_queimado": [Vector3(0.18, 0.03, 0.105), "#4A2E16"],
	"recheio_queijo": [Vector3(0.1, 0.012, 0.05), "#F6E3A0"], "recheio_carne": [Vector3(0.1, 0.012, 0.05), "#7A4A2A"],
	"recheio_frango": [Vector3(0.1, 0.012, 0.05), "#E8C88A"],
}


## Qual prato é ("" = hambúrguer), pela base da pilha.
static func prato(ings: Array) -> String:
	for ing in ings:
		if BASE.has(str(ing)):
			return str(BASE[str(ing)])
	return ""


static func eh_base(ing: String) -> bool:
	return ing == "pao" or BASE.has(ing)


static func prato_da_receita(id_receita: String) -> String:
	return str(Dados.ramo(Jogo.ramo).get("cardapio", {}).get(id_receita, {}).get("prato", ""))


## Receita de um dos pratos novos (o cozinheiro ainda não sabe fazer).
static func eh_novo(id_receita: String) -> bool:
	return prato_da_receita(id_receita) in ["cachorro", "asinhas", "pastel"]


static func ponto_do_modelo(ponto: String) -> String:
	return "queimado" if ponto == "queimado" else ("cru" if ponto == "cru" else "pronto")


## Modelo do Duet (ou placeholder do tamanho certo) já na escala do jogo.
static func modelo(id: String) -> Node3D:
	var ph: Array = PLACEHOLDER.get(id, [Vector3(0.08, 0.02, 0.08), "#999999"])
	var no := Visuais.modelo("produto", id, Jogo.ramo, ph[0], {"cor": Color(str(ph[1])), "forma": "cilindro"})
	if no.name != "Placeholder":
		no.scale = Vector3.ONE * ESCALA
	return no


## Visual do prato: um filho por ingrediente, na ordem. `fechado` = pronto pra entregar (balde cheio).
static func criar(ings: Array, fechado := false, pontos: Array = []) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Prato"
	match prato(ings):
		"cachorro":
			_cachorro(raiz, ings)
		"asinhas":
			_balde(raiz, ings, fechado)
		"pastel":
			_massa_pastel(raiz, ings)
	return raiz


## Na mão ou entregando: o lanche pronto (o pastel frito vem pelo ponto).
static func criar_do(lanche: Dictionary) -> Node3D:
	var ings: Array = lanche.get("ingredientes", [])
	if prato(ings) == "pastel" and lanche.has("ponto"):
		var raiz := Node3D.new()
		raiz.add_child(modelo("pastel_" + ponto_do_modelo(str(lanche["ponto"]))))
		return raiz
	var pronto := criar(ings, true)
	RiscoMolho.aplicar(pronto, ings, lanche.get("riscos", {}))
	return pronto


static func _cachorro(raiz: Node3D, ings: Array) -> void:
	var extra_y := TOPO_MOLHO.y + 0.006
	for ing in ings:
		var s := str(ing)
		var no: Node3D
		if s == "pao_hotdog":
			no = modelo("pao_hotdog_cortado")
		elif s == "salsicha":
			no = modelo("salsicha_pronto")
			no.position = ENCAIXE_SALSICHA * ESCALA
		elif MOLHO.has(s):
			no = modelo(str(MOLHO[s]))
			no.position = TOPO_MOLHO * ESCALA
		else:  # ingrediente de hambúrguer no cachorro: vai por cima, do jeito que der
			no = LancheVisual._peca(s, Jogo.ramo, 0.1)
			no.position.y = extra_y * ESCALA
			extra_y += 0.012
		raiz.add_child(no)


static func _balde(raiz: Node3D, ings: Array, fechado: bool) -> void:
	var n_asinhas := ings.count("asinha")
	var cheio := fechado and n_asinhas >= ASINHAS_NO_BALDE
	var k := 0
	var extra_y := 0.2
	for ing in ings:
		var s := str(ing)
		var no: Node3D
		if s == "balde":
			no = modelo("balde_asinhas_cheio" if cheio else "balde_asinhas_vazio")
		elif s == "asinha":
			no = modelo("asinha_pronto")
			no.position = Vector3(0, 0.012 + k * 0.024, 0) * ESCALA
			no.rotation.y = k * 1.3
			no.visible = not cheio  # o balde cheio já vem com as asinhas
			k += 1
		else:
			no = LancheVisual._peca(s, Jogo.ramo, 0.1)
			no.position.y = extra_y * ESCALA
			extra_y += 0.012
		raiz.add_child(no)


static func _massa_pastel(raiz: Node3D, ings: Array) -> void:
	var y := 0.0
	for ing in ings:
		var s := str(ing)
		var no: Node3D
		if s == "massa_pastel":
			no = modelo("massa_pastel")
		elif s.begins_with("recheio_"):
			no = modelo(s)
			no.position = (LUGAR_RECHEIO + Vector3(0, y, 0)) * ESCALA
			y += 0.011
		else:
			no = LancheVisual._peca(s, Jogo.ramo, 0.08)
			no.position = (LUGAR_RECHEIO + Vector3(0, y, 0)) * ESCALA
			y += 0.008
		raiz.add_child(no)


## O ingrediente em tamanho de verdade (no ar, mirando): os do Duet pelos modelos dele.
static func peca(ing: String) -> Node3D:
	match ing:
		"salsicha":
			return modelo("salsicha_pronto")
		"asinha":
			return modelo("asinha_pronto")
	if ing.begins_with("recheio_"):
		return modelo(ing)
	return LancheVisual._peca(ing, Jogo.ramo, 0.0)


## Asinhas fritas na mão (porção) ou esperando na bancada.
static func porcao_asinhas(n: int, ponto: String) -> Node3D:
	var raiz := Node3D.new()
	for i in n:
		var a := modelo("asinha_" + ponto_do_modelo(ponto))
		a.position = Vector3((i % 2 - 0.5) * 0.06, (i / 2) * 0.022, (i % 3 - 1) * 0.02) * ESCALA
		a.rotation.y = i * 1.1
		raiz.add_child(a)
	return raiz
