class_name VidaPraia
extends Node
## As cenas de quem não está só passando: a praia inteira e os bancos da praça. Cada lugar (âncora) tem a cena da hora:
## de dia, família na toalha, roda de amigos, altinha, vôlei, criança no castelo, dono jogando bola pro cachorro e gente
## no quiosque; no pôr do sol, casais olhando o mar; de noite, um luau ou outro. Só existe a que está por perto, e o total
## de gente é o da densidade. Troca de cena acontece longe dos olhos; se você está vendo, o pessoal levanta e vai embora
## andando.
## O jogador entra na altinha (e guarda o recorde) e pode chamar a turma pra loja: eles vão mesmo, como freguesia comum.

const RAIO := 130.0
const CONVITES := 3  # por dia
const VIAGEM := [26.0, 44.0]  # segundos da areia até a loja
const G := 7.0  # a bola da praia cai devagar: dá tempo de ler
const META := 10  # toques que fazem a roda querer lanchar com você
const PANOS := ["#E8483F", "#3F8FD0", "#F2C22E", "#4CB08A", "#F28AA5", "#8E7CC3", "#FF8A4C", "#5FC2D0"]

var vida: VidaCidade
var gente: Array[Pessoa] = []
var caes: Array[Bicho] = []
var ancoras: Array[Dictionary] = []
var jogo := {}  # a altinha do jogador: {a, toques, onde, ...}
var chegando: Array[Dictionary] = []  # turmas convidadas a caminho da loja: {t, n}

var _dono := {}  # Pessoa -> âncora
var _rng := RandomNumberGenerator.new()
var _marca: MeshInstance3D
var _placar: Label3D
var _fogo: OmniLight3D
var _q := 0


static func estado() -> Dictionary:
	var e := Jogo.extra("vida")
	if not e.has("altinha"):
		e.merge({"altinha": 0, "dia": 0, "convites": 0, "chamou_pela_bola": false})
	if int(e["dia"]) != Jogo.dia:
		e.merge({"dia": Jogo.dia, "convites": 0, "chamou_pela_bola": false}, true)
	return e


func montar() -> void:
	VidaCidade.sortear(_rng, 5)
	var cena: Node = (load("res://assets/modelos/vida/praia.glb") as PackedScene).instantiate()
	var m := MalhasVida.material_coisas(PANOS)
	var fogo := StandardMaterial3D.new()
	fogo.vertex_color_use_as_albedo = true
	fogo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		vida.multidao.criar("p_" + str(mi.name), mi.mesh, fogo if str(mi.name) == "fogo" else m, 40)
	cena.free()
	var anel := TorusMesh.new()
	anel.inner_radius = 0.62
	anel.outer_radius = 0.78
	anel.rings = 24
	anel.ring_segments = 4
	_marca = MeshInstance3D.new()
	_marca.mesh = anel
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color("#FFD75A")
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marca.material_override = mm
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marca.visible = false
	vida.add_child(_marca)
	_placar = MiniJogo.letreiro("", 60)
	_placar.pixel_size = 0.005
	_placar.visible = false
	vida.add_child(_placar)
	_fogo = OmniLight3D.new()
	_fogo.light_color = Color("#FF9A45")
	_fogo.omni_range = 9.0
	_fogo.light_energy = 2.2
	_fogo.visible = false
	vida.add_child(_fogo)
	_achar_ancoras()


func _achar_ancoras() -> void:
	ancoras.clear()
	var p := Vias.pontos
	for v: Array in p["guarda_sol"]:
		_ancora("guarda_sol", [v[0], v[1], float(v[2]) + PI])  # o conjunto deu meia-volta pro mar (Cidade.lugar_do_item)
	for v: Array in p["quadra_volei"]:
		_ancora("quadra", v)
	for v: Array in p["quiosque_orla"]:
		_ancora("quiosque", v)
	for v: Array in p["banco_praca"]:
		_ancora("banco", v)
	# o resto da areia, espalhado e sempre no mesmo lugar: sem tocar no que já existe nem na linha de quem caminha
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 4127
	var fixos: Array = p["guarda_sol"] + p["quadra_volei"] + p["posto_salva_vidas"]
	var tipos := ["familia", "roda", "casal", "altinha", "familia", "cachorro", "casal", "roda", "carrinho"]
	var x := -432.0
	var k := 0
	while x < 432.0:
		x += sorte.randf_range(15.0, 23.0)
		for tentativa in 6:
			var q := Vector2(x + sorte.randf_range(-3, 3), sorte.randf_range(-76.0, -31.0))
			var tipo: String = tipos[k % tipos.size()]
			if tipo == "carrinho":
				q.y = -28.5
			var folga := fixos.all(func(f: Array) -> bool: return Vector2(f[0], f[1]).distance_to(q) > 9.5)
			for i in Vias.passeios_perto(q, 6.0):
				folga = folga and (Vias.p_tipo[i] != Vias.AREIA or Vias.perto(Vias.p_pts[i], Vias.p_ac[i], q).y > (4.2 if tipo in ["altinha", "cachorro"] else 2.8))
			if folga:
				_ancora(tipo, [q.x, q.y, sorte.randf_range(-0.35, 0.35)])
				break
		k += 1
	x = -400.0
	while x < 420.0:  # criançada na beira do mar
		_ancora("mar", [x, -92.0, 0.0])
		x += 62.0


