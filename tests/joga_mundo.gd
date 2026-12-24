class_name JogaMundo
extends RefCounted
## Joga os minijogos das Cozinhas do Mundo pelos testes, com o ponteiro (mouse/dedo) ou só no teclado. `t` é o nó dos testes.

var t: Node
var tela: TelaChef
var palco: PalcoMini
var m: MiniJogo
var est: EstacaoChef


func iniciar(p_t: Node, p_tela: TelaChef) -> JogaMundo:
	t = p_t
	tela = p_tela
	est = tela.estacao
	return self


func _quadro() -> void:
	await t.get_tree().process_frame


func _dt() -> float:
	return t.get_process_delta_time()


func _p(v: Vector3) -> Vector3:
	return Vector3(v.x, m.plano(), v.z)


## Joga o passo da vez. Devolve a nota ("" = travou).
func passo(teclado := false, pular: Array = []) -> String:
	palco = tela.palco
	m = palco.mini
	var saiu := [""]
	m.acabou.connect(func(n): saiu[0] = n if n != "" else "feito")
	palco._por_mouse = not teclado
	m.por_tecla = teclado
	await _quadro()
	if teclado:
		await _teclado(pular)
	else:
		await _ponteiro(pular)
	var e := 0.0
	while saiu[0] == "" and e < 5.0:
		e += 0.1
		await t._esperar(0.1)
	await _quadro()
	return saiu[0]


func _toque(p: Vector3) -> void:
	t._apertar_em(palco, _p(p), true)
	t._apertar_em(palco, _p(p), false)


func _passear(pontos: Array, vel := 0.35) -> void:
	t._apertar_em(palco, _p(pontos[0]), true)
	var onde: Vector3 = _p(pontos[0])
	for q in pontos:
		var ate := _p(q)
		while onde.distance_to(ate) > 0.001 and not m.terminou:
			onde = onde.move_toward(ate, vel * _dt())
			t._mao_em(palco, onde)
			await _quadro()
	if not m.terminou:
		t._apertar_em(palco, onde, false)


