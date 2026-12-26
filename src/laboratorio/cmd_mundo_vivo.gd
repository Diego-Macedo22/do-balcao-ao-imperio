class_name CmdMundoVivo
extends RefCounted
## Mod Menu: missões, desafios, figurinhas e o evento do dia, na hora e sem sorte.


static func comandos(loja: Loja) -> Array:
	var m := loja.mundo_vivo
	return [
		{"id": "mv_missao", "cat": "eventos", "icone": "lab_missao", "nome": "mv_lab_missao", "fecha": true, "opcoes": func(): return missoes(loja)},
		{"id": "mv_completar", "cat": "eventos", "icone": "certo", "nome": "mv_lab_completar", "acao": completar},
		{"id": "mv_evento", "cat": "eventos", "icone": "evento_relampago", "nome": "mv_lab_evento", "fecha": true, "opcoes": func(): return eventos(m)},
		{"id": "mv_marcador", "cat": "eventos", "icone": "missao_visita", "nome": "mv_lab_marcador", "fecha": true, "acao": func(): ir_ao_marcador(loja)},
		{"id": "mv_novas", "cat": "eventos", "icone": "conquista_freguesia", "nome": "mv_lab_novas", "acao": Missoes.trocar_ofertas},
		{"id": "mv_desafios", "cat": "eventos", "icone": "desafios", "nome": "mv_lab_desafios", "acao": cumprir_desafios},
		{"id": "mv_figurinha", "cat": "eventos", "icone": "lab_figurinha", "nome": "mv_lab_figurinha", "opcoes": func(): return figurinhas(func(id): Missoes.ganhar_figurinha(id))},
		{"id": "mv_ir_figurinha", "cat": "eventos", "icone": "icone_mapa", "nome": "mv_lab_ir_figurinha", "fecha": true, "se": loja.cidade != null,
			"opcoes": func(): return figurinhas(func(id): CmdMundo.levar(loja, Missoes.lugar(Missoes.pontos()["figurinhas"][id]) + Vector3(5, 0, 0)))},
	]


## Todas as que valem neste ramo, de qualquer nível, com a pessoa na calçada da loja.
static func missoes(loja: Loja) -> Array:
	var r := []
	for id: String in Missoes.dados()["missoes"]:
		if Missoes.vale_aqui(Missoes.def(id)["ramos"]) and Missoes.ativa(id).is_empty():
			r.append([Missoes.titulo(id), Missoes.icone(id), func(): iniciar(loja, id)])
	return r


static func iniciar(loja: Loja, id: String) -> void:
	if Missoes.ativas().size() >= int(Missoes.num("ativas_max")):
		Missoes.desistir(Missoes.ativas()[0]["id"])
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	loja.mundo_vivo.aceitar(id, Missoes.sortear_ponto("calcada", rng, Cidade.da_matriz().affine_inverse().origin, 12.0, 50.0, Missoes.lugares_ocupados()))


static func completar() -> void:
	var a := Missoes.seguida()
	if a.is_empty():
		Eventos.avisar(Dados.t("mv_lab_sem_missao"), "info")
	else:
		Missoes.concluir(a["id"])


static func eventos(m: MundoVivo) -> Array:
	return Missoes.dados()["eventos"].keys().map(func(id): return [Dados.t("mv_ev_" + str(id)), str(Missoes.dados()["eventos"][id]["icone"]), func():
		if Jogo.fase != "aberta" and Jogo.fase == "fechada":
			m.loja.abrir_loja()
		m.comecar_evento(id)])


static func ir_ao_marcador(loja: Loja) -> void:
	var p: Variant = loja.mundo_vivo.alvo()
	if p == null and loja.cidade != null and not Missoes.ofertas().is_empty():
		p = Missoes.lugar(Missoes.ofertas()[0]["p"])
	if p == null:
		Eventos.avisar(Dados.t("mv_lab_sem_missao"), "info")
	else:
		CmdMundo.levar(loja, (p as Vector3) + Vector3(1.6, 0, 1.6).rotated(Vector3.UP, randf()))


static func figurinhas(f: Callable) -> Array:
	return Missoes.figurinhas_que_faltam().map(func(id): return [Dados.t("mv_fig_" + str(id)), "figurinha", f.bind(id)])


static func cumprir_desafios() -> void:
	for x: Dictionary in Missoes.diarios() + [Missoes.semanal()]:
		if not bool(x["ok"]):
			x["ok"] = true
			x["n"] = x["m"]
			Missoes.pagar(Missoes._def_desafio(x)["premio"])
	Eventos.mundo_mudou.emit()
