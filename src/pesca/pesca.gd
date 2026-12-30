class_name Pesca
extends RefCounted
## Pescar em vez de comprar: varas, iscas, quem morde, a caixa de gelo e a limpeza que vira estoque da cozinha.
## Números em data/pesca.json; estado em Jogo.extra("pesca"). O gesto é o MiniPesca; a tela, TelaPesca.

const ORDEM_LOCAIS := ["beira", "trapiche", "costao"]


static func cfg(secao: String) -> Dictionary:
	return Dados.pesca.get(secao, {})


static func estado() -> Dictionary:
	var e: Dictionary = Jogo.extra("pesca")
	if not e.has("varas"):
		e.merge({"varas": {"bambu": 999}, "vara": "bambu", "iscas": {"massinha": 5}, "isca": "massinha", "gelo": [], "recordes": {}, "total": 0, "fresco": {}})
	return e


# --- Vara e isca ---------------------------------------------------------------------------------------------

static func vara() -> Dictionary:
	return cfg("varas")[str(estado()["vara"])]


static func uso(id: String) -> int:
	return int((estado()["varas"] as Dictionary).get(id, 0))


static func motivo_vara(id: String) -> String:
	var v: Dictionary = cfg("varas")[id]
	if Progressao.nivel_rede() < int(v["nivel"]):
		return Dados.t("pesca_nivel", {"n": int(v["nivel"])})
	return "" if Jogo.dinheiro >= float(v["preco"]) else Dados.t("pesca_sem_dinheiro")


static func comprar_vara(id: String) -> bool:
	if (estado()["varas"] as Dictionary).has(id) or motivo_vara(id) != "" or not Jogo.gastar(float(cfg("varas")[id]["preco"]), "compras"):
		return false
	estado()["varas"][id] = int(cfg("varas")[id]["dura"])
	estado()["vara"] = id
	return true


static func preco_conserto(id: String) -> float:
	return snappedf(float(cfg("varas")[id]["preco"]) * float(Dados.pesca["conserto"]) * (1.0 - float(uso(id)) / float(cfg("varas")[id]["dura"])), 1.0)


static func consertar(id: String) -> bool:
	if preco_conserto(id) <= 0.0 or not Jogo.gastar(preco_conserto(id), "compras"):
		return false
	estado()["varas"][id] = int(cfg("varas")[id]["dura"])
	return true


static func comprar_isca(id: String) -> bool:
	var i: Dictionary = cfg("iscas")[id]
	if Progressao.nivel_rede() < int(i["nivel"]) or not Jogo.gastar(float(i["preco"]), "compras"):
		return false
	estado()["iscas"][id] = iscas(id) + int(i["un"])
	estado()["isca"] = id
	return true


static func iscas(id := "") -> int:
	return int((estado()["iscas"] as Dictionary).get(str(estado()["isca"]) if id == "" else id, 0))


## Por que não dá pra pescar aqui agora ("" = dá).
static func motivo(local: String) -> String:
	if Progressao.nivel_rede() < int(cfg("locais")[local]["nivel"]):
		return Dados.t("pesca_nivel", {"n": int(cfg("locais")[local]["nivel"])})
	if uso(str(estado()["vara"])) <= 0:
		return Dados.t("pesca_vara_quebrada")
	if iscas() <= 0:
		return Dados.t("pesca_sem_isca")
	return Dados.t("pesca_gelo_cheio") if gelo().size() >= capacidade() else ""


static func gastar_isca() -> void:
	estado()["iscas"][str(estado()["isca"])] = maxi(iscas() - 1, 0)


static func desgastar(n := 1) -> void:
	var id := str(estado()["vara"])
	if int(cfg("varas")[id]["dura"]) < 900:  # a de bambu qualquer um refaz
		estado()["varas"][id] = maxi(uso(id) - n, 0)


# --- Quem morde ------------------------------------------------------------------------------------------------

