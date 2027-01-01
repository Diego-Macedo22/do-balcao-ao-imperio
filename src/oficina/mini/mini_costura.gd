class_name MiniCostura
extends MiniOficina
## Base da costura: antes de pôr a mão no pano, uma decisão de ofício (a linha, o tecido, o ponto, o zíper certo pro que o freguês
## contou). Escolha errada não para o serviço: fica na peça, e pesa na nota.
## cfg["pergunta"]: {id, ops: [[opção, desenho, cor], ...]} (a primeira opção é a certa; aparecem embaralhadas). Textos cst_p_<id> e cst_o_<opção>.

const LINHA := Color("#F5EFE4")

var _fase := "escolha"
var _ordem: Array = []
var _mostra: Node3D
var escolheu: Array = []  # a opção em uso: [id, desenho, cor]


func comecar() -> void:
	if not cfg.has("pergunta"):
		_fase = "fazer"
		_preparar()
		return
	_ordem = range((cfg["pergunta"]["ops"] as Array).size())
	for k in range(_ordem.size() - 1, 0, -1):
		var j := _rng.randi() % (k + 1)
		var x: int = _ordem[k]
		_ordem[k] = _ordem[j]
		_ordem[j] = x
	_mostra = Node3D.new()
	_mostra.position = centro()
	add_child(_mostra)
	for k in _ordem.size():
		var op: Array = cfg["pergunta"]["ops"][_ordem[k]]
		var a := amostra(str(op[1]), Color(str(op[2])))
		a.position = Vector3((k - (_ordem.size() - 1) / 2.0) * 0.25, 0, 0.0)
		_mostra.add_child(a)
		var l := letreiro(Dados.t("cst_o_" + str(op[0])), 30)
		l.position = a.position + Vector3(0, 0.02, 0.135)
		_mostra.add_child(l)
		Efeitos.pulinho(a)


## O trabalho de cada um, depois da escolha.
func _preparar() -> void:
	pass


func _gesto() -> Array:
	return ["esperar"]


func titulo() -> String:
	return Dados.t("cst_decida") if _fase == "escolha" else texto()


func dica() -> String:
	return Dados.t("cst_p_" + str(cfg["pergunta"]["id"])) if _fase == "escolha" else texto_dica()


func opcoes() -> Array:
	return _ordem.map(func(i): return [Dados.t("cst_o_" + str(cfg["pergunta"]["ops"][i][0])), ""]) if _fase == "escolha" else []


func escolher(i: int) -> void:
	if _fase != "escolha" or i >= _ordem.size():
		return
	escolheu = cfg["pergunta"]["ops"][_ordem[i]]
	var certa: bool = _ordem[i] == 0
	cfg["escolha_certa"] = certa
	if certa:
		recado(Dados.t("cst_boa"), centro() + Vector3(0, 0.1, 0), cor_nota("perfeito"), 38)
		Visuais.tocar("encaixe_bom", -6.0)
	else:
		erros += 2
		Visuais.tocar("encaixe_torto", -6.0)
		recado(Dados.t("cst_ruim"), centro() + Vector3(0, 0.1, 0), cor_nota("torto"), 34, 1.6)
	_mostra.queue_free()
	_fase = "fazer"
	tempo = 0.0
	_preparar()


func jogada() -> Array:
	if _fase == "escolha":
		return ["opcao", _ordem.find(0)]
	return _gesto()


func demo() -> Array:
	return [] if _fase == "escolha" else _demo()


func _demo() -> Array:
	return []


## A cor da linha que está na agulha: a escolhida, senão a do serviço.
func cor_linha() -> Color:
	if escolheu.size() > 2 and str(escolheu[1]) in ["linha", "linha_fina"]:
		return Color(str(escolheu[2]))
	return Color(str(cfg.get("linha", LINHA.to_html())))


func esp_linha() -> float:
	return 0.0035 if escolheu.size() > 1 and str(escolheu[1]) == "linha_fina" else 0.005


## O tecido em cima da mesa: o escolhido, senão o do serviço.
func cor_pano() -> Color:
	if escolheu.size() > 2 and str(escolheu[1]).begins_with("pano"):
		return Color(str(escolheu[2]))
	return cores()[0]


## Peça com partes que se mexem (a tesoura, a agulha da máquina): vem com os nós dela.
static func viva(id: String, c1: Color, c2: Color) -> Node3D:
	var n := Visuais.modelo("oficina", id, "", Vector3(0.1, 0.05, 0.1), {"cru": true})
	Forma.tingir(n, c1, c2)
	return n


# --- Desenhos -------------------------------------------------------------------------------------

## Um traço de linha de `a` até `b`.
static func fio(a: Vector3, b: Vector3, cor: Color, esp := 0.005) -> MeshInstance3D:
	var t := Forma.caixa(Vector3(maxf(a.distance_to(b), 0.002), esp * 0.6, esp), cor, (a + b) / 2.0, 0.3)
	var d := b - a
	t.rotation = Vector3(0, -atan2(d.z, d.x), 0)
	if absf(d.y) > 0.002:
		t.rotation.z = atan2(d.y, Vector2(d.x, d.z).length())
	return t


