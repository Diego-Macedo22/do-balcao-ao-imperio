class_name MiniConferir
extends MiniOficina
## Conferir o que veio. cena "tabuleiro": conta as peças na mesa e diz qual falta. cena "caixa_jogo": olha a capa, o disco e o
## manual e diz se está completo, sem manual ou com a caixa trocada.
## cfg: cena, resposta (a certa; se não vier, sorteia). Devolve em cfg["veredito"].

const TIPOS := [["peao", 4], ["dado", 2], ["carta", 5], ["ficha", 6]]
const CAIXA := ["completo", "sem_manual", "trocada"]

var _resp: Array = []
var _vistos := {}
var _nos: Array = []


func _jogo() -> bool:
	return str(cfg.get("cena", "tabuleiro")) == "caixa_jogo"


func comecar() -> void:
	if _jogo():
		_resp = CAIXA
		cfg["resposta"] = cfg.get("resposta", _resp.pick_random())
		_caixa_jogo()
	else:
		_resp = TIPOS.map(func(t): return t[0]) + ["completo"]
		cfg["resposta"] = cfg.get("resposta", _resp.pick_random())
		_tabuleiro()


func _tabuleiro() -> void:
	add_child(Forma.caixa(Vector3(0.56, 0.006, 0.40), Color("#E9D3A8"), centro() + Vector3(0, -0.002, 0)))
	var lugares: Array = []
	for x in 7:
		for z in 4:
			lugares.append(Vector3((x - 3) * 0.078 + _rng.randf_range(-0.01, 0.01), 0.003, (z - 1.5) * 0.092 + _rng.randf_range(-0.01, 0.01)))
	lugares.shuffle()
	var cores_p := ["#D9382E", "#2F6FD6", "#F2B33D", "#1F7A4D"]
	for t: Array in TIPOS:
		for k in int(t[1]) - (1 if cfg["resposta"] == t[0] else 0):
			var no := _peca_tab(str(t[0]), Color(cores_p[k % 4]))
			no.position = centro() + lugares.pop_back()
			no.rotation.y = _rng.randf() * TAU
			add_child(no)
			_nos.append({"no": no, "t": t[0], "visto": false})


func _peca_tab(t: String, cor: Color) -> Node3D:
	if ResourceLoader.exists("res://assets/modelos/oficina/tab_%s.glb" % t):
		return Forma.ajustar(Forma.peca("tab_" + t, cor, Color("#FFF8EE")), {"peao": 0.032, "dado": 0.032, "carta": 0.062, "ficha": 0.036}[t])
	var r := Node3D.new()
	match t:
		"peao":
			r.add_child(Forma.cilindro(0.016, 0.03, cor, Vector3(0, 0.015, 0), 0.5, 0.007))
			r.add_child(Forma.esfera(0.011, cor, Vector3(0, 0.036, 0), 0.5))
		"dado": r.add_child(Forma.caixa(Vector3.ONE * 0.026, Color("#FFF8EE"), Vector3(0, 0.013, 0), 0.6))
		"carta":
			r.add_child(Forma.caixa(Vector3(0.045, 0.002, 0.064), Color("#FFF8EE"), Vector3(0, 0.001, 0)))
			r.add_child(Forma.caixa(Vector3(0.035, 0.0026, 0.052), cor, Vector3(0, 0.0012, 0)))
		"ficha": r.add_child(Forma.cilindro(0.017, 0.006, cor, Vector3(0, 0.003, 0), 0.6))
	return r


