class_name Sucatas
extends Node3D
## O que a oficina de robôs põe na rua: os montes de sucata do dia (seis, na calçada perto da loja) e a porta do clube secreto, num
## beco que só quem tem o convite sabe abrir. Também ouve os consertos da bancada, que às vezes deixam uma peça sobrando.
## Só aparece depois que o jogador usou a estação de robótica pela primeira vez.

const QUANTAS := 6
const VER := 46.0
const AVISAR := 15.0

var loja: Loja
var _t := 0.0
var _montes := {}  # chave -> Node3D
var _porta: Node3D
var _avisou := {}
var _dia := -1
var _pontos: Array = []


static func criar(p_loja: Loja) -> Sucatas:
	var s := Sucatas.new()
	s.name = "Sucatas"
	s.loja = p_loja
	return s


func _ready() -> void:
	Eventos.servico_feito.connect(func(id: String, nota: String): Robotica.sobra_do_conserto(id, nota))


static func tem_cidade() -> bool:
	return bool((Dados.config.get("cidade", {}) as Dictionary).get("ligada", true))


static func _centro() -> Vector3:
	return Cidade.da_matriz().affine_inverse().origin


## Os lugares dos montes de hoje: [[x, y, z, giro]], no espaço da matriz.
static func lugares() -> Array:
	var rng := Robotica._sorte("montes")
	var r := []
	for k in QUANTAS:
		var p := Missoes.sortear_ponto("calcada", rng, _centro(), 14.0 + 9.0 * k, 34.0 + 16.0 * k, r)
		if not p.is_empty():
			r.append(p)
	return r


## Sempre o mesmo beco nesta cidade ([] = partida sem cidade).
static func porta_da_arena() -> Array:
	if not tem_cidade():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	return Missoes.sortear_ponto("canto", rng, Vector3.ZERO, 70.0, 150.0)


## O lugar conhecido mais perto da porta: é a pista do convite.
static func pista_da_arena() -> String:
	var p := porta_da_arena()
	if p.is_empty():
		return ""
	var melhor := ""
	var perto := INF
	var lugares_: Dictionary = Missoes.pontos()["figurinhas"]
	for id: String in lugares_:
		var d := Vector2(float(lugares_[id][0]) - float(p[0]), float(lugares_[id][2]) - float(p[2])).length()
		if d < perto:
			perto = d
			melhor = id
	return Dados.t("rob_pista", {"lugar": Dados.t("mv_fig_" + melhor), "n": roundi(perto / 5.0) * 5})


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.4
	if loja.cidade == null or not Jogo.extras.has("robotica") or not bool(Robotica.estado()["kit"]):
		return
	if _dia != Jogo.dia:
		_dia = Jogo.dia
		for k: String in _montes.keys():
			_sumir(k)
		_pontos = lugares()
	var eu := loja.jogador.global_position
	for k in _pontos.size():
		var chave := "m%d" % k
		var q := Missoes.lugar(_pontos[k])
		var d := Vector2(q.x - eu.x, q.z - eu.z).length()
		var tem := d < VER and not (Robotica.sucatas_de_hoje()["pegas"] as Array).has(chave)
		if tem and not _montes.has(chave):
			_montes[chave] = _novo_monte(chave, _pontos[k])
		elif not tem and _montes.has(chave):
			_sumir(chave)
		if tem and d < AVISAR and not _avisou.has("monte"):
			_avisou["monte"] = true
			Eventos.avisar(Dados.t("rob_sucata_perto"), "info")
	_ver_porta(eu)


func _sumir(k: String) -> void:
	if is_instance_valid(_montes[k]):
		loja.mundo_vivo.tirar(_montes[k])
	_montes.erase(k)


func _novo_monte(chave: String, p: Array) -> Node3D:
	var no := Node3D.new()
	no.name = "Monte_" + chave
	add_child(no)
	no.global_position = Missoes.lugar(p)
	no.rotation.y = Missoes.giro(p)
	no.add_child(monte(hash(chave)))
	PontoToque.criar(no, Vector3(1.3, 1.0, 1.1), Vector3(0, 0.45, 0), func(): return Dados.t("rob_vasculhar"), func(_j): abrir_sucata(chave))
	return no


