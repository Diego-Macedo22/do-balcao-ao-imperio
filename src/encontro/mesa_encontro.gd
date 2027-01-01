class_name MesaEncontro
extends StaticBody3D
## Uma mesa do encontro (ou o palco do desfile). Começa como marca no chão; o dono monta; dois jogam e a partida aparece no tampo:
## carta voando, peão andando, luta na tela. Quando alguém precisa do dono, o balão dela chama (`momento`).

const TAMANHO := Vector3(1.0, 0.72, 0.8)
const AREA := Vector3(1.5, 1.0, 2.2)  # com os dois bancos e quem senta neles
const PALCO := Vector3(2.0, 1.0, 1.6)
const TAMPO := 0.72
const ALTURA_BANCO := 0.466
const BANCO := 0.72  # z de cada banco
## tela de cada jogo: [centro, tamanho, giro em y, giro em x]
const TELAS := {"console": [[Vector3(0, 0.27, 0.035), Vector2(0.50, 0.28), 0.0, 0.0], [Vector3(0, 0.27, -0.035), Vector2(0.50, 0.28), PI, 0.0]],
	"pc": [[Vector3(0, 0.24, 0.075), Vector2(0.40, 0.24), 0.0, 0.0], [Vector3(0, 0.24, -0.075), Vector2(0.40, 0.24), PI, 0.0]],
	"mobile": [[Vector3(0, 0.085, 0.22), Vector2(0.15, 0.085), 0.0, -0.9], [Vector3(0, 0.085, -0.22), Vector2(0.15, 0.085), PI, -0.9]]}
const CORES := [Color("#D9382E"), Color("#2F6FD6")]

var loja: Loja
var vivo: EncontroVivo
var tipo := "cartas"
var montada := false
var dupla: Array = []  # [Participante, Participante]
var pontos := [0, 0]
var momento: Dictionary = {}  # {tipo, t: quanto falta}
var _placa: Label3D
var _marca: Node3D
var _jogo: Node3D
var _bonecos: Array = []  # por tela: [lutador A, lutador B]
var _t := 0.0
var _lance := 0.0


static func criar(p_vivo: EncontroVivo, p_tipo: String, onde: Vector3, giro: float) -> MesaEncontro:
	var m := MesaEncontro.new()
	m.vivo = p_vivo
	m.loja = p_vivo.loja
	m.tipo = p_tipo
	m.name = "MesaEncontro"
	m.collision_layer = 2
	m.collision_mask = 0
	m.position = onde
	m.rotation.y = giro
	return m


func eh_palco() -> bool:
	return tipo == "cosplay"


func area() -> Vector3:
	return PALCO if eh_palco() else AREA


func _ready() -> void:
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(PALCO.x, 0.3, PALCO.z) if eh_palco() else TAMANHO
	f.shape = b
	f.position.y = b.size.y / 2.0
	add_child(f)
	_marca = Node3D.new()
	var a := area()
	for l: Array in [[Vector3(a.x, 0.012, 0.05), Vector3(0, 0.01, a.z / 2)], [Vector3(a.x, 0.012, 0.05), Vector3(0, 0.01, -a.z / 2)],
			[Vector3(0.05, 0.012, a.z), Vector3(a.x / 2, 0.01, 0)], [Vector3(0.05, 0.012, a.z), Vector3(-a.x / 2, 0.01, 0)]]:
		_marca.add_child(Forma.caixa(l[0], Color("#FFD23F"), l[1], 0.1))
	var fan := Visuais.modelo("oficina", "enc_palco" if eh_palco() else "enc_mesa", "", TAMANHO)
	Forma.fantasma(fan)
	_marca.add_child(fan)
	add_child(_marca)
	_placa = MiniJogo.letreiro("", 44)
	_placa.pixel_size = 0.0042
	_placa.position.y = 1.75 if not eh_palco() else 2.5
	add_child(_placa)
	_escrever()


