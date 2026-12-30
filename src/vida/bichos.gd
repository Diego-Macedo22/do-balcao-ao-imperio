class_name BichosDaCidade
extends Node
## Os cachorros e os gatos. O cachorro passeia (com dono na guia ou solto na calçada), fareja poste, senta quando o dono
## para, convida o outro cachorro pra brincar e, se for de rua e ganhar carinho, segue o jogador um tempo. O gato é outro
## bicho: tem um canto dele (uma porta ou um capô de carro estacionado), se lambe, cochila, dá uma volta curta e some
## pela porta quando chega cachorro ou alguém correndo.

const CORES_CAO := [0, 0, 1, 2, 3, 5, 6, 7]  # MalhasVida.PELOS: o caramelo é o mais comum
const CORES_GATO := [0, 1, 1, 2, 4, 4, 7]

var vida: VidaCidade
var bichos: Array[Bicho] = []
var _rng := RandomNumberGenerator.new()
var _q := 0
var brincadeiras := 0  # (teste)


func _ready() -> void:
	VidaCidade.sortear(_rng, 4)


func novo(especie: String) -> Bicho:
	var b := Bicho.new()
	b.especie = especie
	var cores := CORES_CAO if especie == "cachorro" else CORES_GATO
	b.cor = cores[_rng.randi() % cores.size()]
	b.escala = _rng.randf_range(0.72, 1.3) if especie == "cachorro" else _rng.randf_range(0.85, 1.05)
	b.fase = _rng.randf() * TAU
	bichos.append(b)
	return b


func dar_cachorro(p: Pessoa) -> Bicho:
	var b := novo("cachorro")
	b.dono = p
	b.estado = Bicho.SEGUE
	b.pos = p.pos
	b.y = p.y
	p.pet = b
	return b


func tirar(b: Bicho) -> void:
	if b.dono != null and b.dono.pet == b:
		b.dono.pet = null
	bichos.erase(b)


func limpar() -> void:
	bichos.clear()


func contar(especie: String, soltos := false) -> int:
	return bichos.filter(func(b: Bicho) -> bool: return b.especie == especie and (not soltos or b.dono == null and b.cliente == null)).size()


func ajustar(caes: int, gatos: int, raio: float, primeira := false) -> void:
	for b: Bicho in bichos.duplicate():
		if b.dono == null and b.cliente == null and (b.sumir or b.dist > raio * 1.2) and b.estado != Bicho.COM_JOGADOR:
			tirar(b)
	var r := raio * 0.7
	if contar("cachorro", true) < maxi(1, caes / 3):
		var l := Vias.passeios_perto(vida.olho, r)
		if not l.is_empty():
			var i := l[_rng.randi() % l.size()]
			var s := _rng.randf() * Vias.p_ac[i][-1]
			var q := Vias.ponto(Vias.p_pts[i], Vias.p_ac[i], s)
			var d := q.distance_to(vida.olho)
			if Vias.p_tipo[i] != Vias.TRAVESSIA and d < r and d > (6.0 if primeira else 20.0) and not vida.no_lote(q) and (primeira or not vida.na_vista(q, 2.0)):
				var b := novo("cachorro")
				b.pas = i
				b.s = s
				b.dir = 1 if _rng.randf() < 0.5 else -1
				b.pos = q
				b.y = vida.altura(q)
				b.estado = Bicho.PASSEIA
	if contar("gato") < gatos:
		_por_gato(r, primeira)