func _ponteiro(pular: Array) -> void:
	if m is MiniPanela or m is MiniMexer or m is MiniConcha or m is MiniTemperar or m is MiniEmpratar:
		if m is MiniMexer:
			var a := 0.0
			var c: Vector3 = m._eixo()
			t._apertar_em(palco, _p(c + Vector3(0.1, 0, 0)), true)
			while not m.terminou and a < 200.0:
				a += (m._lento() + m._rapido()) / 2.0 * _dt()
				t._mao_em(palco, _p(c + Vector3(cos(a), 0, sin(a)) * 0.1))
				await _quadro()
		elif m is MiniEmpratar:
			for i in m._itens.duplicate():
				if pular.has(i["ing"]):
					continue
				var pega: Vector3 = i["base"] + i["meio"] * float(i["cabe"])
				var na_tela: Vector2 = palco._cam.unproject_position(m.to_global(pega))
				t.checar(not palco.sobre_ui(na_tela) and t.get_viewport().get_visible_rect().has_point(na_tela), "%s ao alcance" % i["ing"])
				var l: Vector2 = i["lugar"]
				await t._arrastar(palco, _p(pega), _p(m.centro() + Vector3(l.x, 0, l.y) + i["meio"]))
			if not m.terminou:
				palco._confirmar()
		else:
			await _antigos(pular)
	elif m is MiniEspalhar:
		var c: Vector3 = m.centro()
		var pts: Array = []
		if m._eh_folha():
			for k in 6:
				var z := -0.055 + 0.025 * k
				var x1 := 0.0 if m.cfg.get("meia", 0) else 0.085
				pts += [c + Vector3(-0.085, 0, z), c + Vector3(x1, 0, z)] if k % 2 == 0 else [c + Vector3(x1, 0, z), c + Vector3(-0.085, 0, z)]
		else:
			var r: float = m.cfg["raio"]
			for k in 90:
				var a := k * TAU / 18.0
				pts.append(c + Vector3(cos(a), 0, sin(a)) * r * lerpf(0.05, 0.93, k / 89.0))
		await _passear(pts, 0.5)
		if not m.terminou:
			palco._confirmar()
	elif m is MiniEnrolar:
		var c: Vector3 = m.centro()
		var f: float = m.cfg["fundo"]
		await _passear([c + Vector3(0, 0, f / 2.0), c + Vector3(0, 0, -f / 2.0 - 0.01)], f * 0.34)
	elif m is MiniFatiar:
		for k in int(m.cfg["pecas"]) - 1:
			_toque(m.centro() + Vector3(m.ideal(k) + 0.0015, 0, 0))
			await t._esperar(0.05)
	elif m is MiniMoldar:
		var meio: float = (m.faixa_boa().x + m.faixa_boa().y) / 2.0
		while not m.terminou:
			while m._espera > 0.0:
				await _quadro()
			t._apertar_em(palco, _p(m.centro()), true)
			while m._forca < meio and m.apertado:
				await _quadro()
			t._apertar_em(palco, _p(m.centro()), false)
			await _quadro()
	elif m is MiniEmpanar:
		for k in m._nos.size():
			var i: Dictionary = m._nos[k]
			t._apertar_em(palco, _p(i["base"]), true)
			for q in m._tig.size():
				var a := 0.0
				while i["etapa"] == q and i["cob"] < (1.1 if m.cfg.has("max") else 9.0) and a < 40.0:
					a += 6.0 * _dt()
					t._mao_em(palco, _p(m._tig[q] + Vector3(cos(a), 0, sin(a)) * 0.025))
					await _quadro()
			var fora := Vector3(0.49, 0, i["base"].z)
			t._mao_em(palco, _p(fora))
			await _quadro()
			await _quadro()
			t._apertar_em(palco, _p(fora), false)
			await t._esperar(0.05)
	elif m is MiniFritar:
		await _fritar(func(k): _toque(EstacaoChef.BOCA + MiniFritar.lugar_no_fogo(m._fr(), k)))
	elif m is MiniCozer:
		await _cozer(func(k): _toque(m._lugar(k)), func(): _toque(m.centro()), func(): palco._confirmar())
	elif m is MiniSaltear:
		await _saltear(func(): _toque(m._itens[m._i]["base"]), func(): _toque(m.centro()))
	elif m is MiniPolvilhar:
		if pular.has(m.cfg["ing"]):
			palco._confirmar()
			return
		var pts: Array = m._pontos.map(func(p): return m.centro() + p["p"])
		t._apertar_em(palco, _p(pts[0]), true)
		for k in pts.size():
			var a := 0.0
			while not m.terminou and m._pontos[k]["q"] < 1.0 and a < 60.0:
				a += 22.0 * _dt()
				t._mao_em(palco, _p(pts[k] + Vector3(sin(a) * 0.012, 0, 0)))
				await _quadro()
		if not m.terminou:
			palco._confirmar()
	elif m is MiniMacarico:
		var pts: Array = []
		for k in 70:
			var a := k * TAU / 12.0
			pts.append(m.centro() + Vector3(cos(a), 0, sin(a)) * m._raio() * sqrt(k / 69.0) * 0.93)
		t._apertar_em(palco, _p(pts[0]), true)
		var k := 0
		while not m.terminou and k < 400:
			await _passear(pts, 0.12) if m._dourou < 0.9 else palco._confirmar()
			k += 1
			await _quadro()
	elif m is MiniDobrar:
		for k in int(m.cfg["dobras"]):
			await t._esperar(0.3)
			await t._arrastar(palco, _p(m._de()), _p(m._ate()))
	elif m is MiniPregas:
		await _pregas(func(): _toque(m.centro()))
	elif m is MiniAbafar:
		await _abafar(func(): t._apertar_em(palco, _p(m.centro()), true), func(): t._apertar_em(palco, _p(m.centro()), false))
	elif m is MiniEspremer:
		while not m.terminou:
			while m._espera > 0.0:
				await _quadro()
			var alvo: float = m._alvo(m._k)
			t._apertar_em(palco, _p(m.centro()), true)
			while m._t < alvo - 0.002 and m.apertado:
				await _quadro()
			t._apertar_em(palco, _p(m.centro()), false)
			await _quadro()
	elif m is MiniCamadas:
		await _camadas(func(): _toque(m.centro()))
	elif m is MiniRegar:
		if pular.has(m.cfg["ing"]):
			palco._confirmar()
			return
		await _passear(MiniRegar.guia(m._raio(), 90).map(func(p): return m.centro() + Vector3(p.x, 0, p.y)), 0.2)
		if not m.terminou:
			palco._confirmar()
	elif m is MiniServir:
		for k in 3:
			await t._arrastar(palco, _p(EstacaoChef.BOCA), _p(m.centro()))


