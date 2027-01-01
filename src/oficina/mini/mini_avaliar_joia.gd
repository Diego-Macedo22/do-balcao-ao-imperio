class_name MiniAvaliarJoia
extends MiniOficina
## Avaliar uma joia: lupa, lanterna, ímã e medidor vão até a peça; a balança e a pedra de toque recebem a peça. Dá tempo de poucos
## exames antes de o dono ficar impaciente: escolher quais é metade do trabalho. Depois vem o laudo (metal, pedra e valor).
## cfg: tipo (ou sorteia), joia (o que saiu, em Joias), laudo, acertos.

const ESC := 1.5
const MAX_EXAMES := 4
const CASA := {"lupa": Vector3(-0.35, 0, 0.10), "luz": Vector3(-0.14, 0, 0.145), "ima": Vector3(0.10, 0, 0.145), "medidor": Vector3(0.33, 0, 0.085),
	"balanca": Vector3(0.32, 0, -0.12), "toque": Vector3(-0.31, 0, -0.12)}
const MEIO := Vector3(0, 0.010, -0.065)

var j: Dictionary = {}
var _peca: Node3D
var _moveis := {}
var _rot := {}
var _mao := ""  # o que está na mão ("joia" = a peça)
var _usou: Array = []
var _lidos: Array = []  # pontos já vistos na lupa
var _t := 0.0
var _rocou := 0.0
var _ant := Vector3.ZERO
var _licao := ""
var _fase := "exames"  # exames, material, pedra, valor
var _ops: Array = []
var _laudo := {}
var _onde := "pano"  # onde a peça está: pano, balanca, toque
var _brilho: Node3D
var _robo_fez := 0


func comecar() -> void:
	if not cfg.has("joia"):
		cfg["joia"] = Joias.sortear(_rng, dif(), str(cfg.get("tipo", "")))
	j = cfg["joia"]
	var c := centro()
	add_child(Forma.caixa(Vector3(0.345, 0.010, 0.315), Color("#2B2F4A"), c + Vector3(0, 0.001, MEIO.z), 0.05))
	add_child(Forma.caixa(Vector3(0.325, 0.010, 0.295), Color("#3B4270"), c + Vector3(0, 0.003, MEIO.z), 0.02))
	for id: String in CASA:
		var n := MiniCostura.viva("jo_" + id, Color("#2F6FD6"), Color("#F6F1E7"))
		n.position = c + CASA[id]
		add_child(n)
		_moveis[id] = n
		var l := letreiro(Dados.t("jo_" + id), 24)
		l.position = c + CASA[id] + Vector3(0, 0.01, 0.075 if id in ["lupa", "luz", "ima", "medidor"] else 0.095)
		add_child(l)
		_rot[id] = l
	_peca = Joias.peca(j)
	_peca.scale = Vector3.ONE * ESC
	_peca.position = c + MEIO
	add_child(_peca)
	Efeitos.pulinho(_peca)
	_brilho = Node3D.new()
	add_child(_brilho)


func plano() -> float:
	return centro().y + 0.03


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.74, 0.44), CENTRO + Vector3(0, 0, 0.03), 42.0]


func titulo() -> String:
	if _fase != "exames":
		return Dados.t("jo_laudo_" + _fase)
	return "%s (%d/%d)" % [texto(), _usou.size(), MAX_EXAMES]


