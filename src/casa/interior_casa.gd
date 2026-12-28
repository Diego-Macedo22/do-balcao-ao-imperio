class_name InteriorCasa
extends Node3D
## Por dentro da casa do personagem: paredes, janelas, banheiro e os móveis do save. Paredes de fora e forro só existem
## vistos de dentro; as paredes de dentro têm uma versão cortada pras câmeras de cima. Tudo que não anda é malha juntada.
## Guardado no céu, longe da cidade: quem monta, leva e traz o jogador é o CasasCidade.

const ALTO := Casa.ALTO
const CORTE := 1.05
const MAX_LUZES := 8  # o limite por malha no celular
const JANELA := Vector2(1.1, 1.1)
const JANELA_Y := 1.5

var casas: CasasCidade
var loja: Loja
var moradia := ""
var ligado := true  # as luzes da casa
var _corpo := StaticBody3D.new()
var _casca: MeshInstance3D
var _inteiras: MeshInstance3D  # paredes de dentro e lustres, de pé
var _cortadas: MeshInstance3D
var _frente: Node3D  # porta e janelas da parede da rua (a que fica entre a câmera de cima e a casa)
var _vidros: MeshInstance3D
var _mat_vidro: StandardMaterial3D
var _moveis: Array[Node3D] = []  # na ordem de Casa.estado()["moveis"]
var _caixas: Node3D
var _horta: MeshInstance3D
var _luzes: Array[OmniLight3D] = []
var _hora := -9.0
var _noticia := 0
var _tocando := false
var _de_cima := false
static var _corda: AudioStreamWAV


func montar(p_casas: CasasCidade) -> InteriorCasa:
	casas = p_casas
	loja = p_casas.loja
	moradia = Casa.atual()
	name = "InteriorCasa"
	add_child(_corpo)
	_solidos_da_casa()
	_fundo()
	_casca = MoveisCasa.no_da_malha(null)
	_inteiras = MoveisCasa.no_da_malha(null)
	_cortadas = MoveisCasa.no_da_malha(null)
	for n in [_casca, _inteiras, _cortadas]:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	pintar()
	_janelas()
	_fixos()
	_porta()
	_acender()
	_caixas = Node3D.new()
	add_child(_caixas)
	refazer_moveis()
	refazer_caixas()
	_ver_camera(true)
	return self


func entrada() -> Vector3:
	var e := PlantaCasa.entrada()
	return Vector3(e.x, 0.05, e.y)


# --- Paredes, piso e forro ---------------------------------------------------------------------------------------

func _solidos_da_casa() -> void:
	var l := PlantaCasa.lado()
	_solido(_corpo, Vector3(0, -0.25, 0), Vector3(l.x + 2, 0.5, l.y + 2))
	for s: float in [-1.0, 1.0]:
		_solido(_corpo, Vector3(s * (l.x / 2 + 0.25), 1.5, 0), Vector3(0.5, 3, l.y + 1))
		_solido(_corpo, Vector3(0, 1.5, s * (l.y / 2 + 0.25)), Vector3(l.x + 1, 3, 0.5))
	for w in PlantaCasa.paredes():
		_solido(_corpo, Vector3(w.get_center().x, 1.5, w.get_center().y), Vector3(w.size.x, 3, w.size.y))


