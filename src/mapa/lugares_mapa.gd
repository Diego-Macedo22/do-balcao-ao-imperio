class_name LugaresMapa
extends RefCounted
## Tudo que o mapa mostra e pra onde o guia sabe levar. Cada lugar é um dicionário:
##   ref    "tipo:id", o que se guarda no save (nunca a posição: ela muda com a unidade)
##   cat    a categoria do filtro (CATEGORIAS); icone, cor, peso (3 = aparece de longe, 1 = só de perto)
##   nome, sub (uma linha a mais)
##   pos    Vector3 no mundo: a PORTA, o portão ou a pessoa, onde se chega de verdade, não o meio do prédio
##   chegar a quantos metros conta como "chegou"
## O que é vivo (porta, pessoa, pacote, missão) é lido do próprio nó, na hora.

const CATEGORIAS := ["meus", "missoes", "entregas", "imoveis", "comida", "compras", "servicos", "lazer"]
const CORES := {"meus": Color("#E4572E"), "missoes": Color("#D93A7C"), "entregas": Color("#7B4BB7"), "imoveis": Color("#2E8B80"), "comida": Color("#E08A1E"),
	"compras": Color("#3D7FC4"), "servicos": Color("#C9443A"), "lazer": Color("#4F9A3C"), "ponto": Color("#1F9BB5")}
const ICONE_CAT := {"meus": "casa", "missoes": "missao", "entregas": "pacote", "imoveis": "vende", "comida": "restaurante", "compras": "shopping", "servicos": "farmacia", "lazer": "quadra"}
const FAIXAS := {"perto": Color("#3DAA5C"), "medio": Color("#E8A33A"), "longe": Color("#D9534F")}


static var _icones: Dictionary = {}  # guardados pelo mesmo motivo da textura da cidade


static func icone(id: String) -> Texture2D:
	if not _icones.has(id):
		_icones[id] = _abrir_icone(id)
	return _icones[id]


static func _abrir_icone(id: String) -> Texture2D:
	return load("res://assets/ui/mapa/icones/%s.svg" % id)


static func _novo(ref: String, cat: String, ic: String, nome: String, pos: Vector3, peso: int, chegar: float, sub := "") -> Dictionary:
	return {"ref": ref, "cat": cat, "icone": ic, "cor": CORES[cat], "nome": nome, "sub": sub, "pos": pos, "peso": peso, "chegar": chegar}


## Todos, na ordem de desenho (os mais importantes por último, em cima).
static func todos(loja: Loja) -> Array:
	var r := []
	for l: Dictionary in MapaCidade.dados()["lugares"]:
		var x := _ponto_fixo(l, loja)
		if not x.is_empty():
			r.append(x)
	for id: String in Imperio.terrenos():
		var x := _terreno(id, loja)
		if not x.is_empty():
			r.append(x)
	if loja.casas != null and loja.cidade != null:
		for id: String in loja.casas.portas:
			r.append(_casa(id, loja))
	if loja.mundo_vivo != null:
		for k: String in loja.mundo_vivo._coisas:
			var x := _missao(k, loja)
			if not x.is_empty():
				r.append(x)
	var el := entrega_local(loja)
	if el != null:
		for id: int in el._gente:
			r.append(_pacote(id, el))
	if Imperio.atual() != Imperio.MATRIZ:
		r.append(_matriz(loja))
	var mo := _moto(loja)
	if not mo.is_empty():
		r.append(mo)
	r.append(_loja(loja))
	return r


