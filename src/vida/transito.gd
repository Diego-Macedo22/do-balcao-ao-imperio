class_name Transito
extends Node
## O trânsito: carros que andam pela mão certa, seguem o da frente, param no cruzamento ocupado, dão passagem pra quem
## atravessa na faixa e respeitam o jogador. Leve de propósito: cada carro é uma conta, não um corpo físico.
## - Seguir o da frente: IDM (acelera até a velocidade da rua; freia pela distância e pela diferença de velocidade).
## - Cruzamento: cada conversão é reservada por quem vai passar; a que se cruza com uma reservada espera. Só entra quem
##   cabe do outro lado (ninguém fecha o cruzamento), e quem já está na rotatória tem a preferência.
## - Só existe trânsito em volta do jogador: o carro nasce e some fora da vista.

const ACEL := 2.0
const FREIA := 2.8
const PARADO := 1.5  # m entre para-choques numa fila
const TIPOS := {"popular": 30, "seda": 24, "suv": 18, "picape": 10, "van": 8, "bau": 6, "taxi": 6}
const TIPOS_CHAVES := ["popular", "seda", "suv", "picape", "van", "bau", "taxi"]

var vida: VidaCidade
var carros: Array[Carro] = []
var _ocupa := {}  # caminho -> Array[Carro]
var _reservas := {}  # conversão -> quantos
var _espera := {}  # conversão -> Vector2(quando, há quantos segundos) de quem está parado querendo passar
var _vez := {}  # o mesmo, só de quem já poderia ir: é a vez dele
var _rng := RandomNumberGenerator.new()
var _q := 0
var buzinas := 0  # quantas vezes alguém buzinou (teste)
var batidas := 0  # carros que se encostaram (tem que ser 0)


func _ready() -> void:
	VidaCidade.sortear(_rng, 1)


# --- População -------------------------------------------------------------------------------------

func ajustar(alvo: int, raio: float, primeira := false) -> void:
	for c: Carro in carros.duplicate():
		if c.dono != null or c.chamado_por != null:
			continue
		if c.dist > raio * 1.35 or (c.dist > raio * 0.75 and carros.size() > alvo and not vida.na_vista(c.meio(), 4.0)):
			tirar(c)
	var tentativas := 40 if primeira else 5
	var andando := carros.filter(func(c: Carro) -> bool: return c.dono == null).size()  # quem está no pátio da loja não conta
	while andando < alvo and tentativas > 0:
		tentativas -= 1
		andando += int(_nascer(raio, primeira))


func _nascer(raio: float, primeira: bool) -> bool:
	var perto := Vias.faixas_perto(vida.olho, raio)
	if perto.is_empty():
		return false
	var i := perto[_rng.randi() % perto.size()]
	var s := _rng.randf_range(3.0, maxf(3.5, Vias.m[i] - 6.0))
	if s > Vias.m[i] - 4.0:
		return false
	var p := Vias.ponto(Vias.pts[i], Vias.ac[i], s)
	var d := p.distance_to(vida.olho)
	if d > raio or d < (24.0 if primeira else raio * 0.45):
		return false
	if not primeira and d < raio * 0.95 and vida.na_vista(p, 5.0):
		return false
	for o: Carro in _ocupa.get(i, []):
		if absf(o.s - s) < 11.0:
			return false
	if vida.lugar_ocupado(p, 5.0):
		return false
	var c := novo()
	entrar_na_faixa(c, i, s)
	c.v = Vias.vel[i] * 0.8
	c.assentar()
	return true


func novo(modelo := "") -> Carro:
	var c := Carro.new()
	MalhasVida.fichas()
	c.modelo = modelo if modelo != "" else _sortear_tipo()
	c.comp = float(MalhasVida.veiculos[c.modelo]["comp"])
	c.larg = float(MalhasVida.veiculos[c.modelo]["larg"])
	c.cor = 0 if c.modelo == "taxi" or (c.modelo == "bau" and _rng.randf() < 0.6) else (_rng.randi() % MalhasVida.PINTURAS.size())
	c.animo = _rng.randf_range(0.86, 1.08)
	carros.append(c)
	return c


func _sortear_tipo() -> String:
	var n := _rng.randi() % 102
	for t: String in TIPOS_CHAVES:
		n -= int(TIPOS[t])
		if n < 0:
			return t
	return "popular"