func _ancora(tipo: String, v: Array) -> void:
	for id: String in Dados.imperio.get("praias", {}):  # o ponto do quiosque fica livre
		var q: Array = Dados.imperio["praias"][id]["pos"]
		if absf(float(v[0]) - float(q[0])) < 11.0 and absf(float(v[1]) - float(q[2])) < 13.0:
			return
	ancoras.append({"id": ancoras.size(), "tipo": tipo, "p": Vector2(v[0], v[1]), "giro": float(v[2]), "cena": "", "gente": [], "coisas": [], "cao": null, "bola": {}, "t": 0.0, "levou": false})


func limpar() -> void:
	for a in ancoras:
		_desmontar(a)
	_acabar_jogo(false)


# --- Que cena é a desta hora ------------------------------------------------------------------------------------

func periodo() -> String:
	if vida.noite() > 0.5:
		return "noite"
	return "tarde" if vida.hora() > 16.5 else "dia"


func _cena_de(a: Dictionary) -> String:
	if vida.chovendo():
		return ""
	var sorte := float(absi(hash(Vector3i(a["id"], Jogo.dia, periodo().length()))) % 1000) / 1000.0
	var tipo: String = a["tipo"]
	var cheia := vida.praia_cheia()
	match periodo():
		"dia":
			if tipo == "banco":
				return "banco" if sorte < 0.6 else ""
			return tipo if sorte < 0.35 + cheia * 0.6 else ""
		"tarde":
			if tipo == "banco":
				return "banco" if sorte < 0.7 else ""
			if tipo in ["quadra", "quiosque", "altinha", "cachorro", "carrinho"]:
				return tipo if sorte < 0.85 else ""
			return ("casal" if int(sorte * 1000.0) % 3 != 0 else "roda") if tipo != "mar" and sorte < 0.62 else ""
	if tipo == "banco":
		return "banco" if sorte < 0.25 else ""
	if tipo == "quiosque":
		return tipo if sorte < 0.5 else ""
	return "luau" if tipo in ["roda", "altinha"] and sorte < 0.4 else ""


func ajustar(primeira: bool) -> void:
	var teto := int(vida.nivel()["praia"])
	var perto := []
	for a in ancoras:
		var d: float = a["p"].distance_to(vida.olho)
		a["d"] = d
		if d < RAIO:
			perto.append(a)
		elif a["cena"] != "" and d > RAIO * 1.15:
			_desmontar(a)
	perto.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["d"] < y["d"])
	var n := 0
	for a: Dictionary in perto:
		var quer := _cena_de(a) if not a["levou"] and n < teto else ""
		if quer != a["cena"]:
			var escondida: bool = primeira or a["d"] > 62.0 or not vida.na_vista(a["p"], 5.0)
			if a["cena"] != "" and jogo.get("a", {}) != a:
				if escondida:
					_desmontar(a)
				elif a["cena"] != "quadra":
					levantar(a)
			if a["cena"] == "" and quer != "" and escondida:
				_montar(a, quer)
		n += a["gente"].size()


func _desmontar(a: Dictionary) -> void:
	for p: Pessoa in a["gente"]:
		gente.erase(p)
		_dono.erase(p)
	if a["cao"] != null:
		caes.erase(a["cao"])
	a.merge({"cena": "", "gente": [], "coisas": [], "cao": null, "bola": {}}, true)


## Guardam as coisas e vão embora andando, como qualquer um da rua.
func levantar(a: Dictionary, pra_loja := false) -> void:
	for p: Pessoa in a["gente"]:
		gente.erase(p)
		_dono.erase(p)
		var melhor := Vector3(-1, 0, INF)
		for i in Vias.passeios_perto(p.pos, 34.0):
			if Vias.p_tipo[i] == Vias.TRAVESSIA:
				continue
			var q := Vias.perto(Vias.p_pts[i], Vias.p_ac[i], p.pos)
			if q.y < melhor.z:
				melhor = Vector3(i, q.x, q.y)
		if melhor.x < 0:
			continue
		p.pas = int(melhor.x)
		p.s = melhor.y
		p.dir = 1 if p.pos.x < vida.no_mapa(vida.loja.nascer).x else -1
		p.deitar = 0.0
		p.sobe = 0.0
		p.giro_alvo = INF
		p.postura(Pessoa.EM_PE)
		p.lider = null
		p.lado = _rng.randf_range(0.2, 0.5)
		p.rota = PackedVector2Array([vida.povo._pe_da_calcada(p)])
		p.ri = 0
		p.depois = "volta"
		p.estado = Pessoa.ROTA
		p.banhista = MalhasVida.gente[p.modelo].get("praia", false) or not pra_loja
		p.falou = 20.0
		vida.povo.gente.append(p)
	if a["cao"] != null and not a["gente"].is_empty():
		var b: Bicho = a["cao"]
		caes.erase(b)
		b.dono = a["gente"][0]
		b.dono.pet = b
		b.estado = Bicho.SEGUE
		vida.bichos.bichos.append(b)
		a["cao"] = null
	a["gente"] = []
	_desmontar(a)