## Um monte de tralha eletrônica: gabinete, monitor, roda, bobina, cabo.
static func monte(semente: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var n := Node3D.new()
	n.add_child(ModeloRobo.macia(Vector3(0.46, 0.34, 0.36), 0.04, Color("#8E949C"), Vector3(-0.28, 0.17, 0.02), 0.5))
	n.add_child(ModeloRobo.macia(Vector3(0.38, 0.26, 0.30), 0.04, Color("#C9B79A"), Vector3(0.24, 0.13, 0.06)))
	var tela := Node3D.new()
	tela.position = Vector3(0.18, 0.37, 0.0)
	tela.rotation = Vector3(-0.35, rng.randf_range(-0.5, 0.5), 0.15)
	tela.add_child(ModeloRobo.macia(Vector3(0.38, 0.28, 0.10), 0.03, Color("#3A3D45")))
	tela.add_child(Forma.caixa(Vector3(0.31, 0.21, 0.01), Color("#35566B"), Vector3(0, 0, 0.052), 0.8))
	n.add_child(tela)
	for k in 3:
		var roda := Forma.cilindro(0.10, 0.07, Color("#2E3440"), Vector3(-0.45 + 0.38 * k, 0.10, 0.27), 0.2)
		roda.rotation = Vector3(PI / 2.0 - 0.35, rng.randf_range(-0.6, 0.6), 0)
		roda.add_child(Forma.cilindro(0.045, 0.076, Color("#C6CCD2"), Vector3.ZERO, 0.7))
		n.add_child(roda)
	for k in 5:
		n.add_child(Forma.caixa(Vector3(0.09, 0.03, 0.07), Color(["#1F7A4D", "#F2B33D", "#D9382E", "#2F6FD6", "#C6CCD2"][k]), Vector3(rng.randf_range(-0.45, 0.45), 0.02 + (0.34 if k < 2 else 0.0), rng.randf_range(0.02, 0.38) if k >= 2 else 0.0)))
	var mola := Forma.cilindro(0.06, 0.16, Color("#D98A3D"), Vector3(-0.30, 0.42, 0.02), 0.7)
	mola.rotation.z = 0.6
	n.add_child(mola)
	return n


func abrir_sucata(chave: String) -> void:
	if loja.tem_tela_aberta():
		return
	var t := TelaSucata.new()
	t.loja = loja
	t.chave = chave
	t.ao_levar = func():
		if _montes.has(chave):
			Efeitos.brilho(self, (_montes[chave] as Node3D).global_position + Vector3(0, 0.6, 0))
			_sumir(chave)
	loja.abrir_tela(t)


# --- A porta do clube -----------------------------------------------------------------------------

func _ver_porta(eu: Vector3) -> void:
	var p := porta_da_arena()
	if p.is_empty():
		return
	var q := Missoes.lugar(p)
	var d := Vector2(q.x - eu.x, q.z - eu.z).length()
	if d < VER and _porta == null:
		_porta = _nova_porta(p)
	elif d > VER + 8.0 and _porta != null:
		_porta.queue_free()
		_porta = null
	if d < AVISAR and bool(Robotica.clube()["convite"]) and not bool(Robotica.clube()["achou"]) and not _avisou.has("porta"):
		_avisou["porta"] = true
		Eventos.avisar(Dados.t("rob_porta_perto"), "bom")


## Um alçapão de aço com um raio pintado: quem não foi convidado só acha que é da companhia de luz.
func _nova_porta(p: Array) -> Node3D:
	var no := Node3D.new()
	no.name = "PortaDoClube"
	add_child(no)
	no.global_position = Missoes.lugar(p)
	no.rotation.y = Missoes.giro(p)
	no.add_child(porta())
	PontoToque.criar(no, Vector3(1.3, 1.9, 0.7), Vector3(0, 0.95, 0), func(): return Dados.t("rob_porta_entrar" if bool(Robotica.clube()["convite"]) else "rob_porta_fechada"), func(_j): entrar_no_clube())
	return no


static func porta() -> Node3D:
	var n := Node3D.new()
	n.add_child(ModeloRobo.macia(Vector3(1.16, 1.86, 0.50), 0.05, Color("#4A5160"), Vector3(0, 0.93, 0)))
	n.add_child(ModeloRobo.macia(Vector3(0.88, 1.60, 0.06), 0.03, Color("#7A8494"), Vector3(0, 0.88, 0.25), 0.6))
	for y in [0.35, 1.42]:
		n.add_child(Forma.caixa(Vector3(0.80, 0.05, 0.03), Color("#F2B33D"), Vector3(0, y, 0.285)))
	for x: Array in [[0.04, 1.08, 0.5, 0.34], [0.03, 0.93, 1.45, 0.24], [0.02, 0.78, 0.5, 0.34]]:  # o raio
		var t := Forma.caixa(Vector3(0.09, x[3], 0.03), Color("#FFD23F"), Vector3(x[0], x[1], 0.29))
		t.rotation.z = -float(x[2])
		n.add_child(t)
	var luz := Forma.esfera(0.05, Color("#9B30FF"), Vector3(0.44, 1.66, 0.28))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#9B30FF")
	m.emission_enabled = true
	m.emission = Color("#9B30FF")
	m.emission_energy_multiplier = 1.6
	luz.material_override = m
	n.add_child(luz)
	return n


func entrar_no_clube() -> void:
	if not bool(Robotica.clube()["convite"]) or loja.tem_tela_aberta():
		return
	if not bool(Robotica.clube()["achou"]):
		Robotica.achar_clube()
		Eventos.avisar(Dados.t("rob_clube_achou"), "bom")
		Visuais.tocar("comemoracao", -4.0)
	var t := TelaRobotica.new()
	t.loja = loja
	t.aba = "clube"
	loja.abrir_tela(t)
