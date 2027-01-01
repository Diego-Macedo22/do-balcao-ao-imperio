class_name Traje
extends RefCounted
## Veste um cliente de verdade com um conjunto do acervo ({lugar: {"id", "tom"}}): o corpo dele vira o corpo neutro (mesma ossada, mesma
## pele) pintado com as cores da roupa, as peças entram nos ossos e a peruca é um CabeloVivo. O rosto continua sendo o da pessoa.
## Serve pro palco do provador, pro cliente que sai andando com o traje e pros participantes dos campeonatos.

const NEUTRO := {true: "funcionario_atendente", false: "funcionario_atendente_m"}
const PINTADAS := ["camisa", "calca", "sapato"]
## O que a pessoa veste quando ainda não escolheu nada: roupa de provador.
const BASICO := {"camisa": "#E9E4DA", "calca": "#7C8594", "sapato": "#F4F1EA"}
## Quem não veste o acervo: os modelos menores e quem tem óculos, tapa-olho ou quepe modelado no próprio rosto.
const PEQUENOS := ["2", "7", "8", "10", "11", "12", "13", "16", "17", "20", "21", "24", "25", "28", "29"]

static var _corpos := {}


static func serve(modelo: String) -> bool:
	return not PEQUENOS.has(modelo.trim_prefix("cliente_normal_").trim_suffix("_sentado"))


static func adultos() -> Array:
	var r := ["cliente_normal"]
	for k in range(2, 31):
		var id := "cliente_normal_%d" % k
		if serve(id) and Visuais.existe("personagem", id):
			r.append(id)
	return r


## [malha, pele, material] do corpo neutro.
static func _neutro(fem: bool) -> Array:
	if not _corpos.has(fem):
		var no := Visuais.modelo("personagem", NEUTRO[fem], "", Vector3(0.5, 1.4, 0.5))
		var mi := no.find_child("body-mesh", true, false) as MeshInstance3D
		var crua: Mesh = mi.get_meta("malha_crua", mi.mesh)
		_corpos[fem] = [crua, mi.skin, crua.surface_get_material(0)]
		no.free()
	return _corpos[fem]


## As cores que o conjunto pinta no corpo. A última peça da lista ganha (o vestido cobre a calça).
static func pintura(look: Dictionary, pele: String) -> Dictionary:
	var r := BASICO.duplicate()
	r["pele"] = pele
	for lugar in ["pernas", "tronco", "pes"]:
		if not look.has(lugar):
			continue
		var d := Estilo.peca(str(look[lugar]["id"]))
		var cores := Estilo.cores(look[lugar])
		for parte: String in d.get("pinta", {}):
			var k: Variant = d["pinta"][parte]
			if parte == "calca" and lugar == "tronco" and look.has("pernas"):
				continue
			r[parte] = pele if str(k) == "pele" else cores[int(k)] if k is float or k is int else str(k)
	return r


static func vestir(corpo: Node3D, look: Dictionary, perto := false) -> void:
	var sks := corpo.find_children("*", "Skeleton3D", true, false)
	var mi := corpo.find_child("body-mesh", true, false) as MeshInstance3D
	if sks.is_empty() or mi == null:
		return
	var sk := sks[0] as Skeleton3D
	if not corpo.has_meta("traje_pele"):
		var c := Penteado.cores_de(corpo)
		corpo.set_meta("traje_pele", "#" + (c[1] as Color if c.size() > 1 else Color("#D9986C")).to_html(false))
		corpo.set_meta("traje_cabelo", "#" + (c[0] as Color if c.size() > 0 else Color("#5B3A29")).to_html(false))
		corpo.set_meta("traje_vivo", CabeloVivo.do_corpo(corpo))
		var cab := corpo.find_child("head-mesh", true, false) as MeshInstance3D
		if cab != null:
			corpo.set_meta("traje_cabeca", Cara.malha_normal(cab))
		for n: Node in corpo.find_children("*", "MeshInstance3D", true, false):  # bolsa, boné e tudo que veio com ele fica no cabide
			if not n.name in ["body-mesh", "head-mesh"] and n.name != "Fios" and not str(n.name).begins_with("Mechas") and not str(n.name).begins_with("Preso"):
				(n as MeshInstance3D).visible = false
	_corpo(corpo, mi, look)
	for osso in sk.get_children():
		for n in osso.get_children():
			if str(n.name).begins_with("Traje_"):
				osso.remove_child(n)
				n.queue_free()
	var base := Avental._ate(sk, corpo)
	var todas := look.duplicate()
	if not look.has("tronco"):
		todas["tronco"] = {}  # a camiseta do provador
	for lugar: String in todas:
		if lugar == "cabelo" and str(Estilo.peca(str(todas[lugar].get("id", ""))).get("feitio", "")) != "espetos":
			continue
		var d := Estilo.peca(str(todas[lugar].get("id", "")))
		var ms: Dictionary = TrajePecas.malhas(str(d["feitio"]), Estilo.cores(todas[lugar]), d.get("p", {})) if not d.is_empty() else {}
		if d.is_empty() and lugar == "tronco":
			ms = TrajePecas.malhas("camisa", [BASICO["camisa"]])
		for osso: String in ms:
			var b := sk.find_bone(osso)
			if b < 0:
				continue
			var no := malha(ms[osso])
			no.name = "Traje_%s_%s" % [lugar, osso.replace("-", "_")]
			Acessorios.encaixe(sk, osso).add_child(no)
			no.transform = (base * sk.get_bone_global_rest(b)).affine_inverse()
	cabelo(corpo, look.get("cabelo", {}), perto)


