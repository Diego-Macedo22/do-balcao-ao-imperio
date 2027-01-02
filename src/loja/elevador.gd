class_name Elevador
extends ObjetoLoja
## Elevador panorâmico: ocupa 2 × 2 m, atravessa todas as lajes e para em cada andar. Quem está fora chama pela
## porta; quem está na cabine escolhe o andar (com dois andares, vai direto pro outro). A cabine leva todo mundo junto
## a cada quadro de física e a porta de um andar só abre com ela parada nele. Cliente e equipe também usam (`conduzir`).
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
	for id: int in _viagens.keys():  # a caixa vai ser refeita: quem estava dentro volta pro chão, na frente da porta
		var q = _viagens[id]["q"]
		if is_instance_valid(q) and str(_viagens[id]["fase"]) != "esperando":
			(q as Node3D).global_position = ponto_frente(andar)
		_soltar(id)
	_chamadas.clear()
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
	# três lados de vidro com colunas de ferro; a frente (+Z) tem as portas
	for p in [[Vector3(0.06, alto, lz), Vector3(-lx / 2.0 + 0.03, alto / 2.0, 0)], [Vector3(0.06, alto, lz), Vector3(lx / 2.0 - 0.03, alto / 2.0, 0)],
			[Vector3(lx, alto, 0.06), Vector3(0, alto / 2.0, -lz / 2.0 + 0.03)]]:
		_parede(self, p[0], p[1])
	_desenhar_caixa(visual, tamanho, paradas, _trechos)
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
	var folhas := _desenhar_porta(no, tamanho, k)
	if k > 0:
		_parede(self, Vector3(tamanho.x, 0.63, 0.08), Vector3(0, y - 0.32, z))
	for x in [-0.8, 0.8]:
		_parede(self, Vector3(0.4, 2.55, 0.08), Vector3(x, y + 1.275, z))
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
	_desenhar_cabine(_cabine, lx, lz)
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
# A cabine tem uma lista de paradas: os botões do jogador (`_chamadas`), pra onde vai quem está dentro e onde tem gente
# esperando. Segue num sentido até não ter mais ninguém pra frente, como elevador de prédio. Parada e sem pedido, fica
# onde está, de porta aberta.
#
# Cliente e funcionário chegam aqui pela rota (Loja.caminho): quando o próximo ponto é a cabine, quem anda chama
# `conduzir` a cada quadro. Fases de cada um em `_viagens`: esperando → entrando → dentro → saindo.

const VAGAS: Array[Vector2] = [Vector2(-0.44, -0.4), Vector2(0.44, -0.4), Vector2(-0.44, 0.32), Vector2(0.44, 0.32)]
## Onde se espera, do lado da porta (x, z): o meio fica livre pra quem sai.
const FILA: Array[Vector2] = [Vector2(0.95, 1.4), Vector2(-0.95, 1.4), Vector2(0.95, 2.1), Vector2(-0.95, 2.1), Vector2(1.6, 1.4), Vector2(-1.6, 1.4), Vector2(1.6, 2.1), Vector2(-1.6, 2.1)]
const FRENTE := 1.45  # do meio da cabine até o ponto da rota do lado de fora
const PERTO := 1.9  # m do ponto da frente: daqui já se pega lugar na fila
const PORTA_ABERTA := 0.8  # s, no mínimo, em cada parada
const PACIENCIA_JOGADOR := 4.0  # s de porta aberta pro jogador entrar, sair ou escolher o andar

var _viagens := {}  # instance_id → {q, de, para, fase, vaga, pontos, visto, camada}
var _chamadas: Array[int] = []  # botões que o jogador apertou
var _sentido := 1
var _t_aberta := 99.0
var _veio_pelo_jogador := false
var _relogio := 0.0


func parado() -> bool:
	return _fase == "parado"


## Tem alguém (menos o jogador) na cabine ou esperando por ela?
func em_uso() -> bool:
	return not _viagens.is_empty()