# --- Montar uma cena ------------------------------------------------------------------------------------------------

func _la(a: Dictionary, x: float, z: float) -> Vector2:
	return a["p"] + Vector2(x, z).rotated(-float(a["giro"]))


func _alguem(a: Dictionary, onde: Vector2, giro: float, crianca := false, modelo := "") -> Pessoa:
	var p := vida.povo.nova(modelo, crianca, periodo() != "noite")
	vida.povo.gente.erase(p)
	p.estado = Pessoa.CENA
	p.banhista = true
	p.pos = onde
	p.giro = giro
	p.y = vida.altura(onde)
	p.t = _rng.randf_range(0.0, 6.0)
	a["gente"].append(p)
	gente.append(p)
	_dono[p] = a
	return p


## O quadril em `q`, a `h` metros do chão: sentada, reclinada ou deitada.
func _acomodar(p: Pessoa, q: Vector2, h: float, giro: float, deitar: float, pose: int) -> void:
	var bacia := float(MalhasVida.gente[p.modelo]["quadril"]) * p.escala
	var atras := Vector2(sin(giro), cos(giro)) * bacia * sin(deitar)
	p.pos = q - atras
	p.giro = giro
	p.deitar = deitar
	p.sobe = h - bacia * cos(deitar)
	p.y = vida.altura(q) + p.sobe
	p.pose = pose
	p.pose_alvo = pose
	p.peso = 0.98


func _coisa(a: Dictionary, qual: String, q: Vector2, giro := 0.0, cor := -1, h := 0.0) -> void:
	a["coisas"].append(["p_" + qual, Transform3D(Basis(Vector3.UP, giro), Vector3(q.x, vida.altura(q) + h, q.y)), Color(0, 0, 0, float(cor if cor >= 0 else _rng.randi() % PANOS.size()))])


