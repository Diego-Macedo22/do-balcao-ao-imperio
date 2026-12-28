class_name Caminho
extends RefCounted
## O que fazer depois dos primeiros passos: metas de crescimento do ramo, uma de cada vez, com prêmio em dinheiro. A lista fica em
## data/primeiros_passos.json ("caminho"); o andamento, em Jogo.extra("caminho") por ramo: {i, base}. O cartão da HUD mostra
## a meta de agora quando não há missão nem evento (cartao_mundo.gd).


static func _estado() -> Dictionary:
	var e := Jogo.extra("caminho")
	return e.get(Jogo.ramo, {})


static func metas() -> Array:
	return TutorialVarejo.plano().get("caminho", [])


static func comecar() -> void:
	if not metas().is_empty() and _estado().is_empty():
		Jogo.extra("caminho")[Jogo.ramo] = {"i": 0, "base": _contado(metas()[0])}


## A meta de agora ({} = ainda não começou, ou já terminou todas).
static func atual() -> Dictionary:
	var e := _estado()
	return metas()[int(e["i"])] if not e.is_empty() and int(e["i"]) < metas().size() else {}


static func proximas(n: int) -> Array:
	return metas().slice(int(_estado().get("i", 0)), int(_estado().get("i", 0)) + n)


static func _contado(m: Dictionary) -> int:
	return int(Jogo.contadores.get(str(m.get("contador", "")), 0))


## [tem, precisa]
static func andamento(m: Dictionary) -> Array:
	if m.has("contador"):
		return [_contado(m) - int(_estado().get("base", 0)), int(m["n"])]
	if m.has("nivel"):
		return [Jogo.nivel, int(m["nivel"])]
	if m.has("setor"):
		return [int(Mercadoria.setor_aberto(str(m["setor"]))), 1]
	if m.has("equipe"):
		return [Jogo.funcionarios.size(), int(m["equipe"])]
	if m.has("peca"):
		return [mini(TutorialVarejo.quantos(m["peca"]), 1), 1]
	return [1, 1]


static func texto(m: Dictionary) -> String:
	var a := {"n": int(m.get("n", m.get("nivel", 1)))}
	if m.has("setor"):
		a["setor"] = Dados.t("setor_" + str(m["setor"]))
	if m.has("peca"):
		a["peca"] = Dados.t("peca_" + str(m["peca"][0]))
	var k := "caminho_%s_%s" % [Jogo.ramo, m["id"]]
	return Dados.t(k if Dados.textos.has(k) else "caminho_" + str(m["id"]).get_slice("_", 0), a)


## Chegou? Paga e passa pra próxima. Chamado de tempos em tempos pela loja.
static func conferir(loja: Loja) -> bool:
	var m := atual()
	if m.is_empty():
		return false
	var a := andamento(m)
	if int(a[0]) < int(a[1]):
		return false
	var e: Dictionary = Jogo.extra("caminho")[Jogo.ramo]
	e["i"] = int(e["i"]) + 1
	e["base"] = _contado(atual())
	Jogo.receber(float(m["premio"]), "premios")
	Eventos.avisar(Dados.t("caminho_feito", {"meta": texto(m), "v": Dados.reais(float(m["premio"]))}), "bom")
	Visuais.tocar("encaixe_bom", -4.0)
	if loja != null and not Acesso.calma:
		Efeitos.confete_tela(loja.hud)
	return true