func _antigos(pular: Array) -> void:
	if m is MiniPanela:
		for i in _na_ordem():
			if not pular.has(i["ing"]):
				await t._arrastar(palco, _p(i["base"]), _p(EstacaoChef.BOCA))
		palco._confirmar()
	elif m is MiniConcha:
		t._apertar_em(palco, _p(EstacaoChef.PRATO), true)
		while m._nivel < 0.84:
			await _quadro()
		t._apertar_em(palco, _p(EstacaoChef.PRATO), false)
	elif m is MiniTemperar:
		if pular.has("cheiro_verde"):
			palco._confirmar()
			return
		for p in m._pontos.duplicate():
			if m.terminou:
				break
			var alvo := _p(m._alvo + p["p"])
			t._apertar_em(palco, alvo, true)
			while p["q"] < 1.0 and not m.terminou:
				await _quadro()
			t._apertar_em(palco, alvo, false)


# --- Os que são iguais nos dois jeitos de jogar ---------------------------------------------------

func _fritar(agir: Callable) -> void:
	var fr: Dictionary = m._fr()
	for lado in 2 if fr["vira"] else 1:
		for k in fr["pecas"].size():
			fr["pecas"][k]["lados"][lado] = float(fr["tempo"]) + 0.2  # adianta o relógio do fogo
			await _quadro()
			agir.call(k)
			await t._esperar(0.05)
		await t._esperar(0.4)


func _cozer(pescar: Callable, provar: Callable, escorrer: Callable) -> void:
	if m._boia():
		for k in m._cz()["pecas"].size():
			m._cz()["pecas"][k]["sobe"] = 0.1 + 0.35 * k
		for k in m._nos.size():
			while float(m._cz()["t"]) < float(m._cz()["pecas"][k]["sobe"]) + 0.1:
				await _quadro()
			pescar.call(k)
			await t._esperar(0.05)
		return
	provar.call()
	t.checar(m.estado() == "cru", "provou cedo: está dura")
	m._cz()["t"] = float(m._cz()["tempo"]) + 0.3
	await _quadro()
	escorrer.call()


func _saltear(por: Callable, saltar: Callable) -> void:
	var limite := 0.0
	while not m.terminou and limite < 60.0:
		limite += _dt()
		var f := m.faixa_boa()
		if m._esfriando():
			if m._calor < f.y - 0.05:
				por.call()
		elif m._falta_por():
			por.call()
		elif m._voo <= 0.0 and m._calor > f.x + 0.06:
			saltar.call()
		await _quadro()


func _camadas(largar: Callable) -> void:
	var limite := 0.0
	while not m.terminou and limite < 40.0:
		limite += _dt()
		var base := 0.0 if m._desvios.is_empty() else float(m._desvios[-1])
		if not m._cai and absf(m._x - base) < 0.007:
			largar.call()
		await _quadro()


## Os itens da panela na ordem da receita.
func _na_ordem() -> Array:
	return (m.cfg["ings"] as Array).map(func(g): return m._itens.filter(func(i): return i["ing"] == g)[0])


func _pregas(tocar: Callable) -> void:
	var limite := 0.0
	while not m.terminou and limite < 40.0:
		limite += _dt()
		if m._k < m._n() and m.fase() > 0.97:
			tocar.call()
		await _quadro()