func tirar(c: Carro) -> void:
	_sair_do_caminho(c)
	_soltar(c, true)
	carros.erase(c)


func limpar() -> void:
	carros.clear()
	_ocupa.clear()
	_reservas.clear()


func entrar_na_faixa(c: Carro, i: int, s: float) -> void:
	_sair_do_caminho(c)
	c.cam = i
	c.na_linha(Vias.pts[i], Vias.ac[i], s)
	c.prox = -1
	if not _ocupa.has(i):
		_ocupa[i] = []
	_ocupa[i].append(c)


func _sair_do_caminho(c: Carro) -> void:
	if c.cam >= 0 and _ocupa.has(c.cam):
		_ocupa[c.cam].erase(c)
	c.cam = -1


func _soltar(c: Carro, tudo := false) -> void:
	if c.atras >= 0:
		_reservas[c.atras] = maxi(0, int(_reservas.get(c.atras, 0)) - 1)
		c.atras = -1
	if tudo and c.reserva >= 0:
		_reservas[c.reserva] = maxi(0, int(_reservas.get(c.reserva, 0)) - 1)
		c.reserva = -1


## Há carro passando (ou com a vez) por cima desta travessia?
func zebra_livre(p: int) -> bool:
	for l in Vias.zebra_ligs.get(p, PackedInt32Array()):
		if int(_reservas.get(l, 0)) > 0:
			return false
	return true


## Quem está a pé na travessia `z`, na altura `s` e andando pro lado `dir`: vem um carro logo ali na frente?
func vem_carro(z: int, s: float, dir: int) -> bool:
	for l in Vias.zebra_ligs.get(z, PackedInt32Array()):
		if int(_reservas.get(l, 0)) == 0:
			continue
		var x := Vias.cruza(l, z)
		var falta := (x.y - s) * dir
		if falta < 0.4 or falta > 2.8:
			continue
		for c: Carro in carros:
			if c.reserva == l and c.m - c.s + x.x < 16.0 or c.cam == l and x.x - c.s < 16.0 and c.s - c.comp < x.x + 0.6 or c.atras == l and c.m > 0.0 and Vias.m[l] + c.s - c.comp < x.x + 0.6:
				return true
	return false


## Dá pra entrar na faixa `i` na altura `s` sem fechar ninguém?
func cabe_na_faixa(i: int, s: float, comp: float, menos: Array = []) -> bool:
	for o: Carro in _ocupa.get(i, []):
		if not o in menos and o.s - o.comp < s + 2.0 and o.s > s - comp - 3.0 - o.v * 2.2:
			return false
	return true


# --- Andar --------------------------------------------------------------------------------------------

var _desviando := 0


func _livre_atras(c: Carro) -> bool:
	for o: Carro in _ocupa.get(c.cam, []):
		if o != c and o.s < c.s and c.s - c.comp - o.s < 4.5:
			return false
	return c.s > c.comp + 1.0


func passo(dt: float) -> void:
	_q += 1
	_desviando = 0
	for c: Carro in carros:
		_desviando += int(c.desvio != 0.0)
	for c: Carro in carros:
		c.devendo += dt
		c.dist = c.frente.distance_to(vida.olho)
		var cada := 1 if c.dist < 60.0 else (2 if c.dist < 110.0 else 4)
		if cada > 1 and (_q + c.cor) % cada != 0:
			continue
		var d := minf(c.devendo, 0.25)
		c.devendo = 0.0
		if c.dono == null:
			_andar(c, d)
		else:
			_andar_avulso(c, d)


# --- Chamar um carro pra loja (estacionamento e drive-thru) -----------------------------------------------

