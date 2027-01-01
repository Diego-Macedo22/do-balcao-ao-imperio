class_name PovoDaCidade
extends Node
## Quem anda a pé: sai de casa, segue pela calçada, espera a vez na faixa, olha vitrine, para pra conversar, entra nas
## lojas e sai delas. Sozinho, em dupla, em família e com cachorro. Só existe em volta do jogador; quem some, some por
## uma porta ou fora da vista. Freguês da nossa loja também sai daqui (VidaCidade.pedestre_pra_loja): a loja continua
## com o sistema de clientes dela, sem um segundo.

const VAO := 0.35
const LADO_MAX := 0.7

var vida: VidaCidade
var gente: Array[Pessoa] = []
var _rng := RandomNumberGenerator.new()
var _q := 0
var _modelos: Array = []  # adultos em uso (poucos no celular: cada modelo é um draw call de perto)
var _banhistas: Array = []  # de roupa de praia
var _criancas: Array = []
var _papo := 0.0
var _zebra_larga := []  # [travessia, segundos]: o resto do grupo ainda está passando
var _zebra_quando := {}  # travessia -> Vector2(quando encheu, quando esvaziou)
var _agora := 0.0
var entradas := 0  # quantas vezes alguém entrou por uma porta (teste)


func _ready() -> void:
	VidaCidade.sortear(_rng, 2)


func definir_modelos(adultos: int) -> void:
	MalhasVida.fichas()
	_modelos = []
	_criancas = []
	_banhistas = []
	for id: String in MalhasVida.gente:
		if MalhasVida.gente[id].get("praia", false):
			if _banhistas.size() < adultos:
				_banhistas.append(id)
		elif float(MalhasVida.gente[id]["altura"]) < 1.1:
			_criancas.append(id)
		elif _modelos.size() < adultos and float(MalhasVida.gente[id]["altura"]) > 1.3:
			_modelos.append(id)


# --- População --------------------------------------------------------------------------------------

func ajustar(alvo: int, raio: float, primeira := false) -> void:
	for p: Pessoa in gente.duplicate():
		if p.lider != null or p.estado == Pessoa.CENA:
			continue
		var longe := p.dist > raio * 1.3
		if p.sumir or longe or (p.dist > raio * 0.7 and gente.size() > alvo + 2 and not vida.na_vista(p.pos, 2.0)):
			tirar(p)
	var tentativas := 120 if primeira else 4
	while gente.size() < alvo and tentativas > 0:
		tentativas -= 1
		_nascer(raio, primeira)


func _nascer(raio: float, primeira: bool) -> void:
	if _rng.randf() < 0.55:  # mais gente onde dá pra ver do que na beirada do raio
		raio *= 0.55
	# de uma porta (pode ser à vista de todos) ou já andando, onde ninguém está olhando
	if not primeira and _rng.randf() < 0.5:
		var perto := Vias.passeios_perto(vida.olho, raio * 0.8)
		if not perto.is_empty():
			var i := perto[_rng.randi() % perto.size()]
			var ps: Array = Vias.portas_do.get(i, [])
			if not ps.is_empty():
				var porta: int = ps[_rng.randi() % ps.size()]
				if vida.no_lote(Vias.portas[porta]["p"]) or (Vias.portas[porta]["tipo"] == "loja" and vida.hora() < 7.0):
					return
				var p := _formar(Vias.portas[porta]["p"])
				_sair_da_porta(p, porta)
				return
	var l := Vias.passeios_perto(vida.olho, raio)
	if l.is_empty():
		return
	var i := l[_rng.randi() % l.size()]
	if Vias.p_tipo[i] == Vias.AREIA and _rng.randf() > vida.praia_cheia():
		return
	var s := _rng.randf() * Vias.p_ac[i][-1]
	var q := Vias.ponto(Vias.p_pts[i], Vias.p_ac[i], s)
	var d := q.distance_to(vida.olho)
	if d > raio or d < (5.0 if primeira else 26.0) or vida.no_lote(q) or (not primeira and vida.na_vista(q, 2.0)):
		return
	var p := _formar(q, Vias.p_tipo[i] == Vias.AREIA)
	_no_passeio(p, i, 1 if _rng.randf() < 0.5 else -1, s)
	for f in p.grupo:
		f.pos = _lugar_no_grupo(p, f)
		f.giro = p.giro


