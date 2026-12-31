class_name PecaSeguranca
extends ObjetoLoja
## Câmera, alarme, antena da porta, espelho curvo e cofre: desenhados em código. Funcionando, a luzinha está acesa; pifada, a peça cai
## de lado e solta faísca até alguém consertar (interagir).

const IDS := ["camera_seguranca", "alarme_loja", "antena_porta", "espelho_curvo", "cofre_loja"]
const TROFEU := "bigode_ouro"  # não vende: é o prêmio de três golpes do Seu Bigode frustrados (JeitoBigode.premiar)
const FERRO := Color("#4A4F5C")
const BRANCO := Color("#F1EFEA")
const VERMELHO := Color("#E0413A")

var _cabeca: Node3D
var _luz: MeshInstance3D
var _dispara := 0.0
var _tempo := 0.0
var _faisca := 1.0


static func eh_daqui(id: String) -> bool:
	return id in IDS or id == TROFEU


func montar(p_loja: Node, _categoria: String, id: String, p_tamanho: Vector3, opcoes: Dictionary = {}, _interagivel := true) -> ObjetoLoja:
	loja = p_loja
	tamanho = p_tamanho
	name = id.capitalize().replace(" ", "")
	collision_layer = 1 | 2
	collision_mask = 0
	var alto := float(opcoes.get("elevar", 0.0))
	var forma := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = p_tamanho
	forma.shape = b
	forma.position.y = p_tamanho.y / 2.0 + alto
	add_child(forma)
	if alto <= 0.0:
		var sombra := SombraContato.da_peca(p_tamanho, {})
		if sombra != null:
			add_child(sombra)
	visual = desenho(id)
	visual.position.y = alto
	add_child(visual)
	_cabeca = visual.find_child("Cabeca", true, false)
	_luz = visual.find_child("Luz", true, false)
	_tempo = randf() * 5.0
	ver_estado.call_deferred()
	return self


func entrada() -> Dictionary:
	return get_meta("dados", {})


func pifada() -> bool:
	return bool(entrada().get("pifou", false))


func ver_estado() -> void:
	if _cabeca != null:
		_cabeca.rotation.z = 0.5 if pifada() else 0.0
	_acender(not pifada())


