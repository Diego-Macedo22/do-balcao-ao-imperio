class_name DetalheAdaptativo
extends RefCounted
## Orçamento de quadro: mede o tempo de verdade em janelas (média, nunca quadro a quadro) e mexe devagar em dois botões:
## - `resolucao` do 3D (o que mais pesa numa tela de celular, 3 milhões de pixels): é a primeira a cair e a primeira a voltar;
## - `fator` de detalhe, que multiplica as distâncias da cidade (Graficos.distancia_cidade).
## - Baixou a resolução e o quadro não ficou mais leve? Então o gargalo não é pixel: a nitidez volta e quem encolhe é a cidade.
## - Nada adiantou (Safari no modo de pouca energia segura tudo em 30 quadros): devolve a imagem inteira em vez de
##   entregar um jogo feio e igualmente lento.
## - Encolhe depois de RUINS janelas seguidas estouradas; estica depois de BOAS janelas folgadas.
## - Se esticou e logo estourou, aquele valor vira teto por um tempo: não fica indo e voltando.
## - Janela com engasgo (carregar, abrir tela) não conta. Quem chama não mede em tela pausada.
## Sem GPU dá pra testar: é só chamar `medir` com tempos inventados.

const JANELA := 1.5  # s por medida
const MINIMO_QUADROS := 12
const ENGASGO := 0.25  # s: quadro mais longo que isto é carregamento, não é falta de fôlego
const ESTOURO := 1.18  # média acima do alvo × isto = janela ruim
const FOLGADO := 1.06
const RUINS := 2
const BOAS := 5
const DESCE := 0.1
const SOBE := 0.05
const TETO_DURA := 90.0  # s
const QUEDA_FEIA := 1.8  # estourou muito: desce em dobro
const DEGRAU_RES := 0.1  # cada troca recria os buffers da tela: poucos degraus
const AJUDOU := 0.05  # o quadro tem de encolher pelo menos isto pra valer a imagem menos nítida
const DE_NOVO := 120.0  # s até tentar a resolução outra vez

var ligado := true
var fator := 1.0
var minimo := 0.55
var maximo := 1.0
var alvo := 1.0 / 60.0  # s por quadro
var resolucao := 1.0
var res_minima := 0.8
var preso := 0.0  # > 0: o quadro leva isto (× alvo) faça o que fizer

var _soma := 0.0
var _quadros := 0
var _ruins := 0
var _boas := 0
var _teto := INF
var _teto_ate := 0.0
var _relogio := 0.0
var _subiu_em := -INF
var _res_antes := 0.0  # gasto antes de baixar a resolução (0 = a última mexida não foi nela)
var _res_inutil_ate := -INF
var _no_comeco := 0.0  # gasto quando a descida começou


## Perfil novo: volta pro detalhe cheio dele.
func comecar(p_minimo: float, p_maximo: float, fps: float, p_res := 0.8) -> void:
	resolucao = 1.0
	res_minima = p_res
	preso = 0.0
	_res_antes = 0.0
	_res_inutil_ate = -INF
	_no_comeco = 0.0
	minimo = p_minimo
	maximo = maxf(1.0, p_maximo)
	alvo = 1.0 / maxf(1.0, fps)
	fator = 1.0
	_teto = INF
	_subiu_em = -INF
	esquecer()


## Tela pausada, minijogo, janela sem foco: a medida pela metade não vale.
func esquecer() -> void:
	_soma = 0.0
	_quadros = 0
	_ruins = 0
	_boas = 0


## Um quadro que levou `dt` segundos. Devolve true quando o fator mudou.
func medir(dt: float) -> bool:
	if not ligado or dt <= 0.0:
		return false
	if dt > ENGASGO:
		_soma = 0.0
		_quadros = 0
		return false
	_relogio += dt
	_soma += dt
	_quadros += 1
	if _soma < JANELA or _quadros < MINIMO_QUADROS:
		return false
	var gasto := _soma / _quadros / alvo
	_soma = 0.0
	_quadros = 0
	if preso > 0.0:
		if absf(gasto - preso) < preso * 0.2:
			return false
		preso = 0.0  # a conta mudou: vale tentar de novo
	if gasto > ESTOURO:
		_boas = 0
		_ruins += 1
		if _ruins < RUINS:
			return false
		_ruins = 0
		return _aliviar(gasto)
	_ruins = 0
	_no_comeco = 0.0
	_res_antes = 0.0
	if gasto > FOLGADO:
		_boas = 0
		return false
	_boas += 1
	if _boas < BOAS:
		return false
	_boas = 0
	if _relogio > _teto_ate:
		_teto = INF
	if resolucao < 1.0 and _relogio > _teto_ate:
		resolucao = snappedf(minf(resolucao + DEGRAU_RES, 1.0), 0.01)
		_subiu_em = _relogio
		_subiu_res = true
		return true
	if _ir(minf(fator + SOBE, maxf(fator, _teto))):
		_subiu_em = _relogio
		_subiu_res = false
		return true
	return false


var _subiu_res := false


func _aliviar(gasto: float) -> bool:
	if _no_comeco <= 0.0:
		_no_comeco = gasto
	if _relogio - _subiu_em < JANELA * (RUINS + 2):  # foi esticar que estourou: desfaz e não insiste tão cedo
		_teto = fator if _subiu_res else fator - SOBE
		_teto_ate = _relogio + TETO_DURA
		if _subiu_res:
			_subiu_em = -INF
			resolucao = snappedf(maxf(resolucao - DEGRAU_RES, res_minima), 0.01)
			return true
	if _res_antes > 0.0 and gasto > _res_antes * (1.0 - AJUDOU):
		_res_antes = 0.0
		_res_inutil_ate = _relogio + DE_NOVO
		resolucao = 1.0
		_ir(fator - DESCE)
		return true
	_res_antes = 0.0
	var dobro := 2.0 if gasto > QUEDA_FEIA else 1.0
	if resolucao > res_minima + 0.005 and _relogio > _res_inutil_ate:
		_res_antes = gasto
		resolucao = snappedf(maxf(resolucao - DEGRAU_RES * dobro, res_minima), 0.01)
		return true
	if _ir(fator - DESCE * dobro):
		return true
	if gasto > _no_comeco * (1.0 - AJUDOU):  # tudo no mínimo e o quadro não encolheu nada
		preso = gasto
		resolucao = 1.0
		_ir(1.0)
		return true
	return false


func _ir(novo: float) -> bool:
	novo = snappedf(clampf(novo, minimo, maximo), 0.01)
	if is_equal_approx(novo, fator):
		return false
	fator = novo
	return true


## Resolução do 3D × isto.
func escala_3d() -> float:
	return resolucao