## Põe água até o meio da marca, espia cedo uma vez (não pode abrir) e destampa no vapor dourado.
func _abafar(apertar: Callable, soltar: Callable) -> void:
	if m._fase == "agua":
		apertar.call()
		while m._nivel < 0.62 and m._fase == "agua":
			await _quadro()
		soltar.call()
	while m._fase != "vapor":
		await _quadro()
	m._t = m._tempo() + 0.3
	await _quadro()
	apertar.call()
	soltar.call()


# --- Teclado --------------------------------------------------------------------------------------

func _espaco(sim := true) -> void:
	t._acao_mini("interagir_tecla", sim)


func _bater() -> void:
	_espaco()
	_espaco(false)


## Escolher com as setas até `quer.call()` ser verdade.
func _escolher(quer: Callable, alvo: Vector3) -> void:
	var limite := 0
	while not quer.call() and limite < 12:
		limite += 1
		var d := Vector2(alvo.x - m.ponta.x, alvo.z - m.ponta.z)
		var a := ("mover_direita" if d.x > 0 else "mover_esquerda") if absf(d.x) > absf(d.y) else ("mover_tras" if d.y > 0 else "mover_frente")
		Input.action_press(a)
		await t._esperar(0.06)
		Input.action_release(a)
		await _quadro()


