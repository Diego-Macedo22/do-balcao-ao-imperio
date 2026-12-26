class_name MontagemOficina
extends RefCounted
## Os conjuntos das bancadas (computador, console, celular, skate, boneco...): data/servicos/pecas_<ramo>.json diz a base e onde
## cada peça encaixa nela, na ordem de montar.

static var _conj: Dictionary = {}


static func conjuntos() -> Dictionary:
	if _conj.is_empty():
		for a in DirAccess.get_files_at("res://data/servicos"):
			if a.begins_with("pecas_") and a.ends_with(".json"):
				var j: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/servicos/" + a))
				if j is Dictionary:
					for k: String in j:
						if j[k] is Dictionary and j[k].has("pecas"):
							_conj[k] = j[k]
	return _conj


static func conjunto(id: String) -> Dictionary:
	return conjuntos().get(id, {"base": id, "pecas": []})


static func nome(d: Dictionary) -> String:
	return Dados.t("peca_" + str(d.get("nome", d["id"])))


static func peca(d: Dictionary, cores: Array = []) -> Node3D:
	var c: Array = d.get("cores", cores if not cores.is_empty() else ["#E8E2D6", "#3A3D45"])
	return Forma.peca(str(d.get("modelo", d["id"])), Color(str(c[0])), Color(str(c[1])))


static func base(id: String, cores: Array = []) -> Node3D:
	var c := conjunto(id)
	var r := Node3D.new()
	if str(c.get("base", "")) != "":
		var b := peca({"id": c["base"], "cores": c["cores"]} if c.has("cores") else {"id": c["base"]}, cores)
		b.rotation.y = deg_to_rad(float(c.get("giro", 0.0)))
		r.add_child(b)
	return r


static func lugar(d: Dictionary) -> Transform3D:
	var p: Array = d.get("pos", [0, 0, 0])
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(d.get("giro", 0.0)))), Vector3(p[0], p[1], p[2]))


## O aparelho montado: com todas as peças (inteiro) ou sem a tampa. cfg: conjunto, cores, sem ([ids de fora]).
static func montar(cfg: Dictionary, inteiro := true) -> Node3D:
	if not cfg.has("conjunto"):
		var m := Forma.peca(str(cfg["base"]))
		var c: Array = cfg.get("cores", [])
		if c.size() >= 2:
			Forma.tingir(m, Color(str(c[0])), Color(str(c[1])))
		return Forma.ajustar(m, float(cfg.get("largura", 0.36)))
	var id := str(cfg["conjunto"])
	var r := base(id, cfg.get("cores", []))
	for d: Dictionary in conjunto(id)["pecas"]:
		if (cfg.get("sem", []) as Array).has(d["id"]) or (not inteiro and bool(d.get("tampa", str(d["id"]).ends_with("tampa")))):
			continue
		var p := peca(d, cfg.get("cores", []))
		p.transform = lugar(d)
		p.name = str(d["id"])
		r.add_child(p)
	return r