func dica() -> String:
	match _fase:
		"exames":
			if _licao != "":
				return _licao
			if _usou.size() >= MAX_EXAMES:
				return Dados.t("jo_impaciente")
			return "“%s” %s" % [Dados.t("jo_diz", {"o_que": Joias.descreve(j["tipo"], j["diz_material"], j["diz_pedra"])}), texto_dica()]
		"valor":
			var m: String = _laudo["material"]
			var grama := float(Joias.MATERIAIS[m]["grama"])
			var d := Dados.t("jo_tabela" if _usou.has("balanca") else "jo_tabela_sem", {"p": _num(j["peso"]), "g": _num(grama) if grama < 1.0 else str(int(grama)),
				"feitio": roundi(Joias.feitio(j["tipo"], m))})
			if str(_laudo["pedra"]) != "":
				d += " " + Dados.t("jo_tabela_pedra", {"o_que": Dados.t("jo_p_" + str(_laudo["pedra"])), "v": int(Joias.PEDRAS[_laudo["pedra"]]["vale"])})
			return d + (" " + Dados.t("jo_tabela_risco") if cfg.get("viu_risco", false) else "")
	return Dados.t("jo_laudo_dica")


func _num(v: float) -> String:
	return ("%.1f" % v).replace(".", "," if Dados.idioma != "en" else ".")


func texto_confirmar() -> String:
	return Dados.t("jo_dar_laudo") if _fase == "exames" and not terminou else ""


func pode_confirmar() -> bool:
	return _fase == "exames" and not _usou.is_empty() and _mao == ""


func confirmar() -> void:
	_abrir("material")


func _ponto(id: String) -> Vector3:
	var p: Array = Joias.TIPOS[j["tipo"]]["pontos"][id]
	return _peca.position + Vector3(p[0], 0.0, p[1]) * ESC


func _tem_pedra() -> bool:
	return (Joias.TIPOS[j["tipo"]]["pontos"] as Dictionary).has("pedra")


func apertar() -> void:
	if _fase != "exames" or terminou:
		return
	_t = 0.0
	_rocou = 0.0
	_ant = ponta
	if perto(_peca.position, 0.10):
		_mao = "joia"
		return
	for id: String in ["lupa", "luz", "ima", "medidor"]:
		if perto(_moveis[id].position, 0.075):
			if not _pode(id):
				return
			_mao = id
			_licao = ""
			Visuais.tocar("pegar", -10.0)
			return
	for id: String in ["balanca", "toque"]:
		if perto(_moveis[id].position, 0.08):
			recado(Dados.t("jo_leve"), _moveis[id].position + Vector3(0, 0.08, 0), cor_nota("bom"), 28)


func _pode(id: String) -> bool:
	if _usou.has(id) and id != "lupa":
		return false
	if _usou.size() >= MAX_EXAMES and not _usou.has(id):
		recado(Dados.t("jo_chega"), centro() + Vector3(0, 0.12, 0), cor_nota("bom"), 32)
		return false
	return true


func soltar() -> void:
	if _mao == "joia":
		var antes := _onde
		_onde = "pano"
		for id: String in ["balanca", "toque"]:
			if perto(_moveis[id].position, 0.10) and _pode(id):
				_onde = id
		if _onde == "balanca":
			_leu("balanca")
			_peca.position = _moveis["balanca"].position + Vector3(0, 0.050, 0.0)
			Visuais.tocar("prato_colocado", -8.0)
		elif _onde != antes:
			Visuais.tocar("pop_ui", -14.0)
	_mao = ""
	for f in _brilho.get_children():
		f.queue_free()


func andar(delta: float) -> void:
	if terminou:
		return
	for id: String in ["lupa", "luz", "ima", "medidor"]:
		var n: Node3D = _moveis[id]
		if _mao == id:
			var alto: float = {"lupa": 0.055, "luz": 0.05, "ima": 0.03, "medidor": 0.035}[id]
			n.position = n.position.lerp(Vector3(ponta.x, centro().y + alto, ponta.z), minf(delta * 18.0, 1.0))
		else:
			n.position = n.position.lerp(centro() + CASA[id], minf(delta * 10.0, 1.0))
	if _mao == "joia":
		_peca.position = _peca.position.lerp(Vector3(ponta.x, centro().y + 0.05, ponta.z), minf(delta * 18.0, 1.0))
		_rocar()
	elif _onde == "pano" or _mao != "":
		_peca.position = _peca.position.lerp(centro() + MEIO, minf(delta * 10.0, 1.0))
		_onde = "pano"
	match _mao:
		"lupa": _olhar(delta)
		"luz": _iluminar(delta)
		"ima": _puxar(delta)
		"medidor": _medir(delta)
	var seg := _peca.find_child("Segundos", true, false) as Node3D
	if seg != null:  # de perto: o ponteiro desliza (mecânico) ou pula de segundo em segundo (quartzo)
		seg.rotation.y = -(tempo if j["pedra"] == "mecanico" else floorf(tempo)) * TAU / 60.0 * 4.0


