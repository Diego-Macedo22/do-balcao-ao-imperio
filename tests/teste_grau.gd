extends Node
## Dar grau: a conta (GrauMoto) e a moto de verdade na rua.
## godot --headless res://tests/teste_grau.tscn

const RETO := Vector2(0, -1)
const PUXA := Vector2(0, 1)

var _falhas := 0
var _total := 0


func _ready() -> void:
	Jogo.caminho_save = "user://save_teste_grau.json"
	Jogo.novo_jogo("mina")
	_conta()
	await _na_rua()
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(certo: bool, nome: String) -> void:
	_total += 1
	if not certo:
		_falhas += 1
	print("  ok  " if certo else "  FALHOU  ", nome)


func _andar(g: GrauMoto, entrada: Vector2, s: float, v := 11.0, freio := 0.0, livre := true) -> void:
	for i in roundi(s * 60.0):
		g.passo(entrada, freio, v, true, func(): return livre, 1.0 / 60.0)


func _novo(entrada := RETO) -> GrauMoto:
	var g := GrauMoto.new()
	g.tremido = 0.0
	_andar(g, entrada, 0.5)
	return g


## Um piloto bobo: puxa abaixo do ponto, solta em cima dele. `digital` = só tudo ou nada (teclado).
func _equilibrar(g: GrauMoto, s: float, digital := false) -> float:
	var t := 0.0
	while g.ativo and not g.caindo and t < s:
		var falta := GrauMoto.equilibrio() - 0.06 - g.angulo - g._vel * 0.22
		var p := clampf(falta * 4.0, -1.0, 1.0)
		if digital:
			p = 1.0 if falta > 0.03 else (-1.0 if falta < -0.12 else 0.0)
		_andar(g, Vector2(0, p), 1.0 / 60.0)
		t += 1.0 / 60.0
	return t


func _conta() -> void:
	print("A conta do grau")
	var g := _novo()
	_andar(g, PUXA, 0.3)
	checar(g.ativo and g.angulo > 0.1, "gás e puxão: a frente sobe (%.0f graus em 0,3 s)" % rad_to_deg(g.angulo))
	g = _novo()
	_andar(g, PUXA, 0.1, 3.0)
	checar(not g.ativo, "devagar, puxar é freio")
	g = _novo()
	_andar(g, Vector2.ZERO, 0.4)
	_andar(g, PUXA, 0.2)
	checar(not g.ativo, "soltou o gás e depois puxou: é freio")
	g = _novo()
	for i in 45:
		_andar(g, Vector2(0, -1.0 + i / 22.0), 1.0 / 60.0)
	checar(not g.ativo, "puxar devagar é freio")
	g = _novo()
	_andar(g, PUXA, 0.2, 11.0, 0.0, false)
	checar(not g.ativo, "com parede na frente, puxar é freio")
	g = _novo()
	_andar(g, PUXA, 0.1, 11.0, 1.0)
	checar(not g.ativo, "com o freio de trás apertado não sobe")
	# segurar sem corrigir: susto, cai e vira freio
	g = _novo()
	var sustos := [0]
	g.perdeu.connect(func(): sustos[0] += 1)
	var t := 0.0
	while t < 4.0 and (g.ativo or t < 0.1):
		_andar(g, PUXA, 1.0 / 60.0)
		t += 1.0 / 60.0
	checar(sustos[0] == 1 and not g.ativo and g.so_freio and t < 2.6, "segurar o puxão passa do ponto, cai e vira freio (%.1f s)" % t)
	_andar(g, PUXA, 1.0)
	checar(not g.ativo, "e não sobe de novo sozinho")
	# soltar deixa cair; o freio derruba mais rápido
	var quedas := []
	for freio in [0.0, 1.0]:
		g = _novo()
		_andar(g, PUXA, 0.4)
		t = 0.0
		while g.ativo and t < 5.0:
			_andar(g, Vector2.ZERO, 1.0 / 60.0, 11.0, freio)
			t += 1.0 / 60.0
		quedas.append(t)
	checar(quedas[0] > 0.45 and quedas[1] < quedas[0] * 0.75, "soltar cai devagar (%.2f s), o freio de trás abaixa logo (%.2f s)" % quedas)
	# equilíbrio com e sem tremido
	g = _novo()
	_andar(g, PUXA, 0.2)
	checar(_equilibrar(g, 8.0) >= 8.0, "dá pra manter no ponto no analógico (%.0f graus)" % rad_to_deg(g.angulo))
	g = _novo()
	_andar(g, PUXA, 0.2)
	checar(_equilibrar(g, 8.0, true) >= 8.0, "e só com teclas (%.0f graus)" % rad_to_deg(g.angulo))
	var soma := 0.0
	var maior := 0.0
	for i in 12:
		g = _novo()
		g.tremido = 1.0
		_andar(g, PUXA, 0.2)
		var durou := _equilibrar(g, 400.0, true)
		soma += durou
		maior = maxf(maior, durou)
	checar(soma / 12.0 > 6.0 and maior < 300.0, "tremendo, um piloto de teclado segura %.0f s em média e ninguém fica pra sempre (máximo %.0f)" % [soma / 12.0, maior])