## O peso de cada espécie neste ponto, com este arremesso (m): lugar, fundura, isca e o faro da vara.
static func chances(local: String, metros: float) -> Dictionary:
	var r := {}
	var gosta: Array = cfg("iscas")[str(estado()["isca"])]["atrai"]
	var faro := float(vara()["faro"])
	for id: String in cfg("especies"):
		var e: Dictionary = cfg("especies")[id]
		if not (e["locais"] as Array).has(local) or metros < float(e["fundo"]):
			continue
		var p := float(e["peso"])
		r[id] = p * (3.0 if gosta.has(id) else 0.45) * (1.0 + faro * 3.0 * (1.0 - minf(p, 10.0) / 10.0))
	return r


static func sortear(local: String, metros: float, rng: RandomNumberGenerator) -> Dictionary:
	var c := chances(local, metros)
	if c.is_empty():
		return {}
	var x := rng.randf() * float(c.values().reduce(func(a, b): return a + b, 0.0))
	var qual: String = c.keys()[-1]
	for id: String in c:
		x -= float(c[id])
		if x <= 0.0:
			qual = id
			break
	var kg: Array = cfg("especies")[qual]["kg"]
	# peixe grande é raro; vara com faro puxa um pouco pra cima
	var t := pow(rng.randf(), 2.2 - float(vara()["faro"]))
	return {"e": qual, "kg": snappedf(lerpf(kg[0], kg[1], t), 0.01)}


# --- Caixa de gelo -----------------------------------------------------------------------------------------------

static func _quiosques() -> Array:
	return Imperio.unidades().keys().filter(func(u): return Imperio.eh_praia(str(Imperio.unidade(u).get("terreno", u))))


static func capacidade() -> int:
	var caixas := 0
	for p: Dictionary in Jogo.layout.get("pecas", []):
		caixas += int(str(p.get("id", "")) == "caixa_gelo_praia")
	for u in _quiosques():
		if str(u) != Imperio.atual():
			for p: Dictionary in (Imperio.campo(u, "layout") as Dictionary).get("pecas", []):
				caixas += int(str(p.get("id", "")) == "caixa_gelo_praia")
	return int(cfg("gelo")["base"]) + int(cfg("gelo")["por_caixa"]) * caixas


## Os peixes guardados. Passou do prazo no gelo, sai (e avisa uma vez).
static func gelo() -> Array:
	var todos: Array = estado()["gelo"]
	var bons := todos.filter(func(p): return Jogo.dia - int(p["dia"]) <= int(cfg("gelo")["dias"]))
	if bons.size() < todos.size():
		Eventos.avisar(Dados.t("pesca_estragou", {"n": todos.size() - bons.size()}), "ruim")
		estado()["gelo"] = bons
	return estado()["gelo"]


## Devolve true se é recorde da espécie.
static func guardar(peixe: Dictionary) -> bool:
	var e := estado()
	(e["gelo"] as Array).append({"e": peixe["e"], "kg": peixe["kg"], "dia": Jogo.dia})
	e["total"] = int(e["total"]) + 1
	Progressao.ganhar("pescar")
	Jogo.contar("peixes_pescados")
	var recorde := float(peixe["kg"]) > float((e["recordes"] as Dictionary).get(peixe["e"], 0.0))
	if recorde:
		e["recordes"][peixe["e"]] = peixe["kg"]
	return recorde


static func valor(peixe: Dictionary) -> float:
	return snappedf(float(peixe["kg"]) * float(cfg("especies")[peixe["e"]]["valor"]), 0.5)


static func vender(i: int) -> float:
	var g := gelo()
	if i < 0 or i >= g.size():
		return 0.0
	var v := valor(g[i])
	g.remove_at(i)
	Jogo.receber(v)
	return v


## Quantas porções o peixe rende e do quê.
static func rende(peixe: Dictionary, nota := "perfeito") -> Array:
	var ing := str(cfg("especies")[peixe["e"]]["usa"])
	var mult: float = {"perfeito": 1.0, "bom": 0.8, "torto": 0.55}[nota]
	return [ing, maxi(1, roundi(float(peixe["kg"]) * float(Dados.pesca["porcoes_por_kg"][ing]) * mult))]