## A peça esfregada na pedra preta deixa um risco; o ácido diz de que ele é feito.
func _rocar() -> void:
	var base: Vector3 = _moveis["toque"].position
	if _usou.has("toque") or not perto(base, 0.085):
		_ant = ponta
		return
	if not _pode("toque"):
		return
	_rocou += ponta.distance_to(_ant)
	if ponta.distance_to(_ant) > 0.004:
		Visuais.tocar("carretilha_corte", -20.0, 1.5)
	_ant = ponta
	if _rocou < 0.10:
		return
	var cor: Color = {"ouro": Color("#F2B632"), "prata": Color("#E8EDF2"), "verde": Color("#39B56A"), "nada": Color("#4A4E57")}[Joias.exame(j, "toque")]
	var inicio := Color("#F2B632") if j["diz_material"] == "ouro" else Color("#E8EDF2")
	for k in 3:
		var r := MiniCostura.fio(base + Vector3(-0.045, 0.030, -0.018 + k * 0.016), base + Vector3(0.035, 0.030, -0.026 + k * 0.016), inicio, 0.007)
		var m := StandardMaterial3D.new()
		m.albedo_color = inicio
		r.material_override = m
		add_child(r)
		r.create_tween().tween_property(m, "albedo_color", cor, 0.9).set_delay(0.25)
	_leu("toque")


func _olhar(delta: float) -> void:
	var achou := ""
	for id: String in Joias.TIPOS[j["tipo"]]["pontos"]:
		if not _lidos.has(id) and perto(_ponto(id), 0.030):
			achou = id
	_t = _t + delta if achou != "" else 0.0
	if _t >= 0.30:
		_t = 0.0
		_lidos.append(achou)
		var r := Joias.exame(j, "lupa", achou)
		cfg["viu_risco"] = cfg.get("viu_risco", false) or r == "risco"
		cfg["viu_gasto"] = cfg.get("viu_gasto", false) or r == "gasto"
		var a := anel(0.022, 0.005, Mira.COR_PERFEITO if r in ["bom", "lisa", "fiapos", "desliza"] else Color("#FFD23F"), 6)
		a.position = _ponto(achou) + Vector3(0, 0.02, 0)
		add_child(a)
		a.create_tween().tween_interval(1.6)
		_leu("lupa", r)
		get_tree().create_timer(1.4).timeout.connect(a.queue_free)


func _iluminar(delta: float) -> void:
	if not _tem_pedra() or j["tipo"] == "relogio":
		if perto(_peca.position, 0.07):
			_licao = Dados.t("jo_sem_pedra")
		return
	var p := _ponto("pedra")
	if not perto(p, 0.05):
		_t = 0.0
		return
	_t += delta
	if int(_t * 12.0) != int((_t - delta) * 12.0):
		var tipo := Joias.exame(j, "luz")
		var cor: Color = {"branca": Color("#FFFFFF"), "arcoiris": Color.from_hsv(_rng.randf(), 0.75, 1.0), "fosca": Color("#C9D2D8", 0.35), "acende": Color(str(Joias.PEDRAS[j["pedra"]]["cor"])).lightened(0.25)}[tipo]
		var m := marca(BoxMesh.new(), cor, 7)
		var comp: float = 0.014 if tipo == "fosca" else (0.060 if tipo != "acende" else 0.040)
		(m.mesh as BoxMesh).size = Vector3(comp, 0.001, 0.003 if tipo != "fosca" else 0.012)
		var g := _rng.randf() * TAU
		m.position = p + Vector3(cos(g), 0, sin(g)) * comp * 0.7 + Vector3(0, 0.03, 0)
		m.rotation.y = -g
		_brilho.add_child(m)
		get_tree().create_timer(0.28).timeout.connect(m.queue_free)
	if _t >= 0.7 and not _usou.has("luz"):
		_leu("luz")