func _na_rua() -> void:
	print("A moto no grau, na rua")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.4)
	var j := loja.jogador
	var m := loja.moto
	j.global_position = m.global_position + Vector3(0.8, 0.1, 0)
	m.interagir(j)
	await _esperar(0.7)
	var ir := func(v: float):
		m._zerar()
		j.velocity = Vector3.ZERO
		j.global_position = Vector3(-30.0, 0.1, 14.8)
		j.rotation.y = -PI / 2.0
		m.velocidade = v
	ir.call(9.0)
	j.mover_toque = RETO
	await _esperar(0.35)
	j.mover_toque = PUXA
	await _esperar(0.35)
	checar(m.grau.ativo and m.grau.angulo > 0.12 and m.velocidade > 8.0, "o puxão no toque levanta a frente sem frear (%.0f graus a %.1f m/s)" % [rad_to_deg(m.grau.angulo), m.velocidade])
	var tras: Node3D = m._rodas.filter(func(r): return r.get_parent() != m._direcao)[0]
	var frente: Node3D = m._rodas.filter(func(r): return r.get_parent() == m._direcao)[0]
	var no_corpo := m.to_local(tras.global_position)
	checar(absf(no_corpo.y - 0.204) < 0.005 and m.to_local(frente.global_position).y > 0.3, "gira na roda de trás: ela fica no chão (%.2f m) e a da frente sobe (%.2f m)" % [no_corpo.y, m.to_local(frente.global_position).y])
	checar(j.camera.position.z > MotoJogador.OLHO.z + 0.05 and j.camera.position.y > MotoJogador.OLHO.y, "os olhos vão pra trás e sobem")
	j.mover_toque = Vector2.ZERO
	await _esperar(2.8)
	checar(not m.grau.ativo and is_zero_approx(m._empina.rotation.x) and m.velocidade > 4.0, "soltou: a frente desce e ela continua rolando (%.1f m/s)" % m.velocidade)
	checar(int(Jogo.contadores.get("grau_recorde", 0)) == 0 or m.grau.tempo >= 1.0, "grau de menos de 1 s não vira recorde")
	# curva mais dura no grau
	var giros := []
	for no_grau in [false, true]:
		ir.call(10.0)
		m.grau.zerar()
		if no_grau:
			m.grau.ativo = true
			m.grau.angulo = 0.8
			m.grau.tremido = 0.0
		j.mover_toque = Vector2(0.9, 0.4 if no_grau else 0.0)
		await _esperar(0.35)
		giros.append(absf(m._giro))
	checar(giros[1] < giros[0] * 0.6, "no grau a curva é mais dura (%.2f contra %.2f rad/s)" % [giros[1], giros[0]])
	m.grau.tremido = 1.0
	# puxão com parede perto: freia e para antes
	j.mover_toque = Vector2.ZERO
	ir.call(9.0)
	var parede := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(1, 3, 6)
	parede.add_child(forma)
	loja.add_child(parede)
	parede.global_position = Vector3(-21.0, 1.5, 14.8)
	j.mover_toque = RETO
	await _esperar(0.1)
	j.mover_toque = PUXA
	await _esperar(1.3)
	checar(not m.grau.ativo and m.velocidade < 1.0 and j.global_position.x < -22.0, "puxão de susto com parede na frente freia (parou a %.1f m dela)" % (-21.5 - j.global_position.x))
	# bater no grau derruba a frente
	j.mover_toque = Vector2.ZERO
	ir.call(9.0)
	j.global_position.x = -24.0
	m.grau.ativo = true
	m.grau.angulo = 0.8
	await _esperar(0.9)
	checar(not m.grau.ativo and j.global_position.x < -21.5, "bateu no grau: a frente cai e a moto não atravessa")
	parede.queue_free()
	# freio de trás: Espaço freia, não dá ré e não desce da moto
	ir.call(9.0)
	Input.action_press(MotoJogador.FREIO)
	await _esperar(0.3)
	checar(m.freando and m.velocidade < 8.0 and m.freio_apertado(), "Espaço é o freio")
	await _esperar(1.6)
	checar(absf(m.velocidade) < 0.05 and j.moto == m, "e para sem dar ré")
	Input.action_release(MotoJogador.FREIO)
	# recorde e conquista
	m.grau.zerar()
	m.grau.tempo = 8.4
	m._pousou_do_grau(0.5)
	checar(int(Jogo.contadores["grau_recorde"]) == 84 and Jogo.conquistas.has("rei_do_grau"), "8,4 s: recorde guardado e conquista Rei do grau")
	m.descer()
	checar(is_zero_approx(m._empina.rotation.x) and not m.grau.ativo, "desceu: a moto fica nas duas rodas")
	loja.queue_free()
	await _esperar(0.1)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout
