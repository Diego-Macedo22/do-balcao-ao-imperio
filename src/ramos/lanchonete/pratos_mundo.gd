class_name PratosMundo
extends RefCounted
## Cozinhas do Mundo: monta os pratos de data/pratos_mundo.json. Uma peça da lista é {"m": modelo, "p": [x, y, z],
## "g": giro, "e": escala}; "loja:x" é utensílio, "x~" muda com o ponto do fogo (cru, pronto, queimado) e "@x" é o que o
## jogador desenhou no minijogo (o arroz espalhado, os cortes, o risco do molho), guardado em lanche["arte"].

const ESTACAO_PADRAO := "estacao_chef"


static func receita(id: String) -> Dictionary:
	return Dados.mundo.get("receitas", {}).get(id, {})


static func tem(id: String) -> bool:
	return Dados.mundo.get("receitas", {}).has(id)


static func cfg(id: String, passo: String) -> Dictionary:
	return receita(id).get("cfg", {}).get(passo, {})


static func cozinha(id: String) -> String:
	return str(Dados.ramo(Jogo.ramo).get("cardapio", {}).get(id, {}).get("cozinha", ""))


static func ingrediente(ing: String) -> Dictionary:
	return Dados.mundo.get("ingredientes", {}).get(ing, {})


static func peca(id: String, ponto := "") -> Node3D:
	if id.ends_with("~"):
		id = id.trim_suffix("~") + "_" + ("pronto" if ponto == "" else ponto)
	if id.begins_with("loja:"):
		return Visuais.modelo("loja", id.trim_prefix("loja:"), "lanchonete", Vector3(0.12, 0.05, 0.12), {"cor": Color("#8A7A6A")})
	if id.begins_with("liq:"):
		return Drinks.liquido(id)
	if id in Drinks.PLACEHOLDER:
		return Drinks.peca(id)
	return Visuais.modelo("produto", id, "lanchonete", Vector3(0.06, 0.03, 0.06), {"cor": Color("#D9B98A")})


static func modelo_do_ingrediente(id_receita: String, ing: String) -> Node3D:
	var troca: Dictionary = receita(id_receita).get("modelos", {})
	return peca(str(troca[ing])) if troca.has(ing) else PratosChef.modelo(ing)


static func louca(id: String) -> Node3D:
	var l := str(receita(id).get("louca", ""))
	if l in Drinks.PLACEHOLDER:
		return Drinks.peca(l)
	return Node3D.new() if l == "" else Visuais.modelo("produto", l, "lanchonete", Vector3(0.24, 0.02, 0.24), {"forma": "cilindro", "cor": Color("#F4F1EA")})


static func _ponto(lanche: Dictionary, k: int) -> String:
	var pontos: Array = lanche.get("pontos_carne", [])
	return "pronto" if pontos.is_empty() else Pratos.ponto_do_modelo(str(pontos[mini(k, pontos.size() - 1)]))