func _puxar(delta: float) -> void:
	if not perto(_peca.position, 0.10):
		_t = 0.0
		return
	_t += delta
	if j["material"] == "aco":
		_peca.position = _peca.position.lerp(_moveis["ima"].position + Vector3(0, -0.01, -0.03), minf(delta * 16.0, 1.0))
	if _t >= 0.4 and not _usou.has("ima"):
		Visuais.tocar("encaixe_bom" if j["material"] == "aco" else "pop_ui", -6.0, 0.7)
		_leu("ima")


func _medir(delta: float) -> void:
	if not _tem_pedra() or j["tipo"] == "relogio":
		if perto(_peca.position, 0.07):
			_licao = Dados.t("jo_sem_pedra")
		return
	if not perto(_ponto("pedra"), 0.035):
		_t = 0.0
		return
	_t += delta
	var r := Joias.exame(j, "medidor")
	var luzes: int = {"alto": 5, "baixo": 2, "nada": 0}[r]
	for f in _brilho.get_children():
		f.queue_free()
	for k in 5:  # a régua de luzes sobe no aparelho
		var ligada: bool = k < luzes and _t > 0.12 * (k + 1)
		var m := marca(BoxMesh.new(), (Mira.COR_PERFEITO if luzes == 5 else Color("#FFD23F")) if ligada else Color("#50565F"), 7)
		(m.mesh as BoxMesh).size = Vector3(0.010, 0.001, 0.014)
		m.position = _moveis["medidor"].position + Vector3(0.012 * (k - 2), 0.045, 0.055)
		_brilho.add_child(m)
	if _t >= 0.8 and not _usou.has("medidor"):
		if r == "alto":
			Visuais.tocar("bip_caixa", -4.0, 1.5)
		_leu("medidor")


## Anota o resultado embaixo do instrumento e, enquanto for novidade, explica o que ele quer dizer.
func _leu(qual: String, r := "") -> void:
	if r == "":
		r = Joias.exame(j, qual)
	if not _usou.has(qual):
		_usou.append(qual)
	var l: Label3D = _rot[qual]
	var novo := Dados.t("jo_r_%s_%s" % [qual, r], {"g": _num(float(j["peso"]))})
	l.text = novo if qual != "lupa" or _lidos.size() == 1 else l.text + "\n" + novo
	l.modulate = Color("#FFE08A")
	if qual != "lupa":
		recado(novo, _moveis[qual].position + Vector3(0, 0.10, 0), Color("#FFF8EE"), 34, 1.2)
	Visuais.tocar("anotar", -10.0)
	var chave := "%s_%s" % [qual, r]
	if qual == "balanca":
		var t := str(j["tipo"])
		_licao = Dados.t("jo_licao_balanca_peso") if Joias.aprender(chave) else ""
		_licao = (_licao + " " + Dados.t("jo_pesos", {"ouro": _faixa(t, "ouro"), "prata": _faixa(t, "prata"), "falso": _faixa(t, "banhado")})).strip_edges()
	elif Joias.aprender(chave):
		_licao = Dados.t("jo_licao_" + chave)
	else:
		_licao = novo


func _faixa(t: String, m: String) -> String:
	var p := Joias.peso_de(t, m)
	return "%s a %s" % [_num(p[0]), _num(p[1])] if Dados.idioma != "en" else "%s–%s" % [_num(p[0]), _num(p[1])]


# --- O laudo --------------------------------------------------------------------------------------

func _abrir(f: String) -> void:
	_fase = f
	match f:
		"material":
			_ops = Joias.MATERIAIS.keys()
		"pedra":
			_ops = Joias.opcoes_pedra(j)
			if _ops.is_empty():
				_laudo["pedra"] = ""
				_abrir("valor")
				return
		"valor":  # a conta com o que ele disse no laudo, e três palpites de quem não fez a conta
			var certo := Joias.valor(j, _laudo["material"], _laudo["pedra"])
			_ops = []
			for m in [1.0, 0.55, 1.6, 2.5] if certo < 500.0 else [1.0, 0.65, 1.45, 0.3]:
				_ops.append(maxf(roundf(certo * m / 5.0) * 5.0, 5.0))
			_ops.sort()


func opcoes() -> Array:
	match _fase:
		"material": return _ops.map(func(m): return [Dados.t("jo_m_" + m), ""])
		"pedra": return _ops.map(func(p): return [Dados.t("jo_p_" + p), ""])
		"valor": return _ops.map(func(v): return ["R$ " + Dados.reais(v), ""])
	return []


func escolher(i: int) -> void:
	if terminou or i >= _ops.size():
		return
	Visuais.tocar("anotar", -8.0)
	_laudo[_fase] = _ops[i]
	match _fase:
		"material": _abrir("pedra")
		"pedra": _abrir("valor")
		"valor": _assinar()


func _assinar() -> void:
	var certos := [int(_laudo["material"] == j["material"]), int(_laudo["valor"] == Joias.valor(j, _laudo["material"], _laudo["pedra"]))]
	if str(j["pedra"]) != "":
		certos.append(int(_laudo["pedra"] == j["pedra"]))
	var v := float(certos.reduce(func(a, b): return a + b, 0)) / certos.size()
	cfg["laudo"] = _laudo
	cfg["acertos"] = v
	var c := Joias.caderno_guardado()
	c["avaliadas"] = int(c["avaliadas"]) + 1
	c["falsas"] = int(c["falsas"]) + int(Joias.falsa(j) and v >= 1.0)
	var nota := "perfeito" if v >= 0.99 else ("bom" if v >= 0.6 else "torto")
	_fase = "fim"
	Visuais.tocar("carimbo", -4.0)
	recado(Dados.t("jo_assinado"), centro() + Vector3(0, 0.12, 0), Color("#FFE08A"), 44, 1.0)
	# quem está comprando só descobre se acertou depois de pagar; quem só avaliou fica sabendo no recibo
	terminou = true
	await get_tree().create_timer(0.8).timeout
	if is_inside_tree():
		acabou.emit(nota)


func demo() -> Array:
	return demo_arrastar(centro() + CASA["lupa"], _ponto("carimbo"))


# --- Robô -----------------------------------------------------------------------------------------

func jogada() -> Array:
	match _fase:
		"material": return ["opcao", _ops.find(j["material"])]
		"pedra": return ["opcao", _ops.find(j["pedra"])]
		"valor": return ["opcao", _ops.find(Joias.valor(j))]
		"exames":
			var quero: Array = ["balanca", "toque", "medidor", "lupa"] if _tem_pedra() and j["tipo"] != "relogio" else ["balanca", "toque", "ima", "lupa"]
			for q: String in quero:
				if not _usou.has(q):
					return ["seguir", _mao_do_robo.bind(q)]
			return ["confirmar"]
	return ["esperar"]


func _mao_do_robo(q: String) -> Array:
	if _usou.has(q):
		return []
	if not apertado:
		return [_peca.position if q in ["balanca", "toque"] else _moveis[q].position, true]
	match q:
		"balanca":
			return [_moveis[q].position, not perto(_moveis[q].position, 0.02)]
		"toque":
			return [_moveis[q].position + Vector3(0.03 * sin(tempo * 9.0), 0, 0), true]
		"ima":
			return [_peca.position, true]
	return [_ponto("pedra" if q == "medidor" else "carimbo"), true]