func montar() -> void:
	if montada:
		return
	montada = true
	collision_layer = 1 | 2
	_marca.queue_free()
	_jogo = Node3D.new()
	add_child(_jogo)
	if eh_palco():
		_jogo.add_child(Visuais.modelo("oficina", "enc_palco", "", PALCO))
	else:
		_jogo.add_child(Visuais.modelo("oficina", "enc_mesa", "", TAMANHO))
		var j := Visuais.modelo("oficina", "enc_" + tipo, "", Vector3(0.9, 0.3, 0.7), {"cru": true})
		j.name = "Jogo"
		j.position.y = TAMPO
		_jogo.add_child(j)
		for s in [-1, 1]:
			var b := Visuais.modelo("loja", "banqueta_servico", "esportes", Vector3(0.38, 0.47, 0.38))
			b.position = Vector3(0, 0, s * BANCO)
			_jogo.add_child(b)
		for t: Array in TELAS.get(tipo, []):
			_bonecos.append(_tela(t))
	Efeitos.pulinho(_jogo)
	Efeitos.poeira(loja, global_position)
	Visuais.tocar_em("obra_confirma", global_position)
	_escrever()
	vivo.montou(self)


## Uma tela com os dois lutadores: blocos que correm, pulam e brilham quando alguém pontua.
func _tela(t: Array) -> Array:
	var raiz := Node3D.new()
	raiz.position = (t[0] as Vector3) + Vector3(0, TAMPO, 0)
	raiz.rotation = Vector3(t[3], t[2], 0)
	_jogo.add_child(raiz)
	var q: Vector2 = t[1]
	raiz.add_child(_luz(Vector3(q.x, q.y, 0.002), Color("#1B2A4A")))
	raiz.add_child(_luz(Vector3(q.x, q.y * 0.18, 0.003), Color("#3FA76B"), Vector3(0, -q.y * 0.41, 0.001)))
	var r := [q]
	for k in 2:
		var l := Node3D.new()
		var u := q.y * 0.20
		l.add_child(_luz(Vector3(u, u * 1.2, 0.004), CORES[k], Vector3(0, u * 0.6, 0.004)))
		l.add_child(_luz(Vector3(u * 0.8, u * 0.7, 0.004), Color("#FFD9B0"), Vector3(0, u * 1.5, 0.004)))
		raiz.add_child(l)
		r.append(l)
	return r