## O ponto `p` (pés) está dentro da cabine?
func dentro(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < tamanho.x / 2.0 - 0.1 and absf(l.z) < tamanho.z / 2.0 - 0.12 and absf(l.y - _cabine.position.y) < 1.0


## Botão de fora: a cabine vem pra este andar.
func chamar(k: int) -> void:
	ir(k)


## Botão de dentro: com dois andares vai pro outro; com mais, abre o painel.
func escolher() -> void:
	if paradas == 2:
		if parado():
			ir(1 - andar)
		return
	var t := TelaElevador.new()
	t.elevador = self
	(loja as Loja).abrir_tela(t)


## O jogador pediu o andar `k`. Se a cabine está ocupada, entra na lista de paradas.
func ir(k: int) -> void:
	if k < 0 or k >= paradas:
		return
	Visuais.tocar_em("caixa_batendo", global_position, -8.0)
	if k == andar and _fase != "andando":
		_t_aberta = 0.0
		_veio_pelo_jogador = true
		if _fase == "fechando":
			_fase = "abrindo"
		return
	if not _chamadas.has(k):
		_chamadas.append(k)
	if parado() and _pode_fechar():
		_partir()


# --- Rota de quem não é o jogador -------------------------------------------------------------------

## O ponto da rota do lado de fora da porta do andar `k`.
func ponto_frente(k: int) -> Vector3:
	return to_global(Vector3(0, Loja.ALTURA_ANDAR * k, FRENTE))


## O ponto da rota dentro da cabine, no andar `k`.
func ponto_cabine(k: int) -> Vector3:
	return to_global(Vector3(0, Loja.ALTURA_ANDAR * k, 0))


## Dá pra pisar na frente da porta do andar `k`?
func porta_livre(k: int) -> bool:
	var g: Navegacao = (loja as Loja)._nav_do_andar(k)
	return k < paradas and [-0.25, 0.25].all(func(x): return g.livre(to_global(Vector3(x, 0, FRENTE))))


## Segundos, mais ou menos, de esperar e ir do andar `de` ao `para` agora.
func demora(de: int, para: int) -> float:
	var por_andar := Loja.ALTURA_ANDAR / VEL
	var vir := absf(_cabine.position.y / Loja.ALTURA_ANDAR - de) * por_andar
	return vir + (PORTA_S if vir > 0.1 else 0.0) + absi(para - de) * por_andar + PORTA_S * 2.0 + 1.5 * _viagens.size()


## O ponto é a cabine desta caixa (em qualquer andar)?
func no_poco(p: Vector3) -> bool:
	var l := to_local(p)
	return absf(l.x) < 0.5 and absf(l.z) < 0.5


## A rota de `q` passa por aqui agora (ou está pra chegar na porta)?
func atende(q: Node3D, rota: Array[Vector3]) -> bool:
	if rota.is_empty():
		return false
	if no_poco(rota[0]):
		return true
	return rota.size() > 1 and no_poco(rota[1]) and absf(rota[0].y - q.global_position.y) < 0.6 \
		and Vector2(rota[0].x - q.global_position.x, rota[0].z - q.global_position.z).length() < PERTO


## Um quadro de quem usa o elevador: `q` é movido daqui. Devolve true se ele andou (senão está parado, esperando).
## Quem termina de sair segue a pé pelo resto de `rota`.
func conduzir(q: Node3D, rota: Array[Vector3], passo: float) -> bool:
	while rota.size() > 1 and no_poco(rota[1]):
		rota.pop_front()  # sobra a cabine no andar de destino e o que vem depois
	var id := q.get_instance_id()
	if not _viagens.has(id):
		var ja := dentro(q.global_position)
		_viagens[id] = {"q": q, "de": (loja as Loja).andar_de(q.global_position.y), "para": 0, "fase": "dentro" if ja else "esperando",
			"vaga": maxi(_vaga_livre(), 0) if ja else -1, "pontos": [], "visto": 0.0, "camada": (q as CollisionObject3D).collision_layer}
		if ja:
			(q as CollisionObject3D).collision_layer = 0
	var v: Dictionary = _viagens[id]
	v["para"] = clampi(roundi(to_local(rota[0]).y / Loja.ALTURA_ANDAR), 0, paradas - 1)
	v["visto"] = _relogio
	match str(v["fase"]):
		"esperando":
			var vaga := _vaga_livre()
			if parado() and andar == int(v["de"]) and vaga >= 0 and not _tem_gente_saindo() and _porta_vaga():
				v["fase"] = "entrando"
				v["vaga"] = vaga
				(q as CollisionObject3D).collision_layer = 0  # na cabine ninguém fecha a passagem do jogador
				v["pontos"] = [Vector2(0, FRENTE), Vector2(0, VAGAS[vaga].y), VAGAS[vaga]]
				return true
			var alvo := _lugar_na_fila(id, int(v["de"]))
			if _passo_ate(q, alvo, passo, _chao(int(v["de"]))):
				_olhar_pra(q, global_position, 0.12)
				return false
			return true
		"entrando":
			if _seguir_pontos(q, v, passo):
				v["fase"] = "dentro"
			return true
		"dentro":
			if parado() and andar == int(v["para"]) and _porta_vaga() and _minha_vez_de_sair(v):
				v["fase"] = "saindo"
				v["pontos"] = [Vector2(0, VAGAS[int(v["vaga"])].y), Vector2(0, FRENTE)]
				return true
			_passo_ate(q, VAGAS[int(v["vaga"])], passo, q.global_position.y)
			_olhar_pra(q, q.global_position + global_transform.basis.z, 0.12)  # de frente pra porta
			return false
		"saindo":
			if _seguir_pontos(q, v, passo):
				rota.pop_front()
				_soltar(id)
			return true
	return false


func _seguir_pontos(q: Node3D, v: Dictionary, passo: float) -> bool:
	var pontos: Array = v["pontos"]
	if not pontos.is_empty() and _passo_ate(q, pontos[0], passo, _chao(andar)):
		pontos.pop_front()
	return pontos.is_empty()


func _chao(k: int) -> float:
	return global_position.y + Loja.ALTURA_ANDAR * k


## Anda até o ponto (x, z desta peça) na altura `y` do mundo, olhando pra onde vai. true = chegou.
func _passo_ate(q: Node3D, onde: Vector2, passo: float, y: float) -> bool:
	var alvo := to_global(Vector3(onde.x, 0, onde.y))
	alvo.y = y
	var d := alvo - q.global_position
	d.y = 0.0
	if d.length() <= maxf(passo, 0.02):
		q.global_position = alvo
		return true
	_olhar_pra(q, alvo, 0.2)
	var p := q.global_position + d.normalized() * passo
	q.global_position = Vector3(p.x, y, p.z)
	return false


static func _olhar_pra(q: Node3D, p: Vector3, peso: float) -> void:
	var d := p - q.global_position
	if Vector2(d.x, d.z).length() > 0.05:
		q.rotation.y = lerp_angle(q.rotation.y, atan2(-d.x, -d.z), peso)


## Lugar na fila daquele andar, pela ordem de chegada; pula o que cai em cima de móvel ou fora da loja.
func _lugar_na_fila(id: int, k: int) -> Vector2:
	var vez := 0
	for outro: int in _viagens:
		if outro == id:
			break
		if str(_viagens[outro]["fase"]) == "esperando" and int(_viagens[outro]["de"]) == k:
			vez += 1
	var g: Navegacao = (loja as Loja)._nav_do_andar(k)
	for f in FILA:
		if g.livre(to_global(Vector3(f.x, 0, f.y))) and g.ligado(ponto_frente(k), to_global(Vector3(f.x, 0, f.y))):
			if vez == 0:
				return f
			vez -= 1
	return Vector2(0, FRENTE + 0.6 * vez)


func _tem_gente_saindo() -> bool:
	return _viagens.values().any(func(v): return str(v["fase"]) == "saindo" or (str(v["fase"]) == "dentro" and int(v["para"]) == andar))


## Ninguém passando pela porta agora? Entra e sai um de cada vez.
func _porta_vaga() -> bool:
	for v: Dictionary in _viagens.values():
		var z := to_local((v["q"] as Node3D).global_position).z if is_instance_valid(v["q"]) else 0.0
		if (str(v["fase"]) == "saindo" and z < 1.2) or (str(v["fase"]) == "entrando" and z > 0.5):
			return false
	return true


## Quem está mais perto da porta sai primeiro.
func _minha_vez_de_sair(eu: Dictionary) -> bool:
	return not _viagens.values().any(func(v): return v != eu and str(v["fase"]) == "dentro" and int(v["para"]) == andar \
		and VAGAS[int(v["vaga"])].y > VAGAS[int(eu["vaga"])].y)


## Vaga vazia na cabine (-1 = cheia). O jogador ocupa a que estiver mais perto dele.
func _vaga_livre() -> int:
	var livres: Array = range(VAGAS.size())
	for v: Dictionary in _viagens.values():
		livres.erase(int(v["vaga"]))
	var jp: Vector3 = (loja as Loja).jogador.global_position
	if dentro(jp) and not livres.is_empty():
		var l := to_local(jp)
		livres.sort_custom(func(a, b): return VAGAS[a].distance_to(Vector2(l.x, l.z)) > VAGAS[b].distance_to(Vector2(l.x, l.z)))
		livres.pop_back()
	return -1 if livres.is_empty() else int(livres[0])


func _soltar(id: int) -> void:
	var q = _viagens[id]["q"]
	if is_instance_valid(q):
		(q as CollisionObject3D).collision_layer = int(_viagens[id]["camada"])
	_viagens.erase(id)


## Quem foi embora, mudou de ideia ou foi tirado daqui por outro motivo (fim do dia, curso) não segura a cabine.
func _conferir_viagens() -> void:
	for id: int in _viagens.keys():
		var v: Dictionary = _viagens[id]
		if not is_instance_valid(v["q"]):
			_viagens.erase(id)
			continue
		if _relogio - float(v["visto"]) < 0.5:
			continue
		if dentro((v["q"] as Node3D).global_position):
			v["fase"] = "dentro"  # ficou na cabine sem rota (largou a tarefa): vai junto, sem pedir parada
			v["para"] = -1
		else:
			_soltar(id)


func _exit_tree() -> void:
	for id: int in _viagens.keys():
		_soltar(id)


# --- A cabine ---------------------------------------------------------------------------------------

## Todos os andares em que alguém quer que ela pare.
func _pedidos() -> Array[int]:
	var r: Array[int] = _chamadas.duplicate()
	var cabe := _vaga_livre() >= 0
	for v: Dictionary in _viagens.values():
		if str(v["fase"]) == "dentro" and int(v["para"]) >= 0:
			r.append(int(v["para"]))
	for v: Dictionary in _viagens.values():
		if str(v["fase"]) == "esperando" and (cabe or r.has(int(v["de"]))):
			r.append(int(v["de"]))
	return r


## Pra onde ir agora: o pedido mais perto no sentido em que ela vinha; sem nenhum, vira. -1 = ninguém pediu.
func _proxima_parada() -> int:
	var outros := _pedidos().filter(func(k): return k != andar)
	if outros.is_empty():
		return -1
	if not outros.any(func(k): return (k - andar) * _sentido > 0):
		_sentido = -_sentido
	var frente := outros.filter(func(k): return (k - andar) * _sentido > 0)
	return int(frente.min() if _sentido > 0 else frente.max())


func _pode_fechar() -> bool:
	if _tem_gente_saindo():
		return false
	for v: Dictionary in _viagens.values():
		if str(v["fase"]) == "entrando" or (str(v["fase"]) == "esperando" and int(v["de"]) == andar and _vaga_livre() >= 0):
			return false
	var jp: Vector3 = (loja as Loja).jogador.global_position
	var espera := PORTA_ABERTA
	if dentro(jp):
		espera = PORTA_ABERTA if not _chamadas.is_empty() else PACIENCIA_JOGADOR
	elif _veio_pelo_jogador and jp.distance_to(ponto_frente(andar)) < 2.5:
		espera = PACIENCIA_JOGADOR
	return _t_aberta >= espera


func _partir() -> void:
	var k := _proxima_parada()
	if k < 0:
		return
	destino = k
	_veio_pelo_jogador = false
	_fase = "fechando"


func _physics_process(delta: float) -> void:
	if _cabine == null:
		return
	_relogio += delta
	if not _viagens.is_empty():
		_conferir_viagens()
	var j: Jogador = (loja as Loja).jogador
	match _fase:
		"parado":
			_t_aberta += delta
			_levando = false
			if (_viagens.is_empty() and _chamadas.is_empty()) or not _pode_fechar():
				return
			_partir()
			return
		"fechando":
			_levando = dentro(j.global_position)
			if not _levando and _no_vao(j.global_position):
				return  # ninguém é prensado: espera sair da porta
			_aberta = maxf(_aberta - delta / PORTA_S, 0.0)
			if _aberta <= 0.0:
				_fase = "andando"
		"andando":
			for k in _pedidos():  # alguém chamou no meio do caminho: para lá também
				var falta := Loja.ALTURA_ANDAR * k - _cabine.position.y
				if falta * _sentido > 0.8 and absf(falta) < absf(Loja.ALTURA_ANDAR * destino - _cabine.position.y):
					destino = k
			var alvo := Loja.ALTURA_ANDAR * destino
			_cabine.position.y = move_toward(_cabine.position.y, alvo, VEL * delta)
			if is_equal_approx(_cabine.position.y, alvo):
				andar = destino
				_veio_pelo_jogador = _chamadas.has(andar)
				_chamadas.erase(andar)
				_fase = "abrindo"
				Visuais.tocar_em("sino_entrada", global_position, -10.0)
		"abrindo":
			_aberta = minf(_aberta + delta / PORTA_S, 1.0)
			if _aberta >= 1.0:
				_fase = "parado"
				_t_aberta = 0.0
	if _levando:
		var l := to_local(j.global_position)
		var folga := Vector2(tamanho.x / 2.0 - 0.45, tamanho.z / 2.0 - 0.5)
		l = Vector3(clampf(l.x, -folga.x, folga.x), _cabine.position.y + 0.04, clampf(l.z, -folga.y, folga.y))
		j.global_position = to_global(l)
		j.velocity = Vector3.ZERO
	for v: Dictionary in _viagens.values():
		if str(v["fase"]) == "dentro":
			(v["q"] as Node3D).global_position.y = _cabine.global_position.y + 0.03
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


## As mesmas peças visuais da loja, sem corpos de física, interações nem chamadas de andar.
static func previa(medida: Vector3) -> Node3D:
	var raiz := Node3D.new()
	var andares: Array[Node3D] = []
	_desenhar_caixa(raiz, medida, 2, andares)
	for k in 2:
		var porta := Node3D.new()
		raiz.add_child(porta)
		porta.position = Vector3(0, Loja.ALTURA_ANDAR * k, medida.z / 2.0 - 0.05)
		_desenhar_porta(porta, medida, k)
	_desenhar_cabine(raiz, medida.x - 0.24, medida.z - 0.3)
	return raiz


static func _desenhar_caixa(pai: Node3D, medida: Vector3, total: int, trechos: Array) -> void:
	var a := Loja.ALTURA_ANDAR
	var lx := medida.x
	var lz := medida.z
	var ferro := _mat(FERRO)
	var vidro := _mat(VIDRO)
	trechos.clear()
	for k in total:  # o desenho vem por andar: nas câmeras de cima, o que passa do andar do jogador some
		var t := Node3D.new()
		t.position.y = a * k
		pai.add_child(t)
		trechos.append(t)
		var h := a if k < total - 1 else 2.55
		for s in [-1.0, 1.0]:
			_bloco(t, Vector3(0.06, h, lz), Vector3(s * (lx / 2.0 - 0.03), h / 2.0, 0), vidro)
			for z in [-1.0, 1.0]:
				_bloco(t, Vector3(0.1, h, 0.1), Vector3(s * (lx / 2.0 - 0.05), h / 2.0, z * (lz / 2.0 - 0.05)), ferro)
		_bloco(t, Vector3(lx, h, 0.06), Vector3(0, h / 2.0, -lz / 2.0 + 0.03), vidro)
	_bloco(trechos[-1], Vector3(lx, 0.14, lz), Vector3(0, 2.6, 0), ferro)


static func _desenhar_porta(no: Node3D, medida: Vector3, k: int) -> Array:
	var ferro := _mat(FERRO)
	for x in [-0.8, 0.8]:
		_bloco(no, Vector3(0.4, 2.55, 0.08), Vector3(x, 1.275, 0), ferro)
	_bloco(no, Vector3(1.3, 0.4, 0.1), Vector3(0, 2.35, 0), ferro)
	if k > 0:  # entre um andar e outro, a frente é fechada
		_bloco(no, Vector3(medida.x, Loja.ALTURA_ANDAR - 2.55, 0.08), Vector3(0, -(Loja.ALTURA_ANDAR - 2.55) / 2.0, 0), ferro)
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
	return folhas


static func _desenhar_cabine(pai: Node3D, lx: float, lz: float) -> void:
	_bloco(pai, Vector3(lx, 0.06, lz), Vector3(0, 0.0, 0), _mat(Color("#A8693A")))
	_bloco(pai, Vector3(lx, 0.06, lz), Vector3(0, 2.38, 0), _mat(Color("#F3EBDD")))
	_bloco(pai, Vector3(0.7, 0.03, 0.7), Vector3(0, 2.34, 0), _mat(Color("#FFF1C9"), 1.2))
	_bloco(pai, Vector3(lx, 0.05, 0.05), Vector3(0, 0.95, -lz / 2.0 + 0.04), _mat(LATAO))
	for x in [-1.0, 1.0]:
		_bloco(pai, Vector3(0.05, 0.05, lz), Vector3(x * (lx / 2.0 - 0.04), 0.95, 0), _mat(LATAO))
	_bloco(pai, Vector3(0.04, 0.5, 0.26), Vector3(lx / 2.0 - 0.05, 1.3, 0.35), _mat(FERRO))