## Limpou: sai do gelo e vira porção na estação (fresco: rende gorjeta até acabar).
static func limpar(i: int, nota: String) -> Array:
	var g := gelo()
	if i < 0 or i >= g.size():
		return []
	var r := rende(g[i], nota)
	g.remove_at(i)
	Jogo.estoque_estacao[r[0]] = int(Jogo.estoque_estacao.get(r[0], 0)) + int(r[1])
	estado()["fresco"][r[0]] = int((estado()["fresco"] as Dictionary).get(r[0], 0)) + int(r[1])
	if not Jogo.liberados.has(r[0]):
		Jogo.liberados.append(r[0])
	Progressao.ganhar("limpar_peixe")
	Eventos.estoque_mudou.emit()
	return r


## O prato usou peixe pescado hoje? Gasta uma porção fresca de cada e diz o multiplicador da gorjeta.
static func gorjeta_do_prato(ings: Array) -> float:
	var f: Dictionary = Jogo.extras.get("pesca", {}).get("fresco", {})
	var tem := false
	for ing: String in ings:
		if int(f.get(ing, 0)) > 0:
			f[ing] = int(f[ing]) - 1
			tem = true
	return float(Dados.pesca["gorjeta_fresco"]) if tem else 1.0


# --- Desenho ---------------------------------------------------------------------------------------------------------

static func cor_da(modelo_id: String) -> Color:
	return Color(str((cfg("especies").get(modelo_id.trim_prefix("peixe_"), {}) as Dictionary).get("cor", "#9DB4BD")))


## O peixe com 0,30 m de ponta a ponta (cabeça em -X).
static func modelo(especie: String) -> Node3D:
	if Visuais.existe("produto", "peixe_" + especie, "pesca"):
		return Visuais.modelo("produto", "peixe_" + especie, "pesca", Vector3(0.3, 0.09, 0.05), {"cru": true})
	var cor := cor_da(especie)
	var raiz := Node3D.new()
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 16
	s.rings = 10
	for a: Array in [[Vector3(0.24, 0.085, 0.05), Vector3(-0.025, 0.045, 0), cor], [Vector3(0.21, 0.055, 0.046), Vector3(-0.03, 0.034, 0), cor.lightened(0.55)], [Vector3(0.012, 0.014, 0.054), Vector3(-0.115, 0.053, 0), Color("#1E2226")]]:
		var mi := Drinks._parte(s, a[2], a[1], 0.35)
		mi.scale = a[0]
		raiz.add_child(mi)
	for a: Array in [[Vector3(0.07, 0.09, 0.008), Vector3(0.115, 0.045, 0), PI / 2.0], [Vector3(0.09, 0.03, 0.006), Vector3(-0.01, 0.095, 0), 0.0]]:
		var p := PrismMesh.new()
		p.size = a[0]
		var mi := Drinks._parte(p, cor.darkened(0.25), a[1], 0.5)
		mi.rotation.z = a[2]
		raiz.add_child(mi)
	return raiz


## A vara em pé, cabo na origem, pintada na cor da versão.
static func modelo_vara(id: String) -> Node3D:
	var v: Dictionary = cfg("varas")[id]
	if Visuais.existe("produto", str(v["modelo"]), "pesca"):
		var m := Visuais.modelo("produto", str(v["modelo"]), "pesca", Vector3(0.1, 1.5, 0.1), {"cru": true})
		var tinta := m.find_child("cor", true, false) as MeshInstance3D
		if tinta != null:
			tinta.material_override = Visuais.material(Color(str(v["cor"])))
		return m
	var raiz := Node3D.new()
	var alto := 1.3 + 0.5 * inverse_lerp(14.0, 60.0, float(v["alcance"]))
	raiz.add_child(Drinks._parte(Drinks._cil(0.014, 0.004, alto, 8), Color(str(v["cor"])), Vector3(0, alto / 2.0, 0)))
	raiz.add_child(Drinks._parte(Drinks._cil(0.019, 0.017, 0.24, 10), Color("#3A2A22"), Vector3(0, 0.12, 0)))
	if str(v["modelo"]) != "vara_bambu":
		var r := Drinks._parte(Drinks._cil(0.03, 0.03, 0.03, 12), Color("#C9D2D8"), Vector3(0.03, 0.28, 0), 0.25)
		r.rotation.x = PI / 2.0
		raiz.add_child(r)
	var ponta := Node3D.new()
	ponta.name = "ponta"
	ponta.position.y = alto
	raiz.add_child(ponta)
	return raiz