func _luz(t: Vector3, cor: Color, p := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = p
	return mi


func lugar(lado: int) -> Vector3:
	return to_global(Vector3(0, 0, BANCO * (1 if lado == 0 else -1)))


# --- A partida ------------------------------------------------------------------------------------

func chamar(a: Participante, b: Participante) -> void:
	dupla = [a, b]
	pontos = [0, 0]
	_lance = 2.5
	a.sentar_na(self, 0)
	b.sentar_na(self, 1)
	_escrever()


func prontos() -> bool:
	return dupla.size() == 2 and dupla.all(func(p): return is_instance_valid(p) and p.sentado)


func limpar() -> void:
	dupla = []
	momento = {}
	_escrever()


## Pausa a partida enquanto espera o dono? Quem narra ou serve não para o jogo.
func parada() -> bool:
	return str(momento.get("tipo", "")) in ["arbitrar", "desempatar", "trocar", "nota"]


func _process(delta: float) -> void:
	_t += delta
	if not montada:
		_placa.visible = fmod(_t, 1.2) < 0.9 or loja.jogador.global_position.distance_to(global_position) < 3.0
		return
	for b: Array in _bonecos:
		var q: Vector2 = b[0]
		for k in 2:
			var n: Node3D = b[k + 1]
			var ativo := 1.0 if prontos() and not parada() else 0.15
			n.position.x = q.x * ((-0.22 if k == 0 else 0.22) + 0.13 * ativo * sin(_t * (2.3 + k * 0.7) + k * 2.0))
			n.position.y = -q.y * 0.32 + absf(sin(_t * (3.1 + k))) * q.y * 0.28 * ativo


## Alguém fez um ponto (ou só jogou a vez): o que se vê no tampo.
func lance(lado: int, valeu: bool) -> void:
	if not montada or _jogo == null:
		return
	var z := 0.28 * (1 if lado == 0 else -1)
	match tipo:
		"cartas":
			var c := Forma.caixa(Vector3(0.075, 0.004, 0.105), CORES[lado], Vector3.ZERO, 0.3)
			c.add_child(Forma.caixa(Vector3(0.055, 0.005, 0.055), Color("#FFF8EE"), Vector3(0, 0.001, -0.014), 0.2))
			_jogo.add_child(c)
			c.position = Vector3(0.22, TAMPO + 0.05, z)
			c.rotation.y = loja._rng.randf_range(-0.25, 0.25)
			var tw := c.create_tween()
			tw.tween_property(c, "position", Vector3(loja._rng.randf_range(-0.14, 0.14), TAMPO + 0.03, z * 0.30), 0.3).set_ease(Tween.EASE_OUT)
			tw.tween_interval(4.5)
			tw.tween_property(c, "position", Vector3(-0.38, TAMPO + 0.02, 0), 0.25)
			tw.tween_callback(c.queue_free)
			Visuais.tocar_em("dobra_massa", global_position, -10.0, 1.5)
		"tabuleiro":
			var p := _jogo.find_child("Peao%d" % (lado + 1), true, false) as Node3D
			var dado := _jogo.find_child("Dado", true, false) as Node3D
			if dado != null:
				var td := dado.create_tween()
				td.tween_property(dado, "rotation", dado.rotation + Vector3(TAU, TAU * 0.5, TAU), 0.4)
				td.parallel().tween_property(dado, "position:y", dado.position.y + 0.10, 0.2)
				td.tween_property(dado, "position:y", 0.036, 0.15)
			if p != null:
				var casas := pontos[lado] as int
				var tp := p.create_tween()
				tp.tween_interval(0.4)
				tp.tween_property(p, "position:y", 0.10, 0.12)
				tp.parallel().tween_property(p, "position:x", -0.24 + 0.16 * casas + (0.04 if not valeu else 0.0), 0.24)
				tp.tween_property(p, "position:y", 0.018, 0.12)
			Visuais.tocar_em("bola_quica", global_position, -12.0, 1.6)
		"colecionadores":
			for nome_no in ["Figura1", "Figura2"]:
				var f := _jogo.find_child(nome_no, true, false) as Node3D
				if f != null:
					f.create_tween().tween_property(f, "position:z", -f.position.z, 0.5).set_trans(Tween.TRANS_SINE)
		_:
			for b: Array in _bonecos:
				var n: Node3D = b[lado + 1]
				n.scale = Vector3.ONE * (1.7 if valeu else 1.25)
				n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.5)
			Visuais.tocar_em("bip_caixa", global_position, -12.0, 0.8 + lado * 0.4)
	if valeu:
		Efeitos.rajada(self, Vector3(0, TAMPO + 0.25, z), CORES[lado], 10, 0.04, 1.6)
	_escrever()


# --- O balão --------------------------------------------------------------------------------------

func pedir(t: String, segundos: float) -> void:
	momento = {"tipo": t, "t": segundos, "de": segundos}
	Visuais.tocar_em("sino_entrada", global_position, -4.0, 1.3)
	_escrever()


func _escrever() -> void:
	if _placa == null:
		return
	_placa.no_depth_test = not montada or not momento.is_empty()  # só o que chama o dono atravessa parede e quadro
	if not montada:
		_placa.text = "🔧 " + Dados.t("en_montar_palco" if eh_palco() else "en_montar")
		_placa.modulate = Color("#FFE08A")
	elif not momento.is_empty():
		_placa.text = "❗ " + Dados.t("en_mom_" + str(momento["tipo"]))
		_placa.modulate = Color("#FFB03B")
	elif dupla.size() == 2 and not eh_palco():
		var a: Participante = dupla[0]
		var b: Participante = dupla[1]
		_placa.text = "%s %d x %d %s" % [a.apelido, pontos[0], pontos[1], b.apelido] if Encontro.TIPOS[tipo]["chave"] else "%s ⇄ %s" % [a.apelido, b.apelido]
		_placa.modulate = Color("#FFF8EE")
	elif eh_palco() and dupla.size() == 1:
		_placa.text = (dupla[0] as Participante).apelido
		_placa.modulate = Color("#FFF8EE")
	else:
		_placa.text = ""


func acao(j: Jogador) -> String:
	if not j.mao_vazia():
		return ""
	if not montada:
		return Dados.t("en_montar_palco" if eh_palco() else "en_montar")
	return Dados.t("en_mom_" + str(momento["tipo"])) if not momento.is_empty() else ""


func interagir(j: Jogador) -> void:
	if acao(j) == "":
		return
	if not montada:
		montar()
	else:
		vivo.atender(self)