## Quem menos se vê na rua agora (empate: no sorteio). Sorteando solto saíam seis iguais andando juntos.
func _menos_visto(elenco: Array) -> String:
	var quantos := {}
	for p in gente:
		quantos[p.modelo] = int(quantos.get(p.modelo, 0)) + 1
	var melhores: Array = []
	var menos := 1 << 30
	for id: String in elenco:
		var n := int(quantos.get(id, 0))
		if n < menos:
			menos = n
			melhores.clear()
		if n == menos:
			melhores.append(id)
	return str(melhores[_rng.randi() % melhores.size()])


func nova(modelo := "", crianca := false, praia := false) -> Pessoa:
	var p := Pessoa.new()
	var elenco := _criancas if crianca else (_banhistas if praia else _modelos)
	p.modelo = modelo if modelo != "" else _menos_visto(elenco)
	p.crianca = MalhasVida.crianca(p.modelo)
	p.banhista = praia or MalhasVida.gente.get(p.modelo, {}).get("praia", false)
	p.linha = int(MalhasVida.linha.get(p.modelo, 0))
	p.escala = _rng.randf_range(0.96, 1.05)
	p.vel = _rng.randf_range(1.0, 1.5)
	p.fase = _rng.randf() * TAU
	p.lado = _rng.randf_range(0.2, 0.55)
	gente.append(p)
	return p


## Alguém novo na rua: sozinho, de dupla, em família ou com o cachorro.
func _formar(onde: Vector2, praia := false) -> Pessoa:
	var p := nova("", false, praia)
	p.pos = onde
	p.y = vida.altura(onde)
	var n := _rng.randf()
	if n < 0.18:
		_juntar(p, nova("", false, praia), Vector2(-0.62, 0.0))
	elif n < 0.27:
		var filho := nova("", true)
		_juntar(p, filho, Vector2(-0.5, 0.05))
		if _rng.randf() < 0.45:
			_juntar(p, nova("", false, praia), Vector2(-1.0, 0.0))
	elif n < 0.31:
		_juntar(p, nova("", false, praia), Vector2(-0.62, 0.0))
		_juntar(p, nova("", false, praia), Vector2(-0.3, 0.75))
	elif n < 0.43:
		vida.bichos.dar_cachorro(p)
	return p


func _juntar(p: Pessoa, f: Pessoa, off: Vector2) -> void:
	f.lider = p
	f.off = off
	f.estado = Pessoa.SEGUE
	f.pos = _lugar_no_grupo(p, f)
	f.y = p.y
	p.grupo.append(f)
	p.vel = minf(p.vel, 1.05 if f.crianca else 1.2)


func tirar(p: Pessoa) -> void:
	_largar_zebra(p)
	for f in p.grupo:
		gente.erase(f)
	p.grupo.clear()
	if p.lider != null:
		p.lider.grupo.erase(p)
	if p.pet != null:
		vida.bichos.tirar(p.pet)
		p.pet = null
	gente.erase(p)


func limpar() -> void:
	gente.clear()


# --- Passo a passo ---------------------------------------------------------------------------------------

func passo(dt: float) -> void:
	_q += 1
	_agora += dt
	for i in range(_zebra_larga.size() - 1, -1, -1):
		_zebra_larga[i][1] -= dt
		if _zebra_larga[i][1] <= 0.0:
			_mexer_zebra(_zebra_larga[i][0], -1)
			_zebra_larga.remove_at(i)
	for k in gente.size():
		var p := gente[k]
		p.devendo += dt
		p.dist = p.pos.distance_to(vida.olho)
		var cada := 1 if p.dist < 24.0 else (2 if p.dist < 50.0 else 5)
		if p.dist > 9.0 and cada < 2 and not vida.na_vista(p.pos, 1.0):
			cada = 2  # atrás da câmera: um quadro sim, um não
		if cada > 1 and (_q + k) % cada != 0:
			continue
		var d := minf(p.devendo, 0.3)
		p.devendo = 0.0
		_viver(p, d)
	_papo -= dt
	if _papo <= 0.0:
		_papo = 0.6
		_encontros()


