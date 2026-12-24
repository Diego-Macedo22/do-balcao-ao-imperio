class_name MiniAbafar
extends MiniMundo
## Tampa e vapor. O jiaozi leva um dedo d'água antes (segura e solta na marca); o jollof só abafa, pra pegar no fundo.
## Depois da tampa, quem conta a hora é o vapor: branco é cedo, dourado é agora, escuro passou.

const AGUA := Vector2(0.52, 0.74)

var _fase := "agua"
var _nivel := 0.0
var _t := 0.0
var _nota_agua := ""
var _espiou := 0
var _poca: MeshInstance3D
var _tampa: Node3D
var _anel: MeshInstance3D
var _vapor := 0.0
var _chia := 0.0
var _nos: Array = []


func centro() -> Vector3:
	return EstacaoChef.BOCA


func _tempo() -> float:
	return float(cfg["tempo"])


func _margem() -> float:
	return float(cfg["margem"])


func _alto() -> float:
	return float(cfg.get("alto", 0.02))


func plano() -> float:
	return centro().y + _alto() + 0.04


func largura() -> float:
	return 0.56


func vista() -> Array:
	var y := centro().y + _alto()
	return [Vector3(centro().x, y + 0.52, centro().z + 0.50), Vector3(centro().x, y, centro().z), 40.0]


func progresso() -> float:
	return _nivel if _fase == "agua" else clampf(_t / (_tempo() + _margem() * 2.0), 0.0, 1.0)


func faixa_boa() -> Vector2:
	if _fase == "agua":
		return AGUA
	var total := _tempo() + _margem() * 2.0
	return Vector2(_tempo() / total, (_tempo() + _margem()) / total)


func dica() -> String:
	return texto("_agua" if _fase == "agua" else ("_vapor_teclas" if por_tecla and Dados.textos.has("mini_abafar_vapor_teclas") else "_vapor"))


func teclas(_v: Vector2, _delta: float) -> bool:
	return true