## O lugar de uma ref guardada. {} = não existe mais (missão acabou, pacote entregue).
static func achar(ref: String, loja: Loja) -> Dictionary:
	var tipo := ref.get_slice(":", 0)
	var id := ref.trim_prefix(tipo + ":")
	match tipo:
		"loja":
			return _loja(loja)
		"matriz":
			return _matriz(loja) if Imperio.atual() != Imperio.MATRIZ else _loja(loja)
		"moto":
			return _moto(loja)
		"poi":
			for l: Dictionary in MapaCidade.dados()["lugares"]:
				if l["id"] == id:
					return _ponto_fixo(l, loja)
		"terreno":
			return _terreno(id, loja) if Imperio.terrenos().has(id) else {}
		"casa":
			return _casa(id, loja) if loja.casas != null and loja.casas.portas.has(id) else {}
		"missao":
			return _missao(id, loja) if loja.mundo_vivo != null and loja.mundo_vivo._coisas.has(id) else {}
		"pacote":
			var el := entrega_local(loja)
			return _pacote(int(id), el) if el != null and el._gente.has(int(id)) else {}
		"ponto":
			return ponto(Vector2(float(id.get_slice(",", 0)), float(id.get_slice(",", 1))), loja)
	return {}


static func entrega_local(loja: Loja) -> EntregaLocal:
	return loja.get("entrega_local") as EntregaLocal  # só a loja dos Correios tem


## Um ponto marcado com o dedo, no chão livre mais perto.
static func ponto(q: Vector2, loja: Loja) -> Dictionary:
	q = RuasCidade.solto(q)
	var rua := RuasCidade.rua_em(q)
	return _novo("ponto:%.1f,%.1f" % [q.x, q.y], "lazer", "ponto", Dados.t("mapa_ponto"), MapaCidade.para_o_mundo(q, loja), 3, 7.0,
		MapaCidade.nome_da_rua(str(rua["rua"])) if float(rua["d"]) < 40.0 else "").merged({"cor": CORES["ponto"]}, true)


static func _loja(loja: Loja) -> Dictionary:
	var nome := Imperio.nome(Imperio.atual()) if Imperio.atual() != Imperio.MATRIZ else Dados.t("mapa_sua_loja")
	return _novo("loja:", "meus", "loja", nome, Vector3(0, 0.0, loja.retangulo_lote().end.y + 1.0), 3, 5.0, Dados.t("ramo_" + Jogo.ramo))


## Onde a moto ficou. {} em cima dela.
static func _moto(loja: Loja) -> Dictionary:
	if not is_instance_valid(loja.moto) or not is_instance_valid(loja.jogador) or loja.jogador.moto != null or loja.dia_zero != null:
		return {}
	return _novo("moto:", "meus", "moto", Dados.t("mapa_moto"), loja.moto.global_position, 2, 3.0).merged({"cor": Color("#1F6FB5")}, true)


## De uma filial, a primeira loja é mais um lugar da cidade.
static func _matriz(loja: Loja) -> Dictionary:
	var m: Array = MapaCidade.dados()["marcas"][Imperio.terreno_da_matriz()]
	return _novo("matriz:", "meus", "unidade", Imperio.nome(Imperio.MATRIZ), MapaCidade.para_o_mundo(Vector2(m[0], m[2]), loja, float(m[1])), 3, 8.0,
		Dados.t("imovel_sit_filial")).merged({"cor": AppRede.COR}, true)


static func _ponto_fixo(l: Dictionary, loja: Loja) -> Dictionary:
	var nome := Dados.t("mapa_l_" + str(l["nome"]))
	if str(l["nome"]) == "bigode":
		if loja.rival == null:
			return {}  # ainda não abriu
		nome = Dados.t("rival_nome")
	var e: Array = l["entrada"]
	return _novo("poi:" + str(l["id"]), str(l["cat"]), str(l["nome"]), nome, MapaCidade.para_o_mundo(Vector2(e[0], e[1]), loja), int(l["peso"]), 9.0,
		Dados.t("bairro_" + str(l["bairro"])))


