class_name ProvaRobo
extends RefCounted
## As provas dos robôs, só as regras: a pista de testes, a casa, a entrega de caixas, a corrida e o sumô. Mede em metros, vista de cima.
## O robô 0 é do jogador (`comando` vem do controle); o 1, se tem, é do rival e quem dirige é `piloto`. Os testes põem os dois no
## piloto pra comparar montagens. O que acontece de bonito pra mostrar sai em `avisos` ([tipo, onde, quem]).

const SUMO_RAIO := 1.85
const TEMPO := {"pista": 60.0, "casa": 50.0, "entrega": 60.0, "corrida": 80.0, "sumo": 30.0}
const AREA := {"pista": Vector2(8.6, 4.8), "casa": Vector2(6.6, 4.4), "entrega": Vector2(7.2, 4.4), "corrida": Vector2(9.6, 5.8), "sumo": Vector2(5.0, 5.0)}
const PISTA_LARGA := 0.62  # do meio à beira
const VOLTAS := 2
const FILMAR := 0.55  # s em cada canto da ronda
const TRACADO := [[-3.9, -1.6], [-1.4, -2.05], [0.4, -0.9], [2.2, -2.0], [3.9, -1.3], [3.6, 0.4], [1.7, 0.5], [2.7, 2.0], [0.5, 1.9], [-0.9, 0.55], [-2.3, 1.95], [-4.0, 1.5]]

var modo := ""
var robos: Array[SimRobo] = []
var caixas: Array = []  # {p, v, m, r, com (quem leva, -1), feita (base em que ficou, -1), vale}
var pinos: Array = []  # {p, r, tocou} cones e vasos
var moveis: Array = []  # Rect2
var pocas: Array = []  # {p, r}
var bases: Array = []  # {p, r}
var migalhas: Array = []  # {p, foi}
var rota: PackedVector2Array = []  # a corrida, de 10 em 10 cm
var tempo := 0.0
var contagem := 1.6
var acabou := false
var venceu := false
var pontos := [0, 0]
var rodada := 1
var toques := 0
var marcas := {}  # o que a pista de testes mediu
var avisos: Array = []
var onde: Array = [0, 0]  # o índice na rota
var volta: Array = [0, 0]
var chegou: Array = [-1.0, -1.0]
var patrulha := false  # casa sem aspirador: visitar os cantos
var _ang_ini := 0.0
var _repor := false
var _pensa: Array = []  # por robô: {t, dir, acao, preso, foge, alvo}
var _rng := RandomNumberGenerator.new()


func _init(p_modo: String, meu: Dictionary, rival := {}, semente := 1) -> void:
	modo = p_modo
	_rng.seed = semente
	tempo = TEMPO[modo]
	robos = [SimRobo.new(meu)]
	if not rival.is_empty():
		robos.append(SimRobo.new(rival))
	for k in robos.size():
		_pensa.append({"t": 0.0, "dir": Vector2.ZERO, "acao": false, "preso": 0.0, "foge": 0.0, "erro": 0.0})
	match modo:
		"sumo": _por_no_ringue()
		"corrida": _montar_corrida()
		"entrega": _montar_entrega()
		"casa": _montar_casa()
		"pista": _montar_pista()


func meia() -> Vector2:
	return AREA[modo] / 2.0


# --- Os cenários ----------------------------------------------------------------------------------

func _por_no_ringue() -> void:
	_ang_ini = _rng.randf_range(-0.5, 0.5)
	for k in robos.size():
		var r := robos[k]
		var lado := Vector2.from_angle(_ang_ini + (PI if k == 0 else 0.0))
		r.p = lado * 0.95
		r.v = Vector2.ZERO
		r.ang = (-lado).angle()
	contagem = 1.4