func _viver(p: Pessoa, dt: float) -> void:
	if p.cambalhota != null:
		return  # está no ar: a rota espera
	var antes := p.pos
	match p.estado:
		Pessoa.ANDA:
			_andar(p, dt)
		Pessoa.SEGUE:
			_seguir(p, dt)
		Pessoa.PARADA:
			p.t -= dt
			if p.t <= 0.0:
				p.postura(Pessoa.EM_PE)
				p.giro_alvo = INF
				p.estado = Pessoa.ANDA if p.rota.is_empty() else Pessoa.ROTA
		Pessoa.ZEBRA:
			p.t += dt
			_esperar_zebra(p)
		Pessoa.ROTA:
			_andar_rota(p, dt)
		Pessoa.DENTRO:
			p.t -= dt
			if p.t <= 0.0:
				if p.depois == "some":
					p.sumir = true
				else:
					_sair_da_porta(p, int(p.parada.get("porta", 0)))
			return
		Pessoa.CENA:
			pass
	p.animar(dt, antes.distance_to(p.pos))
	var alvo_y := vida.altura(p.pos) if p.estado != Pessoa.CENA else p.y
	p.y = move_toward(p.y, alvo_y, dt * 1.6)


func _no_passeio(p: Pessoa, i: int, dir: int, s: float) -> void:
	p.pas = i
	p.dir = dir
	p.s = s
	p.estado = Pessoa.ANDA
	p.rota = PackedVector2Array()
	_por_no_lugar(p)
	p.giro = atan2(-_rumo(p).x, -_rumo(p).y)
	_planejar(p)


func _rumo(p: Pessoa) -> Vector2:
	return Vias.rumo(Vias.p_pts[p.pas], Vias.p_ac[p.pas], p.s) * p.dir


func _por_no_lugar(p: Pessoa) -> void:
	var d := _rumo(p)
	p.pos = Vias.ponto(Vias.p_pts[p.pas], Vias.p_ac[p.pas], p.s) + Vector2(-d.y, d.x) * (p.lado + p.esquiva)


func _andar(p: Pessoa, dt: float) -> void:
	var total := Vias.p_ac[p.pas][-1]
	var v := p.vel
	# desvia do jogador: um passo pro lado, e espera se ele estiver plantado no caminho
	var foge := 0.0
	if p.dist < 5.0:
		var r := vida.jogador_no_mapa - p.pos
		var d := _rumo(p)
		var f := r.dot(d)
		var l := d.cross(r)
		if f > 0.0 and f < 2.2 and absf(l) < 0.75:
			foge = -0.75 if l > 0.0 else 0.75
			if f < 0.8 and absf(l) < 0.5:
				v = 0.25
	if p.zebra >= 0:  # atravessando: passo mais ligeiro, e para se vier um carro
		v = 0.0 if vida.transito.vem_carro(p.zebra, p.s, p.dir) else maxf(v * 1.25, 1.5)
	for o: Vector3 in vida.obstaculos_a_pe:
		var r := Vector2(o.x, o.y) - p.pos
		if absf(r.x) > 3.0 or absf(r.y) > 3.0:
			continue
		var d := _rumo(p)
		var f := r.dot(d)
		var l := d.cross(r)
		if f > -0.2 and f < 2.2 + o.z and absf(l) < o.z + 0.35:
			foge = (-1.0 if l > 0.0 else 1.0) * (o.z + 0.5)
	p.esquiva = move_toward(p.esquiva, foge, dt * 1.4)
	p.s += v * dt * p.dir
	if p.parada_em >= 0.0 and (p.s - p.parada_em) * p.dir >= 0.0:
		p.s = p.parada_em
		p.parada_em = -1.0
		_por_no_lugar(p)
		_parar(p)
		return
	if p.s >= total or p.s <= 0.0:
		p.s = clampf(p.s, 0.0, total)
		_esquina(p)
		return
	var antes := p.pos
	_por_no_lugar(p)
	var salto := p.pos - antes  # na emenda de um passeio com outro o lado muda: chega lá andando, sem pular
	var maximo := maxf(v, 0.6) * 1.35 * dt
	if salto.length() > maximo:
		p.pos = antes + salto.normalized() * maximo
	var d := p.pos - antes
	if d.length() > 0.002:
		p.giro = lerp_angle(p.giro, atan2(-d.x, -d.y), minf(1.0, dt * 6.0))


