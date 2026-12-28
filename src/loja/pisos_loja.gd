class_name PisosLoja
extends RefCounted
## O chão da loja em quadradinhos de 0,5 m, cada um com o seu material. No save continua sendo layout["pisos_area"], uma lista de
## retângulos {r: [x, z, larg, fundo], piso}, só que sem um por cima do outro: ao pintar, vira grade e volta a ser o menor
## número de retângulos. Os materiais ficam em data/construcao.json → reforma.pisos ("m" = metros que a imagem cobre).

const CELULA := 0.5
const PASTA := "res://assets/texturas/pisos/piso_%s.png"
const GRUPOS := ["madeira", "ceramica", "comercial", "carpete", "tema"]

static var _materiais := {}


static func lista() -> Dictionary:
	return Dados.construcao.get("reforma", {}).get("pisos", {})


static func preco_m2(id: String) -> float:
	return float(lista().get(id, {}).get("m2", Dados.construcao.get("obra", {}).get("preco_piso_m2", 8)))


# --- Grade ------------------------------------------------------------------------------

static func celula(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELULA + 0.001), floori(p.z / CELULA + 0.001))


static func meio(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * CELULA


static func do_retangulo(r: Rect2) -> Array:
	var saida := []
	for x in range(floori(r.position.x / CELULA + 0.45), ceili(r.end.x / CELULA - 0.45)):
		for z in range(floori(r.position.y / CELULA + 0.45), ceili(r.end.y / CELULA - 0.45)):
			saida.append(Vector2i(x, z))
	return saida


## O que tem em cada quadradinho hoje: {Vector2i: id}. O que não está aqui é o piso da loja.
static func grade(loja: Loja) -> Dictionary:
	var g := {}
	for e: Dictionary in loja.layout.get("pisos_area", []):
		var a: Array = e["r"]
		for c in do_retangulo(Rect2(a[0], a[1], a[2], a[3])):
			g[c] = str(e["piso"])
	return g


static func cabe(loja: Loja, c: Vector2i) -> bool:
	var p := meio(c)
	return loja.retangulo_lote().has_point(p) or loja.no_patio(p)


## Põe `id` nos quadradinhos ("" tira e volta o piso da loja). Devolve quantos mudaram.
static func pintar(loja: Loja, celulas: Array, id: String) -> int:
	var g := grade(loja)
	var n := 0
	for c: Vector2i in celulas:
		if cabe(loja, c) and str(g.get(c, "")) != id:
			n += 1
			if id == "":
				g.erase(c)
			else:
				g[c] = id
	if n > 0:
		loja.layout["pisos_area"] = juntar(g, loja)
		loja._montar_pisos_area()
	return n


## Quantos quadradinhos vão mudar de verdade: é o que se paga.
static func mudam(loja: Loja, celulas: Array, id: String) -> int:
	var g := grade(loja)
	return celulas.filter(func(c): return cabe(loja, c) and str(g.get(c, "")) != id).size()


## A grade de volta em retângulos: anda pra direita o quanto der e desce enquanto a fileira for igual.
static func juntar(g: Dictionary, loja: Loja) -> Array:
	var falta := g.duplicate()
	var ordem := falta.keys()
	ordem.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	var lote := loja.retangulo_lote()
	var saida := []
	for c: Vector2i in ordem:
		if not falta.has(c):
			continue
		var id := str(falta[c])
		var no_lote := lote.has_point(meio(c))
		var serve := func(q: Vector2i) -> bool: return str(falta.get(q, "")) == id and lote.has_point(meio(q)) == no_lote
		var w := 1
		while serve.call(c + Vector2i(w, 0)):
			w += 1
		var h := 1
		while range(w).all(func(i): return serve.call(c + Vector2i(i, h))):
			h += 1
		for i in w:
			for j in h:
				falta.erase(c + Vector2i(i, j))
		var r := Rect2(Vector2(c) * CELULA, Vector2(w, h) * CELULA)
		saida.append({"r": [snappedf(r.position.x, 0.01), snappedf(r.position.y, 0.01), snappedf(r.size.x, 0.01), snappedf(r.size.y, 0.01)], "piso": id})
	return saida


## O cômodo em volta do quadradinho: espalha até parede, porta ou borda.
static func comodo(loja: Loja, de: Vector2i) -> Array:
	if not cabe(loja, de):
		return []
	var paredes := Paredes.trechos(loja, 0.0)
	var no_lote := loja.retangulo_lote().has_point(meio(de))
	var visto := {de: true}
	var fila := [de]
	while not fila.is_empty():
		var c: Vector2i = fila.pop_back()
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var q: Vector2i = c + d
			if not visto.has(q) and cabe(loja, q) and loja.retangulo_lote().has_point(meio(q)) == no_lote and not _tem_parede(paredes, meio(c), meio(q)):
				visto[q] = true
				fila.append(q)
	return visto.keys()


static func _tem_parede(paredes: Array, a: Vector2, b: Vector2) -> bool:
	var anda_em_x := absf(b.x - a.x) > 0.01
	for t: Dictionary in paredes:
		if t["em_x"] == anda_em_x:
			continue
		var l := float(t["linha"])
		var ao_longo := a.y if anda_em_x else a.x
		var de := minf(a.x, b.x) if anda_em_x else minf(a.y, b.y)
		var ate := maxf(a.x, b.x) if anda_em_x else maxf(a.y, b.y)
		if l > de - 0.01 and l <= ate + 0.01 and ao_longo > float(t["a"]) and ao_longo < float(t["b"]):
			return true
	return false


## A borda do piso novo encosta na parede de dentro que passa por ali (a da cozinha não cai na grade de 0,5 m).
static func aparar(loja: Loja, r: Rect2, paredes: Array) -> Rect2:
	var x0 := r.position.x
	var x1 := r.end.x
	var z0 := r.position.y
	var z1 := r.end.y
	for t: Dictionary in paredes:
		var l := float(t["linha"])
		if t["em_x"] and float(t["a"]) < x1 - 0.1 and float(t["b"]) > x0 + 0.1:
			z0 = l if absf(l - r.position.y) < CELULA / 2.0 else z0
			z1 = l if absf(l - r.end.y) < CELULA / 2.0 else z1
		elif not t["em_x"] and float(t["a"]) < z1 - 0.1 and float(t["b"]) > z0 + 0.1:
			x0 = l if absf(l - r.position.x) < CELULA / 2.0 else x0
			x1 = l if absf(l - r.end.x) < CELULA / 2.0 else x1
	var novo := Rect2(x0, z0, x1 - x0, z1 - z0)
	var lote := loja.retangulo_lote()
	return novo.intersection(lote) if lote.has_point(r.get_center()) else novo


# --- Desenho ------------------------------------------------------------------------------

## Piso desenhado por textura própria (os outros são os módulos da Marin)?
static func proprio(modulo: String) -> bool:
	return modulo.begins_with("piso_") and lista().get(modulo.trim_prefix("piso_"), {}).has("m")


static func amostra(id: String) -> Texture2D:
	return load(PASTA % id) if ResourceLoader.exists(PASTA % id) else null


static func material(id: String) -> StandardMaterial3D:
	if not _materiais.has(id):
		var d: Dictionary = lista().get(id, {})
		var m := StandardMaterial3D.new()
		m.resource_name = "piso_" + id
		m.albedo_texture = amostra(id)
		m.roughness = float(d.get("aspereza", 0.75))
		m.uv1_triplanar = true  # a estampa segue o mundo: um quadradinho emenda no outro
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / float(d.get("m", 1.0))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materiais[id] = m
	return _materiais[id]


static func desenho(modulo: String, t: Vector3) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(t.x, t.z)
	mi.mesh = p
	mi.position.y = t.y
	mi.material_override = material(modulo.trim_prefix("piso_"))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	return raiz
