class_name GrauMoto
extends RefCounted
## Dar grau: a conta da roda da frente no ar. A MotoJogador usa e desenha; aqui não tem nó nenhum.
##
## Como o puxão não rouba o freio (pra trás sempre freou):
##   - sobe só com um PUXÃO: o direcional estava no gás há menos de `janela` s e bateu lá atrás, andando a mais de
##     `v_minima`, quase reto, no chão e com a rua livre na distância de frear. Falhou qualquer uma, é freio;
##   - soltou o gás e depois puxou, puxou devagar, devagar ou com parede na frente: freia igual a antes;
##   - segurou o puxão sem corrigir: passa do ponto, leva o susto, a frente cai e o mesmo puxão vira freio;
##   - Espaço / gatilho esquerdo é o freio de trás: freia sempre e, no grau, abaixa a frente.
## No grau: puxar sobe, empurrar pra frente desce, soltar deixa cair.
##
## É um pêndulo invertido preso na roda de trás: a gravidade derruba até o `equilibrio` e, passado dele, puxa pra
## trás. O tremido cresce com o tempo, então ninguém fica no grau pra sempre. Números em config.json → "moto.grau".

signal subiu
signal perdeu
signal pousou(forca: float)

var angulo := 0.0  # rad, da moto inteira em volta do eixo da roda de trás
var ativo := false  # a roda da frente está no ar
var caindo := false  # passou do ponto: só volta
var tempo := 0.0  # s deste grau (o último, depois de pousar)
var so_freio := false  # o puxão que deu susto vira freio até soltar
var tremido := 1.0  # os testes zeram
var _vel := 0.0
var _puxao := 0.0
var _antes := 0.0
var _desde_gas := 9.0
var _descanso := 0.0
var _fase := 0.0


static func cfg(chave: String, padrao: float) -> float:
	return float((Dados.cfg("moto", {}).get("grau", {}) as Dictionary).get(chave, padrao))


static func equilibrio() -> float:
	return deg_to_rad(cfg("equilibrio", 50.0))


static func limite() -> float:
	return deg_to_rad(cfg("limite", 70.0))


func zerar() -> void:
	angulo = 0.0
	ativo = false
	caindo = false
	so_freio = false
	_vel = 0.0
	_puxao = 0.0
	_antes = 0.0
	_desde_gas = 9.0
	_descanso = 0.0


## `entrada`: a mesma da moto (y −1 gás, +1 puxando). `livre` só é chamado na hora do puxão.
func passo(entrada: Vector2, freio: float, v: float, no_chao: bool, livre: Callable, delta: float) -> void:
	_descanso = maxf(0.0, _descanso - delta)
	var bateu_atras := entrada.y > 0.6 and _antes <= 0.6
	_antes = entrada.y
	if entrada.y < 0.3:
		so_freio = false
	if not ativo and bateu_atras and _desde_gas <= cfg("janela", 0.22) and v >= cfg("v_minima", 5.0) and no_chao \
			and absf(entrada.x) < 0.6 and freio < 0.1 and _descanso <= 0.0 and not so_freio and livre.call():
		_comecar()
	_desde_gas = 0.0 if entrada.y < -0.35 else _desde_gas + delta
	if ativo:
		_balancar(entrada.y, freio, v, delta)


func _comecar() -> void:
	ativo = true
	caindo = false
	tempo = 0.0
	angulo = 0.02
	_vel = 1.1
	_puxao = 1.0
	_fase = randf() * 20.0
	subiu.emit()


## Bateu em alguma coisa: a frente desce já.
func derrubar() -> void:
	if ativo and not caindo:
		caindo = true
		_vel = minf(_vel, -2.0)


func _balancar(puxa: float, freio: float, v: float, delta: float) -> void:
	var eq := equilibrio()
	if caindo:
		_vel -= 9.0 * delta
	else:
		_puxao = move_toward(_puxao, puxa, 8.0 * delta)
		var motor := lerpf(0.25, 1.0, smoothstep(2.5, 7.0, v))  # devagar o motor não segura a frente
		var torque := -sin(eq - angulo) * cfg("gravidade", 6.5)
		if _puxao > 0.0:  # perto do ponto a mão alivia: dá pra segurar também no teclado
			torque += _puxao * cfg("puxao", 8.5) * motor * (1.0 - 0.6 * smoothstep(eq - 0.25, eq + 0.05, angulo))
		else:
			torque += _puxao * cfg("empurrao", 6.0)
		if absf(puxa) < 0.1:  # sem mão nenhuma ela não fica parada no ponto
			torque -= 1.3
		torque -= freio * cfg("freio_tras", 14.0)
		if v < 3.0:
			torque -= (3.0 - v) * 4.0
		_fase += delta
		var treme := (sin(_fase * 2.3) + 0.6 * sin(_fase * 3.9 + 1.3)) * (0.25 + 0.09 * tempo)
		torque += treme * lerpf(1.25, 0.8, clampf(v / 16.0, 0.0, 1.0)) * tremido
		_vel += (torque - _vel * cfg("amortece", 3.2)) * delta
		if angulo > deg_to_rad(10.0):
			tempo += delta
	angulo += _vel * delta
	if angulo >= limite() and not caindo:
		angulo = limite()
		caindo = true
		so_freio = true
		_vel = -2.4
		_descanso = 1.2
		perdeu.emit()
	elif angulo <= 0.0:
		var forca := clampf(-_vel / 4.0, 0.0, 1.0)
		angulo = 0.0
		_vel = 0.0
		ativo = false
		caindo = false
		_descanso = maxf(_descanso, 0.35)
		pousou.emit(forca)
