class_name Elevador
extends ObjetoLoja
## Elevador panorâmico: ocupa 2 × 2 m, atravessa todas as lajes e para em cada andar. Quem está fora chama pela
## porta; quem está na cabine escolhe o andar (com dois andares, vai direto pro outro). A cabine leva o jogador
## junto a cada quadro de física e a porta de um andar só abre com a cabine parada nele.
## A caixa cresce sozinha quando a loja ganha um andar (Loja.refazer_teto chama `ajustar`).

const VEL := 1.7  # m/s
const PORTA_S := 0.55
const FERRO := Color("#5B4636")
const LATAO := Color("#D9A441")
const VIDRO := Color(0.72, 0.88, 0.95, 0.28)

var paradas := 2
var andar := 0  # onde a cabine está (ou de onde saiu)
var destino := 0
var _cabine: AnimatableBody3D
var _portas: Array = []  # por andar: {no, corpo, folhas: [Node3D, Node3D]}
var _aberta := 1.0
var _fase := "parado"  # parado, fechando, andando, abrindo
var _levando := false
var _trechos: Array[Node3D] = []


func montar(p_loja: Node, _categoria: String, _id: String, p_tamanho: Vector3, _opcoes: Dictionary = {}, _interagivel: bool = true) -> ObjetoLoja:
	loja = p_loja
	tamanho = p_tamanho
	collision_layer = 1
	collision_mask = 0
	ajustar()
	return self


## (Re)faz a caixa com uma parada por andar.
func ajustar() -> void:
	var n: int = maxi(2, (loja as Loja).andares() + 1)
	if visual != null and n == paradas:
		return
	paradas = n
	for f in get_children():
		remove_child(f)
		f.queue_free()
	_portas.clear()
	andar = 0
	destino = 0
	_fase = "parado"
	_aberta = 1.0
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	var a := Loja.ALTURA_ANDAR
	var alto := a * (paradas - 1) + 2.55
	var lx := tamanho.x
	var lz := tamanho.z
	var ferro := _mat(FERRO)
	var vidro := _mat(VIDRO)
	# três lados de vidro com colunas de ferro; a frente (+Z) tem as portas
	for p in [[Vector3(0.06, alto, lz), Vector3(-lx / 2.0 + 0.03, alto / 2.0, 0)], [Vector3(0.06, alto, lz), Vector3(lx / 2.0 - 0.03, alto / 2.0, 0)],
			[Vector3(lx, alto, 0.06), Vector3(0, alto / 2.0, -lz / 2.0 + 0.03)]]:
		_parede(self, p[0], p[1])
	_trechos.clear()
	for k in paradas:  # o desenho vem por andar: nas câmeras de cima, o que passa do andar do jogador some
		var t := Node3D.new()
		t.position.y = a * k
		visual.add_child(t)
		_trechos.append(t)
		var h := a if k < paradas - 1 else 2.55
		for s in [-1.0, 1.0]:
			_bloco(t, Vector3(0.06, h, lz), Vector3(s * (lx / 2.0 - 0.03), h / 2.0, 0), vidro)
			for z in [-1.0, 1.0]:
				_bloco(t, Vector3(0.1, h, 0.1), Vector3(s * (lx / 2.0 - 0.05), h / 2.0, z * (lz / 2.0 - 0.05)), ferro)
		_bloco(t, Vector3(lx, h, 0.06), Vector3(0, h / 2.0, -lz / 2.0 + 0.03), vidro)
	_bloco(_trechos[-1], Vector3(lx, 0.14, lz), Vector3(0, 2.6, 0), ferro)
	for k in paradas:
		_montar_porta(k, a * k)
	_montar_cabine()
	_por_portas()