func _esquina(p: Pessoa) -> void:
	var no := Vias.p_b[p.pas] if p.dir > 0 else Vias.p_a[p.pas]
	var veio_de := Vias.p_tipo[p.pas]
	_largar_zebra(p)
	var soma := 0.0
	var ops := []
	var h := vida.praia_cheia()
	for i in Vias.no_passeios[no]:
		if i == p.pas:
			continue
		var peso := 3.0
		match Vias.p_tipo[i]:
			Vias.TRAVESSIA:
				peso = 0.9 if veio_de != Vias.TRAVESSIA else 0.05
			Vias.AREIA:
				peso = (2.6 if p.banhista else 0.8) * h
		if peso > 0.0:
			ops.append([i, peso])
			soma += peso
	var escolha := p.pas
	var n := _rng.randf() * soma
	for o: Array in ops:
		n -= o[1]
		if n <= 0.0:
			escolha = o[0]
			break
	var dir := 1 if Vias.p_a[escolha] == no and (escolha != p.pas or p.dir < 0) else -1
	p.pas = escolha
	p.dir = dir
	p.s = 0.0 if dir > 0 else Vias.p_ac[escolha][-1]
	p.parada_em = -1.0
	if Vias.p_tipo[escolha] == Vias.TRAVESSIA:
		p.estado = Pessoa.ZEBRA
		p.t = 0.0
		p.giro_alvo = atan2(-_rumo(p).x, -_rumo(p).y)
	else:
		_planejar(p)


## O que fazer neste pedaço de calçada: entrar numa porta, olhar uma vitrine, mexer no celular... ou só passar.
func _planejar(p: Pessoa) -> void:
	p.parada_em = -1.0
	var total := Vias.p_ac[p.pas][-1]
	var tipo := Vias.p_tipo[p.pas]
	var n := _rng.randf()
	if tipo == Vias.CALCADA:
		var ps: Array = Vias.portas_do.get(p.pas, [])
		if not ps.is_empty() and n < 0.42:
			var i: int = ps[_rng.randi() % ps.size()]
			var porta: Dictionary = Vias.portas[i]
			var na_frente: bool = (float(porta["s"]) - p.s) * p.dir > 1.0
			if na_frente and not vida.no_lote(porta["p"]):
				if porta.has("vitrine") and n < 0.20:
					p.parada_em = float(porta["s"])
					p.parada = {"o": "vitrine", "porta": i}
					return
				var aberta: bool = porta["tipo"] in ["casa", "predio"] or (vida.hora() > 7.5 and vida.hora() < 21.0)
				if aberta:
					p.parada_em = float(porta["s"])
					p.parada = {"o": "entrar", "porta": i}
					return
	if total > 9.0 and n > 0.93 and p.grupo.is_empty():
		var onde := _rng.randf_range(3.0, total - 3.0)
		if (onde - p.s) * p.dir > 1.0:
			p.parada_em = onde
			p.parada = {"o": "celular" if tipo != Vias.AREIA else "mar"}


func _parar(p: Pessoa) -> void:
	match str(p.parada.get("o", "")):
		"vitrine":
			var porta: Dictionary = Vias.portas[p.parada["porta"]]
			p.rota = PackedVector2Array([porta["vitrine"]])
			p.ri = 0
			p.depois = "vitrine"
			p.estado = Pessoa.ROTA
		"entrar":
			p.rota = PackedVector2Array([Vias.portas[p.parada["porta"]]["p"]])
			p.ri = 0
			p.depois = "entrar"
			p.estado = Pessoa.ROTA
		"mar":
			p.estado = Pessoa.PARADA
			p.t = _rng.randf_range(4.0, 12.0)
			p.olhar(p.pos + Vector2(_rng.randf_range(-4.0, 4.0), -20.0))
		"celular":
			p.estado = Pessoa.PARADA
			p.t = _rng.randf_range(4.0, 9.0)
			p.postura(Pessoa.CELULAR)