func _montar_corrida() -> void:
	var c := Curve2D.new()
	var n := TRACADO.size()
	for k in n + 1:
		var q := _ponto(TRACADO[k % n])
		var t := (_ponto(TRACADO[(k + 1) % n]) - _ponto(TRACADO[(k + n - 1) % n])) / 6.0
		c.add_point(q, -t, t)
	c.bake_interval = 0.1
	rota = c.get_baked_points()
	for k in robos.size():
		var i := 2
		var d := (rota[i + 1] - rota[i]).normalized()
		robos[k].p = rota[i] + d.orthogonal() * (0.3 if robos.size() > 1 else 0.0) * (1 if k == 0 else -1)
		robos[k].ang = d.angle()
		onde[k] = i
	for x: Array in [[0.19, 0.28], [0.36, -0.28], [0.52, 0.30], [0.70, -0.28], [0.86, 0.26]]:  # cones pela pista
		var i := int(rota.size() * float(x[0]))
		pinos.append({"p": rota[i] + (rota[i + 1] - rota[i]).normalized().orthogonal() * float(x[1]), "r": 0.09, "tocou": -9.0})
	for x: Array in [[0.30, 0.05], [0.63, 0.0]]:
		pocas.append({"p": rota[int(rota.size() * float(x[0]))] + Vector2(x[1], 0), "r": 0.42})


static func _ponto(x: Array) -> Vector2:
	return Vector2(x[0], x[1])


func _montar_entrega() -> void:
	var m := meia()
	bases = [{"p": Vector2(-m.x + 0.75, 0), "r": 0.72}]
	robos[0].p = bases[0]["p"]
	if robos.size() > 1:
		bases.append({"p": Vector2(m.x - 0.75, 0), "r": 0.72})
		robos[1].p = bases[1]["p"]
		robos[1].ang = PI
	var lugares := [[0.0, -1.5], [0.0, 0.0], [0.0, 1.5], [-1.1, -0.8], [1.1, 0.8], [-1.1, 0.9], [1.1, -0.9]] if robos.size() > 1 else [[1.0, -1.4], [2.6, -0.6], [0.4, 0.9], [2.2, 1.4], [3.0, 0.5], [1.5, 0.1]]
	for k in lugares.size():
		var pesada: bool = k in ([3, 4] if robos.size() > 1 else [1, 3])
		var joia: bool = k == (1 if robos.size() > 1 else 4)
		caixas.append({"p": _ponto(lugares[k]), "v": Vector2.ZERO, "m": 3.6 if pesada else 1.1, "r": 0.20 if pesada else 0.16, "com": -1, "feita": -1, "vale": 3 if joia else (2 if pesada else 1)})
	for x: Array in [[0.0, -0.75], [0.0, 0.75]] if robos.size() > 1 else [[-0.9, -0.7], [-0.6, 1.3], [1.9, 0.7]]:
		pinos.append({"p": _ponto(x), "r": 0.13, "tocou": -9.0})


func _montar_casa() -> void:
	var m := meia()
	robos[0].p = Vector2(-m.x + 0.5, m.y - 0.5)
	robos[0].ang = -PI / 4.0
	patrulha = str(robos[0].a["acao"]) != "aspira"
	moveis = [Rect2(-1.9, -m.y, 1.9, 0.72), Rect2(1.7, -0.45, 0.95, 0.95), Rect2(-m.x, -0.9, 0.55, 1.2)]  # sofá, mesinha, estante
	pinos = [{"p": Vector2(m.x - 0.4, -m.y + 0.4), "r": 0.24, "tocou": -9.0}, {"p": Vector2(-0.3, 1.35), "r": 0.17, "tocou": -9.0}, {"p": Vector2(0.75, 0.2), "r": 0.17, "tocou": -9.0}]
	var fixos := [[2.8, 1.7], [0.6, -1.7], [-2.2, 1.5], [2.9, -1.0], [-2.3, -1.6], [1.0, 1.6], [1.5, -1.0], [-0.9, 0.3], [1.3, 0.2], [-2.3, 0.6]]
	var n := fixos.size() if patrulha else 48
	for k in n:
		var q := _ponto(fixos[k]) if patrulha else Vector2.ZERO
		if not patrulha:
			for t in 40:
				q = Vector2(_rng.randf_range(-m.x + 0.3, m.x - 0.3), _rng.randf_range(-m.y + 0.3, m.y - 0.3))
				if moveis.all(func(r: Rect2): return not r.grow(0.26).has_point(q)) and pinos.all(func(x): return q.distance_to(x["p"]) > float(x["r"]) + 0.2):
					break
		migalhas.append({"p": q, "foi": false, "t": 0.0})


