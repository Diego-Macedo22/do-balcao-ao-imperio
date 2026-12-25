class_name DetalheAdaptativo
extends RefCounted
## Orçamento de quadro: mede o tempo de verdade em janelas (média, nunca quadro a quadro) e encolhe ou estica
## devagar o `fator` de detalhe, que multiplica as distâncias da cidade (Graficos.distancia_cidade) e, só quando
## já está bem baixo, encolhe também a resolução do 3D.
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

var ligado := true
var fator := 1.0
var minimo := 0.55
var maximo := 1.0
var alvo := 1.0 / 60.0  # s por quadro

var _soma := 0.0
var _quadros := 0
var _ruins := 0
var _boas := 0
var _teto := INF
var _teto_ate := 0.0
var _relogio := 0.0
var _subiu_em := -INF


## Perfil novo: volta pro detalhe cheio dele.
func comecar(p_minimo: float, p_maximo: float, fps: float) -> void:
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
	if gasto > ESTOURO:
		_boas = 0
		_ruins += 1
		if _ruins < RUINS:
			return false
		_ruins = 0
		if _relogio - _subiu_em < JANELA * (RUINS + 2):
			_teto = fator - SOBE  # foi esticar que estourou
			_teto_ate = _relogio + TETO_DURA
		return _ir(fator - DESCE * (2.0 if gasto > QUEDA_FEIA else 1.0))
	_ruins = 0
	if gasto > FOLGADO:
		_boas = 0
		return false
	_boas += 1
	if _boas < BOAS:
		return false
	_boas = 0
	if _relogio > _teto_ate:
		_teto = INF
	if _ir(minf(fator + SOBE, maxf(fator, _teto))):
		_subiu_em = _relogio
		return true
	return false


func _ir(novo: float) -> bool:
	novo = snappedf(clampf(novo, minimo, maximo), 0.01)
	if is_equal_approx(novo, fator):
		return false
	fator = novo
	return true


## Resolução do 3D × isto: 1 até o fator 0,75; daí desce até 0,8, em degraus (cada troca recria os buffers).
func escala_3d() -> float:
	if minimo >= 0.75 or fator >= 0.75:
		return 1.0
	return snappedf(lerpf(0.8, 1.0, inverse_lerp(minimo, 0.75, fator)), 0.05)