func _teclado(pular: Array) -> void:
	if m is MiniEmpratar or m is MiniPanela:
		for i in (_na_ordem() if m is MiniPanela else m._itens.duplicate()):
			if pular.has(i["ing"]) or (m is MiniPanela and not m.cfg["ings"].has(i["ing"])):
				continue
			var meio: Vector3 = i.get("meio", Vector3.ZERO)
			await t._setas_ate(palco, i["base"] + meio * float(i.get("cabe", 1.0)))
			_espaco()
			var l: Vector2 = i.get("lugar", Vector2.ZERO)
			await t._setas_ate(palco, EstacaoChef.BOCA if m is MiniPanela else m.centro() + Vector3(l.x, 0, l.y) + meio)
			_espaco()
			await t._esperar(0.05)
		if not m.terminou:
			t._acao_mini("confirmar")
	elif m is MiniMexer:
		var q := 0.0
		while not m.terminou and q < 40.0:
			if m._vel < (m._lento() + m._rapido()) / 2.0:
				Input.action_press("mover_direita")
			else:
				Input.action_release("mover_direita")
			q += _dt()
			await _quadro()
		Input.action_release("mover_direita")
	elif m is MiniConcha:
		_espaco()
		while m._nivel < 0.84:
			await _quadro()
		_espaco(false)
	elif m is MiniTemperar or m is MiniPolvilhar:
		for p in m._pontos.duplicate():
			if not is_instance_valid(m) or m.terminou:
				break
			await t._setas_ate(palco, (m._alvo if m is MiniTemperar else m.centro()) + p["p"])
			if not m.apertado:
				_espaco()
			var q := 0.0
			while p["q"] < 1.0 and is_instance_valid(m) and not m.terminou and q < 3.0:
				q += _dt()
				await _quadro()
			_espaco(false)
		if is_instance_valid(m) and not m.terminou:
			t._acao_mini("confirmar")
	elif m is MiniEspalhar or m is MiniMacarico:
		var c: Vector3 = m.centro()
		var pts: Array = []
		if m is MiniEspalhar and m._eh_folha():
			var x1 := 0.0 if m.cfg.get("meia", 0) else 0.08
			for k in 4:
				var z := -0.05 + 0.04 * k
				pts += [Vector3(-0.08, 0, z), Vector3(x1, 0, z)] if k % 2 == 0 else [Vector3(x1, 0, z), Vector3(-0.08, 0, z)]
		else:
			var r: float = m.cfg["raio"]
			pts = [Vector3.ZERO]
			for q in ([0.45, 0.85] if m is MiniMacarico else [0.4, 0.8]):
				for k in 13:
					pts.append(Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * r * q)
		await t._setas_ate(palco, c + pts[0])
		_espaco()
		for p in pts:
			if not is_instance_valid(m) or m.terminou:
				return
			await t._setas_ate(palco, c + p)
			if is_instance_valid(m) and m is MiniMacarico:
				await t._esperar(0.12)
		_espaco(false)
		var volta := 0
		while is_instance_valid(m) and m is MiniMacarico and not m.terminou and m._dourou < 0.85 and volta < 3:
			volta += 1
			_espaco()
			for p in pts:
				if is_instance_valid(palco) and is_instance_valid(m) and not m.terminou:
					await t._setas_ate(palco, c + p)
			_espaco(false)
		if is_instance_valid(m) and not m.terminou:
			t._acao_mini("confirmar")
	elif m is MiniEnrolar:
		while not m.terminou:
			if m._vel < 0.3 and not m.apertado:
				_espaco()
			elif m._vel > 0.42 and m.apertado:
				_espaco(false)
			await _quadro()
	elif m is MiniFatiar:
		for k in int(m.cfg["pecas"]) - 1:
			var alvo: float = m.centro().x + m.ideal(k)
			while absf(m.ponta.x - alvo) > 0.0025:
				var a := "mover_direita" if m.ponta.x < alvo else "mover_esquerda"
				Input.action_press(a)
				await _quadro()
				Input.action_release(a)
			_bater()
			await t._esperar(0.03)
	elif m is MiniMoldar:
		var meio: float = (m.faixa_boa().x + m.faixa_boa().y) / 2.0
		while not m.terminou:
			while m._espera > 0.0:
				await _quadro()
			_espaco()
			while m._forca < meio and m.apertado:
				await _quadro()
			_espaco(false)
			await _quadro()
	elif m is MiniEmpanar:
		for k in m._nos.size():
			var i: Dictionary = m._nos[k]
			await t._setas_ate(palco, i["no"].position)
			_espaco()
			for q in m._tig.size():
				await t._setas_ate(palco, m._tig[q])
				while i["etapa"] == q and i["cob"] < (1.05 if m.cfg.has("max") else 9.0):
					await _quadro()
			await t._setas_ate(palco, Vector3(0.46, 0, 0))
			_espaco()
			await t._esperar(0.05)
	elif m is MiniFritar:
		var fr: Dictionary = m._fr()
		for lado in 2 if fr["vira"] else 1:
			for k in fr["pecas"].size():
				await _escolher(func(): return m._sel == k, EstacaoChef.BOCA + MiniFritar.lugar_no_fogo(fr, k))
				fr["pecas"][k]["lados"][lado] = float(fr["tempo"]) + 0.2
				await _quadro()
				_bater()
				await t._esperar(0.05)
			await t._esperar(0.35)
	elif m is MiniCozer:
		if m._boia():
			for k in m._cz()["pecas"].size():
				m._cz()["pecas"][k]["sobe"] = 0.1
			await t._esperar(0.3)
			for k in m._nos.size():
				await _quadro()
				await _quadro()
				_bater()
				await t._esperar(0.05)
		else:
			await _cozer(Callable(), _bater, func(): t._acao_mini("confirmar"))
	elif m is MiniSaltear:
		await _saltear(_bater, _bater)
	elif m is MiniPregas:
		await _pregas(_bater)
	elif m is MiniAbafar:
		await _abafar(_espaco, func(): _espaco(false))
	elif m is MiniDobrar:
		for k in int(m.cfg["dobras"]):
			await t._esperar(0.3)
			await t._setas_ate(palco, m._de())
			_espaco()
			await t._setas_ate(palco, m._ate())
			_espaco()
	elif m is MiniEspremer:
		while not m.terminou:
			while m._espera > 0.0:
				await _quadro()
			var alvo: float = m._alvo(m._k)
			_espaco()
			while m._t < alvo - 0.002 and m.apertado:
				await _quadro()
			_espaco(false)
			await _quadro()
	elif m is MiniCamadas:
		await _camadas(_bater)
	elif m is MiniRegar:
		_espaco()
		while m.apertado:
			await _quadro()
		if not m.terminou:
			t._acao_mini("confirmar")
	elif m is MiniServir:
		for k in 3:
			await t._setas_ate(palco, EstacaoChef.BOCA)
			_espaco()
			await t._setas_ate(palco, m.centro())
			_espaco()
			await t._esperar(0.05)