## Uma reta pra correr, cones pra costurar e um caixote pesado pra levar até o alvo.
func _montar_pista() -> void:
	var m := meia()
	robos[0].p = Vector2(-m.x + 0.5, -m.y + 0.6)
	for k in 5:
		pinos.append({"p": Vector2(m.x - 1.7 - k * 1.05, 0.15), "r": 0.11, "tocou": -9.0})
	caixas.append({"p": Vector2(-1.2, 1.55), "v": Vector2.ZERO, "m": 5.0, "r": 0.24, "com": -1, "feita": -1, "vale": 1})
	bases = [{"p": Vector2(m.x - 2.2, 1.55), "r": 0.55}]
	marcas = {"reta": 0.0, "cones": 0, "lado": 0, "caixa": false, "chegou": false}


# --- Andar ----------------------------------------------------------------------------------------

func andar(dt: float, comandos: Array) -> void:
	if acabou:
		return
	if contagem > 0.0:
		contagem -= dt
		if _repor and contagem < 1.5:  # quem caiu fica caído um instante antes da próxima
			_repor = false
			_por_no_ringue()
		return
	tempo -= dt
	for k in robos.size():
		_mover(k, dt, comandos[k])
	if robos.size() > 1:
		_bater_robos()
	_mover_caixas(dt)
	match modo:
		"sumo": _ver_sumo()
		"corrida": _ver_corrida()
		"entrega": _ver_entrega()
		"casa": _ver_casa(dt)
		"pista": _ver_pista()


func _mover(k: int, dt: float, c: Dictionary) -> void:
	var r := robos[k]
	var dir: Vector2 = c["dir"]
	var chao := 1.0
	var freio := 1.0
	if modo == "corrida":
		if fora_da_pista(r.p, int(onde[k])):
			freio = 0.45
			chao = 0.7
		for x: Dictionary in pocas:
			if r.p.distance_to(x["p"]) < float(x["r"]):
				chao = 0.22
	elif modo == "sumo" and r.faz("borda") and r.p.length() > SUMO_RAIO - 0.5 and dir.dot(r.p) > 0.0 and robos[1 - k].p.distance_to(r.p) > SimRobo.RAIO * 2.0 + 0.25:
		dir = dir.slide(r.p.normalized()) * 0.6  # o sensor de borda não deixa andar pra fora à toa
	r.andar(dt, dir, c["acao"], chao, freio, r.faz("linha") and modo == "corrida")
	match r.usou:
		"pega": _pegar_ou_soltar(k)
		"mola":
			avisos.append(["mola", r.p, k])
			for o in robos:
				if o != r and o.p.distance_to(r.p) < SimRobo.RAIO * 2.0 + 0.32 and r.frente().dot((o.p - r.p).normalized()) > 0.45:
					o.v += r.frente() * 6.5 * float(r.a["impulso"]) / o.peso()
					o.apanhar(1.6, 3.0)
					avisos.append(["bate", (o.p + r.p) / 2.0, k])
			for x: Dictionary in caixas:
				if int(x["com"]) < 0 and (x["p"] as Vector2).distance_to(r.p) < 0.8 and r.frente().dot(((x["p"] as Vector2) - r.p).normalized()) > 0.4:
					x["v"] += r.frente() * 8.0 * float(r.a["impulso"]) / float(x["m"])
		"empurra": avisos.append(["empurra", r.p, k])
	if modo != "sumo":
		_paredes(k)
	for c2: Dictionary in r.leva:
		c2["p"] = r.p + r.frente() * (SimRobo.RAIO + 0.10 + 0.15 * r.leva.find(c2))


func _paredes(k: int) -> void:
	var r := robos[k]
	var m := meia() - Vector2.ONE * SimRobo.RAIO
	for eixo in 2:
		if absf(r.p[eixo]) > m[eixo]:
			r.p[eixo] = clampf(r.p[eixo], -m[eixo], m[eixo])
			_bateu(k, absf(r.v[eixo]), r.p)
			r.v[eixo] *= -0.2
	for x: Dictionary in pinos:
		var d: Vector2 = r.p - x["p"]
		var folga := d.length() - SimRobo.RAIO - float(x["r"])
		if folga < 0.0:
			var n := d.normalized() if d.length() > 0.001 else Vector2.RIGHT
			_bateu(k, -r.v.dot(n), x["p"], x)
			r.p -= n * folga
			r.v -= n * minf(r.v.dot(n), 0.0) * 1.15
	for x: Rect2 in moveis:
		var perto := r.p.clamp(x.position, x.end)
		var d := r.p - perto
		if d.length() < SimRobo.RAIO:
			var n := d.normalized() if d.length() > 0.001 else (r.p - x.get_center()).normalized()
			_bateu(k, -r.v.dot(n), perto)
			r.p = perto + n * SimRobo.RAIO
			r.v -= n * minf(r.v.dot(n), 0.0) * 1.15


