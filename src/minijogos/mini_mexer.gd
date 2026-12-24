class_name MiniMexer
extends MiniJogo
## Sopa, passo 2: mexer em círculos no ritmo. Devagar demais gruda no fundo, depressa demais respinga; o anel da
## panela mostra a velocidade. Teclado/controle: ←→ empurram a colher.

const LENTO := 1.9  # rad/s
const RAPIDO := 5.6

var _panela: Node3D
var _caldo: Node3D
var _colher: Node3D
var _anel: MeshInstance3D
var _fala: Label3D
var _ang := 0.0
var _vel := 0.0  # rad/s, amaciada
var _pega := INF
var _tempo := 0.0
var _bom := 0.0
var _estado := ""
var _som := 0.0


func plano() -> float:
	return 0.94


func largura() -> float:
	return 0.46


func vista() -> Array:
	var c := EstacaoChef.BOCA
	return [c + Vector3(0.02, 0.86, 0.34), c + Vector3(0.02, 0.12, 0.0), 40.0]


func titulo() -> String:
	return Dados.t("chef_mexer")


func dica() -> String:
	return Dados.t("chef_mexer_dica_teclas" if por_tecla else "chef_mexer_dica")


func progresso() -> float:
	return clampf(float(movel.preparo.get("mexido", 0.0)), 0.0, 1.0)


func comecar() -> void:
	_panela = EstacaoChef.panela(movel.preparo["receita"], movel.montagem)
	add_child(_panela)
	_caldo = _panela.get_node("Caldo")
	_colher = Node3D.new()
	_colher.add_child(Visuais.modelo("loja", "colher_pau", "lanchonete", Vector3(0.05, 0.26, 0.15), {"cor": Color("#B98249")}))
	add_child(_colher)
	_anel = anel(0.205, 0.016, Mira.COR_BOM, 4)
	_anel.position = EstacaoChef.BOCA + Vector3(0, 0.2, 0)
	add_child(_anel)
	_fala = letreiro("", 40)
	_fala.position = EstacaoChef.BOCA + Vector3(0, 0.22, 0.25)
	add_child(_fala)


func teclas(v: Vector2, delta: float) -> bool:
	_vel = clampf(_vel + v.x * delta * 6.0, -8.0, 8.0)
	_vel *= exp(-0.9 * delta)
	return true


func andar(delta: float) -> void:
	if terminou or delta <= 0.0:
		return
	var c := EstacaoChef.BOCA
	if not por_tecla:
		var q := Vector2(ponta.x - c.x, ponta.z - c.z)
		var alvo := 0.0
		if apertado and q.length() > 0.02 and q.length() < 0.4:
			var a := q.angle()
			if _pega != INF:
				alvo = angle_difference(_pega, a) / delta
			_pega = a
			_ang = a
		else:
			_pega = INF
		_vel = lerpf(_vel, clampf(alvo, -14.0, 14.0), 1.0 - exp(-5.0 * delta))
	else:
		_ang += _vel * delta
	var v := absf(_vel)
	_estado = "certo" if v >= LENTO and v <= RAPIDO else ("devagar" if v < LENTO else "rapido")
	var mexendo := v > 0.4
	if mexendo:
		_tempo += delta
	if _estado == "certo":
		_bom += delta
		movel.preparo["mexido"] = float(movel.preparo.get("mexido", 0.0)) + delta / PratosChef.cfg("mexer_segundos", 6.0)
	elif _estado == "rapido" and Engine.get_process_frames() % 8 == 0:
		Efeitos.rajada(self, to_global(c + Vector3(cos(_ang), 0, sin(_ang)) * 0.13 + Vector3(0, 0.16, 0)), PratosChef.cor_caldo(movel.preparo["receita"]), 5, 0.012, 0.6, 1.2, 0.4)
	var cor: Color = {"certo": Mira.COR_PERFEITO, "devagar": Mira.COR_BOM, "rapido": Mira.COR_LONGE}[_estado]
	pintar(_anel, cor)
	_fala.text = Dados.t("chef_mexer_" + _estado)
	_fala.modulate = cor.lightened(0.3)
	_caldo.rotation.y -= _vel * delta * 0.75
	_colher.position = c + Vector3(cos(_ang) * 0.085, 0.07, sin(_ang) * 0.085)
	_colher.rotation = Vector3(0.0, -_ang + PI / 2.0, 0)
	_som -= delta * v
	if _som <= 0.0 and mexendo:
		_som = 3.2
		Visuais.tocar("colher_mexe", -7.0)
	if progresso() >= 1.0:
		var n := nota_de(1.15 * _bom / maxf(_tempo, 0.1))
		recado(Dados.t("chef_nota_" + n), c + Vector3(0, 0.3, 0), cor_nota(n), 48)
		_fala.visible = false
		fim(n)
