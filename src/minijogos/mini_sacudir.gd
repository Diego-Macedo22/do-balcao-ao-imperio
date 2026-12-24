class_name MiniSacudir
extends MiniJogo
## Asinhas com molho: sacudir a tigela de um lado pro outro até o molho cobrir tudo. No ritmo rende mais; com
## pressa demais uma asinha pula fora. Teclado/controle: alterna ← e →.

const IDAS := 12.0
const DEPRESSA := 0.13  # s entre uma virada e outra
const DEVAGAR := 0.5

var _tigela: Node3D
var _asinhas: Node3D
var _fala: Label3D
var _cobriu := 0.0
var _x := 0.0
var _extremo := 0.0
var _sentido := 0
var _desde := 9.0
var _pressa := 0
var _pulos := 0
var _pega := INF
var _tecla := 0


func plano() -> float:
	return 0.88


func largura() -> float:
	return 0.42


func vista() -> Array:
	return [EstacaoChef.PRATO + Vector3(0, 0.56, 0.4), EstacaoChef.PRATO + Vector3(0, 0.05, 0), 42.0]


func titulo() -> String:
	return Dados.t("chef_sacudir")


func dica() -> String:
	return Dados.t("chef_sacudir_dica_teclas" if por_tecla else "chef_sacudir_dica")


func progresso() -> float:
	return clampf(_cobriu, 0.0, 1.0)


func comecar() -> void:
	_tigela = Node3D.new()
	_tigela.position = EstacaoChef.PRATO
	add_child(_tigela)
	_tigela.add_child(PratosChef.louca("asinhas_molho"))
	_asinhas = PratosChef.asinhas(movel.montagem.count("asinha"), 0.0, str(movel.preparo["pontos"][0]))
	_tigela.add_child(_asinhas)
	var poca := PratosChef._disco(0.07, PratosChef.COR_BBQ, 0.15)
	poca.position.y = 0.012
	_tigela.add_child(poca)
	poca.scale = Vector3(0.1, 1, 0.1)
	create_tween().tween_property(poca, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_SINE)
	Visuais.tocar("bisnaga_aperta", -3.0)
	if not movel.montagem.has("molho_bbq_asinha"):
		movel.preparo["montagem"].append("molho_bbq_asinha")
	_fala = letreiro("", 42)
	_fala.position = EstacaoChef.PRATO + Vector3(0, 0.05, 0.2)
	add_child(_fala)


func teclas(v: Vector2, delta: float) -> bool:
	var s := signi(int(signf(v.x))) if absf(v.x) > 0.3 else 0
	_x = lerpf(_x, s * 0.09, 1.0 - exp(-20.0 * delta))
	if s != 0 and s != _tecla:
		_tecla = s
		_virada(0.12)
	return true


## Uma ida (ou volta) da tigela, com `quanto` de balanço.
func _virada(quanto: float) -> void:
	if terminou or quanto < 0.05:
		return
	var dt := _desde
	_desde = 0.0
	Visuais.tocar("sacode_tigela", -5.0)
	if dt < DEPRESSA:
		_pressa += 1
		_cobriu += 0.4 / IDAS
		if _pressa >= 3:
			_pressa = 0
			_pular()
	else:
		_pressa = 0
		_cobriu += (1.0 if dt <= DEVAGAR else 0.5) / IDAS
	_fala.text = Dados.t("chef_sacudir_" + ("rapido" if dt < DEPRESSA else ("certo" if dt <= DEVAGAR else "devagar")))
	_fala.modulate = (Mira.COR_LONGE if dt < DEPRESSA else (Mira.COR_PERFEITO if dt <= DEVAGAR else Mira.COR_BOM)).lightened(0.3)
	PratosChef.molhar(_asinhas, _cobriu)
	for a in _asinhas.get_children():
		var tw := (a as Node3D).create_tween()
		var y: float = a.get_meta("y", a.position.y)
		a.set_meta("y", y)
		tw.tween_property(a, "position:y", y + randf_range(0.03, 0.06), 0.08)
		tw.parallel().tween_property(a, "rotation:y", a.rotation.y + randf_range(0.6, 1.4), 0.2)
		tw.tween_property(a, "position:y", y, 0.1)
	if _cobriu >= 1.0:
		var n := "perfeito" if _pulos == 0 else ("bom" if _pulos == 1 else "torto")
		recado(Dados.t("chef_nota_" + n), EstacaoChef.PRATO + Vector3(0, 0.17, 0), cor_nota(n), 46)
		_fala.visible = false
		fim(n, 1.0)


## Uma asinha pula pra fora e volta: o capricho cai.
func _pular() -> void:
	_pulos += 1
	recado(Dados.t("chef_sacudir_pulou"), EstacaoChef.PRATO + Vector3(0, 0.15, 0), Mira.COR_LONGE.lightened(0.3), 36)
	Visuais.tocar("erro_pedido", -8.0)
	Efeitos.rajada(self, to_global(EstacaoChef.PRATO + Vector3(0, 0.1, 0)), PratosChef.COR_BBQ, 14, 0.014, 0.6, 0.9, 0.5)


func andar(delta: float) -> void:
	_desde += delta
	if not por_tecla and not terminou:
		if apertado:
			if _pega == INF:
				_pega = ponta.x - _x
				_extremo = _x
				_sentido = 0
			var novo := clampf(ponta.x - _pega, -0.13, 0.13)
			var s := signi(int(signf(novo - _x))) if absf(novo - _x) > 0.0015 else 0
			if s != 0 and s != _sentido:
				if _sentido != 0:
					_virada(absf(_x - _extremo))
				_extremo = _x
				_sentido = s
			_x = novo
		else:
			_pega = INF
			_x = lerpf(_x, 0.0, 1.0 - exp(-8.0 * delta))
	if terminou:
		_x = lerpf(_x, 0.0, 1.0 - exp(-8.0 * delta))
	_tigela.position.x = EstacaoChef.PRATO.x + _x
	_tigela.rotation.z = -_x * 1.4


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	var c := _tigela.position
	return demo_passar(range(7).map(func(k): return c + Vector3(0.09 if k % 2 == 0 else -0.09, 0, 0)), 1.6)
