class_name MiniGrelha
extends MiniJogo
## Peixe e bife: dourar um lado, virar na hora certa com um puxão pra cima, dourar o outro e tirar pro prato.
## O fogo é da estação (EstacaoChef.preparo.fogo): sair da tela não para o cozimento.

var ing := "tilapia"
var _comida: Node3D
var _modelo := ""
var _anel: MeshInstance3D
var _de := Vector3.INF
var _fala: Label3D
var _voando := false
var _notas: Array = []


func _fogo() -> Dictionary:
	var f: Dictionary = movel.preparo.get("fogo", {})
	return f if not f.is_empty() else {"ing": ing, "lados": [0.0, 0.0], "baixo": 1, "notas": []}


func plano() -> float:
	return 0.83


func largura() -> float:
	return 0.5


func vista() -> Array:
	return [Vector3(-0.1, 1.5, 0.62), Vector3(-0.1, 0.82, 0.02), 40.0]


func titulo() -> String:
	return Dados.t("chef_grelha", {"ing": Dados.nome_ingrediente(ing).to_lower()})


func dica() -> String:
	if _segundo():
		return Dados.t("chef_grelha_dica2_teclas" if por_tecla else "chef_grelha_dica2")
	return Dados.t("chef_grelha_dica_teclas" if por_tecla else "chef_grelha_dica")


func _segundo() -> bool:
	return int(_fogo()["baixo"]) == 1


func _t() -> float:
	return float(_fogo()["lados"][_fogo()["baixo"]])


func progresso() -> float:
	return clampf(_t() / (movel.tempo_lado() + movel.margem_lado()), 0.0, 1.0)


func faixa_boa() -> Vector2:
	return Vector2(movel.tempo_lado() / (movel.tempo_lado() + movel.margem_lado()), 1.0)


func teclas(_v: Vector2, _delta: float) -> bool:
	return true


func comecar() -> void:
	if (movel.preparo.get("fogo", {}) as Dictionary).is_empty():
		movel.preparo["fogo"] = {"ing": ing, "lados": [0.0, 0.0], "baixo": 0, "notas": []}
		Visuais.tocar("carne_chapa", -6.0)
	_notas = _fogo()["notas"]
	add_child(EstacaoChef._no_fogao("frigideira_grande"))
	var prato := PratosChef.louca(movel.preparo["tipo"])
	prato.position = EstacaoChef.PRATO
	add_child(prato)
	_anel = anel(0.185, 0.012, Mira.COR_BOM, 3)
	_anel.position = EstacaoChef.BOCA + Vector3(0, 0.05, 0)
	add_child(_anel)
	_fala = letreiro("", 42)
	_fala.position = EstacaoChef.BOCA + Vector3(0, 0.08, -0.2)
	add_child(_fala)
	_por_comida()


func _por_comida() -> void:
	var f := _fogo()
	var m := EstacaoChef.modelo_do_tempo(float(f["lados"][1 - int(f["baixo"])]), movel.tempo_lado(), movel.margem_lado())
	if m == _modelo and _comida != null:
		return
	_modelo = m
	var pos := EstacaoChef.BOCA + Vector3(0, 0.013, 0)
	if _comida != null:
		_comida.queue_free()
	_comida = Node3D.new()
	_comida.position = pos
	_comida.add_child(PratosChef.modelo(ing, m))
	add_child(_comida)


func _estado() -> String:
	var t := _t()
	if t >= movel.tempo_lado() + movel.margem_lado():
		return "queimou"
	return "agora" if t >= movel.tempo_lado() else ("quase" if t >= movel.tempo_lado() * 0.8 else "espere")


func apertar() -> void:
	if por_tecla:
		_agir()
	else:
		_de = ponta


func soltar() -> void:
	if por_tecla or _de == Vector3.INF:
		return
	var puxao := _de - ponta
	_de = Vector3.INF
	if _segundo():
		if ponta.x > EstacaoChef.BOCA.x + 0.25 or puxao.z > 0.07 or -puxao.x > 0.12:
			_agir()
	elif puxao.z > 0.07:
		_agir()
	elif puxao.length() < 0.02:
		recado(Dados.t("chef_grelha_puxe"), EstacaoChef.BOCA + Vector3(0, 0.12, 0), Color("#FFF8EE"), 30)