func _acender(sim: bool) -> void:
	if _luz != null:
		(_luz.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6 if sim else 0.0


## Está no campo dela? (cone pra frente da peça, com parede no meio não vale)
func filma(p: Vector3) -> bool:
	var c: Dictionary = Seguranca.cfg()["equipamento"]["camera_seguranca"]
	var d := (p - global_position) * Vector3(1, 0, 1)
	if d.length() > float(c["alcance"]) or absf(p.y - global_position.y) > 1.5:
		return false
	return d.length() < 0.6 or global_basis.z.dot(d.normalized()) > cos(deg_to_rad(float(c["abre"])))


func disparar(seg: float) -> void:
	_dispara = seg


func _process(delta: float) -> void:
	_tempo += delta
	if pifada():
		_faisca -= delta
		if _faisca <= 0.0:
			_faisca = randf_range(2.5, 6.0)
			if visual.is_visible_in_tree() and not Acesso.calma:
				Efeitos.rajada(self, visual.global_position + Vector3(0, tamanho.y * 0.5, 0.05), Color("#FFD94A"), 5, 0.03, 1.2)
		return
	if _cabeca != null and id_peca == "camera_seguranca":
		_cabeca.rotation.y = sin(_tempo * 0.7) * 0.55  # varre o salão
	if _dispara > 0.0:
		_dispara -= delta
		_acender(Acesso.calma or fmod(_tempo, 0.4) < 0.2)
		if _dispara <= 0.0:
			_acender(true)


func acao(_j: Jogador) -> String:
	if pifada():
		return Dados.t("seg_acao_consertar", {"preco": Dados.reais(_conserto())})
	return ""


func _conserto() -> float:
	return float((Seguranca.cfg()["equipamento"][id_peca] as Dictionary).get("conserto", 20))


func interagir(_j: Jogador) -> void:
	if not pifada() or not Jogo.gastar(_conserto(), "manutencao"):
		return
	var e := entrada()
	e.erase("pifou")
	e.erase("pifa_dia")
	Visuais.tocar_em("encaixe_perfeito", global_position)
	Efeitos.pulinho(visual)
	ver_estado()


# --- Desenho --------------------------------------------------------------------------------------

static func _mat(cor: Color, liso := 0.6, brilha := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = liso
	if brilha:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = 1.6
	return m


static func _caixa(pai: Node3D, t: Vector3, p: Vector3, m: Material, nome := "") -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = t
	return _por(pai, b, p, m, nome)


static func _cil(pai: Node3D, r: float, alto: float, p: Vector3, m: Material, giro := Vector3.ZERO, nome := "", topo := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if topo < 0.0 else topo
	c.height = alto
	c.radial_segments = 14
	c.rings = 1
	var mi := _por(pai, c, p, m, nome)
	mi.rotation = giro
	return mi


static func _por(pai: Node3D, malha: Mesh, p: Vector3, m: Material, nome := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = m
	mi.position = p
	if nome != "":
		mi.name = nome
	pai.add_child(mi)
	return mi


## Só o desenho (a loja e a foto do computador usam o mesmo). Origem no chão da peça, frente em +Z.
static func desenho(id: String) -> Node3D:
	var r := Node3D.new()
	r.name = "Visual"
	match id:
		"camera_seguranca":
			r.scale = Vector3.ONE * 1.35
			_caixa(r, Vector3(0.14, 0.14, 0.03), Vector3(0, 0.2, -0.1), _mat(FERRO))
			_cil(r, 0.02, 0.12, Vector3(0, 0.17, -0.04), _mat(FERRO), Vector3(PI / 2.6, 0, 0))
			var c := Node3D.new()
			c.name = "Cabeca"
			c.position = Vector3(0, 0.13, 0.02)
			r.add_child(c)
			_caixa(c, Vector3(0.13, 0.12, 0.24), Vector3(0, 0, 0.05), _mat(BRANCO))
			_caixa(c, Vector3(0.16, 0.02, 0.28), Vector3(0, 0.07, 0.06), _mat(FERRO))
			_cil(c, 0.045, 0.05, Vector3(0, -0.005, 0.19), _mat(Color("#1B1D24"), 0.2), Vector3(PI / 2, 0, 0))
			_por(c, _bola(0.016), Vector3(0.045, 0.035, 0.172), _mat(VERMELHO, 0.4, true), "Luz")
		"alarme_loja":
			_caixa(r, Vector3(0.3, 0.3, 0.09), Vector3(0, 0.15, -0.03), _mat(BRANCO))
			_cil(r, 0.075, 0.03, Vector3(0, 0.12, 0.03), _mat(FERRO), Vector3(PI / 2, 0, 0))
			for k in 3:
				_caixa(r, Vector3(0.1, 0.008, 0.01), Vector3(0, 0.095 + k * 0.025, 0.047), _mat(Color("#20232B")))
			_por(r, _bola(0.055), Vector3(0, 0.27, 0.02), _mat(VERMELHO, 0.3, true), "Luz")
		"antena_porta":
			for x in [-0.62, 0.62]:
				_caixa(r, Vector3(0.09, 0.05, 0.34), Vector3(x, 0.025, 0), _mat(FERRO))
				_caixa(r, Vector3(0.035, 1.15, 0.27), Vector3(x, 0.6, 0), _mat(BRANCO))
				_caixa(r, Vector3(0.045, 0.86, 0.16), Vector3(x, 0.6, 0), _mat(Color("#9FC7D8"), 0.25))
			_caixa(r, Vector3(0.05, 0.05, 0.2), Vector3(0.62, 1.2, 0), _mat(Color("#58C46B"), 0.4, true), "Luz")
		"espelho_curvo":
			_cil(r, 0.02, 0.16, Vector3(0, 0.24, -0.06), _mat(FERRO), Vector3(PI / 2, 0, 0))
			var aro := _cil(r, 0.25, 0.03, Vector3(0, 0.24, 0.03), _mat(Color("#F08A24")), Vector3(PI / 2 + 0.25, 0, 0))
			var vidro := _por(aro, _bola(0.23), Vector3(0, 0.012, 0), _mat(Color("#DCEBF2"), 0.05))
			vidro.scale = Vector3(1, 0.32, 1)
			(vidro.material_override as StandardMaterial3D).metallic = 0.85
		"cofre_loja":
			_caixa(r, Vector3(0.56, 0.58, 0.5), Vector3(0, 0.33, 0), _mat(Color("#39495F"), 0.45))
			_caixa(r, Vector3(0.48, 0.5, 0.03), Vector3(0, 0.33, 0.255), _mat(Color("#4D617C"), 0.4))
			for x in [-0.2, 0.2]:
				_cil(r, 0.04, 0.05, Vector3(x, 0.025, 0.16), _mat(FERRO))
				_cil(r, 0.04, 0.05, Vector3(x, 0.025, -0.16), _mat(FERRO))
			_cil(r, 0.075, 0.04, Vector3(-0.06, 0.38, 0.285), _mat(Color("#D9C27A"), 0.3), Vector3(PI / 2, 0, 0))
			for k in 3:
				_caixa(r, Vector3(0.2, 0.022, 0.022), Vector3(0.12, 0.27, 0.3), _mat(Color("#D9C27A"), 0.3)).rotation.z = k * PI / 3.0
		TROFEU:
			_caixa(r, Vector3(0.7, 0.42, 0.04), Vector3(0, 0.21, -0.02), _mat(Color("#6B4326"), 0.7))
			_caixa(r, Vector3(0.6, 0.32, 0.02), Vector3(0, 0.21, 0.005), _mat(Color("#7B3FA6"), 0.8))
			for l: float in [-1.0, 1.0]:
				var b := _por(r, _bola(0.1), Vector3(0.1 * l, 0.24, 0.03), _mat(Color("#F2C04A"), 0.25))
				b.scale = Vector3(1.3, 0.5, 0.4)
				b.rotation.z = -0.3 * l
				var ponta := _por(r, _bola(0.05), Vector3(0.23 * l, 0.265, 0.03), _mat(Color("#F2C04A"), 0.25))
				ponta.scale = Vector3(1.2, 0.7, 0.5)
				ponta.rotation.z = 0.7 * l
			_caixa(r, Vector3(0.24, 0.05, 0.01), Vector3(0, 0.1, 0.02), _mat(Color("#F2C04A"), 0.3))
	return r


static func _bola(raio: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 14
	s.rings = 7
	return s
