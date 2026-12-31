class_name MiniBolha
extends MiniCorreio
## Proteger o que é frágil. Com a loja mais rodada, primeiro se escolhe o enchimento, e cada coisa tem o seu: plástico-bolha (rodar em
## volta), papel amassado (enfiar nos cantos) ou flocos (despejar até a linha, sem transbordar). Cacto com plástico-bolha estoura tudo.

const VOLTAS := 2.2
const RAIO := 0.15
const CANTOS := 6
const LINHA_BOA := Vector2(0.72, 0.93)

var qual := ""  # "bolha", "papel" ou "flocos"; "" = escolhendo
var _no: Node3D
var _folha: Node3D
var _camadas: Array = []
var _ang := 0.0
var _antes := INF
var _estouro := 0.0
var _ofertas: Dictionary = {}  # enchimento -> [nó, posição]
var _pegou := ""
var _cantos: Array = []  # [posição, anel, cheio]
var _nivel := 0.0
var _monte: MeshInstance3D
var _pingo := 0.0


func comecar() -> void:
	_no = coisa(0.17)
	_no.position = centro()
	add_child(_no)
	if Correio.liberado("protecao"):
		_oferecer()
	else:
		_comecar_com("bolha")


## O quanto esse enchimento segura esta coisa. Antes de aprender a escolher, o plástico-bolha serve pra tudo.
func _serve(q: String) -> float:
	if not Correio.liberado("protecao"):
		return 1.0
	return float((Correio.cfg()["conteudos"][pacote["cont"]].get("protege", {}) as Dictionary).get(q, 1.0))


# --- Escolher -------------------------------------------------------------------------------------

func _oferecer() -> void:
	arrasta = true
	_no.position = centro() + Vector3(0, 0, 0.21)
	var i := 0
	for q: String in Correio.cfg()["protecoes"]:
		var p := centro() + Vector3((i - 1) * 0.29, 0, -0.13)
		var n := Node3D.new()
		n.position = p
		add_child(n)
		n.add_child(_amostra(q))
		placa(Dados.t("cor_enc_" + q), p + Vector3(0, 0.0, 0.095), 36)
		placa(Dados.t("cor_app_da_pra", {"n": Correio.quantos_tem("bolha")}) if q == "bolha" else "R$ " + Dados.reais(float(Correio.cfg()["protecoes"][q]["custo"])), p + Vector3(0, 0.0, 0.127), 24, Color("#FFE9C4"))
		_ofertas[q] = [n, p]
		i += 1


func _cor(q: String) -> Color:
	return Color(str(Correio.cfg()["protecoes"][q]["cor"]))


func _amostra(q: String) -> Node3D:
	var n := Node3D.new()
	match q:
		"bolha":
			var r := Forma.cilindro(0.05, 0.17, _cor(q), Vector3(0, 0.05, 0), 0.8)
			r.rotation.z = PI / 2.0
			n.add_child(r)
			for k in 10:
				n.add_child(Forma.esfera(0.012, Color("#FFFFFF"), Vector3(-0.07 + 0.035 * (k % 5), 0.092 if k < 5 else 0.075, 0.0 if k < 5 else 0.035)))
		"papel":
			for k in 5:
				n.add_child(_bola_de_papel(Vector3(-0.055 + 0.055 * (k % 3), 0.03 + 0.042 * (k / 3), 0.02 * (k % 2)), k))
		"flocos":
			n.add_child(Forma.caixa(Vector3(0.15, 0.07, 0.11), Color("#4F7FB0"), Vector3(0, 0.035, 0), 0.2))
			n.add_child(_flocos(Vector3(0.13, 0.03, 0.09), Vector3(0, 0.072, 0), 26))
	return n


func _bola_de_papel(p: Vector3, semente: int) -> MeshInstance3D:
	var e := Forma.esfera(0.034, _cor("papel").darkened(0.05 * (semente % 3)), p)
	(e.mesh as SphereMesh).radial_segments = 6
	(e.mesh as SphereMesh).rings = 3
	e.rotation = Vector3(semente, semente * 1.7, semente * 0.6)
	return e