## O próximo carro que pode ir pra `faixa` e parar em `s_alvo`: um que já vem por ela, um que vai entrar nela, ou um novo,
## fora da vista. Quando chega no ponto, `quem.assumir(carro)`. null = agora não dá (tente de novo daqui a pouco).
func chamar(faixa: int, s_alvo: float, quem: Object, modelo := "", aceita: Array = []) -> Carro:
	var melhor: Carro = null
	for o: Carro in _ocupa.get(faixa, []):
		if o in carros and _serve(o, aceita) and o.s > 1.0 and o.s < s_alvo - 13.0 and (melhor == null or o.s > melhor.s):
			melhor = o
	var chegam: Array[int] = []
	for l in range(Vias.nf, Vias.nf + Vias.para.size()):
		if Vias.para[l - Vias.nf] == faixa:
			chegam.append(l)
	if melhor == null and s_alvo > 2.0:
		for l in chegam:
			for o: Carro in _ocupa.get(l, []) + _ocupa.get(Vias.de[l - Vias.nf], []):
				if o in carros and _serve(o, aceita) and (o.cam == l or (o.reserva < 0 and o.m - o.s > 1.0)) and (melhor == null or o.dist < melhor.dist):
					melhor = o
	if melhor == null and not chegam.is_empty():
		var onde := Vector3(-1, 0, INF)  # faixa, s, quanto falta: o lugar escondido mais perto
		for tentativa in 12:
			var i := Vias.de[chegam[_rng.randi() % chegam.size()] - Vias.nf]
			var falta := 0.0
			if tentativa % 2 == 1:  # uma quadra antes
				var antes: Array[int] = []
				for l in range(Vias.nf, Vias.nf + Vias.para.size()):
					if Vias.para[l - Vias.nf] == i:
						antes.append(Vias.de[l - Vias.nf])
				if not antes.is_empty():
					falta = Vias.m[i]
					i = antes[_rng.randi() % antes.size()]
			var s := _rng.randf_range(4.0, maxf(4.5, Vias.m[i] - 7.0))
			falta += Vias.m[i] - s
			var p := Vias.ponto(Vias.pts[i], Vias.ac[i], s)
			if falta > onde.z or p.distance_to(vida.olho) < 26.0 or (p.distance_to(vida.olho) < 90.0 and vida.na_vista(p, 5.0)) or not cabe_na_faixa(i, s, 5.0):
				continue
			onde = Vector3(i, s, falta)
		if onde.x >= 0.0:
			melhor = novo(modelo)
			entrar_na_faixa(melhor, int(onde.x), onde.y)
			melhor.v = Vias.vel[int(onde.x)] * 0.7
			melhor.assentar()
	if melhor != null:
		melhor.destino = faixa
		melhor.chamado_por = quem
		melhor.s_alvo = s_alvo
		if melhor.cam < Vias.nf and melhor.cam != faixa and melhor.reserva < 0:
			_escolher(melhor)
	return melhor


func _serve(c: Carro, aceita: Array) -> bool:
	return c.dono == null and c.chamado_por == null and (c.modelo in aceita if not aceita.is_empty() else not c.modelo in ["bau", "van", "taxi"])


## O pátio assume: o carro sai das contas da rua (mas continua desenhado).
func largar(c: Carro) -> void:
	_sair_do_caminho(c)
	_soltar(c, true)
	c.prox = -1


## Quem está saindo da rua, ou voltando pra ela, por um caminho próprio ainda ocupa a faixa: os outros veem esta sombra.
func por_sombra(o: Carro, faixa: int, c: Carro) -> Carro:
	return por_sombra_em(o, faixa, c.frente, c.v, c.comp)


func por_sombra_em(o: Carro, faixa: int, frente: Vector2, v: float, comp: float) -> Carro:
	if o == null:
		o = Carro.new()
		o.cam = faixa
	if not _ocupa.has(faixa):
		_ocupa[faixa] = []
	if not o in _ocupa[faixa]:
		_ocupa[faixa].append(o)
	o.s = Vias.perto(Vias.pts[faixa], Vias.ac[faixa], frente).x + 0.6
	o.v = v
	o.comp = comp + 0.4
	return o


## Metros livres na frente de `o` na faixa, até o para-choque do próximo.
func folga_na_faixa(faixa: int, o: Carro) -> float:
	var r := INF
	for q: Carro in _ocupa.get(faixa, []):
		if q != o and q.s > o.s:
			r = minf(r, q.s - q.comp - o.s)
	return r


func tirar_sombra(o: Carro) -> void:
	if o != null:
		_sair_do_caminho(o)


