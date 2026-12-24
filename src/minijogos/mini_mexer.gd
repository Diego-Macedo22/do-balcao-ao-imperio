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
var _liquido: MeshInstance3D
var _ninho: Node3D


func plano() -> float:
	return 0.94 if not (cfg.has("ninho") or cfg.has("vaso")) else _eixo().y + _alto_anel()


func largura() -> float:
	return 0.46


func vista() -> Array:
	var c := _eixo()
	return [c + Vector3(0.02, 0.86, 0.34), c + Vector3(0.02, 0.12, 0.0), 40.0]


func titulo() -> String:
	return Dados.t("chef_mexer") if cfg.is_empty() else texto()


func dica() -> String:
	return Dados.t("chef_mexer_dica_teclas" if por_tecla else "chef_mexer_dica") if cfg.is_empty() else texto_dica()


func progresso() -> float:
	return clampf(float(movel.preparo.get("mexido", 0.0)), 0.0, 1.0)


## Onde a colher (ou o garfo) roda.
func _eixo() -> Vector3:
	return EstacaoChef.PRATO if cfg.has("ninho") else EstacaoChef.BOCA


func _lento() -> float:
	return float(cfg.get("lento", LENTO))


func _rapido() -> float:
	return float(cfg.get("rapido", RAPIDO))


func _raio() -> float:
	return 0.02 if cfg.has("ninho") else (float(cfg["raio"]) * 0.55 if cfg.has("raio") else 0.085)


func comecar() -> void:
	var util := "colher_pau"
	if cfg.has("ninho"):  # enrolar a massa no garfo, em cima do prato
		_panela = cena()
		_ninho = PratosMundo.peca(str(cfg["ninho"]))
		_ninho.position = _eixo() + Vector3(0, 0.014, 0)
		add_child(_ninho)
		add_child(movel.utensilio())
		_caldo = _ninho
		util = "garfo_massa"
	elif cfg.has("vaso"):  # panelinha de doce, cebola na frigideira
		_panela = PratosMundo.peca(str(cfg["vaso"]))
		_panela.position = _eixo()
		add_child(_panela)
		_caldo = Node3D.new()
		_caldo.position = _eixo() + Vector3(0, float(cfg["alto"]), 0)
		_liquido = PratosChef._disco(float(cfg["raio"]), Color(str(cfg["liquido"][0])), 0.25)
		if cfg.has("pedacos"):
			_liquido.visible = bool(cfg.get("junto", 0))  # batata boiando no ovo; a cebola doura no seco
		_caldo.add_child(_liquido)
		for k in 5 if cfg.has("pedacos") else 0:
			var v := PratosMundo.peca(str(cfg["pedacos"]))
			var a := k * TAU / 5.0
			v.position = Vector3(cos(a), 0, sin(a)) * float(cfg["raio"]) * 0.55
			v.rotation.y = a * 2.0
			_caldo.add_child(v)
		add_child(_caldo)
	else:
		_panela = EstacaoChef.panela(movel.preparo["receita"], movel.montagem)
		add_child(_panela)
		_caldo = _panela.get_node("Caldo")
	_colher = Node3D.new()
	_colher.add_child(Visuais.modelo("loja", util, "lanchonete", Vector3(0.05, 0.26, 0.15), {"cor": Color("#B98249")}))
	add_child(_colher)
	_anel = anel(_raio_anel(), 0.016, Mira.COR_BOM, 4)
	_anel.position = _eixo() + Vector3(0, _alto_anel(), 0)
	add_child(_anel)
	_fala = letreiro("", 40)
	_fala.position = _eixo() + Vector3(0, 0.22 if cfg.is_empty() else _alto_anel() + 0.03, 0.25 if cfg.is_empty() else _raio_anel() + 0.05)
	add_child(_fala)


func _raio_anel() -> float:
	return 0.145 if cfg.has("ninho") else (float(cfg["raio"]) + 0.03 if cfg.has("raio") else 0.205)


func _alto_anel() -> float:
	return 0.045 if cfg.has("ninho") else (float(cfg["alto"]) + 0.035 if cfg.has("alto") else 0.2)


func teclas(v: Vector2, delta: float) -> bool:
	_vel = clampf(_vel + v.x * delta * 6.0, -8.0, 8.0)
	_vel *= exp(-0.9 * delta)
	return true


func andar(delta: float) -> void:
	if terminou or delta <= 0.0:
		return
	var c := _eixo()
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
	_estado = "certo" if v >= _lento() and v <= _rapido() else ("devagar" if v < _lento() else "rapido")
	var mexendo := v > 0.4
	if mexendo:
		_tempo += delta
	if _estado == "certo":
		_bom += delta
		movel.preparo["mexido"] = float(movel.preparo.get("mexido", 0.0)) + delta / float(cfg.get("segundos", PratosChef.cfg("mexer_segundos", 6.0)))
	elif _estado == "rapido" and Engine.get_process_frames() % 8 == 0:
		Efeitos.rajada(self, to_global(c + Vector3(cos(_ang), 0, sin(_ang)) * 0.13 + Vector3(0, 0.16, 0)), PratosChef.cor_caldo(movel.preparo["receita"]), 5, 0.012, 0.6, 1.2, 0.4)
	var cor: Color = {"certo": Mira.COR_PERFEITO, "devagar": Mira.COR_BOM, "rapido": Mira.COR_LONGE}[_estado]
	pintar(_anel, cor)
	_fala.text = Dados.t("chef_mexer_" + _estado)
	_fala.modulate = cor.lightened(0.3)
	_caldo.rotation.y -= _vel * delta * 0.75
	_colher.position = c + Vector3(cos(_ang) * _raio(), 0.07 if cfg.is_empty() or not cfg.has("alto") else float(cfg["alto"]) - 0.01, sin(_ang) * _raio())
	_mostrar_andamento()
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


## O que muda na panela enquanto mexe: o brigadeiro escurece e desgruda, a cebola doura, o ninho cresce no garfo.
func _mostrar_andamento() -> void:
	var p := progresso()
	if _ninho != null:
		_ninho.scale = Vector3(lerpf(0.55, 1.0, p), lerpf(0.4, 1.0, p), lerpf(0.55, 1.0, p))
		_colher.position.y = _eixo().y + 0.03 + 0.03 * p
	elif cfg.has("liquido"):
		var cor := Color(str(cfg["liquido"][0])).lerp(Color(str(cfg["liquido"][1])), p)
		(_liquido.material_override as StandardMaterial3D).albedo_color = cor
		if cfg.has("pedacos"):
			for g in _caldo.find_children("*", "GeometryInstance3D", true, false):
				if g != _liquido:
					(g as GeometryInstance3D).material_overlay = _cobrir(Color(cor, p * 0.75))


var _capa: StandardMaterial3D


func _cobrir(cor: Color) -> StandardMaterial3D:
	if _capa == null:
		_capa = StandardMaterial3D.new()
		_capa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_capa.roughness = 0.3
	_capa.albedo_color = cor
	return _capa


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_roda(_eixo(), _raio_anel() * 0.8, TAU / ((_lento() + _rapido()) / 2.0))


func demo_tecla(_preso: bool) -> String:
	return "← →"