func _por_gato(raio: float, primeira: bool) -> void:
	var b := novo("gato")
	if _rng.randf() < 0.4:  # um capô quentinho
		for v: Array in vida.estacionados:
			var q := Vector2(v[0].x, v[0].y)
			if q.distance_to(vida.olho) < raio and v[1] in ["popular", "seda", "taxi", "suv"] and (primeira or not vida.na_vista(q, 2.0)) \
					and not bichos.any(func(o: Bicho) -> bool: return o.especie == "gato" and o.pos.distance_to(q) < 12.0):
				var f := Vector2(-sin(v[0].z), -cos(v[0].z))
				b.no_alto = 0.90 if v[1] == "suv" else 0.72
				b.pos = q + f * (float(MalhasVida.veiculos[v[1]]["comp"]) * 0.32)
				b.casa = b.pos
				b.toca = Vector2.INF
				b.giro = float(v[0].z) + _rng.randf_range(0.8, 2.2)
				b.y = b.no_alto
				b.pose_alvo = Bicho.DEITADO
				b.t = _rng.randf_range(20.0, 60.0)
				return
	var l := Vias.passeios_perto(vida.olho, raio)
	for k in 6:
		if l.is_empty():
			break
		var i := l[_rng.randi() % l.size()]
		var ps: Array = Vias.portas_do.get(i, [])
		if ps.is_empty():
			continue
		var porta: Dictionary = Vias.portas[ps[_rng.randi() % ps.size()]]
		var q: Vector2 = porta["p"]
		var pe := Vias.ponto(Vias.p_pts[i], Vias.p_ac[i], float(porta["s"]))
		var casa := q.move_toward(pe, 1.1)
		if vida.no_lote(q) or q.distance_to(vida.olho) > raio or (not primeira and vida.na_vista(casa, 2.0)) or bichos.any(func(o: Bicho) -> bool: return o.especie == "gato" and o.pos.distance_to(q) < 12.0):
			continue
		b.toca = q
		b.casa = casa
		b.pos = casa
		b.y = vida.altura(casa)
		b.giro = atan2(-(pe - q).x, -(pe - q).y)
		b.pas = i
		b.t = _rng.randf_range(3.0, 10.0)
		b.pose_alvo = Bicho.SENTADO
		return
	bichos.erase(b)


# --- Passo a passo -------------------------------------------------------------------------------------------

func passo(dt: float) -> void:
	_q += 1
	for k in bichos.size():
		var b := bichos[k]
		b.devendo += dt
		b.dist = b.pos.distance_to(vida.olho)
		var cada := 1 if b.dist < 28.0 else (3 if b.dist < 55.0 else 6)
		if cada > 1 and (_q + k) % cada != 0:
			continue
		var d := minf(b.devendo, 0.3)
		b.devendo = 0.0
		if b.estado == Bicho.FORA:
			if b.especie == "gato":
				_voltar(b, d)
			continue
		var andou := _cachorro(b, d) if b.especie == "cachorro" else _gato(b, d)
		b.animar(d, andou)
		b.y = move_toward(b.y, b.no_alto if b.no_alto > 0.0 else vida.altura(b.pos), d * (4.0 if b.no_alto > 0.0 or b.corre else 1.5))