## O que se escolhe, em cima do tapete: carretel, retalho, amostra de ponto ou zíper.
func amostra(tipo: String, cor: Color) -> Node3D:
	var n := Node3D.new()
	match tipo:
		"linha", "linha_fina":
			var c := Forma.peca("cost_carretel", cor, Color("#C9965B"))
			c.scale = Vector3.ONE * (1.0 if tipo == "linha" else 0.72)
			n.add_child(c)
		"pano_fino", "pano_grosso", "pano_malha", "pano_firme":
			n.add_child(retalho(tipo, cor, Vector2(0.20, 0.17)))
		"ponto_reto", "ponto_zigue", "ponto_solto":
			n.add_child(Forma.caixa(Vector3(0.20, 0.006, 0.15), cores()[0], Vector3(0, 0.003, 0), 0.1))
			for k in 9:
				var x := -0.08 + k * 0.02
				match tipo:
					"ponto_reto": n.add_child(fio(Vector3(x - 0.007, 0.008, 0), Vector3(x + 0.007, 0.008, 0), cor, 0.006))
					"ponto_zigue": n.add_child(fio(Vector3(x - 0.010, 0.008, -0.018 if k % 2 == 0 else 0.018), Vector3(x + 0.010, 0.008, 0.018 if k % 2 == 0 else -0.018), cor, 0.006))
					_:
						if k % 3 == 0:
							n.add_child(fio(Vector3(x - 0.012, 0.008, 0), Vector3(x + 0.004, 0.008, 0), cor, 0.006))
		"ziper_curto", "ziper_longo", "ziper_grosso":
			var z := ziper(0.15 if tipo == "ziper_curto" else 0.22, cor, 1.5 if tipo == "ziper_grosso" else 1.0)
			z.rotation.y = 0.35
			n.add_child(z)
	return n


## Um pedaço de tecido que se reconhece de longe: malha canelada, lã grossa, lona firme ou pano fino com caimento.
static func retalho(tipo: String, cor: Color, t: Vector2) -> Node3D:
	var n := Node3D.new()
	var alto: float = {"pano_fino": 0.004, "pano_malha": 0.007, "pano_firme": 0.009, "pano_grosso": 0.020}[tipo]
	n.add_child(Forma.caixa(Vector3(t.x, alto, t.y), cor, Vector3(0, alto / 2.0, 0), 0.5 if tipo == "pano_fino" else 0.05))
	match tipo:
		"pano_malha":
			for k in int(t.x / 0.014):
				n.add_child(Forma.caixa(Vector3(0.004, 0.0015, t.y), cor.darkened(0.14), Vector3(-t.x / 2.0 + 0.008 + k * 0.014, alto + 0.0004, 0), 0.05))
		"pano_grosso":
			for k in 40:
				n.add_child(Forma.esfera(0.011, cor.lightened(0.05 + 0.07 * (k % 3)), Vector3(-t.x / 2.0 + 0.012 + (k % 8) * (t.x - 0.024) / 7.0, alto, -t.y / 2.0 + 0.012 + (k / 8) * (t.y - 0.024) / 4.0), 0.0))
		"pano_firme":
			for k in int((t.x + t.y) / 0.022):  # sarja: risco na diagonal
				var a := -t.x / 2.0 + k * 0.022
				var de := Vector3(clampf(a, -t.x / 2.0, t.x / 2.0), alto + 0.0006, -t.y / 2.0 + maxf(a - t.x / 2.0, 0.0))
				var ate := Vector3(clampf(a - t.y, -t.x / 2.0, t.x / 2.0), alto + 0.0006, minf(-t.y / 2.0 + a + t.x / 2.0, t.y / 2.0))
				if de.distance_to(ate) > 0.01:
					n.add_child(fio(de, ate, cor.lightened(0.12), 0.003))
		"pano_fino":
			for k in 3:
				n.add_child(Forma.caixa(Vector3(t.x, 0.0015, 0.010), cor.lightened(0.22), Vector3(0, alto + 0.0005, -t.y * 0.3 + k * t.y * 0.3), 0.6))
	return n


## Zíper fechado, em pé na mesa, com o cursor em `aberto` (0 = fechado até em cima).
static func ziper(comp: float, cor: Color, grosso := 1.0) -> Node3D:
	var n := Node3D.new()
	n.add_child(Forma.caixa(Vector3(0.040 * grosso, 0.003, comp + 0.02), cor, Vector3(0, 0.0015, 0), 0.1))
	for k in int(comp / 0.010):
		n.add_child(Forma.caixa(Vector3(0.011 * grosso, 0.005, 0.0045), Color("#D8DCE2"), Vector3(0.002 * (1 if k % 2 == 0 else -1), 0.0045, -comp / 2.0 + 0.005 + k * 0.010), 0.8))
	n.add_child(Forma.caixa(Vector3(0.018 * grosso, 0.009, 0.020), Color("#E2AC3C"), Vector3(0, 0.008, -comp / 2.0), 0.85))
	n.add_child(Forma.caixa(Vector3(0.009, 0.004, 0.030), Color("#E2AC3C"), Vector3(0, 0.012, -comp / 2.0 + 0.022), 0.85))
	return n


## O serviço pronto: a peça inteira levanta da mesa, com o que foi costurado nela.
func mostrar_pronta(roupa: String, pano: Color, outra: Color, extra: Callable = Callable()) -> void:
	for f in get_children():
		if f is Node3D and not f.has_meta("recado") and f.has_meta("some"):
			(f as Node3D).visible = false
	var r := Node3D.new()
	r.position = centro() + Vector3(0, 0.02, -0.02)
	var t := Tecido.peca_aberta(roupa, pano, outra)
	r.add_child(t)
	if extra.is_valid():
		extra.call(r)
	add_child(r)
	r.scale = Vector3.ONE * 0.55
	var tw := r.create_tween()
	tw.tween_property(r, "scale", Vector3.ONE * 0.88, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(r, "position:y", centro().y + 0.045, 0.3)
	Visuais.tocar("embrulhar_som", -8.0, 1.1)


## Nó que some quando a peça pronta aparece.
func trabalho(n: Node3D) -> Node3D:
	n.set_meta("some", true)
	add_child(n)
	return n