func _montar(a: Dictionary, cena: String) -> void:
	a["cena"] = cena
	a["t"] = 0.0
	var g: float = a["giro"]
	var n := _rng.randi()
	match cena:
		"guarda_sol":  # as cadeiras e a toalha já são do cenário
			if n % 4 != 0:
				_acomodar(_alguem(a, a["p"], g), _la(a, -1.2, 1.25), 0.60, g + PI, 0.62, Pessoa.RECLINADA)
			if n % 3 != 0:
				_acomodar(_alguem(a, a["p"], g), _la(a, 1.8, 0.65), 0.60, g + PI, 0.62, Pessoa.RECLINADA)
			if n % 4 == 0 or n % 5 < 2:
				_acomodar(_alguem(a, a["p"], g), _la(a, 0.1, 1.75), 0.22, g, PI * 0.5, Pessoa.DEITADA)
		"familia":
			_coisa(a, "guarda_sol", _la(a, 0.0, 0.0), g)
			_coisa(a, "toalha", _la(a, -0.75, 0.7), g)
			_coisa(a, "cadeira", _la(a, 0.75, 0.5), g)
			_coisa(a, "caixa_termica", _la(a, 1.5, -0.3), g + 0.4)
			_acomodar(_alguem(a, a["p"], g), _la(a, -0.75, 0.6), 0.22, g, PI * 0.5, Pessoa.DEITADA)
			_acomodar(_alguem(a, a["p"], g), _la(a, 0.75, 0.45), 0.42, g, 0.25, Pessoa.SENTADA)
			_coisa(a, "castelo", _la(a, 0.3, -1.9), g)
			var filho := _alguem(a, a["p"], g, true)
			_acomodar(filho, _la(a, -0.55, -1.9), 0.13, g - PI * 0.5, 0.0, Pessoa.COMENDO)
		"roda":
			var k := 3 + n % 3
			_coisa(a, "caixa_termica", a["p"], g)
			for i in k:
				var t := g + TAU * i / k
				var q: Vector2 = a["p"] + Vector2(sin(t), cos(t)) * 1.35
				_acomodar(_alguem(a, q, t), q, 0.13, t, 0.0, Pessoa.SENTADA)
				if i % 2 == 0:
					_coisa(a, "coco", q + Vector2(cos(t), -sin(t)) * 0.5, t)
		"casal":
			_coisa(a, "toalha", _la(a, -0.45, 0.2), g)
			_coisa(a, "toalha", _la(a, 0.5, 0.2), g)
			for x: float in [-0.4, 0.4]:
				_acomodar(_alguem(a, a["p"], g), _la(a, x, 0.2), 0.17, g - x * 0.25, 0.0, Pessoa.SENTADA)
			if n % 3 == 0:
				_coisa(a, "coco", _la(a, 1.1, 0.0), g)
		"altinha":
			for i in 4:
				var t := TAU * i / 4.0 + g
				_alguem(a, a["p"] + Vector2(sin(t), cos(t)) * 2.3, t)
			a["bola"] = {"de": Vector3.ZERO, "ate": Vector3.ZERO, "t": 9.0, "dur": 1.0, "quem": 0}
		"quadra":
			for q: Vector2 in [Vector2(-5.2, 1.8), Vector2(-2.6, -1.7), Vector2(5.2, -1.8), Vector2(2.6, 1.7)]:
				var p := _alguem(a, _la(a, q.x, q.y), g + (-PI * 0.5 if q.x < 0 else PI * 0.5))
				p.rota = PackedVector2Array([p.pos, p.pos])  # [casa, alvo]
				p.vel = 3.0
			a["bola"] = {"de": Vector3.ZERO, "ate": Vector3.ZERO, "t": 9.0, "dur": 1.0, "quem": 0}
		"cachorro":
			var dono := _alguem(a, a["p"], g)
			var b := vida.bichos.novo("cachorro")
			vida.bichos.bichos.erase(b)
			b.pos = _la(a, 0.8, -0.4)
			b.y = vida.altura(b.pos)
			b.estado = Bicho.PARADO
			b.casa = b.pos
			a["cao"] = b
			caes.append(b)
			dono.t = 1.0
			a["bola"] = {"de": Vector3.ZERO, "ate": Vector3.ZERO, "t": 0.0, "dur": 1.0, "fase": "espera"}
		"carrinho":
			_coisa(a, "carrinho", a["p"], 0.0)
			_alguem(a, a["p"] + Vector2(0.0, 0.95), 0.0)
			if n % 3 != 0:
				_alguem(a, a["p"] + Vector2(-0.3, -1.05), PI).postura(Pessoa.COMENDO)
			if n % 3 == 1:
				_alguem(a, a["p"] + Vector2(0.5, -1.2), PI + 0.4)
		"mar":
			for i in 2 + n % 2:
				var p := _alguem(a, a["p"] + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-2, 1)), 0.0, i < 2)
				p.vel = 2.4
				p.rota = PackedVector2Array([p.pos, p.pos])
		"quiosque":
			var mesas := [0, 1, 2, 3, 4, 5]
			for i in 1 + n % 2 + int(vida.praia_cheia() > 0.7):
				var t: float = mesas.pop_at(_rng.randi() % mesas.size()) * PI / 3.0
				var mesa: Vector2 = a["p"] + Vector2(cos(t), -sin(t)) * 3.3
				for s: float in [-1.0, 1.0]:
					if s > 0.0 and _rng.randf() < 0.3:
						continue
					var q: Vector2 = a["p"] + Vector2(cos(t + s * 0.32), -sin(t + s * 0.32)) * 3.5 + Vector2(cos(t), -sin(t)) * 0.2
					var d := mesa - q
					_acomodar(_alguem(a, q, 0.0), q, 0.83, atan2(-d.x, -d.y), 0.0, Pessoa.COMENDO if _rng.randf() < 0.5 else Pessoa.SENTADA)
				_coisa(a, "coco", mesa, 0.0, -1, 0.83)
		"banco":
			for x: float in ([-0.4, 0.4] if n % 5 < 3 else [0.4]):
				_acomodar(_alguem(a, a["p"], g), _la(a, x, 0.08), 0.60, g + PI, 0.0, Pessoa.SENTADA)
			if n % 4 == 0:
				var b := vida.bichos.novo("cachorro")
				vida.bichos.bichos.erase(b)
				b.pos = _la(a, 1.25, 0.35)
				b.giro = g + PI
				b.y = vida.altura(b.pos)
				b.estado = Bicho.PARADO
				b.pose_alvo = Bicho.DEITADO if n % 8 == 0 else Bicho.SENTADO
				a["cao"] = b
				caes.append(b)
		"luau":
			_coisa(a, "fogueira", a["p"], g)
			var k := 4 + n % 2
			for i in k:
				var t := g + TAU * i / k
				var q: Vector2 = a["p"] + Vector2(sin(t), cos(t)) * 1.75
				var p := _alguem(a, q, t)
				if i == 1:
					p.postura(Pessoa.DANCA)
				else:
					_acomodar(p, q, 0.13, t, 0.0, Pessoa.SENTADA)
				if i == 0:
					a["coisas"].append(["p_violao", Transform3D(Basis(Vector3.UP, t + PI * 0.5) * Basis(Vector3.RIGHT, 0.0) * Basis(Vector3.BACK, 1.2), Vector3(q.x - sin(t) * 0.24, vida.altura(q) + 0.42, q.y - cos(t) * 0.24)), Color(0, 0, 0, 0)])