func _cachorro(b: Bicho, dt: float) -> float:
	b.carinho = maxf(0.0, b.carinho - dt)
	if b.carinho > 0.0:
		b.pose_alvo = Bicho.SENTADO if b.carinho < 2.2 else Bicho.PATA
		var d := vida.jogador_no_mapa - b.pos
		b.giro = lerp_angle(b.giro, atan2(-d.x, -d.y), minf(1.0, dt * 6.0))
		return 0.0
	match b.estado:
		Bicho.SEGUE:
			return _com_dono(b, dt)
		Bicho.COM_JOGADOR:
			b.t -= dt
			var j := vida.jogador_no_mapa
			var d := b.pos.distance_to(j)
			if b.t <= 0.0 or d > 25.0:
				b.estado = Bicho.PASSEIA
				_achar_calcada(b)
				return 0.0
			if d < 1.5:
				b.pose_alvo = Bicho.SENTADO
				b.giro = lerp_angle(b.giro, atan2(-(j - b.pos).x, -(j - b.pos).y), minf(1.0, dt * 5.0))
				return 0.0
			if vida.jogador_dentro():  # espera na porta
				b.pose_alvo = Bicho.SENTADO
				return 0.0
			b.pose_alvo = Bicho.EM_PE
			return b.ir(j + (b.pos - j).normalized() * 1.2, 1.4 if d < 3.0 else 3.6, dt)
		Bicho.PARADO:
			b.t -= dt
			if b.t <= 0.0:
				b.estado = Bicho.PASSEIA
				b.pose_alvo = Bicho.EM_PE
			return 0.0
		Bicho.PASSEIA:
			if b.pas < 0:
				_achar_calcada(b)
			b.s += dt * 1.05 * b.dir
			var total := Vias.p_ac[b.pas][-1]
			if b.s <= 0.0 or b.s >= total:
				# vira-lata esperto: dobra a esquina, mas não atravessa a rua
				var no := Vias.p_b[b.pas] if b.dir > 0 else Vias.p_a[b.pas]
				var ops := []
				for i in Vias.no_passeios[no]:
					if i != b.pas and Vias.p_tipo[i] != Vias.TRAVESSIA:
						ops.append(i)
				if ops.is_empty():
					b.dir = -b.dir
				else:
					b.pas = ops[_rng.randi() % ops.size()]
					b.dir = 1 if Vias.p_a[b.pas] == no else -1
				b.s = 0.0 if b.dir > 0 else Vias.p_ac[b.pas][-1]
			var alvo := Vias.ponto(Vias.p_pts[b.pas], Vias.p_ac[b.pas], b.s)
			var andou := b.ir(alvo, 1.6, dt)
			if _rng.randf() < dt * 0.09:
				b.estado = Bicho.PARADO
				var n := _rng.randf()
				b.pose_alvo = Bicho.CHEIRA if n < 0.5 else (Bicho.SENTADO if n < 0.8 else Bicho.DEITADO)
				b.t = _rng.randf_range(2.5, 5.0) if n < 0.5 else _rng.randf_range(6.0, 16.0)
			elif b.dist < 30.0:
				_outro_cao(b)
			return andou
	return 0.0


## Na guia: do lado do dono; se ele para, senta; de vez em quando fica pra trás farejando e depois alcança.
func _com_dono(b: Bicho, dt: float) -> float:
	var centro := b.pos
	var giro := b.giro
	var parado := true
	var v := 1.3
	if b.cliente != null:
		return vida.pet_do_cliente(b, dt)
	if b.dono == null:
		b.estado = Bicho.PASSEIA
		_achar_calcada(b)
		return 0.0
	centro = b.dono.pos
	giro = b.dono.giro
	parado = b.dono.forca < 0.15
	v = b.dono.vel
	var frente := Vector2(-sin(giro), -cos(giro))
	var alvo := centro + Vector2(-frente.y, frente.x) * 0.62 + frente * 0.35
	var d := b.pos.distance_to(alvo)
	b.t -= dt
	if b.pose_alvo == Bicho.CHEIRA and b.t > 0.0 and d < 1.9:
		return 0.0
	if parado:
		if d < 0.9:
			if b.pose_alvo in [Bicho.EM_PE, Bicho.CHEIRA] or (b.pose_alvo == Bicho.BRINCA and b.t <= 0.0):
				b.pose_alvo = Bicho.SENTADO
				b.t = _rng.randf_range(3.0, 7.0)
			_outro_cao(b)
			return 0.0
	elif b.t < -5.0 and _rng.randf() < dt * 0.12:
		b.pose_alvo = Bicho.CHEIRA
		b.t = _rng.randf_range(1.2, 2.2)
		return 0.0
	b.pose_alvo = Bicho.EM_PE
	return b.ir(alvo, clampf(d * 2.6, 0.0, v * 2.2), dt) if d > 0.08 else 0.0


## Encontrou outro cachorro: olham um pro outro e um faz o convite (peito no chão, rabo no alto).
func _outro_cao(b: Bicho) -> void:
	if b.pose_alvo == Bicho.BRINCA:
		return
	for o in bichos:
		if o == b or o.especie != "cachorro" or o.estado == Bicho.FORA or absf(o.pos.x - b.pos.x) > 2.6 or absf(o.pos.y - b.pos.y) > 2.6:
			continue
		var d := o.pos - b.pos
		b.giro = lerp_angle(b.giro, atan2(-d.x, -d.y), 0.15)
		if o.pose_alvo != Bicho.BRINCA and _rng.randf() < 0.03:
			b.pose_alvo = Bicho.BRINCA
			b.t = 2.6
			brincadeiras += 1
			if b.estado == Bicho.PASSEIA:
				b.estado = Bicho.PARADO
			if b.dist < 16.0:
				vida.latir(b)
		return


