class_name Identidade
extends RefCounted
## A cara de cada negócio: nome, emblema, letreiro, fachada, toldo, luz. O padrão vem do ramo (data/identidade.json) e o que o
## jogador mudou fica em unidade.identidade. Quem desenha é a Fachada; quem edita é o PainelIdentidade.


static func padrao(ramo: String) -> Dictionary:
	var p: Dictionary = Dados.identidade.get("padrao", {})
	return (p.get(ramo, p.get("lanchonete", {})) as Dictionary).duplicate(true)


## Tudo preenchido: o padrão do ramo com o que a unidade mudou por cima.
static func da_unidade(id: String) -> Dictionary:
	var r := padrao(Imperio.ramo_de(id))
	r.merge(Imperio.unidade(id).get("identidade", {}), true)
	return r


static func atual() -> Dictionary:
	return da_unidade(Imperio.atual())


static func guardar(id: String, ident: Dictionary) -> void:
	var fabrica := padrao(Imperio.ramo_de(id))
	var muda := {}
	for k: String in ident:
		if k != "nomes" and str(ident[k]) != str(fabrica.get(k)):
			muda[k] = ident[k]
	Imperio.unidade(id)["identidade"] = muda


static func opcoes(campo: String) -> Array:
	return Dados.identidade.get(campo, [])


## Ícones que existem de verdade (o ramo que ainda não chegou não aparece).
static func icones() -> Array:
	return opcoes("icones").filter(func(i): return ResourceLoader.exists("res://assets/ui/icones/%s.png" % i))


static func sortear(ramo: String, rng: RandomNumberGenerator = null) -> Dictionary:
	var g := rng if rng != null else RandomNumberGenerator.new()
	var um := func(l: Array): return l[g.randi() % l.size()]
	var r := padrao(ramo)
	var cores := opcoes("cores")
	r["parede"] = [um.call(opcoes("paredes")), um.call(cores)]
	var c1 := str(um.call(cores))
	r["toldo"] = [um.call(opcoes("toldos").slice(0, 3)), c1, um.call(["#FFFFFF", "#FFF6E6", "#FFC93C"])]
	r["letreiro"] = um.call(opcoes("letreiros"))
	r["placa"] = um.call(cores)
	r["letra"] = "#FFFFFF" if Color(str(r["placa"])).get_luminance() < 0.45 else "#2A2230"
	r["marca"] = [um.call(opcoes("formas")), r["marca"][1]]
	r["luz"] = um.call(opcoes("luzes"))
	r["enfeite"] = um.call(opcoes("enfeites"))
	return r