func _caixa_jogo() -> void:
	var cor := Color(str(cfg.get("cor", "#E07A2F")))
	var outra := Color.from_hsv(fmod(cor.h + 0.45, 1.0), 0.7, 0.85)
	var disco := outra if cfg["resposta"] == "trocada" else cor
	var c := centro()
	add_child(Forma.caixa(Vector3(0.24, 0.018, 0.32), Color("#2A2D33"), c + Vector3(-0.125, 0.005, 0), 0.5))
	add_child(Forma.caixa(Vector3(0.24, 0.018, 0.32), Color("#2A2D33"), c + Vector3(0.125, 0.005, 0), 0.5))
	# a capa, ao lado da caixa aberta
	var capa := Node3D.new()
	capa.position = c + Vector3(-0.36, 0.0, 0)
	capa.add_child(Forma.caixa(Vector3(0.16, 0.012, 0.22), cor, Vector3(0, 0.006, 0), 0.5))
	capa.add_child(Forma.caixa(Vector3(0.13, 0.002, 0.10), cor.lightened(0.55), Vector3(0, 0.0135, 0.02)))
	capa.add_child(Forma.cilindro(0.026, 0.003, cor.darkened(0.35), Vector3(0, 0.0145, 0.02)))
	capa.add_child(Forma.caixa(Vector3(0.12, 0.002, 0.025), Color("#FFF8EE"), Vector3(0, 0.0135, -0.075)))
	add_child(capa)
	var d := Node3D.new()
	d.position = c + Vector3(0.125, 0.018, 0)
	d.add_child(Forma.cilindro(0.095, 0.004, Color("#DCE3EA"), Vector3.ZERO, 0.85))
	d.add_child(Forma.cilindro(0.075, 0.0046, disco, Vector3.ZERO, 0.5))
	d.add_child(Forma.cilindro(0.026, 0.0052, disco.darkened(0.35), Vector3(0, 0, 0.0)))
	d.add_child(Forma.cilindro(0.014, 0.006, Color("#2A2D33"), Vector3.ZERO))
	add_child(d)
	if cfg["resposta"] != "sem_manual":
		add_child(Forma.caixa(Vector3(0.17, 0.006, 0.25), cor.lightened(0.7), c + Vector3(-0.125, 0.017, 0)))
		add_child(Forma.caixa(Vector3(0.12, 0.007, 0.03), cor, c + Vector3(-0.125, 0.0175, -0.06)))
	_nos = [{"no": d, "t": "disco", "visto": false}, {"no": capa, "t": "capa", "visto": false}]


func titulo() -> String:
	if _jogo():
		return texto()
	return "%s: %s" % [texto(), " · ".join(TIPOS.map(func(t): return "%d %s" % [t[1], Dados.t("tab_" + str(t[0])).to_lower()]))]


func apertar() -> void:
	for x: Dictionary in _nos:
		if not x["visto"] and perto(x["no"].position, 0.036 if not _jogo() else 0.10):
			x["visto"] = true
			Efeitos.pulinho(x["no"])
			Visuais.tocar("pop_ui", -8.0, 1.0 + 0.04 * _nos.filter(func(q): return q["visto"]).size())
			if not _jogo():
				recado(str(_nos.filter(func(q): return q["visto"] and q["t"] == x["t"]).size()), x["no"].position + Vector3(0, 0.07, 0), Color("#FFD23F"), 44, 0.7)
			return


func opcoes() -> Array:
	if terminou or tempo < 1.0:
		return []
	return _resp.map(func(r): return [Dados.t("of_caixa_" + str(r)) if _jogo() else (Dados.t("of_completo") if r == "completo" else Dados.t("of_falta", {"o": Dados.t("tab_" + str(r)).to_lower()})), ""])


func escolher(i: int) -> void:
	if terminou:
		return
	cfg["veredito"] = _resp[i]
	if _resp[i] == cfg["resposta"]:
		recado(Dados.t("of_certo"), centro() + Vector3(0, 0.12, 0), cor_nota("perfeito"), 44)
		fim("perfeito" if erros == 0 and tempo < 22.0 else ("bom" if erros < 2 else "torto"), 0.9)
	elif cfg.get("uma_chance", false):
		recado(Dados.t("of_errou"), centro() + Vector3(0, 0.12, 0), cor_nota("torto"), 44)
		fim("torto", 0.9)
	else:
		errou(centro())


func demo() -> Array:
	return demo_toque(_nos[0]["no"].position)