## Um punhado de flocos numa MultiMesh só.
func _flocos(t: Vector3, p: Vector3, n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var c := CapsuleMesh.new()
	c.radius = 0.008
	c.height = 0.028
	c.radial_segments = 6
	c.rings = 1
	c.material = Forma.material(_cor("flocos"), 0.6)
	mm.mesh = c
	mm.instance_count = n
	for k in n:
		mm.set_instance_transform(k, Transform3D(Basis.from_euler(Vector3(k * 1.3, k * 2.1, k * 0.7)), Vector3(t.x * (fmod(k * 0.618, 1.0) - 0.5), t.y * fmod(k * 0.37, 1.0), t.z * (fmod(k * 0.277, 1.0) - 0.5))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.position = p
	return mi


func apertar() -> void:
	if qual != "":
		return
	for q: String in _ofertas:
		if perto(_ofertas[q][1], 0.1):
			_pegou = q
			Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if qual == "flocos":
		_parou_de_despejar()
	if _pegou == "":
		return
	var q := _pegou
	_pegou = ""
	if ponta.distance_to(_ofertas[q][1]) < 0.05 or perto(_no.position, 0.14):  # tocar ou arrastar até a coisa
		for o: String in _ofertas:
			(_ofertas[o][0] as Node3D).queue_free()
		_ofertas.clear()
		for c in get_children():
			if c is Label3D:
				c.queue_free()
		_no.create_tween().tween_property(_no, "position", centro(), 0.15)
		_comecar_com(q)
	else:
		(_ofertas[q][0] as Node3D).create_tween().tween_property(_ofertas[q][0], "position", _ofertas[q][1], 0.14)


# --- Cada enchimento, um gesto --------------------------------------------------------------------

func _comecar_com(q: String) -> void:
	qual = q
	arrasta = false
	apertado = false
	var alto := Forma.medida(_no).size.y
	match q:
		"bolha":
			for k in 3:
				var a := MeshInstance3D.new()
				var cil := CylinderMesh.new()
				cil.top_radius = 0.108 + 0.008 * k
				cil.bottom_radius = cil.top_radius
				cil.height = alto * 0.9 + 0.02
				cil.radial_segments = 14
				cil.cap_top = false
				cil.cap_bottom = false
				cil.material = Forma.material(Color(0.8, 0.94, 1.0, 0.26), 0.9, true)
				a.mesh = cil
				a.position = centro() + Vector3(0, alto * 0.45 + 0.01, 0)
				a.visible = false
				add_child(a)
				_camadas.append(a)
			_folha = Node3D.new()
			_folha.add_child(Forma.cilindro(0.034, alto * 0.8 + 0.05, _cor("bolha"), Vector3(0, alto * 0.4 + 0.02, 0), 0.8))
			add_child(_folha)
			_folha.position = centro() + Vector3(RAIO, 0, 0)
			var r := anel(RAIO, 0.006, Color(1, 1, 1, 0.5))
			r.position = centro() + Vector3(0, 0.004, 0)
			add_child(r)
		"papel":
			_paredes_da_caixa(0.12)
			for k in CANTOS:
				var p := centro() + Vector3(cos(k * TAU / CANTOS + 0.5) * 0.135, 0.0, sin(k * TAU / CANTOS + 0.5) * 0.115)
				var a := anel(0.03, 0.007, Color("#FFD23F"))
				a.position = p + Vector3(0, 0.006, 0)
				add_child(a)
				_cantos.append([p, a, false])
		"flocos":
			_paredes_da_caixa(0.17)
			_monte = MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.36, 1.0, 0.29)
			b.material = Forma.material(_cor("flocos"), 0.4)
			_monte.mesh = b
			_monte.visible = false
			add_child(_monte)
			var linha := marca(MiniEtiqueta._quadro(Vector3(0.37, 0.004, 0.004)), Mira.COR_PERFEITO, 4)
			linha.position = centro() + Vector3(0, 0.17 * LINHA_BOA.x, 0.152)
			add_child(linha)


## A caixa aberta em volta, só as beiradas.
func _paredes_da_caixa(alto: float) -> void:
	for l: Array in [[Vector3(0.38, alto, 0.008), Vector3(0, alto / 2.0, -0.15)], [Vector3(0.38, alto * 0.45, 0.008), Vector3(0, alto * 0.225, 0.15)],
			[Vector3(0.008, alto, 0.30), Vector3(-0.19, alto / 2.0, 0)], [Vector3(0.008, alto, 0.30), Vector3(0.19, alto / 2.0, 0)]]:
		add_child(Forma.caixa(l[0], Correio.PAPELAO, centro() + l[1], 0.1))


func texto(sufixo := "") -> String:
	return Dados.t("cor_enc_proteger") if sufixo == "" and Correio.liberado("protecao") else super(sufixo)


func dica() -> String:
	return Dados.t("mini_cor_bolha_dica" if qual == "bolha" else "mini_cor_bolha_dica_" + (qual if qual != "" else "escolher"))


func progresso() -> float:
	match qual:
		"bolha": return clampf(_ang / (TAU * VOLTAS), 0.0, 1.0)
		"papel": return float(_cantos.filter(func(c): return c[2]).size()) / CANTOS
		"flocos": return clampf(_nivel, 0.0, 1.0)
	return -1.0


func faixa_boa() -> Vector2:
	return LINHA_BOA if qual == "flocos" else Vector2.ZERO


func andar(delta: float) -> void:
	if terminou:
		return
	if _pegou != "":
		seguir(_ofertas[_pegou][0], delta, 0.05)
	match qual:
		"bolha": _enrolar()
		"papel": _enfiar()
		"flocos": _despejar(delta)


func _enrolar() -> void:
	var v := Vector2(ponta.x - centro().x, ponta.z - centro().z)
	if not apertado or v.length() < 0.04:
		_antes = INF
		return
	var a := v.angle()
	if is_finite(_antes):
		var d := absf(wrapf(a - _antes, -PI, PI))
		if d < 1.6:
			_ang += d
			_estouro += d
	_antes = a
	_folha.position = centro() + Vector3(cos(a), 0, sin(a)) * RAIO
	if _estouro > PI / 2.0:
		_estouro = 0.0
		Visuais.tocar("pop_ui", -8.0, 1.2 + _rng.randf() * 0.5)
	for k in _camadas.size():
		_camadas[k].visible = progresso() > (k + 0.4) / 3.0
	if _serve("bolha") <= 0.05 and progresso() > 0.45:
		_estourou_tudo()
	elif progresso() >= 1.0:
		_folha.visible = false
		_pronto()


## Espinho com plástico-bolha: uma salva de estouros e volta pra escolha.
func _estourou_tudo() -> void:
	erros += 1
	for k in 9:
		get_tree().create_timer(0.05 * k).timeout.connect(func(): Visuais.tocar("pop_ui", -4.0, 0.9 + 0.12 * k))
	Efeitos.rajada(self, centro() + Vector3(0, 0.1, 0), Color("#CFEFFF"), 26, 0.02, 1.6)
	recado(Dados.t("cor_enc_estourou"), centro() + Vector3(0, 0.22, 0), cor_nota("torto"), 46, 1.4)
	for c in _camadas + [_folha]:
		c.queue_free()
	_camadas.clear()
	_ang = 0.0
	for c in get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is TorusMesh and not c == palco_cursor():
			c.queue_free()
	qual = ""
	_oferecer()


func palco_cursor() -> Node:
	for p in get_tree().get_nodes_in_group("palco_mini"):
		if p.mini == self:
			return p._cursor
	return null


func _enfiar() -> void:
	if not apertado:
		return
	for c: Array in _cantos:
		if not c[2] and perto(c[0], 0.05):
			c[2] = true
			(c[1] as Node3D).queue_free()
			var b := _bola_de_papel(c[0] + Vector3(0, 0.035, 0), _cantos.find(c))
			b.scale = Vector3.ONE * 1.25
			add_child(b)
			Efeitos.pulinho(b, 0.02)
			Visuais.tocar("embrulhar", -8.0, 1.1 + _rng.randf() * 0.4)
	if progresso() >= 1.0:
		_pronto()


func _despejar(delta: float) -> void:
	if not apertado:
		return
	_nivel += delta * 0.42
	_pingo -= delta
	if _pingo <= 0.0:
		_pingo = 0.09
		Visuais.tocar("pop_ui", -20.0, 1.6 + _rng.randf() * 0.4)
		Efeitos.rajada(self, centro() + Vector3(_rng.randf_range(-0.08, 0.08), 0.24, _rng.randf_range(-0.05, 0.05)), _cor("flocos"), 4, 0.012, 0.35)
	_monte.visible = true
	_monte.scale.y = maxf(minf(_nivel, 1.0) * 0.17, 0.002)
	_monte.position = centro() + Vector3(0, _monte.scale.y / 2.0, 0)
	if _nivel >= 1.0:  # transbordou: metade foi pro chão
		_nivel = 0.55
		errou(centro() + Vector3(0, 0.12, 0), "cor_enc_transbordou")
		Efeitos.rajada(self, centro() + Vector3(0, 0.2, 0), _cor("flocos"), 30, 0.014, 1.4)
		apertado = false


func _parou_de_despejar() -> void:
	if not terminou and _nivel >= LINHA_BOA.x:
		_pronto()


func _pronto() -> void:
	fez["bolha"] = true
	fez["enchimento"] = qual
	fez["protege"] = _serve(qual)
	Efeitos.pulinho(_no, 0.03)
	var n := nota_por(9.0 if qual != "" else 14.0)
	if _serve(qual) < 0.9:
		n = "torto" if _serve(qual) < 0.55 else ("bom" if n == "perfeito" else n)
		recado(Dados.t("cor_enc_mais_ou_menos"), centro() + Vector3(0, 0.2, 0), cor_nota("bom"), 38, 1.0)
	elif Correio.liberado("protecao"):
		recado(Dados.t("cor_enc_perfeito"), centro() + Vector3(0, 0.2, 0), cor_nota("perfeito"), 42, 1.0)
	fim(n, 0.8)


func demo() -> Array:
	match qual:
		"bolha": return demo_roda(centro(), RAIO, 1.8, 1.0)
		"papel": return demo_passar(_cantos.map(func(c): return c[0]), 2.0)
		"flocos": return demo_segurar(centro() + Vector3(0, 0, 0.03), 1.8)
	return demo_arrastar(_ofertas["papel"][1], _no.position, 0.8)


func passo_id() -> String:
	return passo + "_" + (qual if qual != "" else "escolher")


func gesto() -> Array:
	return [] if qual != "" else [_ofertas[melhor()][1], _no.position]


## O enchimento que mais protege esta coisa.
func melhor() -> String:
	var r := "bolha"
	for q: String in Correio.cfg()["protecoes"]:
		if _serve(q) > _serve(r):
			r = q
	return r