func _bateu(k: int, forte: float, p: Vector2, pino := {}) -> void:
	if not pino.is_empty():
		if tempo > float(pino["tocou"]) - 0.8 and float(pino["tocou"]) > 0.0:
			return
		pino["tocou"] = tempo
		if k == 0:
			toques += 1
	elif forte > 0.5 and k == 0:
		toques += 1
	if forte > 0.5:
		robos[k].apanhar(forte, 2.5 if pino.is_empty() else 1.0)
		avisos.append(["bate", p, k])


func _bater_robos() -> void:
	var x := robos[0]
	var y := robos[1]
	var d := y.p - x.p
	var junto := SimRobo.RAIO * 2.0 - d.length()
	if junto <= 0.0:
		return
	var n := d.normalized() if d.length() > 0.001 else Vector2.RIGHT
	var mx := x.peso()
	var my := y.peso()
	x.p -= n * junto * my / (mx + my)
	y.p += n * junto * mx / (mx + my)
	var chega := x.v.dot(n) - y.v.dot(n)
	if chega <= 0.0:
		return
	var vc := (x.v.dot(n) * mx + y.v.dot(n) * my) / (mx + my)
	if chega > 0.6:
		# apanha mais quem levou de lado do que quem bateu de frente
		x.apanhar(chega * (1.3 - 0.6 * x.frente().dot(n)), my)
		y.apanhar(chega * (1.3 - 0.6 * y.frente().dot(-n)), mx)
		avisos.append(["bate", (x.p + y.p) / 2.0, 0])
	x.v += n * (vc - x.v.dot(n))
	y.v += n * (vc - y.v.dot(n))