## Terreno à venda, meu, em obra ou já uma unidade da rede.
static func _terreno(id: String, loja: Loja) -> Dictionary:
	if id == str(Imperio.unidade(Imperio.atual()).get("terreno", "")) or id == Imperio.terreno_da_matriz():
		return {}  # é onde se está
	var m: Array = MapaCidade.dados()["marcas"].get(id, [])
	if m.is_empty():
		return {}
	var giro := float(m[3])  # a frente do lote (+Z do marcador) é a calçada, a meio fundo do centro
	var frente := Vector2(sin(giro), cos(giro)) * (float(Imperio.terreno(id).get("fundo", 18.0)) / 2.0 + 1.5)
	var pos := MapaCidade.para_o_mundo(Vector2(m[0], m[2]) + frente, loja, float(m[1]))
	var situacao := Imperio.situacao(id)
	if situacao == "filial":
		return _novo("terreno:" + id, "meus", "unidade", Imperio.nome(id), pos, 3, 8.0, Dados.t("imovel_sit_filial")).merged({"cor": AppRede.COR}, true)
	return _novo("terreno:" + id, "imoveis", "vende", Imperio.nome_terreno(id), pos, 1 if situacao == "livre" else 2, 9.0,
		"R$ " + Dados.reais(float(Imperio.terreno(id)["preco"])) if situacao == "livre" else Dados.t("imovel_sit_" + situacao))


## A porta de verdade: o nó que o jogador toca pra entrar (CasasCidade.portas).
static func _casa(id: String, loja: Loja) -> Dictionary:
	var porta: Node3D = loja.casas.portas[id]
	var pos := porta.to_global(Vector3(0, 0, 0.9))
	if id == Casa.atual():
		return _novo("casa:" + id, "meus", "kitnet" if Casa.pino_na_porta() else "casa", Dados.t("casa_mapa") if Casa.estado()["conheceu"] else Casa.nome(id), pos, 3, 3.0,
			Dados.t("mapa_dona_lurdes") if Casa.pino_na_porta() else Casa.nome(id))
	var icone_ := {"apartamento": "predio", "kitnet": "predio"}.get(id, "casa") as String
	if Casa.tem(id):
		return _novo("casa:" + id, "meus", icone_, Casa.nome(id), pos, 2, 3.0, Dados.t("casa_placa_guardada"))
	return _novo("casa:" + id, "imoveis", icone_, Casa.nome(id), pos, 2, 4.0, Dados.t("mapa_a_venda", {"v": AppKit.dinheiro(float(Casa.moradia(id)["preco"]))}))


static func _missao(k: String, loja: Loja) -> Dictionary:
	var c: CoisaMissao = loja.mundo_vivo._coisas[k]
	if not is_instance_valid(c) or c.pino == null:
		return {}
	var sub := ""
	if c.papel == "oferta":
		sub = Dados.t("mv_obj_ajudar", {"nome": Missoes.nome_de(str(Missoes.def(c.id)["quem"]))})
	elif not Missoes.ativa(c.id).is_empty():
		sub = Missoes.objetivo(Missoes.ativa(c.id))
	return _novo("missao:" + k, "missoes", "missao", Missoes.titulo(c.id), c.global_position, 2, 4.0, sub).merged(
		{"pino": "pino_" + Missoes.icone(c.id), "cor": Missoes.cor(c.id)}, true)


static func _pacote(id: int, el: EntregaLocal) -> Dictionary:
	var p := Correio.pacote(id)
	return _novo("pacote:%d" % id, "entregas", "pacote", Dados.t("mapa_pacote", {"c": Correio.codigo(p)}), el._gente[id].global_position, 3, 3.5,
		str(el.endereco(p).get("nome", "")))


## Bairro e rua de um lugar, pra ficha e pra lista.
static func endereco(l: Dictionary, loja: Loja) -> String:
	var q := MapaCidade.para_o_mapa(l["pos"], loja)
	var b := MapaCidade.bairro_em(q)
	var rua := RuasCidade.rua_em(q)
	var nome := Dados.t("bairro_" + b)
	return "%s · %s" % [MapaCidade.nome_da_rua(str(rua["rua"])), nome] if float(rua["d"]) < 45.0 and str(rua["rua"]) != "" else nome