# --- Viver --------------------------------------------------------------------------------------------------------------

func passo(dt: float) -> void:
	_q += 1
	_passar_convites(dt)
	var fogo: Dictionary = {}
	for a in ancoras:
		if a["cena"] == "":
			continue
		if a["cena"] == "luau" and (fogo.is_empty() or a["p"].distance_squared_to(vida.olho) < fogo["p"].distance_squared_to(vida.olho)):
			fogo = a
		var longe: bool = a["p"].distance_to(vida.olho) > 70.0
		if longe and (_q + int(a["id"])) % 4 != 0:
			continue
		var d := dt * 4.0 if longe else dt
		a["t"] += d
		match str(a["cena"]):
			"altinha":
				if jogo.get("a", {}) == a:
					_jogar(a, dt)
				else:
					_altinha(a, d)
			"quadra": _volei(a, d)
			"cachorro": _buscar(a, d)
			"mar": _no_mar(a, d)
			_: _conversa(a, d)
		for p: Pessoa in a["gente"]:
			p.dist = p.pos.distance_to(vida.olho)
			if p.sobe == 0.0 and p.deitar == 0.0:
				p.y = vida.altura(p.pos)
			p.falou = maxf(0.0, p.falou - d)
			p.animar(d, float(p.devendo))
			p.devendo = 0.0
		if a["cao"] != null and a["cena"] != "cachorro":
			(a["cao"] as Bicho).animar(d, 0.0)
	_fogo.visible = not fogo.is_empty() and fogo["p"].distance_to(vida.olho) < 45.0
	if _fogo.visible:
		_fogo.position = Vector3(fogo["p"].x, vida.altura(fogo["p"]) + 0.9, fogo["p"].y)
		_fogo.light_energy = 2.2 + (0.0 if Acesso.calma else sin(a_tempo() * 9.0) * 0.25)


func a_tempo() -> float:
	return float(_q) / 60.0


func _andar_ate(p: Pessoa, alvo: Vector2, v: float, dt: float) -> bool:
	var d := alvo - p.pos
	var l := d.length()
	if l < 0.08:
		return true
	var anda := minf(l, v * dt)
	p.pos += d / l * anda
	p.devendo += anda
	p.giro_alvo = atan2(-d.x, -d.y)
	return false


## Quem está sentado conversa: ora um fala, ora outro.
func _conversa(a: Dictionary, dt: float) -> void:
	if a["gente"].is_empty():
		return
	for p: Pessoa in a["gente"]:
		if p.pose_alvo in [Pessoa.DEITADA, Pessoa.RECLINADA, Pessoa.DANCA]:
			continue
		p.t -= dt
		if p.t <= 0.0:
			p.t = _rng.randf_range(3.0, 8.0)
			if p.sobe != 0.0:
				p.postura(Pessoa.COMENDO if _rng.randf() < 0.35 else Pessoa.SENTADA)
			else:
				p.postura(Pessoa.CONVERSA if _rng.randf() < 0.6 else Pessoa.EM_PE)


## Onde está a bola agora.
func _bola(b: Dictionary) -> Vector3:
	var k := clampf(float(b["t"]) / float(b["dur"]), 0.0, 1.0)
	var p: Vector3 = (b["de"] as Vector3).lerp(b["ate"], k)
	p.y += 0.5 * G * float(b["dur"]) * float(b["dur"]) * k * (1.0 - k)
	return p


func _lancar(b: Dictionary, de: Vector3, ate: Vector3, dur: float) -> void:
	b["de"] = de
	b["ate"] = ate
	b["dur"] = dur
	b["t"] = 0.0


func _chuta(p: Pessoa) -> void:
	p.fase = PI * 0.5
	p.forca = 1.1