func _mover_caixas(dt: float) -> void:
	for x: Dictionary in caixas:
		if int(x["com"]) >= 0 or int(x["feita"]) >= 0:
			continue
		for r in robos:
			var d: Vector2 = x["p"] - r.p
			var junto := SimRobo.RAIO + float(x["r"]) - d.length()
			if junto <= 0.0:
				continue
			var n := d.normalized() if d.length() > 0.001 else Vector2.RIGHT
			x["p"] += n * junto
			var chega: float = r.v.dot(n) - (x["v"] as Vector2).dot(n)
			if chega > 0.0:
				var m := r.peso()
				var vc := (r.v.dot(n) * m + (x["v"] as Vector2).dot(n) * float(x["m"])) / (m + float(x["m"]))
				r.v += n * (vc - r.v.dot(n))
				x["v"] += n * (vc - (x["v"] as Vector2).dot(n))
				if r.frente().dot(n) > 0.6:  # na frente do robô a caixa não escorrega pro lado (a pá segura bem melhor)
					var lado := r.frente().orthogonal()
					x["p"] -= lado * (x["p"] - r.p).dot(lado) * minf(dt * (9.0 if str(r.a["acao"]) == "empurra" else 4.0), 1.0)
					x["v"] += lado * (r.v.dot(lado) - (x["v"] as Vector2).dot(lado)) * 0.5
		x["v"] = (x["v"] as Vector2).move_toward(Vector2.ZERO, 3.4 * dt)
		x["p"] += x["v"] * dt
		x["p"] = (x["p"] as Vector2).clamp(-meia() + Vector2.ONE * float(x["r"]), meia() - Vector2.ONE * float(x["r"]))
		for o: Dictionary in pinos:
			var d: Vector2 = x["p"] - o["p"]
			var junto := float(o["r"]) + float(x["r"]) - d.length()
			if junto > 0.0:
				x["p"] += (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * junto


## A caixa que a ferramenta do robô `k` pegaria agora ({} = nenhuma).
func ao_alcance(k: int) -> Dictionary:
	var r := robos[k]
	if str(r.a["acao"]) != "pega" or r.leva.size() >= int(r.a["cabe"]):
		return {}
	var melhor := {}
	var perto := float(r.a["alcance"]) + (0.22 if r.faz("mira") else 0.0)
	for x: Dictionary in caixas:
		if int(x["com"]) >= 0 or int(x["feita"]) >= 0:
			continue
		var d: Vector2 = x["p"] - r.p
		var folga := d.length() - SimRobo.RAIO - float(x["r"])
		if folga < perto and r.frente().dot(d.normalized()) > (0.25 if r.faz("mira") else 0.55):
			perto = folga
			melhor = x
	return melhor


func _pegar_ou_soltar(k: int) -> void:
	var r := robos[k]
	var x := ao_alcance(k)
	if not x.is_empty():
		x["com"] = k
		x["v"] = Vector2.ZERO
		r.leva.append(x)
		avisos.append(["pega", x["p"], k])
	elif not r.leva.is_empty():
		for c: Dictionary in r.leva:
			c["com"] = -1
			c["v"] = r.v * 0.5
		r.leva.clear()
		avisos.append(["solta", r.p, k])


# --- As regras de cada prova ----------------------------------------------------------------------

func _ver_sumo() -> void:
	var fora := [robos[0].p.length() > SUMO_RAIO, robos[1].p.length() > SUMO_RAIO]
	if not fora[0] and not fora[1] and tempo > 0.0:
		return
	var ganhou := 0
	if fora[0] != fora[1]:
		ganhou = 1 if fora[0] else 0
	else:  # acabou o tempo (ou caíram juntos): fica quem está mais no meio
		ganhou = 0 if robos[0].p.length() < robos[1].p.length() else 1
	pontos[ganhou] += 1
	avisos.append(["caiu", robos[1 - ganhou].p, 1 - ganhou])
	if pontos[ganhou] >= 2:
		_fim(ganhou == 0)
		return
	rodada += 1
	tempo = TEMPO["sumo"]
	contagem = 2.7
	_repor = true


## `perto_de`: o índice da rota onde o robô está; sem ele, olha a pista inteira.
func fora_da_pista(p: Vector2, perto_de := -1) -> bool:
	var n := rota.size()
	for k in range(0, n if perto_de < 0 else 24, 2):
		if rota[k if perto_de < 0 else (perto_de + k - 12 + n) % n].distance_squared_to(p) < PISTA_LARGA * PISTA_LARGA:
			return false
	return true


func andou(k: int) -> float:
	return volta[k] + float(onde[k]) / rota.size()


func _ver_corrida() -> void:
	var n := rota.size()
	for k in robos.size():
		var i := int(onde[k])
		var melhor := INF
		var novo := i
		for j in range(-4, 16):
			var d := rota[(i + j + n) % n].distance_squared_to(robos[k].p)
			if d < melhor:
				melhor = d
				novo = i + j
		if novo >= n:
			volta[k] += 1
			avisos.append(["volta", robos[k].p, k])
			if volta[k] >= VOLTAS and chegou[k] < 0.0:
				chegou[k] = TEMPO["corrida"] - tempo
		elif novo < 0:
			novo = 0  # não vale voltar pela largada de ré
		onde[k] = novo % n
	if chegou[0] >= 0.0 or tempo <= 0.0 or (robos.size() > 1 and chegou[1] >= 0.0):
		_fim(chegou[0] >= 0.0 if robos.size() < 2 or maxf(chegou[0], chegou[1]) >= 0.0 else andou(0) > andou(1))


func _ver_entrega() -> void:
	for x: Dictionary in caixas:
		if int(x["com"]) >= 0 or int(x["feita"]) >= 0 or (x["v"] as Vector2).length() > 0.7:
			continue
		for b in bases.size():
			if (x["p"] as Vector2).distance_to(bases[b]["p"]) < float(bases[b]["r"]) - 0.04:
				x["feita"] = b
				pontos[b] += int(x["vale"])
				avisos.append(["ponto", x["p"], b])
	if tempo <= 0.0 or caixas.all(func(x): return int(x["feita"]) >= 0):
		var total := 0
		for x: Dictionary in caixas:
			total += int(x["vale"])
		_fim(pontos[0] > pontos[1] if robos.size() > 1 else pontos[0] * 2 >= total)


## O pó sai só de passar por cima; na ronda a câmera precisa de um instante parada em cada canto.
func _ver_casa(dt: float) -> void:
	var r := robos[0]
	var alcance := 0.32 if patrulha else 0.12 + float(r.a["alcance"]) * 0.5
	for x: Dictionary in migalhas:
		if x["foi"]:
			continue
		if (x["p"] as Vector2).distance_to(r.p + r.frente() * (0.0 if patrulha else 0.12)) < alcance:
			x["t"] += dt
			if patrulha and x["t"] < FILMAR:
				continue
			x["foi"] = true
			pontos[0] += 1
			avisos.append(["ponto" if patrulha else "po", x["p"], 0])
		else:
			x["t"] = 0.0
	if tempo <= 0.0 or pontos[0] >= migalhas.size():
		_fim(pontos[0] * 2 >= migalhas.size())


func _ver_pista() -> void:
	var r := robos[0]
	if r.p.y < -meia().y + 1.3:
		marcas["reta"] = maxf(marcas["reta"], r.v.length())
	# costurar: passar entre dois cones trocando de lado
	var x0: float = pinos[0]["p"].x
	var vao := int(floorf((x0 - r.p.x) / 1.05))
	if vao >= 0 and vao < 4 and absf(r.p.y - 0.15) < 0.5:
		var lado := 1 if r.p.y > 0.15 else -1
		var antes: Array = marcas.get("vao", [-1, 0])
		if antes[0] == vao and antes[1] != 0 and antes[1] != lado and not marcas.has("v%d" % vao):
			marcas["v%d" % vao] = true
			marcas["cones"] += 1
			avisos.append(["ponto", r.p, 0])
		marcas["vao"] = [vao, lado]
	var c: Dictionary = caixas[0]
	if not marcas["caixa"] and int(c["com"]) < 0 and (c["p"] as Vector2).distance_to(bases[0]["p"]) < float(bases[0]["r"]):
		marcas["caixa"] = true
		c["feita"] = 0
		avisos.append(["ponto", c["p"], 0])
	if tempo <= 0.0 or r.carga <= 0.0 or (marcas["caixa"] and marcas["cones"] >= 4 and marcas["reta"] >= float(r.a["vel"]) * 0.88):
		_fim(resultado() >= 50)


## De 0 a 100, pra guardar no robô.
func resultado() -> int:
	var r := robos[0]
	match modo:
		"pista":
			return clampi(roundi(25.0 * minf(marcas["reta"] / maxf(float(r.a["vel"]) * 0.88, 0.1), 1.0) + 6.25 * marcas["cones"] + (25.0 if marcas["caixa"] else 0.0) + 25.0 * minf(r.bateria() * 1.6, 1.0)) - toques * 2, 0, 100)
		"casa":
			return clampi(roundi(100.0 * pontos[0] / migalhas.size()) - toques * 2 + (roundi(tempo * 0.4) if pontos[0] >= migalhas.size() else 0), 0, 100)
		"entrega":
			var total := 0
			for x: Dictionary in caixas:
				total += int(x["vale"])
			return clampi(roundi(100.0 * pontos[0] / total) - toques, 0, 100)
		"corrida":
			return clampi(roundi(100.0 * minf(andou(0) / VOLTAS, 1.0)) - roundi(maxf(chegou[0] - 22.0, 0.0) * 2.0) - toques, 0, 100)
	return 100 if venceu else 30 * pontos[0]


func _fim(ok: bool) -> void:
	acabou = true
	venceu = ok


# --- O piloto dos rivais --------------------------------------------------------------------------

## O que o robô `k` faz agora. astucia 0 a 1: reage mais depressa, mira melhor e acelera mais.
func piloto(k: int, astucia: float, dt: float) -> Dictionary:
	var m: Dictionary = _pensa[k]
	m["t"] -= dt
	m["foge"] = maxf(m["foge"] - dt, 0.0)
	var r := robos[k]
	if contagem > 0.0:
		return {"dir": Vector2.ZERO, "acao": false}
	m["preso"] = m["preso"] + dt if r.v.length() < 0.12 and modo != "sumo" else 0.0
	if m["preso"] > 0.9:
		m["preso"] = 0.0
		m["foge"] = 0.85  # dá tempo de virar e sair
		m["fuga"] = -r.frente().rotated(_rng.randf_range(-0.9, 0.9))
	if m["foge"] > 0.0:
		return {"dir": m["fuga"], "acao": false}
	if m["t"] <= 0.0:
		m["t"] = lerpf(0.34, 0.05, astucia)
		m["erro"] = _rng.randfn(0.0, 1.0) * lerpf(0.42, 0.03, astucia)
		m["acao"] = false
		var alvo := r.p
		match modo:
			"sumo": alvo = _pensar_sumo(k, m, astucia)
			"corrida": alvo = _pensar_corrida(k, m)
			"entrega": alvo = _pensar_entrega(k, m)
			"casa": alvo = _pensar_casa(k)
			"pista": alvo = _pensar_pista(m)
		var d := alvo - r.p
		if modo != "sumo" and modo != "corrida" and not m.get("reto", false):
			d = _desviar(r, d)
		m["dir"] = d.normalized().rotated(m["erro"]) * lerpf(0.62, 1.0, astucia) * clampf(d.length() * 3.0, 0.25, 1.0) * float(m.get("passo", 1.0))
	elif m["acao"]:
		m["acao"] = false
	return {"dir": m["dir"], "acao": m["acao"]}


func _pensar_sumo(k: int, m: Dictionary, astucia: float) -> Vector2:
	var r := robos[k]
	var o := robos[1 - k]
	var d := o.p - r.p
	var mira := r.frente().dot(d.normalized())
	m["acao"] = d.length() < SimRobo.RAIO * 2.0 + 0.2 and mira > 0.8 and r.espera <= 0.0 and _rng.randf() < 0.3 + 0.7 * astucia
	if r.p.length() > SUMO_RAIO - 0.42 and (o.p.length() < r.p.length() or mira < 0.5):
		return r.p.lerp(o.p * 0.4, 0.8) if astucia > 0.5 else Vector2.ZERO  # na beira: volta pro meio antes de empurrar
	return o.p + o.v * 0.25 * astucia


func _pensar_corrida(k: int, m: Dictionary) -> Vector2:
	var r := robos[k]
	var n := rota.size()
	var i := int(onde[k])
	var a := (i + 5 + int(r.v.length() * 3.2)) % n
	var alvo := rota[a]
	var d := (rota[(a + 1) % n] - rota[a]).normalized().orthogonal()
	for x: Dictionary in pinos:
		var f := (x["p"] as Vector2) - r.p
		if f.length() < 1.0 + r.v.length() * 0.45 and f.dot(alvo - r.p) > 0.0:
			alvo = alvo - d * signf((x["p"] as Vector2 - rota[a]).dot(d) + 0.001) * 0.24
	if robos.size() > 1:  # alguém mais lento na frente: passa pelo lado que tem mais pista
		var o := robos[1 - k]
		var f := o.p - r.p
		if f.length() < 1.1 and f.dot(alvo - r.p) > 0.0 and o.v.length() < float(r.a["vel"]) * 0.8:
			alvo = o.p + (alvo - r.p).normalized() * 0.35 - d * (1.0 if (o.p - rota[int(onde[1 - k])]).dot(d) > 0.0 else -1.0) * 0.72
	var curva := absf(angle_difference((rota[(i + 4) % n] - rota[i]).angle(), (rota[(i + 16) % n] - rota[(i + 12) % n]).angle()))
	m["acao"] = str(r.a["acao"]) in ["mola", "empurra"] and curva < 0.35 and r.espera <= 0.0
	# a curva daqui a pouco dita a velocidade que dá pra fazer sem derrapar
	var j := i + 3 + int(r.v.length() * 4.0)
	var dobra := absf(angle_difference((rota[(j + 3) % n] - rota[j % n]).angle(), (rota[(j + 9) % n] - rota[(j + 6) % n]).angle()))
	var segura := float(r.a["aderencia"]) * (0.55 + 0.95 * float(r.a["estabilidade"])) / float(r.a["peso"])
	m["passo"] = clampf(sqrt(segura * 0.6 / maxf(dobra, 0.05)) * 1.15 / maxf(float(r.a["vel"]), 0.1), 0.35, 1.0)
	return alvo


func _pensar_entrega(k: int, m: Dictionary) -> Vector2:
	var r := robos[k]
	var b: Vector2 = bases[k]["p"]
	var pega := str(r.a["acao"]) == "pega"
	var livres := caixas.filter(func(x): return int(x["com"]) < 0 and int(x["feita"]) < 0)
	livres.sort_custom(func(x, y): return (x["p"] as Vector2).distance_to(r.p) - int(x["vale"]) * 0.4 < (y["p"] as Vector2).distance_to(r.p) - int(y["vale"]) * 0.4)
	if not r.leva.is_empty() and (r.leva.size() >= int(r.a["cabe"]) or livres.is_empty() or (livres[0]["p"] as Vector2).distance_to(r.p) > 1.5):
		m["acao"] = r.leva.all(func(c): return (c["p"] as Vector2).distance_to(b) < float(bases[k]["r"]) - 0.14)
		return b + (b - r.p).normalized() * 0.3
	if livres.is_empty():
		return b
	if pega:
		m["acao"] = not ao_alcance(k).is_empty()
		return livres[0]["p"]
	if not livres.any(func(x): return is_same(x, m.get("caixa"))):
		m["caixa"] = livres[0]  # escolheu uma, vai com ela até o fim
	return _empurrar(r, m, m["caixa"]["p"], b)


## Sem garra: dá a volta na caixa e empurra ela até `b`, corrigindo o rumo no caminho.
func _empurrar(r: SimRobo, m: Dictionary, c: Vector2, b: Vector2) -> Vector2:
	var n := (b - c).normalized()
	var d := c - r.p
	if d.normalized().dot(n) > (0.72 if m.get("reto", false) else 0.93) and d.length() < 0.95:
		m["reto"] = true  # começou a empurrar: só larga se a caixa escapar
		return c + n * 0.5 - n.orthogonal() * d.dot(n.orthogonal()) * 0.5 if d.length() > 0.75 else c + n * 0.3 + n.orthogonal() * d.dot(n.orthogonal()) * 0.7
	m["reto"] = false
	var atras := c - n * 0.70
	if d.dot(n) < 0.35:  # está do lado errado: contorna
		var lado := n.orthogonal() * (-1.0 if d.dot(n.orthogonal()) > 0.0 else 1.0)
		return c + lado * 0.72 - n * (0.1 if absf(d.dot(n.orthogonal())) < 0.6 else 0.7)
	return atras


func _pensar_casa(_k: int) -> Vector2:
	var r := robos[0]
	var melhor := r.p
	var perto := INF
	for x: Dictionary in migalhas:
		if not x["foi"]:
			var d := (x["p"] as Vector2).distance_to(r.p) + absf(angle_difference((x["p"] as Vector2 - r.p).angle(), r.ang)) * 0.25
			if d < perto:
				perto = d
				melhor = x["p"]
	return melhor


func _pensar_pista(m: Dictionary) -> Vector2:
	var r := robos[0]
	var w := meia()
	if not marcas["chegou"]:
		if r.p.x > w.x - 1.1:
			marcas["chegou"] = true
		return Vector2(w.x - 0.5, -w.y + 0.6)
	if int(marcas["lado"]) < 5:
		var k := int(marcas["lado"])
		var q: Vector2 = pinos[0]["p"] + Vector2(-1.05 * k + 0.52, 0.45 if k % 2 == 0 else -0.45)
		if r.p.distance_to(q) < 0.3:
			marcas["lado"] = k + 1
		return q
	var c: Dictionary = caixas[0]
	var b: Vector2 = bases[0]["p"]
	if str(r.a["acao"]) == "pega":
		if r.leva.is_empty():
			m["acao"] = not ao_alcance(0).is_empty()
			return c["p"]
		m["acao"] = (c["p"] as Vector2).distance_to(b) < 0.35
		return b
	return _empurrar(r, m, c["p"], b)


## Contorna vaso, cone e móvel que estão no caminho: o primeiro rumo livre, abrindo aos poucos pros dois lados.
func _desviar(r: SimRobo, d: Vector2) -> Vector2:
	var longe := minf(d.length(), 1.1)
	if longe < 0.1 or (pinos.is_empty() and moveis.is_empty()):
		return d
	for k in 15:
		var n := d.rotated(0.2 * ((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)).normalized()
		if _livre(r.p, r.p + n * longe):
			return n * d.length()
	return d


func _livre(de: Vector2, ate: Vector2) -> bool:
	for x: Dictionary in pinos:
		if Geometry2D.get_closest_point_to_segment(x["p"], de, ate).distance_to(x["p"]) < SimRobo.RAIO + float(x["r"]) + 0.02 and (ate - de).dot(x["p"] - de) > 0.0:
			return false
	for x: Rect2 in moveis:
		for k in [0.35, 0.7, 1.0]:
			var q := de.lerp(ate, k)
			if q.distance_to(q.clamp(x.position, x.end)) < SimRobo.RAIO + 0.02 and (ate - de).dot(de.clamp(x.position, x.end) - de) > 0.0:
				return false
	return true