static func malha(m: Mesh) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = m
	no.add_to_group(Roupa.GRUPO)
	no.material_override = Roupa.material(null) if Roupa.ligada() else null
	return no


static func _corpo(corpo: Node3D, mi: MeshInstance3D, look: Dictionary) -> void:
	var fem: bool = corpo.get_meta("traje_fem", true)
	var n := _neutro(fem)
	mi.mesh = n[0]
	mi.skin = n[1]
	mi.material_override = null
	mi.set_surface_override_material(0, Aparencia._material(NEUTRO[fem], "body", pintura(look, str(corpo.get_meta("traje_pele"))), n[2]))
	mi.set_meta("malha_crua", n[0])
	mi.add_to_group(Roupa.GRUPO)
	Roupa.vestir(corpo)


static func cabelo(corpo: Node3D, peca: Dictionary, perto := false) -> void:
	var cab := corpo.find_child("head-mesh", true, false) as MeshInstance3D
	var fios := corpo.find_child("Fios", true, false) as MeshInstance3D
	if cab == null or not corpo.has_meta("traje_cabeca"):
		return
	var d := Estilo.peca(str(peca.get("id", "")))
	if d.is_empty():
		var vivo: Variant = corpo.get_meta("traje_vivo") if corpo.has_meta("traje_vivo") else null
		if vivo != null:
			(vivo as CabeloVivo).vestir(corpo, perto)
		elif fios != null and fios.visible:
			fios.visible = false
			Cara.trocar_cabeca(cab, corpo.get_meta("traje_cabeca"))
		return
	CabeloVivo.de_estilo(str(d["p"]["estilo"]), Color(str(Estilo.cores(peca)[0])), Color(str(corpo.get_meta("traje_pele")))).vestir(corpo, perto)
	fios = corpo.find_child("Fios", true, false) as MeshInstance3D
	if fios != null:
		fios.visible = true


## A peça sozinha, pra foto do acervo.
static func solta(id: String, tom := 0) -> Node3D:
	var r := Node3D.new()
	var d := Estilo.peca(id)
	if d.is_empty():
		return r
	var cores := Estilo.cores({"id": id, "tom": tom})
	if str(d["lugar"]) == "cabelo":
		var c := Visuais.modelo("personagem", NEUTRO[true], "", Vector3(0.5, 1.4, 0.5))
		CabeloVivo.de_estilo(str(d["p"]["estilo"]), Color(str(cores[0])), Color("#E8D9C6")).vestir(c)
		var fios := c.find_child("Fios", true, false) as MeshInstance3D
		if fios != null:
			var copia := MeshInstance3D.new()
			copia.mesh = fios.mesh
			copia.transform = Transform3D(Basis.from_scale(Vector3.ONE), Vector3.ZERO)
			for f in fios.get_children():
				if f is MeshInstance3D:
					copia.add_child(f.duplicate())
			r.add_child(copia)
			r.set_meta("vivo", CabeloVivo.do_corpo(c))  # a malha é dele
		c.free()
		return r
	var ms := TrajePecas.malhas(str(d["feitio"]), cores, d.get("p", {}))
	for osso: String in ms:
		r.add_child(malha(ms[osso]))
	return r