static func _solido(corpo: CollisionObject3D, centro: Vector3, tam: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	cs.shape = b
	cs.position = centro
	corpo.add_child(cs)


## Um chão liso em volta: de cima não se vê a cidade lá embaixo. E uma tampa que só faz sombra: o sol não atravessa o telhado.
func _fundo() -> void:
	var f := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(90, 90)
	f.mesh = p
	f.position.y = -0.06
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#4A3A40")
	mat.disable_fog = true
	f.material_override = mat
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(f)
	add_child(_sombra_da_casa())


## O telhado e as paredes de fora, só na sombra: o sol de verdade entra pelas janelas e por mais nenhum lugar.
func _sombra_da_casa() -> MeshInstance3D:
	var l := PlantaCasa.lado()
	var m := MoveisCasa.nova()
	MoveisCasa.bloco(m, Vector3(0, ALTO + 0.12, 0), Vector3(l.x + 0.8, 0.2, l.y + 0.8), Color.WHITE, 0.0)
	for lado: String in ["n", "s", "o", "l"]:
		var deitada := lado in ["n", "s"]
		var comp := (l.x if deitada else l.y) + 0.6
		var fora := ((l.y if deitada else l.x) / 2 + 0.15) * (-1.0 if lado in ["n", "o"] else 1.0)
		var por := func(de: float, ate: float, y0: float, y1: float) -> void:
			var meio := (de + ate) / 2
			var c := Vector3(meio, (y0 + y1) / 2, fora) if deitada else Vector3(fora, (y0 + y1) / 2, meio)
			MoveisCasa.bloco(m, c, Vector3(ate - de, y1 - y0, 0.2) if deitada else Vector3(0.2, y1 - y0, ate - de), Color.WHITE, 0.0)
		var onde: Array = Casa.moradia(moradia)["janelas"].filter(func(j): return j[0] == lado).map(func(j): return float(j[1]))
		onde.sort()
		var x := -comp / 2
		for j: float in onde:
			por.call(x, j - JANELA.x / 2, -0.1, ALTO + 0.1)
			por.call(j - JANELA.x / 2, j + JANELA.x / 2, -0.1, JANELA_Y - JANELA.y / 2)
			por.call(j - JANELA.x / 2, j + JANELA.x / 2, JANELA_Y + JANELA.y / 2, ALTO + 0.1)
			x = j + JANELA.x / 2
		por.call(x, comp / 2, -0.1, ALTO + 0.1)
	var no := MoveisCasa.no_da_malha(MoveisCasa.fechar(m))
	no.name = "Sombra"
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return no


## Paredes e piso na cor escolhida. Refaz só as três malhas da casca.
func pintar() -> void:
	var e := Casa.estado()
	var pt: Dictionary = Casa.dados()["pinturas"][e["parede"]]
	var cor := Color(str(pt["cor"]))
	var baixo := Color(str(pt["baixo"]))
	var l := PlantaCasa.lado()
	var m := MoveisCasa.nova()
	_piso(m, l, Casa.dados()["pisos"][e["piso"]])
	var teto := cor.lerp(Color.WHITE, 0.6)
	var a := Vector3(-l.x / 2, ALTO, -l.y / 2)
	_folha(m, a, Vector3(l.x, 0, 0), Vector3(0, 0, l.y), Vector3.DOWN, teto)
	for g in 4:
		var n := Vector3(0, 0, 1).rotated(Vector3.UP, g * PI / 2)
		var ao_longo := Vector3(1, 0, 0).rotated(Vector3.UP, g * PI / 2)
		var comp := l.x if g % 2 == 0 else l.y
		var fundo := (l.y if g % 2 == 0 else l.x) / 2
		_face(m, -n * fundo - ao_longo * comp / 2, ao_longo * comp, n, ALTO, cor, baixo)
	_casca.mesh = MoveisCasa.fechar(m)
	for alto: float in [ALTO, CORTE]:
		m = MoveisCasa.nova()
		for w in PlantaCasa.paredes():
			var c := Vector3(w.get_center().x, 0, w.get_center().y)
			for g in 4:
				var n := Vector3(0, 0, 1).rotated(Vector3.UP, g * PI / 2)
				var ao_longo := Vector3(1, 0, 0).rotated(Vector3.UP, g * PI / 2)
				var comp := w.size.x if g % 2 == 0 else w.size.y
				var meia := (w.size.y if g % 2 == 0 else w.size.x) / 2
				_face(m, c + n * meia - ao_longo * comp / 2, ao_longo * comp, n, alto, cor, baixo)
			_folha(m, Vector3(w.position.x, alto, w.position.y), Vector3(w.size.x, 0, 0), Vector3(0, 0, w.size.y), Vector3.UP, baixo.lightened(0.25))
		if alto == ALTO:
			_lustres(m)
			_inteiras.mesh = MoveisCasa.fechar(m)
		else:
			_cortadas.mesh = MoveisCasa.fechar(m)


## Uma face de parede: rodapé, meia-parede na cor de baixo, friso e o resto na cor de cima.
func _face(m: Array, a: Vector3, ao_longo: Vector3, n: Vector3, alto: float, cor: Color, baixo: Color) -> void:
	_folha(m, a, ao_longo, Vector3(0, 0.95, 0), n, baixo.lerp(cor, 0.35))
	if alto > 0.95:
		_folha(m, a + Vector3(0, 0.95, 0), ao_longo, Vector3(0, alto - 0.95, 0), n, cor)
	for f: Array in [[0.06, 0.12, 0.022, Color("#FBF3E4")], [0.95, 0.05, 0.018, Color("#FBF3E4")], [ALTO - 0.05, 0.1, 0.03, Color("#FBF3E4")]]:
		if float(f[0]) < alto:
			var b := a + Vector3(0, float(f[0]) - float(f[1]) / 2, 0) + n * float(f[2])  # só frente e cima: por trás some junto com a parede
			_folha(m, b, ao_longo, Vector3(0, f[1], 0), n, f[3])
			if n.z > -0.5:  # a que dá as costas pra câmera de cima fica sem a aba (virava um risco no ar)
				_folha(m, b + Vector3(0, f[1], 0), ao_longo, -n * float(f[2]), n + Vector3.UP, f[3])


static func _folha(m: Array, a: Vector3, u: Vector3, v: Vector3, n: Vector3, cor: Color) -> void:
	MoveisCasa.tri(m, [a, a + u, a + u + v], [n, n, n], cor)
	MoveisCasa.tri(m, [a, a + u + v, a + v], [n, n, n], cor)


func _piso(m: Array, l: Vector2, d: Dictionary) -> void:
	var cores: Array = d["cores"]
	var x0 := -l.x / 2
	var z0 := -l.y / 2
	match str(d["tipo"]):
		"tabua":
			var fresta := Color(str(cores[1])).darkened(0.22)
			_folha(m, Vector3(x0, -0.004, z0), Vector3(l.x, 0, 0), Vector3(0, 0, l.y), Vector3.UP, fresta)
			var fila := 0
			var z := z0
			while z < -z0 - 0.01:
				var x := x0 - 0.45 * (fila % 3)
				var k := fila
				while x < -x0:
					var de := maxf(x, x0)
					var ate := minf(x + 1.35, -x0)
					if ate > de:
						_folha(m, Vector3(de + 0.006, 0, z + 0.006), Vector3(ate - de - 0.012, 0, 0), Vector3(0, 0, minf(0.25, -z0 - z) - 0.012), Vector3.UP, Color(str(cores[(k * 7 + fila * 2) % cores.size()])))
					x += 1.35
					k += 1
				z += 0.25
				fila += 1
		"xadrez":
			for i in int(l.x * 2):
				for k in int(l.y * 2):
					_folha(m, Vector3(x0 + i * 0.5, 0, z0 + k * 0.5), Vector3(0.5, 0, 0), Vector3(0, 0, 0.5), Vector3.UP, Color(str(cores[(i + k) % 2])))
		_:
			for i in int(l.x * 2):
				for k in int(l.y * 2):
					_folha(m, Vector3(x0 + i * 0.5, 0, z0 + k * 0.5), Vector3(0.5, 0, 0), Vector3(0, 0, 0.5), Vector3.UP, Color(str(cores[(i * 3 + k * 5) % cores.size()])))


# --- Janelas, porta e o que já vem na casa -----------------------------------------------------------------------

## [centro, para dentro, ao longo] de cada janela.
func _lugares_das_janelas() -> Array:
	var l := PlantaCasa.lado()
	var r := []
	for j: Array in Casa.moradia(moradia)["janelas"]:
		var onde := float(j[1])
		match str(j[0]):
			"n": r.append([Vector3(onde, JANELA_Y, -l.y / 2), Vector3.BACK, Vector3.RIGHT])
			"s": r.append([Vector3(onde, JANELA_Y, l.y / 2), Vector3.FORWARD, Vector3.LEFT])
			"o": r.append([Vector3(-l.x / 2, JANELA_Y, onde), Vector3.RIGHT, Vector3.FORWARD])
			"l": r.append([Vector3(l.x / 2, JANELA_Y, onde), Vector3.LEFT, Vector3.BACK])
	return r


func _janelas() -> void:
	var fundo := MoveisCasa.nova()  # moldura e cortina
	var frente := MoveisCasa.nova()  # as da parede da rua: de cima, somem junto com ela
	var v := MoveisCasa.nova()  # a vista
	var branco := Color("#FBF3E4")
	var pano: Color = {"kitnet": Color("#F3B45B"), "apartamento": Color("#EE9C7B"), "casa": Color("#8DB8A2"), "mansao": Color("#B79AD6")}[moradia]
	for j: Array in _lugares_das_janelas():
		var c: Vector3 = j[0]
		var n: Vector3 = j[1]
		var u: Vector3 = j[2]
		var m: Array = frente if n == Vector3.FORWARD else fundo
		var a := c - u * JANELA.x / 2 - Vector3(0, JANELA.y / 2, 0) + n * 0.012
		# céu em degradê, uns prédios ao longe e a copa de uma árvore
		for i in 5:
			_folha(v, a + Vector3(0, JANELA.y * i / 5, 0), u * JANELA.x, Vector3(0, JANELA.y / 5, 0), n, Color(1, 1, 1).lerp(Color(0.62, 0.8, 0.96), i / 4.0))
		for p: Array in [[0.05, 0.2, 0.42], [0.27, 0.16, 0.3], [0.62, 0.22, 0.5], [0.86, 0.18, 0.26]]:
			_folha(v, a + n * 0.004 + u * float(p[0]), u * float(p[1]), Vector3(0, p[2], 0), n, Color(0.62, 0.68, 0.78))
		for p: Array in [[0.18, 0.1, 0.16], [0.42, 0.08, 0.2], [0.8, 0.1, 0.15]]:
			MoveisCasa.bola(v, a + n * 0.008 + u * float(p[0]) + Vector3(0, p[1], 0), u.abs() * float(p[2]) + Vector3(0, float(p[2]) * 0.8, 0) + n.abs() * 0.004, Color(0.47, 0.66, 0.42), 10)
		for s2: float in [-1.0, 1.0]:
			MoveisCasa.bloco(m, c + u * s2 * (JANELA.x / 2 + 0.03) + n * 0.03, _eixos(u, n, 0.08, JANELA.y + 0.14, 0.08), branco, 0.015)
			MoveisCasa.bloco(m, c + Vector3(0, s2 * (JANELA.y / 2 + 0.03), 0) + n * 0.03, _eixos(u, n, JANELA.x + 0.14, 0.08, 0.08), branco, 0.015)
			# cortina em gomos, presa dos lados
			for g in 4:
				var x := s2 * (JANELA.x / 2 + 0.14 - g * 0.065)
				MoveisCasa.tubo(m, c + u * x + Vector3(0, -JANELA.y / 2 - 0.12, 0) + n * 0.09, c + u * x + Vector3(0, JANELA.y / 2 + 0.16, 0) + n * 0.09, 0.045, 0.036, pano if g % 2 == 0 else pano.lightened(0.12), 8)
		MoveisCasa.bloco(m, c + n * 0.03, _eixos(u, n, 0.04, JANELA.y, 0.05), branco, 0.01)
		MoveisCasa.bloco(m, c + n * 0.03, _eixos(u, n, JANELA.x, 0.04, 0.05), branco, 0.01)
		MoveisCasa.bloco(m, c + Vector3(0, -JANELA.y / 2 - 0.05, 0) + n * 0.08, _eixos(u, n, JANELA.x + 0.24, 0.05, 0.17), branco, 0.015)
		MoveisCasa.tubo(m, c - u * 0.78 + Vector3(0, JANELA.y / 2 + 0.17, 0) + n * 0.09, c + u * 0.78 + Vector3(0, JANELA.y / 2 + 0.17, 0) + n * 0.09, 0.018, 0.018, MoveisCasa.LATAO, 8)
	_frente = Node3D.new()
	add_child(_frente)
	for par: Array in [[fundo, self], [frente, _frente]]:
		if (par[0][0] as PackedVector3Array).is_empty():
			continue
		var mi := MoveisCasa.no_da_malha(MoveisCasa.fechar(par[0]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(par[1] as Node3D).add_child(mi)
	_mat_vidro = StandardMaterial3D.new()
	_mat_vidro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_vidro.vertex_color_use_as_albedo = true
	_mat_vidro.disable_fog = true
	_vidros = MoveisCasa.no_da_malha(MoveisCasa.fechar(v))
	_vidros.material_override = _mat_vidro
	_vidros.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vidros)


static func _eixos(u: Vector3, n: Vector3, largo: float, alto: float, fundo: float) -> Vector3:
	return u.abs() * largo + Vector3(0, alto, 0) + n.abs() * fundo


func _porta() -> void:
	var l := PlantaCasa.lado()
	var x := float(Casa.moradia(moradia)["porta"])
	var z := l.y / 2
	var m := MoveisCasa.nova()
	var cor: Color = {"kitnet": Color("#B5442F"), "apartamento": Color("#4F7F8C"), "casa": Color("#E3A92F"), "mansao": Color("#F2ECE0")}[moradia]
	MoveisCasa.bloco(m, Vector3(x, 1.08, z - 0.03), Vector3(1.16, 2.18, 0.1), Color("#FBF3E4"), 0.02)
	MoveisCasa.bloco(m, Vector3(x, 1.02, z - 0.06), Vector3(0.96, 2.04, 0.1), cor, 0.02)
	for y: float in [0.55, 1.45]:
		MoveisCasa.bloco(m, Vector3(x, y, z - 0.105), Vector3(0.66, 0.68, 0.03), cor.lightened(0.14), 0.015)
	MoveisCasa.bola(m, Vector3(x + 0.38, 1.0, z - 0.14), Vector3.ONE * 0.045, MoveisCasa.LATAO, 10)
	var c := MoveisCasa.nova()
	MoveisCasa.bloco(c, Vector3(x, 0.015, z - 0.42), Vector3(0.95, 0.03, 0.5), Color("#A8683F"), 0.012)
	MoveisCasa.bloco(c, Vector3(x, 0.02, z - 0.42), Vector3(0.8, 0.03, 0.36), Color("#D9A066"), 0.012)
	add_child(MoveisCasa.no_da_malha(MoveisCasa.fechar(c)))
	# a planta da casa num quadrinho: é por ele que se decora
	var q := Vector3(x - 0.95, 1.4, z - 0.025)
	MoveisCasa.bloco(m, q, Vector3(0.5, 0.42, 0.05), MoveisCasa.MADEIRA, 0.02)
	MoveisCasa.bloco(m, q + Vector3(0, 0, -0.025), Vector3(0.42, 0.34, 0.02), Color("#CFE8EE"), 0.006)
	for t: Array in [[0, 0.09, 0.36, 0.012], [0, -0.13, 0.36, 0.012], [-0.17, -0.02, 0.012, 0.23], [0.17, -0.02, 0.012, 0.23], [0.02, 0.03, 0.012, 0.12], [-0.08, -0.03, 0.18, 0.012]]:
		MoveisCasa.bloco(m, q + Vector3(t[0], t[1], -0.037), Vector3(t[2], t[3], 0.008), Color("#3F6E86"), 0.002)
	var mi := MoveisCasa.no_da_malha(MoveisCasa.fechar(m))
	mi.name = "Porta"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_frente.add_child(mi)
	PontoToque.criar(self, Vector3(1.1, 2.1, 0.4), Vector3(x, 1.05, z - 0.18), func() -> String: return Dados.t("casa_acao_sair"),
		func(j: Jogador) -> void: casas.sair(j)).name = "PontoSair"
	PontoToque.criar(self, Vector3(0.6, 0.7, 0.3), q + Vector3(0, -0.1, -0.12), func() -> String: return Dados.t("casa_acao_decorar"),
		func(_j: Jogador) -> void: decorar()).name = "PontoDecorar"


func _fixos() -> void:
	for f: Array in Casa.moradia(moradia)["fixos"]:
		var id := str(f[0])
		var t: Vector3 = PlantaCasa.FIXOS[id]
		var no := StaticBody3D.new()
		no.name = "Fixo_" + id
		no.collision_mask = 0
		no.position = Vector3(f[1], 0, f[2])
		no.rotation.y = int(f[3]) * PI / 2
		add_child(no)
		no.add_child(MoveisCasa.no_da_malha(MoveisCasa.malha("fixo_" + id)))
		if id == "chuveiro":
			_solido(no, Vector3(0, 0.05, 0), Vector3(t.x, 0.1, t.z))
			_solido(no, Vector3(0, 1.0, -t.z / 2 + 0.05), Vector3(t.x, 2.0, 0.1))
			_solido(no, Vector3(0, 1.0, 0), Vector3(t.x, 2.0, t.z))
			PontoToque.criar(no, t + Vector3(0.05, 0, 0.05), Vector3(0, t.y / 2, 0), func() -> String: return "" if Casa.ja_fez("banho") else Dados.t("casa_acao_banho"), _banho)
		else:
			_solido(no, Vector3(0, t.y / 2, 0), t)
		if id == "vaso":
			PontoToque.criar(no, t + Vector3(0.05, 0, 0.05), Vector3(0, t.y / 2, 0), func() -> String: return Dados.t("casa_acao_descarga"), func(_j: Jogador) -> void: Visuais.tocar_em("agua_pia", no.global_position, 2.0, 0.8))
		elif id == "horta":
			_horta = MoveisCasa.no_da_malha(null)
			no.add_child(_horta)
			_ver_horta()
			PontoToque.criar(no, t + Vector3(0.1, 0.5, 0.1), Vector3(0, t.y / 2 + 0.2, 0), _texto_horta, _colher)
		elif id == "trofeus":
			_por_trofeus(no)
			PontoToque.criar(no, t + Vector3(0.05, 0, 0.05), Vector3(0, t.y / 2, 0), func() -> String: return Dados.t("casa_acao_trofeus"),
				func(_j: Jogador) -> void: Eventos.avisar(Dados.t("casa_trofeus", {"n": Jogo.conquistas.size(), "dia": Jogo.dia}), "bom"))


## Um troféu de verdade por conquista ganha.
func _por_trofeus(no: Node3D) -> void:
	var m := MoveisCasa.nova()
	for i in mini(Jogo.conquistas.size(), 24):
		var linha := i / 8
		MoveisCasa.trofeu(m, Vector3(-1.02 + (i % 8) * 0.29, [0.6, 1.12, 1.57][linha], 0.0), i)
	if not (m[0] as PackedVector3Array).is_empty():
		no.add_child(MoveisCasa.no_da_malha(MoveisCasa.fechar(m)))


# --- Luz ---------------------------------------------------------------------------------------------------------

## Onde pendurar os lustres de um cômodo: um no meio; salão comprido ganha dois.
func _lustres_do_comodo(c: Array) -> Array[Vector3]:
	var meio := Vector3((float(c[0]) + float(c[2])) / 2, ALTO, (float(c[1]) + float(c[3])) / 2)
	var largo := float(c[2]) - float(c[0])
	if largo < 7.5:
		return [meio]
	return [meio - Vector3(largo / 4, 0, 0), meio + Vector3(largo / 4, 0, 0)]


func _lustres(m: Array) -> void:
	for c: Array in Casa.moradia(moradia)["comodos"].values():
		for p in _lustres_do_comodo(c):
			MoveisCasa.tubo(m, p, p + Vector3(0, -0.03, 0), 0.09, 0.08, MoveisCasa.LATAO, 12)
			MoveisCasa.tubo(m, p, p + Vector3(0, -0.22, 0), 0.012, 0.012, MoveisCasa.LATAO, 6)
			MoveisCasa.bola(m, p + Vector3(0, -0.31, 0), Vector3(0.14, 0.12, 0.14), Color("#FFF3D0"), 12)


func _acender() -> void:
	for id: String in Casa.moradia(moradia)["comodos"]:
		var c: Array = Casa.moradia(moradia)["comodos"][id]
		var onde := _lustres_do_comodo(c)
		for p in onde:
			var luz := OmniLight3D.new()
			luz.position = p + Vector3(0, -0.75, 0)
			luz.omni_range = clampf(Vector2((c[2] - c[0]) / onde.size(), c[3] - c[1]).length() * 0.8 + 1.5, 3.0, 9.0)
			luz.light_energy = 0.95 if id != "banheiro" else 0.55
			luz.light_color = Color("#FFDCA6") if id != "banheiro" else Color("#FFF0DA")
			luz.omni_attenuation = 0.8
			add_child(luz)
			_luzes.append(luz)


# --- Móveis ------------------------------------------------------------------------------------------------------

func moveis() -> Array[Node3D]:
	return _moveis


## Refaz os móveis do save. Barato: as malhas são divididas entre as cópias.
func refazer_moveis() -> void:
	for n in _moveis:
		if is_instance_valid(n):
			n.queue_free()
	_moveis.clear()
	var l: Array = Casa.estado()["moveis"]
	var acesas := _luzes.size()
	for i in l.size():
		var no := _por_movel(l[i])
		_moveis.append(no)
		var cat := Dados.peca(str(l[i]["id"]))
		if cat.has("luz") and acesas < MAX_LUZES:
			acesas += 1
			var luz := OmniLight3D.new()
			luz.position = Vector3(cat["luz"][0], cat["luz"][1], cat["luz"][2]) + Vector3(0, Casa.peca(str(l[i]["id"]))["elevar"], 0)
			luz.omni_range = 3.2
			luz.light_energy = 0.6
			luz.light_color = Color("#FFD08A")
			no.add_child(luz)
	_ver_camera(true)


func _por_movel(e: Dictionary) -> Node3D:
	var id := str(e["id"])
	var p := Casa.peca(id)
	var t: Vector3 = p["tamanho"]
	var no := StaticBody3D.new()
	no.name = "Movel_" + id
	no.collision_mask = 0
	no.set_meta("entrada", e)
	add_child(no)
	no.position = Vector3(e["x"], float(e.get("y", 0.0)), e["z"])
	no.rotation.y = int(e["g"]) * PI / 2
	var v := MoveisCasa.modelo(id)
	no.add_child(v)
	if p["camada"] == "chao":
		_solido(no, Vector3(0, t.y / 2, 0), t)
		var s := SombraContato.da_peca(t, {})
		if s != null:
			no.add_child(s)
	else:
		no.collision_layer = 0
	if e.has("vico"):
		_vicar(no, v, e)
	if p["uso"] != "":
		var tam := t + Vector3(0.06, 0.05, 0.06)
		PontoToque.criar(no, Vector3(maxf(tam.x, 0.35), maxf(tam.y, 0.35), maxf(tam.z, 0.35)), Vector3(0, t.y / 2 + float(p["elevar"]), 0),
			_texto_uso.bind(e, str(p["uso"])), func(j: Jogador) -> void: _usar(e, str(p["uso"]), no, j))
	return no


## Planta bem cuidada cresce e dá flor.
func _vicar(no: Node3D, v: Node3D, e: Dictionary) -> void:
	var n := mini(int(e["vico"]), 5)
	v.scale = Vector3.ONE * (1.0 + 0.045 * n)
	if n < 3:
		return
	var t: Vector3 = Casa.peca(str(e["id"]))["tamanho"]
	var m := MoveisCasa.nova()
	for i in n + 1:
		var a := i * 2.4
		var p := Vector3(cos(a) * t.x * 0.3, t.y * (0.72 + 0.07 * (i % 4)), sin(a) * t.z * 0.32) * v.scale
		for k in 5:
			MoveisCasa.bola(m, p + Vector3(cos(TAU * k / 5), 0.2, sin(TAU * k / 5)) * 0.032, Vector3.ONE * 0.026, [Color("#F5789B"), Color("#FFC94D"), Color("#FFFFFF")][i % 3], 6)
		MoveisCasa.bola(m, p + Vector3(0, 0.016, 0), Vector3.ONE * 0.022, Color("#F2A541"), 6)
	no.add_child(MoveisCasa.no_da_malha(MoveisCasa.fechar(m)))


# --- Caixas que chegaram -----------------------------------------------------------------------------------------

func refazer_caixas() -> void:
	for c in _caixas.get_children():
		c.queue_free()
	var l: Array = Casa.estado()["caixas"]
	if l.is_empty():
		return
	var e := PlantaCasa.entrada()
	var x := e.x + 0.95 if e.x + 1.25 < PlantaCasa.lado().x / 2 else e.x - 0.55
	var no := Node3D.new()
	no.position = Vector3(x, 0, e.y + 0.42)
	_caixas.add_child(no)
	for i in mini(l.size(), 3):
		var v := Visuais.modelo("entrega", "caixa_p", "", Entregas.TAMANHOS["p"], {"cor": Color("#C89B62")})
		v.position = Vector3(0.03 * (i % 2), i * 0.47, 0)
		v.rotation.y = 0.2 - i * 0.3
		no.add_child(v)
	var alto := 0.5 * mini(l.size(), 3)
	PontoToque.criar(no, Vector3(0.7, alto + 0.3, 0.7), Vector3(0, alto / 2 + 0.1, 0), func() -> String: return Dados.t("casa_acao_abrir", {"nome": Casa.nome_peca(str(l[0])), "n": l.size()}) if not l.is_empty() else "",
		func(_j: Jogador) -> void: decorar("caixa")).name = "PontoCaixa"


## Abre o modo decorar; com `com` = "caixa", já com o que chegou na mão.
func decorar(com := "") -> void:
	if loja.tem_tela_aberta():
		return
	var t := ModoDecorar.new()
	t.loja = loja
	t.interior = self
	t.comeca_com = com
	loja.abrir_tela(t)


# --- Usar as coisas ----------------------------------------------------------------------------------------------

func _texto_uso(e: Dictionary, uso: String) -> String:
	match uso:
		"regar":
			return "" if int(e.get("regada", 0)) == Jogo.dia else Dados.t("casa_acao_regar")
		"cafe":
			return "" if Casa.ja_fez("cafe") else Dados.t("casa_acao_cafe")
		"ler":
			return "" if Casa.ja_fez("ler") else Dados.t("casa_acao_ler")
		"tocar":
			return "" if _tocando else Dados.t("casa_acao_tocar")
	return Dados.t("casa_acao_" + uso)


func _usar(e: Dictionary, uso: String, no: Node3D, _j: Jogador) -> void:
	match uso:
		"dormir":
			var t := TelaDormir.new()
			t.loja = loja
			t.casas = casas
			loja.abrir_tela(t)
		"vestir": _vestir(no)
		"tv": _ver_tv(e, no)
		"ler":
			if Casa.fazer("ler"):
				Progressao.ganhar("brincar")
				Visuais.tocar_em("sacola_papel", no.global_position, -4.0)
				Eventos.avisar(Dados.t("casa_livro_%d" % (Jogo.dia % int(Casa.dados()["livros"]) + 1)), "bom")
		"tocar": _tocar(no, str(e["id"]) == "jukebox")
		"jogar": loja.abrir_computador("jogos")
		"computador": loja.abrir_computador()
		"cafe":
			if Casa.fazer("cafe"):
				Visuais.tocar_em("servir_bebida", no.global_position)
				Efeitos.rajada(self, no.global_position + Vector3(0, 0.4, 0), Color(1, 1, 1, 0.55), 10, 0.09, 0.5, 0.4, 1.2)
				get_tree().create_timer(0.8).timeout.connect(func(): Visuais.tocar("bebendo", -2.0))
				Eventos.avisar(Dados.t("casa_cafe_feito"), "bom")
		"regar":
			e["regada"] = Jogo.dia
			e["vico"] = mini(int(e.get("vico", 0)) + 1, 5)
			Visuais.tocar_em("agua_pia", no.global_position, -4.0, 1.2)
			Efeitos.rajada(self, no.global_position + Vector3(0, (Casa.peca(str(e["id"]))["tamanho"] as Vector3).y + 0.15, 0), Color("#7FC4E8"), 16, 0.05, 0.7, -5.0, 0.6)
			refazer_moveis()
			for n in _moveis:
				if n.get_meta("entrada") == e:
					Efeitos.pulinho(n.get_child(0), 0.08)


## O guarda-roupa passa pro próximo chapéu que ele já ganhou (o corpo aparece nas câmeras de cima).
func _vestir(no: Node3D) -> void:
	var l: Array = [""] + Jogo.chapeus_liberados()
	Jogo.chapeu = str(l[(l.find(Jogo.chapeu) + 1) % l.size()])
	Visuais.tocar_em("cabide_arara", no.global_position)
	var corpo := loja.jogador.get_node_or_null("Corpo") as Node3D
	if corpo != null:
		Acessorios.por_chapeu(corpo, Jogo.chapeu)
	Eventos.avisar(Dados.t("casa_vestiu", {"nome": Dados.t("chapeu_" + Jogo.chapeu)}) if Jogo.chapeu != "" else Dados.t("casa_sem_chapeu"), "info")


## A notícia passa na própria tela da TV; a cada toque, a próxima.
func _ver_tv(e: Dictionary, no: Node3D) -> void:
	var velha := no.get_node_or_null("Tela")
	if velha != null:
		no.remove_child(velha)
		velha.queue_free()
	var l := Casa.noticias()
	if _noticia >= l.size():  # rodou tudo: desliga
		_noticia = 0
		if velha != null:
			Visuais.tocar_em("interruptor", no.global_position)
			return
	var parede := str(e["id"]) == "tv_parede"
	var tela := Node3D.new()
	tela.name = "Tela"
	tela.position = Vector3(0, 1.87, 0.06) if parede else Vector3(0, 0.885, 0.012)
	no.add_child(tela)
	var tam := Vector2(1.16, 0.66) if parede else Vector2(1.0, 0.53)
	var m := MoveisCasa.nova()
	_folha(m, Vector3(-tam.x / 2, -tam.y / 2, 0), Vector3(tam.x, 0, 0), Vector3(0, tam.y, 0), Vector3.BACK, Color("#2F6F9E"))
	_folha(m, Vector3(-tam.x / 2, tam.y / 2 - 0.11, 0.002), Vector3(tam.x, 0, 0), Vector3(0, 0.11, 0), Vector3.BACK, Color("#E4572E"))
	var fundo := MoveisCasa.no_da_malha(MoveisCasa.fechar(m))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	fundo.material_override = mat
	tela.add_child(fundo)
	var titulo := _letra(tela, Dados.t("casa_tv_jornal"), 0.062, Color.WHITE, Vector3(0, tam.y / 2 - 0.055, 0.006), tam.x)
	titulo.outline_size = 0
	var texto := _letra(tela, l[_noticia], 0.058, Color("#FFF8E8"), Vector3(0, -0.05, 0.006), tam.x - 0.08)
	texto.outline_size = 0
	_noticia += 1
	Visuais.tocar_em("pc_liga" if velha == null else "interruptor", no.global_position, -4.0)
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 0, 0.5)
	luz.omni_range = 2.4
	luz.light_energy = 0.5
	luz.light_color = Color("#9FD0F0")
	tela.add_child(luz)
	var t := tela.create_tween()
	t.tween_interval(14.0)
	t.tween_callback(func() -> void:
		_noticia = 0
		tela.queue_free())


func _letra(pai: Node3D, texto: String, alto: float, cor: Color, p: Vector3, largo: float) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font = Tema.fonte(true)
	l.font_size = 48
	l.pixel_size = alto / 48.0
	l.modulate = cor
	l.width = largo / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = p
	l.shaded = false
	pai.add_child(l)
	return l


## Uma musiquinha inventada na hora: passeio na escala pentatônica, nota de corda feita em código.
func _tocar(no: Node3D, animada: bool) -> void:
	if _tocando:
		return
	_tocando = true
	var graus := [0, 2, 4, 7, 9, 12, 14, 16]
	var i := 2
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var som := AudioStreamPlayer3D.new()
	som.stream = _som_de_corda()
	som.unit_size = 5.0
	som.bus = "Efeitos"
	som.max_polyphony = 6
	som.position.y = 0.8
	no.add_child(som)
	for n in 20:
		if not is_instance_valid(som) or not is_inside_tree():
			break
		i = clampi(i + rng.randi_range(-2, 2), 0, graus.size() - 1)
		if n >= 18:
			i = 5 if n == 18 else 0
		som.pitch_scale = pow(2.0, float(graus[i]) / 12.0)
		som.play()
		if n % 4 == 0:
			Efeitos.rajada(self, no.global_position + Vector3(0, 1.1, 0), [Color("#F3C25B"), Color("#EE8E6B"), Color("#7FB4CF")][n / 4 % 3], 2, 0.1, 0.9, 0.3, 1.1)
		await get_tree().create_timer((0.18 if animada else 0.26) * (2.0 if n % 4 == 3 else 1.0)).timeout
	_tocando = false
	if is_instance_valid(som):
		var t := som.create_tween()
		t.tween_interval(1.0)
		t.tween_callback(som.queue_free)


## Corda beliscada (Karplus-Strong): meio segundo de conta uma vez só, guardada pro jogo todo.
static func _som_de_corda() -> AudioStreamWAV:
	if _corda != null:
		return _corda
	var taxa := 22050
	var n := int(taxa / 220.0)
	var anel := PackedFloat32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in n:
		anel.append(rng.randf_range(-1.0, 1.0))
	for volta in 2:  # tira o chiado do ataque
		for i in n:
			anel[i] = (anel[i] + anel[(i + 1) % n]) * 0.5
	var bytes := PackedByteArray()
	var total := int(taxa * 1.1)
	bytes.resize(total * 2)
	for i in total:
		var k := i % n
		var v := anel[k]
		anel[k] = (v + anel[(k + 1) % n]) * 0.498
		bytes.encode_s16(i * 2, int(clampf(v * 1.4, -1.0, 1.0) * 24000.0 * minf(1.0, float(total - i) / 2000.0)))
	_corda = AudioStreamWAV.new()
	_corda.format = AudioStreamWAV.FORMAT_16_BITS
	_corda.mix_rate = taxa
	_corda.data = bytes
	return _corda


func _banho(_j: Jogador) -> void:
	if Casa.ja_fez("banho"):
		return
	await casas.piscar(func() -> void: Casa.fazer("banho"), "agua_pia", 0.9)
	Eventos.avisar(Dados.t("casa_banho_feito"), "bom")


func _texto_horta() -> String:
	var d := Casa.dias_da_horta()
	return Dados.t("casa_acao_colher") if d <= 0 else "!" + Dados.t("casa_horta_falta", {"n": d})


func _colher(_j: Jogador) -> void:
	var t := Casa.colher()
	if t == "":
		return
	Visuais.tocar("pegar")
	Efeitos.brilho(self, _horta.global_position + Vector3(0, 0.7, 0))
	Eventos.avisar(t, "bom")
	_ver_horta()


func _ver_horta() -> void:
	if _horta != null:
		_horta.mesh = MoveisCasa.plantinhas(1.0 - float(Casa.dias_da_horta()) / float(Casa.dados()["horta_dias"]))


## O dia virou com ele em casa: a horta cresceu, a planta quer água.
func novo_dia() -> void:
	_ver_horta()
	_hora = -9.0


# --- A cada quadro: câmera de cima corta as paredes; a luz da janela segue a hora ---------------------------------

func _process(_delta: float) -> void:
	_ver_camera()
	var h := loja.hora_atual()
	if absf(h - _hora) > 0.1:
		_hora = h
		_ver_hora(h)


func _ver_hora(h: float) -> void:
	var noite := float(loja.ceu.estado.get("noite", 0.0)) if loja.ceu != null else 0.0
	var tarde := clampf(1.0 - absf(h - 17.8) / 1.8, 0.0, 1.0)
	var cor := Color(1, 1, 1).lerp(Color("#FFB27A"), tarde * 0.8).lerp(Color("#26305C"), noite)
	_mat_vidro.albedo_color = cor


func _ver_camera(forcar := false) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var cima := cam != loja.jogador.camera and cam.global_position.y > global_position.y + ALTO
	if cima != _de_cima or forcar:
		_de_cima = cima
		_inteiras.visible = not cima
		_cortadas.visible = cima
		_frente.visible = not cima
	var olho := to_local(cam.global_position)
	for i in _moveis.size():
		var n := _moveis[i]
		var camada := str(Casa.peca(str((n.get_meta("entrada") as Dictionary)["id"]))["camada"])
		if camada == "teto":
			n.visible = not cima
		elif camada == "parede":  # de cima, o quadro visto por trás ou na parede cortada some
			n.visible = not cima or (n.basis.z.dot(olho - n.position) > 0.0 and _na_parede_de_fora(n.position))


func _na_parede_de_fora(p: Vector3) -> bool:
	var l := PlantaCasa.lado() / 2
	return absf(absf(p.x) - l.x) < 0.2 or absf(absf(p.z) - l.y) < 0.2
