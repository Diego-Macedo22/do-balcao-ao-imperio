class_name SuspensaoMoto
extends RefCounted
## As duas rodas no chão. Cada roda procura o seu chão (o pneu é redondo: sobe no meio-fio aos poucos, não de uma vez), cai
## com a gravidade quando não tem nada embaixo e nunca afunda; o corpo da moto vai por cima numa mola com amortecedor.
## Serve andando (as rodas seguem a rua, o corpo do jogador manda) e parada (gravidade, até tudo sossegar).
## Só a conta: quem lê o resultado e mexe nos nós é a MotoJogador. Alturas em y do mundo.

const EIXOS: Array[float] = [-0.49, 0.49]  # z das rodas na moto: frente, trás
const RAIO := 0.2
const AMOSTRAS: Array[float] = [0.0, -0.1, 0.1, -0.17, 0.17]  # onde o pneu pode tocar, pra frente e pra trás do eixo
const G := 9.8
const MOLA := 230.0  # 1/s²: uns 2,4 balanços por segundo
const AMORTECE := 15.0  # 1/s: metade do que mataria o balanço, sobra um pulinho só
const CURSO := Vector2(-0.045, 0.03)  # m: o quanto a mola fecha e abre
const PROCURA := 0.45  # m acima da roda: daí pra baixo é chão, daí pra cima é parede
const FUNDO := 12.0

var roda: Array[float] = [0.0, 0.0]  # onde o pneu encosta
var corpo: Array[float] = [0.0, 0.0]  # onde o corpo da moto está em cima de cada roda
var chao: Array[float] = [NAN, NAN]  # o chão que cada roda achou no último passo
var carga: Array[float] = [0.0, 0.0]  # m: o peso que o freio joga na frente e o gás joga atrás
var _cai: Array[float] = [0.0, 0.0]
var _vai: Array[float] = [0.0, 0.0]


## Começa de uma altura só, sossegada.
func por_em(y: float) -> void:
	roda = [y, y]
	corpo = [y, y]
	carga = [0.0, 0.0]
	_cai = [0.0, 0.0]
	_vai = [0.0, 0.0]


## O chão embaixo do pneu `i`, contando a curva dele: a altura em que a roda de raio RAIO encosta.
func chao_da_roda(espaco: PhysicsDirectSpaceState3D, lugar: Transform3D, i: int, fora: Array[RID]) -> float:
	var achou := NAN
	for d in AMOSTRAS:
		var p := lugar * Vector3(0, 0, EIXOS[i] + d)
		var y := Chao.altura(espaco, p, roda[i] + PROCURA, roda[i] - FUNDO, fora)
		if is_nan(y):
			continue
		y -= RAIO - sqrt(RAIO * RAIO - d * d)
		achou = y if is_nan(achou) else maxf(achou, y)
	return achou


## Um passo parada: gravidade em cada roda, o chão segura, a mola assenta. `lugar` = moto (só o giro em Y e onde está).
func assentar(espaco: PhysicsDirectSpaceState3D, lugar: Transform3D, fora: Array[RID], delta: float) -> void:
	carga = [0.0, 0.0]
	for i in 2:
		chao[i] = chao_da_roda(espaco, lugar, i, fora)
		if is_nan(chao[i]):  # o mundo ainda não carregou aqui: espera em vez de cair pra sempre
			_cai[i] = 0.0
		else:
			_cai[i] -= G * delta
			roda[i] += _cai[i] * delta
			if roda[i] <= chao[i]:
				if _cai[i] < -0.5:  # caiu de verdade: a pancada fecha a mola
					_vai[i] += _cai[i] * 0.35
				roda[i] = chao[i]
				_cai[i] = 0.0
		_mola(i, delta)


## Um passo andando: as rodas acompanham a rua em volta da altura `base` do jogador (`no_chao` = ele está pisando).
func seguir(espaco: PhysicsDirectSpaceState3D, lugar: Transform3D, fora: Array[RID], base: float, no_chao: bool, delta: float) -> void:
	for i in 2:
		roda[i] = base  # a busca parte da altura de quem pilota
		chao[i] = chao_da_roda(espaco, lugar, i, fora) if no_chao else NAN
		if not is_nan(chao[i]) and absf(chao[i] - base) < 0.32:
			roda[i] = chao[i]
		_cai[i] = 0.0
		_mola(i, delta)


func _mola(i: int, delta: float) -> void:
	_vai[i] += ((roda[i] + carga[i] - corpo[i]) * MOLA - _vai[i] * AMORTECE) * delta
	corpo[i] += _vai[i] * delta
	var solto := corpo[i] - roda[i]
	if solto < CURSO.x or solto > CURSO.y:  # fim do curso: o corpo vai junto
		corpo[i] = roda[i] + clampf(solto, CURSO.x, CURSO.y)
		_vai[i] = clampf(_vai[i], -0.6, 0.6)


## `acel` em m/s², positivo = ganhando velocidade: freando a frente mergulha, acelerando a traseira senta.
func transferir(acel: float) -> void:
	var c := clampf(acel, -13.0, 9.0) * 0.0022
	carga = [c, -c]


## Quanto o corpo mergulha por cima das rodas (rad, positivo = frente pra cima), fora a rampa da rua.
func mergulho() -> float:
	return atan2((corpo[0] - roda[0]) - (corpo[1] - roda[1]), EIXOS[1] - EIXOS[0])


func no_chao() -> bool:
	return _pisa(0) and _pisa(1)


func _pisa(i: int) -> bool:
	return not is_nan(chao[i]) and absf(roda[i] - chao[i]) < 0.002


func sossegada() -> bool:
	return no_chao() and absf(_vai[0]) + absf(_vai[1]) < 0.012 and absf(corpo[0] - roda[0]) + absf(corpo[1] - roda[1]) < 0.003


## Altura do meio do corpo da moto e o quanto ela empina com a rua (rad, positivo = frente pra cima).
func altura() -> float:
	return (corpo[0] + corpo[1]) / 2.0


func rampa() -> float:
	return atan2(corpo[0] - corpo[1], EIXOS[1] - EIXOS[0])


## O quanto a roda `i` sobe em relação ao corpo (a mola fechando).
func curso(i: int) -> float:
	return roda[i] - corpo[i]