func _montar_porta(k: int, y: float) -> void:
	var z := tamanho.z / 2.0 - 0.05
	var no := Node3D.new()
	no.name = "Porta%d" % k
	no.position = Vector3(0, y, z)
	add_child(no)
	var ferro := _mat(FERRO)
	for x in [-0.8, 0.8]:
		_bloco(no, Vector3(0.4, 2.55, 0.08), Vector3(x, 1.275, 0), ferro)
	_bloco(no, Vector3(1.3, 0.4, 0.1), Vector3(0, 2.35, 0), ferro)
	if k > 0:  # entre um andar e outro, a frente é fechada
		_bloco(no, Vector3(tamanho.x, Loja.ALTURA_ANDAR - 2.55, 0.08), Vector3(0, -(Loja.ALTURA_ANDAR - 2.55) / 2.0, 0), ferro)
		_parede(self, Vector3(tamanho.x, 0.63, 0.08), Vector3(0, y - 0.32, z))
	for x in [-0.8, 0.8]:
		_parede(self, Vector3(0.4, 2.55, 0.08), Vector3(x, y + 1.275, z))
	var l := Label3D.new()
	l.text = str(k + 1)
	l.font = Tema.fonte(true)
	l.font_size = 64
	l.pixel_size = 0.0042
	l.position = Vector3(0, 2.35, 0.06)
	l.modulate = LATAO
	no.add_child(l)
	var folhas: Array = []
	for lado in [-1.0, 1.0]:
		var f := Node3D.new()
		no.add_child(f)
		_bloco(f, Vector3(0.6, 2.15, 0.05), Vector3(lado * 0.3, 1.075, 0), _mat(LATAO.lerp(Color.WHITE, 0.25)))
		_bloco(f, Vector3(0.34, 1.3, 0.06), Vector3(lado * 0.3, 1.25, 0), _mat(VIDRO.lerp(Color.WHITE, 0.1)))
		folhas.append(f)
	var corpo := StaticBody3D.new()
	corpo.collision_mask = 0
	no.add_child(corpo)
	_parede(corpo, Vector3(1.2, 2.15, 0.08), Vector3(0, 1.075, 0))
	# o botão de chamar, do lado de fora
	var p := TerrenosCidade.Ponto.new()
	p.name = "Chamar"
	p.position = Vector3(0, 0, 0.12)
	no.add_child(p)
	p.caixa(Vector3(1.9, 2.0, 0.16), Vector3(0, 1.0, 0))
	p.texto = Dados.t("elevador_chamar")
	p.ao_tocar = func(_j: Jogador): chamar(k)
	_bloco(no, Vector3(0.12, 0.2, 0.05), Vector3(0.8, 1.2, 0.06), _mat(LATAO))
	_portas.append({"no": no, "corpo": corpo, "folhas": folhas, "ponto": p})


func _montar_cabine() -> void:
	_cabine = AnimatableBody3D.new()
	_cabine.name = "Cabine"
	_cabine.sync_to_physics = false
	_cabine.collision_layer = 1
	add_child(_cabine)
	var lx := tamanho.x - 0.24
	var lz := tamanho.z - 0.3
	_parede(_cabine, Vector3(lx, 0.1, lz), Vector3(0, -0.02, 0))
	_bloco(_cabine, Vector3(lx, 0.06, lz), Vector3(0, 0.0, 0), _mat(Color("#A8693A")))
	_bloco(_cabine, Vector3(lx, 0.06, lz), Vector3(0, 2.38, 0), _mat(Color("#F3EBDD")))
	_bloco(_cabine, Vector3(0.7, 0.03, 0.7), Vector3(0, 2.34, 0), _mat(Color("#FFF1C9"), 1.2))
	_bloco(_cabine, Vector3(lx, 0.05, 0.05), Vector3(0, 0.95, -lz / 2.0 + 0.04), _mat(LATAO))
	for x in [-1.0, 1.0]:
		_bloco(_cabine, Vector3(0.05, 0.05, lz), Vector3(x * (lx / 2.0 - 0.04), 0.95, 0), _mat(LATAO))
	_bloco(_cabine, Vector3(0.04, 0.5, 0.26), Vector3(lx / 2.0 - 0.05, 1.3, 0.35), _mat(FERRO))
	var p := TerrenosCidade.Ponto.new()
	p.name = "Painel"
	_cabine.add_child(p)
	p.caixa(Vector3(lx - 0.1, 1.9, 0.1), Vector3(0, 1.1, -lz / 2.0 + 0.1))
	p.caixa(Vector3(0.1, 1.9, lz - 0.1), Vector3(lx / 2.0 - 0.06, 1.1, 0))
	p.caixa(Vector3(0.1, 1.9, lz - 0.1), Vector3(-lx / 2.0 + 0.06, 1.1, 0))
	p.texto = Dados.t("elevador_escolher")
	p.ao_tocar = func(_j: Jogador): escolher()


