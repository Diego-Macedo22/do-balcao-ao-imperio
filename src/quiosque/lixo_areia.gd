class_name LixoAreia
extends StaticBody3D
## Lixo largado na areia: copo, latinha, embalagem, coco... Areia não se varre nem se esfrega: cata com a mão (cabem alguns
## de uma vez) e joga na LixeiraPraia. Quem cuida de todos é a PraiaLimpa.

const GRUPO := "lixo_areia"
const PILHA := 5  # quantos cabem nas mãos
const TIPOS := ["lixo_copo", "lixo_latinha", "lixo_embalagem", "lixo_canudos", "lixo_coco", "lixo_sabugo", "lixo_espeto", "lixo_guardanapo"]
const LEVES := ["lixo_copo", "lixo_embalagem", "lixo_guardanapo"]  # o vento empurra
const TAMANHO := 1.7  # de verdade sumiria na areia: cresce como os outros objetos do mundo chibi

var loja: LojaQuiosque
var qual := "lixo_copo"
var dia := 0  # desde quando está aqui
var _visual: Node3D


func preparar(p_loja: LojaQuiosque, p_qual := "") -> void:
	loja = p_loja
	qual = p_qual if p_qual in TIPOS else TIPOS.pick_random()
	dia = Jogo.dia
	name = "LixoAreia"
	add_to_group(GRUPO)
	collision_layer = 2  # só a mira: ninguém tropeça
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.46, 0.3, 0.46)
	cs.shape = b
	cs.position.y = 0.13
	add_child(cs)
	_visual = ModelosPraia.peca(qual)
	_visual.scale = Vector3.ONE * TAMANHO
	_visual.rotation.y = randf() * TAU
	add_child(_visual)


func acao(j: Jogador) -> String:
	if j.segura("lixo_praia"):
		var n := na_mao(j.segurando).size()
		return Dados.t("acao_catar_mais", {"n": n, "total": PILHA}) if n < PILHA else "!" + Dados.t("acao_maos_cheias_lixo")
	if j.mao_vazia():
		return Dados.t("acao_catar_lixo")
	if str(j.segurando.get("tipo", "")) in ["vassoura", "esfregao", "spray"]:
		return "!" + Dados.t("acao_areia_com_a_mao")
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if is_queued_for_deletion():
		return
	if j.mao_vazia():
		j.segurar({"tipo": "lixo_praia", "qual": qual, "pilha": []})
	elif j.segura("lixo_praia") and na_mao(j.segurando).size() < PILHA:
		j.segurar({"tipo": "lixo_praia", "qual": qual, "pilha": na_mao(j.segurando)})
	else:
		return
	Visuais.tocar("pegar", -2.0, 0.95 + 0.07 * na_mao(j.segurando).size())
	Progressao.ganhar("catar_lixo")
	loja.areia.catou(self, j)


## Tudo que está nas mãos, o de cima primeiro.
static func na_mao(item: Dictionary) -> Array:
	return [] if str(item.get("tipo", "")) != "lixo_praia" else [str(item.get("qual", ""))] + (item.get("pilha", []) as Array)


## O punhado de lixo na mão do jogador (ou um só, voando).
static func visual_na_mao(quais: Array) -> Node3D:
	var raiz := Node3D.new()
	for k in quais.size():
		var v := ModelosPraia.peca(str(quais[k]))
		v.position = [Vector3(0, 0.05, 0), Vector3(0.09, 0.01, -0.04), Vector3(-0.09, 0.0, -0.03), Vector3(0.05, -0.02, 0.07), Vector3(-0.05, -0.03, 0.07)][k % 5]
		v.rotation = Vector3(0.4 * k, 1.3 * k, 0.5 * (k % 3))
		v.scale = Vector3.ONE * 1.15
		raiz.add_child(v)
	return raiz


## O que cada pedido deixa pra trás.
static func do_pedido(p: Pedido) -> String:
	if p == null:
		return TIPOS.pick_random()
	match p.receita:
		"agua_de_coco": return "lixo_coco"
		"milho_manteiga": return "lixo_sabugo"
		"camarao_brasa", "queijo_brasa": return "lixo_espeto"
	var receita := Bebidas.par_sem(p.receita) if Bebidas.receita_com_alcool(p.receita) else p.receita
	if PratosChef.estacao_da_receita(receita) == "bar_praia":
		return ["lixo_copo", "lixo_canudos", "lixo_copo", "lixo_latinha"].pick_random()
	return ["lixo_guardanapo", "lixo_embalagem", "lixo_espeto", "lixo_latinha"].pick_random()