## A conversão que leva de `i` até `destino`, direto ou por mais uma quadra. -1 = por aqui não chega.
func _rumo_a(i: int, destino: int) -> int:
	for l in Vias.saidas[i]:
		if Vias.para[l - Vias.nf] == destino:
			return l
	for l in Vias.saidas[i]:
		for l2 in Vias.saidas[Vias.para[l - Vias.nf]]:
			if Vias.para[l2 - Vias.nf] == destino:
				return l
	return -1


func _escolher(c: Carro) -> void:
	var ops := Vias.saidas[c.cam]
	if c.destino >= 0:
		var vai := _rumo_a(c.cam, c.destino)
		if vai >= 0:
			c.prox = vai
			return
	var soma := 0.0
	var pesos := []
	for l in ops:
		var g := absf(Vias.giro[l - Vias.nf])
		var p := 3.0 if g < 0.5 else (2.0 if Vias.giro[l - Vias.nf] > 0.0 else 1.4)
		pesos.append(p)
		soma += p
	var n := _rng.randf() * soma
	for i in ops.size():
		n -= pesos[i]
		if n <= 0.0:
			c.prox = ops[i]
			return
	c.prox = ops[-1]


## Tem carro mofando por causa desta travessia? Aí quem vai a pé deixa um passar.
func cansou(zebra: int) -> bool:
	for l in Vias.zebra_ligs.get(zebra, PackedInt32Array()):
		var e: Vector2 = _espera.get(l, Vector2(-99, 0))
		if e.x >= _q - 5 and e.y > 2.5:
			return true
	return false


## Quem espera há muito tempo passa na frente dos que cruzam com ele: ninguém mofa na linha de parada. Só guarda a vez quem
## já poderia ir (faixa de pedestre livre e lugar do outro lado); senão um parado seguraria todos os outros.
func _reservar(c: Carro) -> bool:
	var l := c.prox
	var espera := c.parado_t if c.v < 0.2 else 0.0
	if espera > 2.0:
		_espera[l] = Vector2(_q, espera)
	for z in Vias.lig_zebras.get(l, PackedInt32Array()):
		if int(vida.na_zebra.get(z, 0)) > 0 and vida.povo.na_frente(z, Vias.cruza(l, z).y):
			return false
	# cabe do outro lado?
	var dest := Vias.para[l - Vias.nf]
	var livre := Vias.m[dest]
	for r: Carro in _ocupa.get(dest, []):
		livre = minf(livre, r.s - r.comp + r.v * 1.4)
	livre -= float(_reservas.get(l, 0)) * 5.5
	if livre < c.comp + PARADO:
		return false
	if espera > 6.0:
		_vez[l] = Vector2(_q, espera)
	for o in Vias.contra[l - Vias.nf]:
		var e: Vector2 = _vez.get(o, Vector2(-99, 0))
		if e.x >= _q - 5 and e.y > espera + 0.5:
			return false
		if int(_reservas.get(o, 0)) > 0:
			return false
		var de := Vias.de[o - Vias.nf]
		if Vias.roda[de] == 1 and Vias.roda[c.cam] == 0:  # quem está na rotatória passa primeiro
			for r: Carro in _ocupa.get(de, []):
				if r.prox == o and r.m - r.s < 9.0 and r.v > 0.6:
					return false
	_reservas[l] = int(_reservas.get(l, 0)) + 1
	c.reserva = l
	return true