func _andar_rota(p: Pessoa, dt: float) -> void:
	if p.ri < p.rota.size():
		var d := p.rota[p.ri] - p.pos
		var l := d.length()
		if l < 0.12:
			p.ri += 1
		else:
			p.pos += d / l * minf(l, p.vel * dt)
			p.giro = lerp_angle(p.giro, atan2(-d.x, -d.y), minf(1.0, dt * 7.0))
			return
	if p.ri < p.rota.size():
		return
	match p.depois:
		"entrar":
			entradas += 1
			p.estado = Pessoa.DENTRO
			p.depois = "some" if _rng.randf() < 0.35 or gente.size() > vida.alvo_gente() else "volta"
			p.t = _rng.randf_range(9.0, 34.0)
			for f in p.grupo:
				f.estado = Pessoa.DENTRO
				f.t = INF
			if p.pet != null:
				p.pet.estado = Bicho.FORA
		"vitrine":
			var porta: Dictionary = Vias.portas[p.parada["porta"]]
			p.giro_alvo = float(porta["giro_v"])
			p.estado = Pessoa.PARADA
			p.t = _rng.randf_range(4.0, 9.0)
			p.depois = "volta"
			p.rota = PackedVector2Array([_pe_da_calcada(p)])
			p.ri = 0
		_:
			p.rota = PackedVector2Array()
			p.giro_alvo = INF
			p.estado = Pessoa.ANDA


func _pe_da_calcada(p: Pessoa) -> Vector2:
	var d := _rumo(p)
	return Vias.ponto(Vias.p_pts[p.pas], Vias.p_ac[p.pas], p.s) + Vector2(-d.y, d.x) * p.lado


func _sair_da_porta(p: Pessoa, i: int) -> void:
	var porta: Dictionary = Vias.portas[i]
	p.pos = porta["p"]
	p.y = vida.altura(p.pos)
	p.pas = int(porta["passeio"])
	p.s = float(porta["s"])
	p.dir = 1 if _rng.randf() < 0.5 else -1
	p.parada_em = -1.0
	p.rota = PackedVector2Array([_pe_da_calcada(p)])
	p.ri = 0
	p.depois = "volta"
	p.estado = Pessoa.ROTA
	var d := p.rota[0] - p.pos
	p.giro = atan2(-d.x, -d.y)
	for f in p.grupo:
		f.estado = Pessoa.SEGUE
		f.pos = p.pos + Vector2(_rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.2, 0.2))
		f.y = p.y
	if p.pet != null:
		p.pet.estado = Bicho.SEGUE
		p.pet.pos = p.pos
		p.pet.y = p.y


# --- A faixa de pedestre ------------------------------------------------------------------------------------

func _mexer_zebra(i: int, n: int) -> void:
	var antes := int(vida.na_zebra.get(i, 0))
	var depois := maxi(0, antes + n)
	vida.na_zebra[i] = depois
	var z: Vector2 = _zebra_quando.get(i, Vector2(-99, -99))
	if antes == 0 and depois > 0:
		z.x = _agora
	elif antes > 0 and depois == 0:
		z.y = _agora
	_zebra_quando[i] = z


func _esperar_zebra(p: Pessoa) -> void:
	# com carro esperando, atravessam em bando: quem chegou agora junta-se a quem acabou de entrar ou espera os carros passarem
	if not p.pede and p.t < 20.0 and vida.transito.cansou(p.pas):
		var z: Vector2 = _zebra_quando.get(p.pas, Vector2(-99, -99))
		if int(vida.na_zebra.get(p.pas, 0)) > 0:
			if _agora - z.x > 2.5:
				return
		elif _agora - z.y < 6.0:
			return
	if not p.pede and p.t > 1.6:  # pôs o pé: ninguém mais entra no cruzamento por cima desta faixa
		p.pede = true
		p.zebra = p.pas
		_mexer_zebra(p.pas, 1)
	if vida.transito.zebra_livre(p.pas) and (p.pede or not vida.carro_perto(p.pos, 13.0)):
		if not p.pede:
			p.zebra = p.pas
			_mexer_zebra(p.pas, 1)
		p.pede = false
		p.giro_alvo = INF
		p.estado = Pessoa.ANDA


