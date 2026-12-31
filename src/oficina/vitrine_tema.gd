class_name VitrineTema
extends RefCounted
## A vitrine da semana: o palco (est_palco) mostra cinco produtos do setor que o dono escolheu e chama mais gente pra ele enquanto
## estiver em cartaz. Quem monta é o MiniPalco; aqui fica o que vale. Uma vitrine por unidade.

const DURA := {"perfeito": 4, "bom": 3, "torto": 2}  # dias em cartaz
const PUXA := {"perfeito": 1.45, "bom": 1.3, "torto": 1.12}
const SERVICO := "montar_vitrine"
const ESTACAO := "est_palco"


## A de agora: {setor, itens: [[produto, cor, lugar]], nota, ate (último dia)} ou {}.
static func atual() -> Dictionary:
	var v: Dictionary = (Servicos.estado()["vitrines"] as Dictionary).get(str(Imperio.atual()), {})
	if v.is_empty() or int(v["ate"]) < Jogo.dia or str(v["ramo"]) != Jogo.ramo or not Servicos.estacoes().has(ESTACAO):
		return {}
	return v


static func faltam() -> int:
	var v := atual()
	return int(v["ate"]) - Jogo.dia + 1 if not v.is_empty() else 0


static func puxa(setor: String) -> float:
	var v: Dictionary = (Servicos.estado()["vitrines"] as Dictionary).get(str(Imperio.atual()), {})
	if v.is_empty() or str(v["setor"]) != setor or atual().is_empty():  # roda por produto e por freguês: o barato primeiro
		return 1.0
	return float(PUXA[str(v["nota"])])


static func montar(setor: String, itens: Array, nota: String) -> void:
	(Servicos.estado()["vitrines"] as Dictionary)[str(Imperio.atual())] = {"ramo": Jogo.ramo, "setor": setor, "itens": itens, "nota": nota, "ate": Jogo.dia + int(DURA[nota]) - 1}


## Os setores que dá pra pôr na vitrine: o que está em alta primeiro.
static func setores() -> Array:
	var r: Array = (Mercadoria.estado()["setores"] as Array).filter(func(s): return not de_um_setor(s).is_empty())
	r.sort_custom(func(a, b): return a == EventosRamo.moda() and b != EventosRamo.moda())
	return r.slice(0, 5)


static func de_um_setor(s: String) -> Array:
	return Mercadoria.produtos().filter(func(p): return str(Mercadoria.produto(p).get("setor", "")) == s)


## Os produtos em cima do palco (no espaço do móvel).
static func desenho(v: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Vitrine"
	for i: Array in v["itens"]:
		var no := MiniPalco.produto(str(i[0]), int(i[1]), MiniPalco.tamanho_no(int(i[2])) * 1.35)
		no.position = MiniPalco.CENTRO + MiniPalco.LUGARES[int(i[2])]
		raiz.add_child(no)
	return raiz