func _achar_calcada(b: Bicho) -> void:
	var melhor := Vector3(-1, 0, INF)
	for i in Vias.passeios_perto(b.pos, 20.0):
		if Vias.p_tipo[i] == Vias.TRAVESSIA:
			continue
		var q := Vias.perto(Vias.p_pts[i], Vias.p_ac[i], b.pos)
		if q.y < melhor.z:
			melhor = Vector3(i, q.x, q.y)
	b.pas = int(melhor.x)
	b.s = melhor.y
	b.dir = 1
	b.sumir = b.pas < 0


func _gato(b: Bicho, dt: float) -> float:
	b.t -= dt
	if b.carinho > 0.0:
		b.carinho -= dt
		b.pose_alvo = Bicho.SENTADO
		return 0.0
	if b.estado == Bicho.ROTA:
		var a := b.ir(b.rota[b.ri], 3.4 if b.corre else 0.75, dt)
		if b.pos.distance_to(b.rota[b.ri]) < 0.08:
			b.ri += 1
			if b.ri >= b.rota.size():
				if b.corre:  # sumiu pela porta (ou pra baixo do carro)
					b.estado = Bicho.FORA
					b.t = _rng.randf_range(18.0, 40.0)
				else:
					b.estado = Bicho.PARADO
					b.t = _rng.randf_range(4.0, 12.0)
				b.corre = false
		return a
	# susto: cachorro chegando perto, ou alguém correndo em cima
	var susto := b.no_alto <= 0.0 and b.pos.distance_to(vida.jogador_no_mapa) < 1.5 and vida.jogador_vel > 2.6 and not b.amigo
	if not susto and b.no_alto <= 0.0:
		for o in bichos:
			if o.especie == "cachorro" and o.estado != Bicho.FORA and absf(o.pos.x - b.pos.x) < 2.8 and absf(o.pos.y - b.pos.y) < 2.8:
				susto = true
				break
	if susto and b.toca != Vector2.INF:
		b.rota = PackedVector2Array([b.toca])
		b.ri = 0
		b.corre = true
		b.pose_alvo = Bicho.EM_PE
		b.estado = Bicho.ROTA
		if b.dist < 14.0:
			vida.miar(b)
		return 0.0
	if b.t <= 0.0:
		var n := _rng.randf()
		if b.no_alto > 0.0:
			b.pose_alvo = Bicho.DEITADO if n < 0.7 else Bicho.PATA
			b.t = _rng.randf_range(12.0, 40.0)
		elif n < 0.3:
			b.pose_alvo = Bicho.PATA
			b.t = _rng.randf_range(5.0, 9.0)
		elif n < 0.5:
			b.pose_alvo = Bicho.SENTADO
			b.t = _rng.randf_range(5.0, 12.0)
		elif n < 0.68:
			b.pose_alvo = Bicho.DEITADO
			b.t = _rng.randf_range(14.0, 30.0)
		else:  # uma volta curta em volta do canto dele
			var q := b.casa + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.8, 2.4)
			if vida.chao_de_gato(b.pos, q):
				b.pose_alvo = Bicho.EM_PE
				b.rota = PackedVector2Array([q])
				b.ri = 0
				b.estado = Bicho.ROTA
			b.t = 2.0
	return 0.0


func _voltar(b: Bicho, dt: float) -> void:
	b.t -= dt
	if b.t <= 0.0:
		b.pos = b.toca
		b.estado = Bicho.ROTA
		b.rota = PackedVector2Array([b.casa])
		b.ri = 0
		b.corre = false


## O jogador fez carinho. Devolve a chave do que aconteceu.
func carinho(b: Bicho) -> String:
	b.carinho = 4.5
	b.amigo = true
	if b.especie == "gato":
		return "vida_gato_ronrona"
	if b.dono == null and b.cliente == null and b.estado != Bicho.COM_JOGADOR:
		b.estado = Bicho.COM_JOGADOR
		b.t = 60.0
		return "vida_cao_segue"
	return "vida_cao_feliz"