## Tem alguém passando (ou quase chegando) na altura `s` da travessia? Quem já passou, ou ainda está longe, não segura o carro.
func na_frente(z: int, s: float) -> bool:
	for p in gente:
		if p.zebra != z:
			continue
		var falta := (s - p.s) * p.dir
		if falta > (-1.4 if p.grupo.is_empty() and p.pet == null else -2.6) and falta < 11.0:
			return true
	return false


func _largar_zebra(p: Pessoa) -> void:
	if p.zebra < 0:
		return
	if p.grupo.is_empty() and p.pet == null:
		_mexer_zebra(p.zebra, -1)
	else:
		_zebra_larga.append([p.zebra, 1.5])
	p.zebra = -1
	p.pede = false


# --- Em grupo ---------------------------------------------------------------------------------------------------

func _lugar_no_grupo(p: Pessoa, f: Pessoa) -> Vector2:
	var frente := Vector2(-sin(p.giro), -cos(p.giro))
	return p.pos + Vector2(-frente.y, frente.x) * f.off.x - frente * f.off.y


func _seguir(f: Pessoa, dt: float) -> void:
	var p := f.lider
	var parado := p.estado in [Pessoa.PARADA, Pessoa.CENA] and p.forca < 0.2
	var alvo := _lugar_no_grupo(p, f)
	if parado and p.pose_alvo == Pessoa.CONVERSA:
		alvo = f.pos  # na roda de conversa cada um fica onde está
	var d := alvo - f.pos
	var l := d.length()
	if l > 0.06:
		var v := minf(l * 2.4, p.vel * 1.7)
		f.pos += d / l * minf(l, v * dt)
		if l > 0.3 or not parado:
			var g := atan2(-d.x, -d.y) if l > 0.35 else p.giro
			f.giro = lerp_angle(f.giro, g, minf(1.0, dt * 6.0))
	if parado:
		if p.pose_alvo == Pessoa.CONVERSA:
			f.olhar(p.pos)
			f.postura(Pessoa.CONVERSA if int(f.t * 0.3) % 2 == 0 else Pessoa.EM_PE)
			f.t += dt
		else:
			f.giro_alvo = p.giro_alvo
	else:
		f.giro_alvo = INF
		f.postura(Pessoa.EM_PE)


## Dois conhecidos se cruzam: às vezes param pra conversar. Os cachorros deles se conhecem também (BichosDaCidade).
func _encontros() -> void:
	var perto := []
	for p in gente:
		if p.dist < 34.0 and p.estado == Pessoa.ANDA and p.lider == null and p.falou <= 0.0 and Vias.p_tipo[p.pas] in [Vias.CALCADA, Vias.AREIA]:
			perto.append(p)
		p.falou = maxf(0.0, p.falou - 0.6)
	for i in perto.size():
		for k in range(i + 1, perto.size()):
			var a: Pessoa = perto[i]
			var b: Pessoa = perto[k]
			if a.estado != Pessoa.ANDA or b.estado != Pessoa.ANDA or a.pos.distance_squared_to(b.pos) > 2.6:
				continue
			a.falou = 25.0
			b.falou = 25.0
			if _rng.randf() < 0.45 or a.pet != null and b.pet != null:
				_conversar(a, b, _rng.randf_range(6.0, 13.0))


func _conversar(a: Pessoa, b: Pessoa, tempo: float) -> void:
	for p: Pessoa in [a, b]:
		p.estado = Pessoa.PARADA
		p.t = tempo
		p.rota = PackedVector2Array()
		p.postura(Pessoa.CONVERSA)
		p.olhar((b if p == a else a).pos)


## O jogador cumprimentou.
func cumprimentar(p: Pessoa, de: Vector2) -> void:
	p.falou = 12.0
	if p.estado in [Pessoa.ANDA, Pessoa.PARADA] and p.rota.is_empty():
		p.estado = Pessoa.PARADA
		p.t = 2.4
		p.postura(Pessoa.ACENO)
		p.olhar(de)