## Uma lista de peças vira um nó só.
static func montar(lista: Array, lanche: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	var frito := 0
	for item in lista:
		var d: Dictionary = item if item is Dictionary else {"m": item}
		var m := str(d["m"])
		var no: Node3D
		if m.begins_with("@"):
			no = desenhado(m.trim_prefix("@"), lanche)
		else:
			no = peca(m, _ponto(lanche, frito))
			if m.ends_with("~"):
				frito += 1
		if no == null:
			continue
		var caixa := Node3D.new()
		caixa.name = m.validate_node_name()
		caixa.add_child(no)
		var p: Array = d.get("p", [0, 0, 0])
		caixa.position = Vector3(p[0], p[1], p[2])
		caixa.rotation_degrees.y = float(d.get("g", 0.0))
		caixa.scale = Vector3.ONE * float(d.get("e", 1.0))
		raiz.add_child(caixa)
	return raiz


static func desenhado(id: String, lanche: Dictionary, relevo: Relevo = null) -> Node3D:
	var arte: Dictionary = lanche.get("arte", {})
	var rid := str(lanche.get("receita", ""))
	var r := receita(rid)
	match id:
		"prato":
			var v := PratosChef.visual(lanche)
			v.scale = Vector3.ONE / PratosChef.ESCALA
			return v
		"visual":
			return comida(lanche)
		"montado":
			return arranjo(lanche)
		"folha":
			var f := ArteComida.folha_nova()
			ArteComida.folha_por(f, arte.get("folha", _folha_cheia(bool(cfg(rid, "espalhar").get("meia", 0)))))
			f.position.y = 0.0105
			return f
		"disco":
			var c := cfg(rid, "espalhar")
			var crepe := str(c.get("estilo", "")) == "crepe"
			return ArteComida.disco(float(c.get("raio", 0.14)), ArteComida.disco_textura(arte.get("disco", _cheio(1.0)),
				ArteComida.cor_crepe if crepe else ArteComida.cor_goma))
		"macarico":
			var c := cfg(rid, "macarico")
			return ArteComida.disco(float(c["raio"]), ArteComida.disco_textura(arte.get("macarico", _manchado() if c.get("manchas", 0) else _cheio(1.1)), ArteComida.cor_calor.bind(c["cores"])), 0.25)
		"camadas":
			return _camadas(rid, arte)
		"pitadas":
			var raiz := Node3D.new()
			for passo in ["polvilhar", "ralar", "verde"]:
				var c := cfg(rid, passo)
				if c.is_empty() or not lanche.get("ingredientes", []).has(str(c.get("ing", "cheiro_verde"))):
					continue
				var grao := float(c.get("grao", 0.006))
				var pts: Array = arte.get("graos", {}).get(passo, [])
				if pts.is_empty():
					pts = PratosChef.espalhar(60, float(c.get("raio", 0.05)), float(c.get("y", 0.066)))
				if relevo != null:
					pts = relevo.pousar(pts)
				raiz.add_child(PratosChef.pitadas(pts, Color(str(c.get("cor", "#5E9A3A"))), grao))
			return raiz
		"risco":
			var c := cfg(rid, "regar")
			return ArteComida.cordao(arte.get("risco", MiniRegar.guia_padrao(float(c.get("raio", 0.05)))), Color(str(c.get("cor", "#E8A21D"))), float(c.get("y", 0.05)), relevo)
		"pecas":
			return ArteComida.pecas(r["rolo"], arte.get("pecas", ArteComida.larguras_iguais(int(cfg(rid, "fatiar")["pecas"]))))
		"peca":
			return ArteComida.rolo_deitado(r["rolo"], [0.03])
		"fatias":
			return _fatias(arte.get("pecas", ArteComida.larguras_iguais(int(cfg(rid, "fatiar")["pecas"]))))
		"nigiri":
			return montar([{"m": "arroz_sushi_bolinho", "g": 90}, {"m": "salmao_fatia", "p": [0, 0.022, 0], "g": 90}], lanche)
		"caldo", "caldo_barro":
			var barro := id == "caldo_barro"
			var c := PratosChef.caldo(rid, _boiando(rid, lanche.get("ingredientes", [])), 0.100 if barro else 0.0845, 0.8 if barro else 0.55)
			c.position.y = 0.072 if barro else 0.055
			return c
	return null


## O que boia na panela ou na tigela: só o que foi pro fogo (não o que se põe por cima no fim).
static func _boiando(rid: String, ings: Array) -> Array:
	var da_panela: Array = cfg(rid, "panela").get("ings", [])
	return ings.filter(func(i): return da_panela.has(i) and not str(i) in ["dende", "leite_coco", "especiarias"])


static func _cheio(q: float) -> Array:
	return range(ArteComida.DISCO_N * ArteComida.DISCO_N).map(func(k): return q + 0.15 * sin(k * 3.7) if ArteComida.celula(k, 1.0).length() < 0.97 else 0.0)


## Pastel de nata e mac & cheese: o forno deixa manchas escuras no meio do dourado.
static func _manchado() -> Array:
	return range(ArteComida.DISCO_N * ArteComida.DISCO_N).map(func(k):
		var p: Vector2 = ArteComida.celula(k, 1.0)
		if p.length() >= 0.97:
			return 0.0
		return 0.45 + 0.35 * p.length() + 0.85 * maxf(0.0, sin(p.x * 7.3 + 1.1) * cos(p.y * 6.1 - p.x * 3.0 + 0.4)))


static func _folha_cheia(meia: bool) -> Array:
	return range(ArteComida.FOLHA_NX * ArteComida.FOLHA_NZ).map(func(k): return 1.0 if not meia or ArteComida.centro_folha(k).x < 0.0 else 0.0)


static func _camadas(rid: String, arte: Dictionary) -> Node3D:
	var c := cfg(rid, "camadas")
	var raiz := Node3D.new()
	var y := float(c["y"])
	var desvios: Array = arte.get("camadas", c["camadas"].map(func(_m): return 0.0))
	for k in desvios.size():
		var v := peca(str(c["camadas"][k]))
		v.position = Vector3(float(desvios[k]), y, 0)
		raiz.add_child(v)
		y += float(c["altos"][k])
	return raiz


static func _fatias(larguras: Array) -> Node3D:
	var raiz := Node3D.new()
	var media: float = larguras.reduce(func(a, b): return a + b, 0.0) / maxf(larguras.size(), 1.0)
	for k in larguras.size():
		var v := peca("salmao_fatia")
		v.position = Vector3(-0.075 + 0.026 * k, 0.018, 0.0)
		v.rotation = Vector3(0, PI / 2.0 + 0.1, 0.5)  # escama de peixe: uma encostada na outra
		v.scale = Vector3(1.25, 1.9 * float(larguras[k]) / media, 1.25)
		raiz.add_child(v)
	return raiz


## O que o jogador pôs no prato à mão (MiniEmpratar), no lugar em que pôs.
static func arranjo(lanche: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	var rid := str(lanche.get("receita", ""))
	var lug: Dictionary = receita(rid).get("lugares", {})
	for ing in lanche.get("ingredientes", []):
		if lug.has(ing) and _posto(rid, ing, lanche):
			var a: Array = lanche.get("arranjo", {}).get(ing, [])
			raiz.add_child(no_lugar(rid, ing, Vector2(a[0], a[1]) if not a.is_empty() else lugar(rid, ing), _escaldou(lanche)))
	return raiz


## Bulgogi: já entrou no preparo pelo wok, mas só aparece na tigela depois de posto nela.
static func _posto(_rid: String, ing: String, lanche: Dictionary) -> bool:
	return not lanche.get("em_preparo", false) or lanche.get("arranjo", {}).has(ing)


## Phở: a carne vai crua pra tigela e o caldo fervendo cozinha.
static func _escaldou(lanche: Dictionary) -> bool:
	return not lanche.get("em_preparo", false) or lanche.get("arte", {}).get("escaldou", false)


static func lugar(rid: String, ing: String) -> Vector2:
	var l: Array = receita(rid).get("lugares", {}).get(ing, [0, 0])
	return Vector2(l[0], l[1])


static func altura(rid: String, ing: String) -> float:
	var l: Array = receita(rid).get("lugares", {}).get(ing, [])
	return float(l[2]) if l.size() > 2 else PratosChef.FUNDO_PRATO


static func giro(rid: String, ing: String) -> float:
	var l: Array = receita(rid).get("lugares", {}).get(ing, [])
	return deg_to_rad(float(l[3])) if l.size() > 3 else 0.0


## O ingrediente com o giro, a escala e as cópias dele (três tacos levam três porções), com a origem no lugar dado.
static func porcao(rid: String, ing: String, escaldou := false) -> Node3D:
	var raiz := Node3D.new()
	var r := receita(rid)
	var c: Array = r.get("copias", {}).get(ing, [])
	for k in 1 if c.is_empty() else 2:
		var v := peca(str(r["escalda"][ing])) if escaldou and r.get("escalda", {}).has(ing) else modelo_do_ingrediente(rid, ing)
		v.rotation.y = giro(rid, ing) + (deg_to_rad(float(c[2])) if k == 1 and c.size() > 2 else 0.0)
		v.scale *= float(r.get("escalas", {}).get(ing, 1.0))
		if k == 1:
			v.position = Vector3(c[0], 0, c[1])
		raiz.add_child(v)
	return raiz


static func no_lugar(rid: String, ing: String, onde: Vector2, escaldou := false) -> Node3D:
	var v := porcao(rid, ing, escaldou)
	v.position = Vector3(onde.x, altura(rid, ing), onde.y)
	return v


## Tudo que vai em cima da louça, no prato pronto.
static func comida(lanche: Dictionary) -> Node3D:
	var rid := str(lanche.get("receita", ""))
	var r := receita(rid)
	var visual: Array = r.get("visual", [])
	var tem_pitada := visual.any(func(d): return d is Dictionary and d["m"] == "@pitadas")
	var raiz := montar(visual.filter(func(d): return not (d is Dictionary and d["m"] == "@pitadas")), lanche)
	if not r.get("esconde", 0):
		raiz.add_child(arranjo(lanche))
	var tem_risco: bool = r.get("cfg", {}).has("regar") and not r.get("esconde", 0) and lanche.get("ingredientes", []).has(str(cfg(rid, "regar")["ing"]))
	if not tem_pitada and not tem_risco:
		return raiz
	var relevo := _relevo(rid, raiz, lanche)
	if tem_risco:
		raiz.add_child(desenhado("risco", lanche, relevo))
	if tem_pitada:
		raiz.add_child(desenhado("pitadas", lanche, relevo))
	return raiz


static var _relevos := {}


## O relevo do prato montado. Guarda os últimos: o mesmo prato é redesenhado na mão, na mesa e no balcão.
static func _relevo(rid: String, raiz: Node3D, lanche: Dictionary) -> Relevo:
	var chave := [rid, lanche.get("ingredientes", []), lanche.get("arranjo", {}), lanche.get("pontos_carne", []), lanche.get("arte", {}).get("camadas", [])].hash()
	if not _relevos.has(chave):
		if _relevos.size() > 40:
			_relevos.clear()
		var l := louca(rid)
		_relevos[chave] = Relevo.de([l, raiz])
		l.free()
	return _relevos[chave]


## O que o cliente leva à boca: garfo, colher ou a peça na mão.
static func garfada(lanche: Dictionary) -> Node3D:
	var m: Array = receita(str(lanche.get("receita", ""))).get("mao", ["@colher", "#E8C56A"])
	var id := str(m[0])
	if id == "@colher" or id == "@garfo":
		var raiz := PratosChef.talher()
		var v: Node3D
		if id == "@colher":
			v = PratosChef._disco(0.017, Color(str(m[1])))
			v.position.y = 0.009
		else:
			v = peca(str(m[1]))
			var c := Vitrine.caixa_de(v)
			v.scale *= 0.042 / maxf(maxf(c.size.x, c.size.z), 0.001)
			v.position.y = 0.006
		raiz.add_child(v)
		return raiz
	var raiz := Node3D.new()
	var v := desenhado(id.trim_prefix("@"), lanche) if id.begins_with("@") else peca(id)
	v.scale *= float(m[1])
	raiz.add_child(v)
	return raiz


## A receita em passos, com uma linha de história do prato (livro de receitas).
static func como_fazer(id: String) -> String:
	var linhas: Array = [Dados.t("sobre_" + id)]
	var passos: Array = receita(id)["passos"]
	for k in passos.size():
		linhas.append("%d. %s" % [k + 1, nome_do_passo(id, str(passos[k]))])
	return "\n".join(linhas)


static func nome_do_passo(id: String, passo: String) -> String:
	var c := "mini_%s_%s" % [passo, cfg(id, passo).get("txt", "")]
	return Dados.t(c if Dados.textos.has(c) else "mini_" + passo)