func comecar() -> void:
	if cfg.get("panela", 0):
		add_child(EstacaoChef.panela(rid(), movel.montagem))
	else:
		add_child(EstacaoChef._no_fogao("frigideira_grande"))
	if cfg.has("n"):
		for k in int(cfg["n"]):
			var no := Node3D.new()
			no.add_child(PratosMundo.peca(str(cfg["modelo"]) + "_cru"))
			var a := k * TAU / int(cfg["n"]) + 0.5
			no.position = centro() + Vector3(cos(a) * 0.075, 0.013, sin(a) * 0.075)
			no.rotation.y = -a + PI / 2.0
			add_child(no)
			_nos.append(no)
	_poca = PratosChef._disco(0.128, Color("#BFE0EA"), 0.08)
	(_poca.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(_poca.material_override as StandardMaterial3D).albedo_color.a = 0.6
	_poca.position = centro() + Vector3(0, 0.014, 0)
	_poca.visible = false
	add_child(_poca)
	_tampa = Node3D.new()
	_tampa.add_child(PratosMundo.peca("loja:tampa_panela"))
	_tampa.scale = Vector3.ONE * float(cfg.get("e", 1.0))
	_tampa.visible = false
	add_child(_tampa)
	_anel = anel(float(cfg.get("raio", 0.16)), 0.007, Color("#FFF8EE"), 4)
	_anel.position = centro() + Vector3(0, _alto() + 0.012, 0)
	_anel.visible = false
	add_child(_anel)
	if not cfg.get("agua", 0):
		_tampar()


func apertar() -> void:
	if terminou:
		return
	if _fase == "agua":
		Visuais.tocar("ingrediente_agua", -4.0)
	elif _fase == "vapor" and _t > 0.4:
		_abrir()


func soltar() -> void:
	if _fase != "agua" or _nivel < 0.08:
		return
	_nota_agua = "perfeito" if _nivel >= AGUA.x and _nivel <= AGUA.y else ("bom" if _nivel >= AGUA.x - 0.16 and _nivel <= AGUA.y + 0.14 else "torto")
	recado(Dados.t("chef_nota_perfeito") if _nota_agua == "perfeito" else texto("_pouca" if _nivel < AGUA.x else "_muita"), centro() + Vector3(0, 0.14, 0), cor_nota(_nota_agua), 34)
	_tampar()


func _tampar() -> void:
	_fase = "tampa"
	_tampa.visible = true
	var pousa := centro() + Vector3(0, _alto(), 0)
	_tampa.position = pousa + Vector3(0.10, 0.22, 0.05)
	var tw := _tampa.create_tween()
	tw.tween_property(_tampa, "position", pousa, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		Visuais.tocar("tampa_panela", -6.0)
		_fase = "vapor"
		_t = 0.0
		_anel.visible = true)


func estado() -> String:
	return "passou" if _t > _tempo() + _margem() else ("ponto" if _t >= _tempo() else "cedo")


func _abrir() -> void:
	var e := estado()
	if e == "cedo":  # espiou: escapa vapor e o tempo volta um pouco
		_espiou += 1
		_t = maxf(_t - 0.8, 0.0)
		recado(texto("_cedo"), centro() + Vector3(0, _alto() + 0.13, 0), Color("#CFE3F2"), 34)
		Visuais.tocar("tampa_panela", -10.0)
		var tw := _tampa.create_tween()
		tw.tween_property(_tampa, "position:y", centro().y + _alto() + 0.05, 0.12)
		tw.tween_property(_tampa, "position:y", centro().y + _alto(), 0.16)
		return
	_fase = "aberto"
	_anel.visible = false
	_poca.visible = false
	if cfg.has("abre"):  # jollof: o arroz bebeu o caldo e encheu a panela
		var cheia := PratosMundo.montar(cfg["abre"], movel.como_lanche())
		cheia.position = centro()
		add_child(cheia)
	for no in _nos:
		no.get_child(0).queue_free()
		no.add_child(PratosMundo.peca(str(cfg["modelo"]) + ("_pronto" if e == "ponto" else "_queimado")))
	_tampa.create_tween().tween_property(_tampa, "position", centro() + Vector3(0.24, _alto() + 0.16, -0.10), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Efeitos.rajada(self, to_global(centro() + Vector3(0, _alto() + 0.05, 0)), Color("#FFFFFF", 0.7), 26, 0.022, 0.6, 0.9, 0.6)
	var n := "torto" if e == "passou" else ("bom" if _espiou > 0 else "perfeito")
	if _t > _tempo() + _margem() and _t <= _tempo() + _margem() * 1.5:
		n = "bom"
	Visuais.tocar("tira_no_ponto" if n != "torto" else "erro_pedido", -7.0)
	recado(texto("_" + e), centro() + Vector3(0, _alto() + 0.15, 0), cor_nota(n), 44)
	fim(n if _nota_agua == "" else media([n, n, _nota_agua]), 1.1)


func andar(delta: float) -> void:
	if terminou:
		return
	if _fase == "agua":
		if apertado:
			_nivel += delta * 0.55
			_poca.visible = true
			_poca.scale = Vector3.ONE * clampf(0.35 + _nivel, 0.35, 1.0)
			_poca.position.y = centro().y + 0.013 + 0.014 * _nivel
			if _nivel >= 1.0:
				_nivel = 1.0
				apertado = false
				soltar()
		return
	if _fase != "vapor":
		return
	_t += delta
	_vapor -= delta
	_chia -= delta
	if _chia <= 0.0:
		_chia = 0.9
		Visuais.tocar("wok_chia", -16.0)
	var e := estado()
	if _vapor <= 0.0:
		_vapor = 0.12 if e != "cedo" else 0.2
		var a := randf() * TAU
		var r := float(cfg.get("raio", 0.16)) * 0.9
		Efeitos.rajada(self, to_global(centro() + Vector3(cos(a) * r, _alto() + 0.02, sin(a) * r)),
			{"cedo": Color("#F4F8FA"), "ponto": Color("#FFD27A"), "passou": Color("#6B5A50")}[e], 3, 0.016, 0.3, 0.7, 0.5)
	# a tampa treme com a pressão
	_tampa.position.y = centro().y + _alto() + (0.0025 * absf(sin(_t * 26.0)) if e != "cedo" else 0.001 * absf(sin(_t * 14.0)))
	pintar(_anel, {"cedo": Color("#FFF8EE"), "ponto": Mira.COR_PERFEITO, "passou": Mira.COR_LONGE}[e])
	if _t > _tempo() + _margem() * 2.0:
		_abrir()


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_segurar(centro(), 1.0) if _fase == "agua" else (demo_toque(centro()) if _fase == "vapor" and estado() == "ponto" else [])


func demo_tecla(_preso: bool) -> String:
	return Dados.t("tecla_espaco")