func _altinha(a: Dictionary, dt: float) -> void:
	var b: Dictionary = a["bola"]
	b["t"] += dt
	var l: Array = a["gente"]
	if float(b["t"]) >= float(b["dur"]):
		var de: Pessoa = l[int(b["quem"])]
		if a["t"] > dt * 1.5:
			_chuta(de)
		b["quem"] = (int(b["quem"]) + 1 + _rng.randi() % 3) % l.size()
		var pra: Pessoa = l[b["quem"]]
		var pd := Vector2(-sin(de.giro), -cos(de.giro)) * 0.35
		var pp := Vector2(-sin(pra.giro), -cos(pra.giro)) * 0.35
		_lancar(b, Vector3(de.pos.x + pd.x, de.y + 0.45, de.pos.y + pd.y), Vector3(pra.pos.x + pp.x, pra.y + 0.45, pra.pos.y + pp.y), _rng.randf_range(1.1, 1.6))
	for p: Pessoa in l:
		p.olhar(a["p"])


func _volei(a: Dictionary, dt: float) -> void:
	var b: Dictionary = a["bola"]
	b["t"] += dt
	var l: Array = a["gente"]
	if float(b["t"]) >= float(b["dur"]):
		var quem: int = b["quem"]
		var de: Pessoa = l[quem]
		var lado := 0 if quem < 2 else 2  # 0/1 de um lado da rede, 2/3 do outro
		var passa := int(b.get("toques", 0)) >= 1 or _rng.randf() < 0.45
		var novo := (2 - lado) + _rng.randi() % 2 if passa else lado + (1 - (quem - lado))
		b["toques"] = 0 if passa else 1
		var s := -1.0 if novo < 2 else 1.0
		var q := _la(a, s * _rng.randf_range(1.6, 6.6), _rng.randf_range(-3.0, 3.0))
		b["quem"] = novo
		(l[novo] as Pessoa).rota[1] = q
		_lancar(b, Vector3(de.pos.x, de.y + 1.75, de.pos.y), Vector3(q.x, vida.altura(q) + 1.7, q.y), _rng.randf_range(1.35, 1.75) if passa else 1.25)
	var falta := float(b["dur"]) - float(b["t"])
	for i in l.size():
		var p: Pessoa = l[i]
		var alvo: Vector2 = p.rota[1] if i == int(b["quem"]) else p.rota[0]
		var chegou := _andar_ate(p, alvo, 3.4 if i == int(b["quem"]) else 1.6, dt)
		if chegou:
			var q := _bola(b)
			p.olhar(Vector2(q.x, q.z))
		p.postura(Pessoa.BRACOS if i == int(b["quem"]) and falta < 0.55 else Pessoa.EM_PE)


## O dono joga, o cachorro busca.
func _buscar(a: Dictionary, dt: float) -> void:
	var b: Bicho = a["cao"]
	var dono: Pessoa = a["gente"][0]
	var bola: Dictionary = a["bola"]
	b.dist = b.pos.distance_to(vida.olho)
	b.carinho = maxf(0.0, b.carinho - dt)
	var andou := 0.0
	bola["t"] += dt
	var chao: Vector3 = bola["ate"]
	match str(bola["fase"]):
		"espera":
			b.pose_alvo = Bicho.BRINCA if float(bola["t"]) > 1.2 else Bicho.SENTADO
			dono.olhar(b.pos)
			b.giro = lerp_angle(b.giro, atan2(-(dono.pos - b.pos).x, -(dono.pos - b.pos).y), minf(1.0, dt * 5.0))
			if float(bola["t"]) > 2.6 and b.carinho <= 0.0:
				var q := _la(a, _rng.randf_range(-3.0, 3.0), _rng.randf_range(-8.0, -5.5))
				dono.olhar(q)
				dono.postura(Pessoa.ACENO)
				_lancar(bola, Vector3(dono.pos.x, dono.y + 1.4, dono.pos.y), Vector3(q.x, vida.altura(q) + 0.12, q.y), 1.2)
				bola["fase"] = "vai"
		"vai":
			b.pose_alvo = Bicho.EM_PE
			if float(bola["t"]) > 0.5:
				dono.postura(Pessoa.EM_PE)
				andou = b.ir(Vector2(chao.x, chao.z), 4.6, dt)
			if b.pos.distance_to(Vector2(chao.x, chao.z)) < 0.25 and float(bola["t"]) >= float(bola["dur"]):
				bola["fase"] = "volta"
		"volta":
			andou = b.ir(b.casa, 3.4, dt)
			if b.pos.distance_to(b.casa) < 0.15:
				bola["fase"] = "espera"
				bola["t"] = 0.0
				if b.dist < 14.0 and _rng.randf() < 0.4:
					vida.latir(b)
	b.animar(dt, andou)
	b.y = vida.altura(b.pos)


func _no_mar(a: Dictionary, dt: float) -> void:
	for p: Pessoa in a["gente"]:
		if _andar_ate(p, p.rota[1], p.vel, dt):
			p.postura(Pessoa.BRACOS if p.crianca else Pessoa.EM_PE)
			p.t -= dt
			if p.t <= 0.0:
				p.t = _rng.randf_range(0.6, 3.0)
				p.rota[1] = a["p"] + Vector2(_rng.randf_range(-4.5, 4.5), _rng.randf_range(-3.0, 2.0))
		else:
			p.postura(Pessoa.EM_PE)