func _andar(c: Carro, dt: float) -> void:
	if c.cambalhota != null:  # no ar não se acelera
		c.v = 0.0
		return
	var i := c.cam
	var v0 := Vias.vel[i] * c.animo
	var folga := INF
	var v_frente := 0.0
	for o: Carro in _ocupa.get(i, []):
		if o != c and o.s > c.s and o.s - o.comp - c.s < folga:
			folga = o.s - o.comp - c.s
			v_frente = o.v
	var resta := c.m - c.s
	if c.chamado_por != null and i == c.destino:
		var falta := c.s_alvo - c.s
		v0 = minf(v0, sqrt(12.0 + 3.0 * maxf(falta, 0.0)))
		c.seta = 1
		if falta <= 0.0:
			var quem := c.chamado_por
			c.chamado_por = null
			quem.assumir(c)
			return
	if i < Vias.nf:
		if c.prox < 0:
			_escolher(c)
		if resta < 34.0:
			var vc := Vias.vel[c.prox]
			v0 = minf(v0, sqrt(vc * vc + 2.0 * 1.7 * maxf(resta, 0.0)))
			if c.reserva < 0 and not (resta < c.v * c.v / (2.0 * FREIA) + 5.0 and folga > resta and _reservar(c)):
				if resta - 0.9 < folga:
					folga = resta - 0.9 + PARADO * 0.8
					v_frente = 0.0
			elif folga > 1e6:
				folga = _seguinte(c.prox, resta, c)
				v_frente = _v_seg
		c.seta = 0
		if resta < 22.0:
			var g := Vias.giro[c.prox - Vias.nf]
			c.seta = 1 if g > 0.55 else (-1 if g < -0.55 else 0)
	else:
		if folga > 1e6:
			folga = _seguinte(Vias.para[i - Vias.nf], resta, c)
			v_frente = _v_seg
	_acelerar(c, dt, v0, folga, v_frente)
	if c.s >= c.m:
		_virar_pagina(c)
	if c.dono != null:
		return
	if c.atras >= 0 and c.cam < Vias.nf and c.s > c.comp - 0.4:
		_soltar(c)
	c.puxar(dt)
	c.y = 0.0


var _v_seg := 0.0


## O último carro do caminho seguinte: a que distância está o para-choque dele.
func _seguinte(i: int, resta: float, c: Carro) -> float:
	var r := INF
	_v_seg = 0.0
	for o: Carro in _ocupa.get(i, []):
		if o != c and resta + o.s - o.comp < r:
			r = resta + o.s - o.comp
			_v_seg = o.v
	return r


func _virar_pagina(c: Carro) -> void:
	var sobra := c.s - c.m
	if c.cam < Vias.nf:
		if c.reserva < 0:  # não era a vez: segura na linha
			c.s = c.m
			c.v = 0.0
			return
		var l := c.reserva
		if c.chamado_por == null and Vias.borda[l - Vias.nf] == 1 and c.dist > 60.0 and not vida.na_vista(c.meio(), 4.0):
			tirar.call_deferred(c)
		_sair_do_caminho(c)
		c.cam = l
		c.reserva = -1
		_soltar(c)
		c.atras = l
	else:
		var f := Vias.para[c.cam - Vias.nf]
		_sair_do_caminho(c)
		c.cam = f
		c.prox = -1
	c.na_linha(Vias.pts[c.cam], Vias.ac[c.cam], sobra)
	if not _ocupa.has(c.cam):
		_ocupa[c.cam] = []
	_ocupa[c.cam].append(c)
	if c.cam < Vias.nf:
		if c.chamado_por != null and c.cam != c.destino and _rumo_a(c.cam, c.destino) < 0:  # errou a esquina: quem chamou, chama outro
			c.chamado_por = null
			c.destino = -1
		_escolher(c)
		vida.carro_na_faixa(c)


## Rota avulsa (o pátio da loja): mesma direção e mesmo freio, com o ponto de parada que o dono manda.
func _andar_avulso(c: Carro, dt: float) -> void:
	if c.pts.size() < 2 or c.cambalhota != null:
		c.v = 0.0
		return
	var folga := minf(c.parar_em, c.m) - c.s
	var v0 := minf(c.teto_v, sqrt(2.0 * 1.6 * maxf(folga, 0.0)) + 0.12)
	if folga <= 0.02:
		c.v = 0.0
		c.acel = 0.0
		c.freio = true
		c.parado_t += dt
		return
	# gente andando pelo pátio: espera passar; quem ficou parado no meio, depois de um tempo o carro contorna devagar
	var livre := INF
	var por_gente := false
	var h := (c.frente - c.tras).normalized() * (-1.0 if c.re else 1.0)
	var bico := c.tras if c.re else c.frente
	h = (h + Vias.rumo(c.pts, c.ac, minf(c.s + 1.2, c.m - 0.01))).normalized()
	for o: Vector3 in vida.no_patio:
		var r := Vector2(o.x, o.y) - bico
		var f := r.dot(h)
		if f > -0.5 and f < 4.5 and absf(r.cross(h)) < c.larg * 0.5 + o.z + 0.15:
			if f - 0.9 - o.z < livre:
				livre = f - 0.9 - o.z
				por_gente = o.z < 0.6  # (os carros do drive-thru são maiores: por esses ele espera)
	# diante de gente ele já para a uns 2 m (_acelerar): também conta como travado, senão ninguém tirava ele dali
	if livre < 0.6 or (por_gente and livre < PARADO * 1.6 and (c.v < 0.1 or c.travado_t > 6.0)):
		c.travado_t += dt
		if c.travado_t > 6.0:
			livre = INF
			v0 = minf(v0, 0.7)
	else:
		c.travado_t = maxf(0.0, c.travado_t - dt * 2.0)
	_acelerar(c, dt, v0, livre, 0.0)
	c.s = minf(c.s, minf(c.parar_em, c.m))
	c.puxar(dt)
	c.y = lerpf(c.y, vida.altura_do_carro(c.meio()), minf(1.0, dt * 6.0))