func _agir() -> void:
	if _voando or terminou:
		return
	var e := _estado()
	var n: String = {"agora": "perfeito", "quase": "bom"}.get(e, "torto")
	_notas.append(n)
	recado(Dados.t({"agora": "chef_grelha_certo", "quase": "chef_grelha_cedo_pouco", "espere": "chef_grelha_cedo", "queimou": "chef_grelha_tarde"}[e]),
		EstacaoChef.BOCA + Vector3(0, 0.14, 0), cor_nota(n), 40)
	_voando = true
	var c := _comida
	if not _segundo():
		_fogo()["baixo"] = 1
		Visuais.tocar("virar_carne", -2.0)
		var tw := create_tween()
		tw.tween_property(c, "position:y", EstacaoChef.BOCA.y + 0.24, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(c, "rotation:x", -PI, 0.38)
		tw.tween_callback(func():
			for f in c.get_children():
				f.queue_free()
			var v := PratosChef.modelo(ing, EstacaoChef.modelo_do_tempo(float(_fogo()["lados"][0]), movel.tempo_lado(), movel.margem_lado()))
			v.rotation.x = PI
			c.add_child(v))
		tw.tween_property(c, "position:y", EstacaoChef.BOCA.y + 0.013, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func():
			c.rotation = Vector3.ZERO
			_modelo = ""
			_por_comida()
			_voando = false
			Efeitos.rajada(self, to_global(EstacaoChef.BOCA + Vector3(0, 0.03, 0)), Color("#F6E3A0"), 12, 0.008, 0.4, 0.6, 0.35)
			Visuais.tocar("carne_chapa", -8.0))
		return
	# tirou do fogo: o ponto fica decidido
	var ponto: String = movel.ponto_do_fogo()
	movel.preparo["pontos"] = [ponto]
	movel.preparo["montagem"].append(ing)
	movel.preparo["fogo"] = {"ing": ing, "lados": [0.0, 0.0], "baixo": 1, "notas": _notas}  # nada mais cozinha durante o voo
	Visuais.tocar("tira_no_ponto", -3.0)
	var l: Array = PratosChef.lugares(movel.preparo["receita"]).get(ing, [0, 0])
	var destino := EstacaoChef.PRATO + Vector3(l[0], PratosChef.FUNDO_PRATO, l[1])
	var de := c.position
	create_tween().tween_method(func(t: float): c.position = de.lerp(destino, t) + Vector3(0, sin(t * PI) * 0.15, 0), 0.0, 1.0, 0.4)
	movel.preparo["arranjo"][ing] = l
	var valor := 0.0
	for k in _notas:
		valor += NOTAS.find(k) / 2.0
	valor /= _notas.size()
	var final := "perfeito" if valor >= 0.99 else ("bom" if valor >= 0.5 else "torto")
	_anel.visible = false
	_fala.visible = false
	await fim(final, 0.8)


func andar(_delta: float) -> void:
	if terminou:
		movel.preparo["fogo"] = {}
		return
	if _voando:
		return
	_por_comida()
	var e := _estado()
	var cor: Color = {"espere": Color("#9FB4C7"), "quase": Mira.COR_BOM, "agora": Mira.COR_PERFEITO, "queimou": Mira.COR_LONGE}[e]
	pintar(_anel, cor)
	_fala.text = Dados.t(("chef_grelha_tire" if _segundo() else "chef_grelha_vire") if e == "agora" else "chef_grelha_" + e)
	_fala.modulate = cor.lightened(0.3)
	var pulo := 1.0 + (0.05 * absf(sin(Time.get_ticks_msec() / 130.0)) if e == "agora" else 0.0)
	_anel.scale = Vector3(pulo, 0.15, pulo)
	# puxando: a comida levanta junto da mão
	var ergue := clampf((_de.z - ponta.z) * 0.5, 0.0, 0.05) if _de != Vector3.INF else 0.0
	_comida.position.y = EstacaoChef.BOCA.y + 0.013 + ergue
	_comida.rotation.x = -ergue * 5.0


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	if _voando or _estado() != "agora":
		return []
	return demo_arrastar(EstacaoChef.BOCA, EstacaoChef.PRATO if _segundo() else EstacaoChef.BOCA + Vector3(0, 0, -0.14), 0.5)