# --- Desenhar -------------------------------------------------------------------------------------------------------------

func desenhar() -> void:
	var m := vida.multidao
	for a in ancoras:
		if a["cena"] == "" or not vida.na_vista(a["p"], 7.0):
			continue
		var d: float = a["p"].distance_to(vida.olho)
		for c: Array in a["coisas"]:
			m.por(c[0], c[1], c[2])
			if d < 26.0:
				vida._por_sombra(c[1], 0.5, 0.5, 0.25, 0.35)
		for p: Pessoa in a["gente"]:
			vida.por_pessoa(p)
			if d < 30.0 and p.deitar == 0.0 and p.sobe < 0.0:
				vida._por_sombra(Transform3D(Basis(Vector3.UP, p.giro), Vector3(p.pos.x, p.y - p.sobe, p.pos.y)), 0.55, 0.8, 0.18, 0.45)
		if a["cena"] == "luau":
			var o := Transform3D(Basis(Vector3.UP, a_tempo() * 2.0), Vector3(a["p"].x, vida.altura(a["p"]), a["p"].y))
			var s := 1.0 if Acesso.calma else 1.0 + sin(a_tempo() * 11.0) * 0.12
			m.por("p_fogo", Transform3D(o.basis * Basis.from_scale(Vector3(1.0, s, 1.0)), o.origin), Color(0, 0, 0, 0))
		if not a["bola"].is_empty() and d < 80.0:
			var q := _bola(a["bola"])
			if a["cena"] == "cachorro" and a["bola"]["fase"] in ["volta", "espera"]:
				var c: Bicho = a["cao"]
				q = Vector3(c.pos.x - sin(c.giro) * 0.42 * c.escala, c.y + 0.36 * c.escala, c.pos.y - cos(c.giro) * 0.42 * c.escala)
			var gira := Basis(Vector3(1, 0, 0.3).normalized(), a_tempo() * 7.0)
			m.por("p_bola", Transform3D(gira if a["cena"] != "cachorro" else gira * Basis.from_scale(Vector3.ONE * 0.55), q), Color(0, 0, 0, 0))
			if d < 40.0:
				vida._por_sombra(Transform3D(Basis(), Vector3(q.x, vida.altura(Vector2(q.x, q.z)), q.z)), 0.16, 0.16, 0.12, 0.4)
	for b in caes:
		if b.pos.distance_to(vida.olho) < 90.0 and vida.na_vista(b.pos, 1.0):
			m.por("cachorro", b.transform(), b.dados())
			if b.dist < 30.0:
				vida._por_sombra(b.transform(), 0.34 * b.escala, 0.6 * b.escala, 0.12, 0.5)


# --- O jogador entra na brincadeira --------------------------------------------------------------------------------------------

## O que dá pra fazer com esta pessoa ("" = só cumprimentar).
func convite(p: Pessoa) -> String:
	var a: Dictionary = _dono.get(p, {})
	if a.is_empty():
		return ""
	if a["cena"] == "altinha" and jogo.is_empty():
		return "vida_altinha_entrar"
	if _pode_convidar(a):
		return "vida_convidar"
	return ""


func _pode_convidar(a: Dictionary) -> bool:
	return a["cena"] in ["roda", "casal", "luau", "familia"] and Jogo.fase == "aberta" and not a.has("nao") and int(estado()["convites"]) < CONVITES and chegando.is_empty()


func tocar(p: Pessoa, _j: Jogador) -> bool:
	var a: Dictionary = _dono.get(p, {})
	if a.is_empty():
		return false
	if a["cena"] == "altinha" and jogo.is_empty():
		_comecar_jogo(a)
		return true
	if _pode_convidar(a):
		var topa := _rng.randf() < 0.35 + Jogo.reputacao * 0.11
		var cabeca := Vector3(p.pos.x, p.y + 1.5, p.pos.y)
		if topa:
			estado()["convites"] = int(estado()["convites"]) + 1
			vida.dizer(cabeca, Dados.t("vida_convite_sim_%d" % (1 + _rng.randi() % 2)))
			Visuais.tocar("comemoracao", -14.0)
			_vao_pra_loja(a)
		else:
			a["nao"] = true
			vida.dizer(cabeca, Dados.t("vida_convite_nao_%d" % (1 + _rng.randi() % 2)))
		return true
	return false


func _vao_pra_loja(a: Dictionary) -> void:
	chegando.append({"t": _rng.randf_range(VIAGEM[0], VIAGEM[1]), "n": clampi(a["gente"].size(), 2, 4), "espera": 60.0})
	a["levou"] = true
	levantar(a, true)
	Progressao.ganhar("convite_praia")
	Eventos.avisar(Dados.t("vida_convite_aviso", {"n": chegando[-1]["n"]}), "bom")