func _acelerar(c: Carro, dt: float, v0: float, folga: float, v_frente: float) -> void:
	# gente, bicho e moto na frente: só perto do jogador, que é onde isso se vê
	var gente := false
	if c.dist < 55.0:
		var h := (c.frente - c.tras).normalized()
		var bico := c.frente
		if c.re:
			h = -h
			bico = c.tras
		var rumo := Vias.rumo(c.pts, c.ac, minf(c.s + 2.0, c.m - 0.01)) * (1.0)
		h = (h + rumo).normalized()
		var alcance := c.v * 1.7 + 6.0
		if _desviando > 0 and c.desvio == 0.0:  # quem está contornando alguma coisa vem na contramão: espera ele passar
			for q: Carro in carros:
				if q != c and q.desvio != 0.0:
					var r2 := q.frente - bico
					var f2 := r2.dot(h)
					if f2 > 0.0 and f2 < alcance + 4.0 and absf(r2.cross(h)) < c.larg and f2 - 3.0 < folga:
						folga = f2 - 3.0
						v_frente = 0.0
		for o: Vector3 in vida.obstaculos:
			var r := Vector2(o.x, o.y) - bico
			var f := r.dot(h)
			if f > -0.4 and f < alcance and absf(r.cross(h)) < c.larg * 0.5 + o.z + 0.18:
				if f - 0.75 - o.z < folga:
					folga = f - 0.75 - o.z
					v_frente = 0.0
					gente = true
	folga = maxf(folga - PARADO * 0.5, 0.01)
	var querida := PARADO + maxf(0.0, c.v * 1.05 + c.v * (c.v - v_frente) / (2.0 * sqrt(ACEL * FREIA)))
	var a := ACEL * (1.0 - pow(c.v / maxf(v0, 0.1), 4.0) - pow(querida / folga, 2.0) if folga < 60.0 else 1.0 - pow(c.v / maxf(v0, 0.1), 4.0))
	a = clampf(a, -8.0, ACEL)
	if folga < 0.35 and v_frente < 0.3:
		a = -8.0
	c.acel = lerpf(c.acel, a, minf(1.0, dt * 6.0))
	c.freio = a < -0.5 or c.v < 0.15
	c.v = maxf(0.0, c.v + a * dt)
	c.s += c.v * dt
	if c.v < 0.2:
		c.parado_t += dt
	else:
		c.parado_t = 0.0
	if gente and c.v < 0.3:
		c.travado_t += dt
		if c.travado_t > 2.2 and c.travado_t - c.buzinou > 4.5:
			c.buzinou = c.travado_t
			buzinas += 1
			vida.buzinar(c)
		if c.travado_t > 9.0 and c.dono == null and c.cam < Vias.nf:  # largaram uma moto na rua: dá ré e contorna pela esquerda
			if c.travado_t < 11.5:
				if _livre_atras(c):
					c.s = maxf(c.s - 1.3 * dt, 0.0)
			else:
				c.desvio_alvo = -2.4
				c.travado_t = 11.5
				if folga > 0.9:
					c.v = 0.7
					c.s += c.v * dt
				else:
					c.travado_t = 9.0
	elif c.dono == null:
		if c.desvio_alvo != 0.0 and not gente:
			c.travado_t += dt
			if c.travado_t > 16.0:
				c.desvio_alvo = 0.0
				c.travado_t = 0.0
				c.buzinou = 0.0
		elif c.desvio_alvo == 0.0:
			c.travado_t = 0.0
			c.buzinou = 0.0
