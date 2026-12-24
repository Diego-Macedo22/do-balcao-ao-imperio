class_name MiniPanela
extends MiniJogo
## Sopa, passo 1: escolher o que vai na panela. Os ingredientes ficam no tampo; arrasta (ou pega e solta) na panela.

const ORDEM := ["batata", "cenoura", "abobora", "frango_cozido", "macarrao"]
const RAIO_PANELA := 0.17

var _itens: Array = []  # [{ing, base, no, rotulo}]
var _na_mao := -1
var _panela: Node3D
var _alvo: MeshInstance3D
var _livre := Vector3.ZERO


func plano() -> float:
	return 0.93


func largura() -> float:
	return 1.16


func vista() -> Array:
	return [Vector3(-0.02, 1.86, 0.62), Vector3(-0.02, 0.84, 0.0), 46.0]


func titulo() -> String:
	return Dados.t("chef_panela")


func dica() -> String:
	return Dados.t("chef_panela_dica_teclas" if por_tecla else "chef_panela_dica")


func texto_confirmar() -> String:
	return Dados.t("chef_panela_ok")


func pode_confirmar() -> bool:
	return not terminou and movel.montagem.size() >= 2


func acima_do_dedo() -> float:
	return 60.0


func limites() -> Rect2:
	return Rect2(-0.5, -0.25, 1.05, 0.5)


func comecar() -> void:
	arrasta = true
	_desenhar_panela()
	_alvo = anel(0.19, 0.008, Mira.COR_PERFEITO, 4)
	_alvo.position = EstacaoChef.BOCA + Vector3(0, 0.205, 0)
	_alvo.visible = false
	add_child(_alvo)
	var lista := ORDEM.filter(func(i): return i in Jogo.ingredientes_em_uso())
	for k in lista.size():
		var base := Vector3(0.05 + 0.2 * (k % 3), 0.785, -0.13 + 0.23 * (k / 3))
		var no := Node3D.new()
		no.position = base
		add_child(no)
		var pote := Visuais.modelo("loja", "pote_ingrediente", Jogo.ramo, Vector3(0.111, 0.032, 0.111), {"cor": Color("#F4E6D0"), "forma": "cilindro"})
		pote.scale *= 1.25
		no.add_child(pote)
		for q in 2:
			var v := PratosChef.modelo(lista[k])
			v.position = Vector3(-0.012 + 0.024 * q, 0.014 + 0.014 * q, 0.0)
			v.rotation.y = 0.6 + q * 1.7
			no.add_child(v)
		var r := letreiro("", 30)
		r.position = base + Vector3(0, 0.05, 0.085)
		add_child(r)
		_itens.append({"ing": lista[k], "base": base, "no": no, "rotulo": r})
	_rotulos()


func _desenhar_panela() -> void:
	if _panela != null:
		_panela.queue_free()
	_panela = EstacaoChef.panela(movel.preparo["receita"], movel.montagem)
	add_child(_panela)


func _rotulos() -> void:
	for i in _itens:
		var n := int(Jogo.estoque_estacao.get(i["ing"], 0))
		var postos: int = movel.montagem.count(i["ing"])
		i["rotulo"].text = Dados.nome_ingrediente(i["ing"]) + (" ×%d" % n) + ("  ✓" if postos > 0 else "")
		i["rotulo"].modulate = Mira.COR_PERFEITO.lightened(0.3) if postos > 0 else (Color("#FFF8EE") if n > 0 else Color("#FF8A80"))


func _item_perto() -> int:
	var melhor := -1
	var d := 0.12
	for k in _itens.size():
		var q := Vector2(ponta.x - _itens[k]["base"].x, ponta.z - _itens[k]["base"].z).length()
		if q < d:
			d = q
			melhor = k
	return melhor


func apertar() -> void:
	var k := _item_perto()
	if k < 0:
		return
	if int(Jogo.estoque_estacao.get(_itens[k]["ing"], 0)) <= 0:
		recado(Dados.t("chef_acabou"), _itens[k]["base"] + Vector3(0, 0.1, 0), Mira.COR_LONGE.lightened(0.3), 30)
		Visuais.tocar("erro_pedido", -6.0)
		return
	_na_mao = k
	Visuais.tocar("pop_ui", -4.0)


func soltar() -> void:
	if _na_mao < 0:
		return
	var i: Dictionary = _itens[_na_mao]
	_na_mao = -1
	var d := Vector2(ponta.x - EstacaoChef.BOCA.x, ponta.z - EstacaoChef.BOCA.z).length()
	if d > RAIO_PANELA * 1.25 or not movel.por(i["ing"]):
		return
	i["no"].position = i["base"]
	_desenhar_panela()
	_rotulos()
	Visuais.tocar("ingrediente_agua", -3.0)
	Efeitos.rajada(self, to_global(EstacaoChef.BOCA + Vector3(0, 0.15, 0)), PratosChef.cor_caldo(movel.preparo["receita"]), 16, 0.014, 0.35, 0.6, 0.4)
	_panela.scale = Vector3(1.03, 0.94, 1.03)
	create_tween().tween_property(_panela, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func andar(delta: float) -> void:
	_alvo.visible = _na_mao >= 0
	if _alvo.visible:
		_alvo.scale = Vector3(1, 0.15, 1) * (1.0 + 0.03 * sin(Time.get_ticks_msec() / 150.0))
	var perto := _item_perto() if _na_mao < 0 else -1
	for k in _itens.size():
		var no: Node3D = _itens[k]["no"]
		var quer: Vector3 = ponta + Vector3(0, 0.02, 0) if k == _na_mao else _itens[k]["base"]
		no.position = no.position.lerp(quer, 1.0 - exp(-22.0 * delta))
		no.scale = no.scale.lerp(Vector3.ONE * (1.12 if k == perto or k == _na_mao else 1.0), 1.0 - exp(-14.0 * delta))


func confirmar() -> void:
	terminou = true
	Visuais.tocar("obra_confirma", -8.0)
	acabou.emit("")