## Câmeras de cima: a caixa aparece só até o andar `ate`.
func mostrar_ate(ate: int) -> void:
	for k in paradas:
		_trechos[k].visible = k <= ate
		(_portas[k]["no"] as Node3D).visible = k <= ate


# --- Uso ------------------------------------------------------------------------------------------

func parado() -> bool:
	return _fase == "parado"


## O jogador está dentro da cabine?
func dentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < tamanho.x / 2.0 - 0.1 and absf(l.z) < tamanho.z / 2.0 - 0.12 and absf(l.y - _cabine.position.y) < 1.0


## Botão de fora: a cabine vem pra este andar.
func chamar(k: int) -> void:
	ir(k)


## Botão de dentro: com dois andares vai pro outro; com mais, abre o painel.
func escolher() -> void:
	if not parado():
		return
	if paradas == 2:
		ir(1 - andar)
		return
	var t := TelaElevador.new()
	t.elevador = self
	(loja as Loja).abrir_tela(t)


func ir(k: int) -> void:
	if not parado() or k < 0 or k >= paradas:
		return
	Visuais.tocar_em("caixa_batendo", global_position, -8.0)
	destino = k
	if k != andar:
		_levando = dentro((loja as Loja).jogador.global_position)
		_fase = "fechando"
	else:
		_fase = "abrindo"


func _physics_process(delta: float) -> void:
	if _fase == "parado" or _cabine == null:
		return
	var j: Jogador = (loja as Loja).jogador
	match _fase:
		"fechando":
			if not _levando and _no_vao(j.global_position):
				return  # ninguém é prensado: espera sair da porta
			_aberta = maxf(_aberta - delta / PORTA_S, 0.0)
			if _aberta <= 0.0:
				_fase = "andando"
		"andando":
			var alvo := Loja.ALTURA_ANDAR * destino
			_cabine.position.y = move_toward(_cabine.position.y, alvo, VEL * delta)
			if is_equal_approx(_cabine.position.y, alvo):
				andar = destino
				_fase = "abrindo"
				Visuais.tocar_em("sino_entrada", global_position, -10.0)
		"abrindo":
			_aberta = minf(_aberta + delta / PORTA_S, 1.0)
			if _aberta >= 1.0:
				_fase = "parado"
				_levando = false
	if _levando:
		var l := to_local(j.global_position)
		var folga := Vector2(tamanho.x / 2.0 - 0.45, tamanho.z / 2.0 - 0.5)
		l = Vector3(clampf(l.x, -folga.x, folga.x), _cabine.position.y + 0.04, clampf(l.z, -folga.y, folga.y))
		j.global_position = to_global(l)
		j.velocity = Vector3.ZERO
	_por_portas()


func _no_vao(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < 0.8 and absf(l.z - tamanho.z / 2.0) < 0.45 and absf(l.y - Loja.ALTURA_ANDAR * andar) < 1.0


## Cada porta abre só com a cabine parada no andar dela.
func _por_portas() -> void:
	for k in _portas.size():
		var p: Dictionary = _portas[k]
		var f := _aberta if k == andar and _fase != "andando" else 0.0
		for i in 2:
			(p["folhas"][i] as Node3D).position.x = (-1.0 if i == 0 else 1.0) * f * 0.52
		(p["corpo"] as StaticBody3D).collision_layer = 0 if f > 0.85 else 1
		# aberto e esperando, não há o que chamar: a porta sai da frente do painel de dentro
		(p["ponto"] as StaticBody3D).collision_layer = 0 if k == andar and _fase == "parado" else 2


static func _parede(corpo: CollisionObject3D, t: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = t
	cs.shape = b
	cs.position = pos
	corpo.add_child(cs)


static func _mat(c: Color, brilho := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.35 if c.a < 1.0 else 0.7
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = brilho
	return m


static func _bloco(pai: Node3D, t: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = t
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	pai.add_child(mi)
	return mi