## A turma convidada chega como qualquer turma: pela calçada, na fila, se houver lugar.
func _passar_convites(dt: float) -> void:
	if chegando.is_empty():
		return
	var c: Dictionary = chegando[0]
	c["t"] -= dt
	if c["t"] > 0.0:
		return
	var loja := vida.loja
	c["espera"] -= dt
	if Jogo.fase != "aberta" or c["espera"] <= 0.0:
		chegando.clear()
		return
	var n: int = c["n"]
	if loja.clientes.size() + n > loja.max_clientes() + 1:
		return
	chegando.clear()
	if loja is LojaVarejo:
		for k in n:
			loja._novo_cliente()
	elif not loja.receitas_pra_pedir().is_empty():
		loja.chegar_turma(n)


func _comecar_jogo(a: Dictionary) -> void:
	jogo = {"a": a, "toques": 0, "pra_voce": true, "onde": Vector2.INF}
	_placar.text = Dados.t("vida_altinha_vai")
	_placar.visible = true
	_mandar_pra_voce(a, 2.4)


func _ritmo() -> float:
	return maxf(1.15, 1.95 - int(jogo["toques"]) * 0.035)


func _mandar_pra_voce(a: Dictionary, dur: float) -> void:
	var j := vida.jogador_no_mapa
	var q := j + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.9, 1.5 + minf(int(jogo["toques"]) * 0.05, 0.9))
	q = a["p"] + (q - a["p"]).limit_length(4.2)
	var b: Dictionary = a["bola"]
	var de := _bola(b) if float(b["t"]) < 9.0 else Vector3(a["gente"][0].pos.x, a["gente"][0].y + 0.5, a["gente"][0].pos.y)
	_lancar(b, de, Vector3(q.x, vida.altura(q) + 0.45, q.y), dur)
	jogo["pra_voce"] = true
	jogo["onde"] = q
	_marca.visible = true
	_marca.position = Vector3(q.x, vida.altura(q) + 0.06, q.y)


func _jogar(a: Dictionary, dt: float) -> void:
	var b: Dictionary = a["bola"]
	b["t"] += dt
	for p: Pessoa in a["gente"]:
		var q := _bola(b)
		p.olhar(Vector2(q.x, q.z))
	var bola := _bola(b)
	_placar.position = Vector3(a["p"].x, vida.altura(a["p"]) + 3.1, a["p"].y)
	if vida.jogador_no_mapa.distance_to(a["p"]) > 9.0:
		_acabar_jogo()
		return
	if jogo["pra_voce"]:
		_marca.scale = Vector3.ONE * lerpf(1.7, 1.0, clampf(float(b["t"]) / float(b["dur"]), 0.0, 1.0))
	if float(b["t"]) < float(b["dur"]):
		return
	if jogo["pra_voce"]:
		if vida.jogador_no_mapa.distance_to(jogo["onde"]) > 1.0:
			_acabar_jogo()
			return
		jogo["toques"] = int(jogo["toques"]) + 1
		_placar.text = str(jogo["toques"])
		Visuais.tocar("bola_quica", -6.0, minf(0.9 + int(jogo["toques"]) * 0.03, 1.6))
		jogo["pra_voce"] = false
		_marca.visible = false
		var pra: Pessoa = a["gente"][_rng.randi() % a["gente"].size()]
		b["quem"] = a["gente"].find(pra)
		_lancar(b, bola, Vector3(pra.pos.x, pra.y + 0.45, pra.pos.y), _ritmo() * 0.8)
	else:
		_chuta(a["gente"][int(b["quem"])])
		_mandar_pra_voce(a, _ritmo())


func _acabar_jogo(conta := true) -> void:
	if jogo.is_empty():
		return
	var a: Dictionary = jogo["a"]
	var n := int(jogo["toques"])
	jogo = {}
	_marca.visible = false
	var tw := _placar.create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(func(): _placar.visible = not jogo.is_empty())
	a["bola"]["t"] = 9.0
	if not conta:
		return
	var e := estado()
	var recorde := n > int(e["altinha"])
	if recorde:
		e["altinha"] = n
	Eventos.avisar(Dados.t("vida_altinha_recorde" if recorde else "vida_altinha_fim", {"n": n, "r": int(e["altinha"])}), "bom" if recorde else "info")
	if n >= 4:
		Progressao.ganhar("altinha")
	if n >= META and not bool(e["chamou_pela_bola"]) and Jogo.fase == "aberta" and chegando.is_empty():
		e["chamou_pela_bola"] = true
		vida.dizer(Vector3(a["p"].x, vida.altura(a["p"]) + 1.9, a["p"].y), Dados.t("vida_altinha_convite"))
		_vao_pra_loja(a)
