class_name CmdCasa
extends RefCounted
## Mod Menu: a casa do personagem sem andar até lá nem juntar dinheiro.


static func comandos(loja: Loja) -> Array:
	var r := []
	for c: Array in [["porta", "icone_mapa", func(): porta(loja, Casa.atual())], ["entrar", "pino_missao_visita", func(): entrar(loja)],
			["convite", "pino_missao_visita", func(): convite(loja)], ["bilhete", "pino_missao_visita", func(): bilhete(loja)], ["caixas", "grupo_moveis", func(): caixas()], ["encher", "grupo_decoracao", func(): encher()],
			["horta", "flor", func(): Casa.estado()["horta"] = -9], ["zerar", "obra_desfazer", func(): zerar(loja)]]:
		r.append({"id": "casa_" + c[0], "cat": "mundo", "icone": c[1], "nome": "casa_lab_" + c[0], "acao": c[2], "fecha": true})
	r.append({"id": "casa_mudar", "cat": "mundo", "icone": "grupo_obra", "nome": "casa_lab_mudar", "opcoes": func():
		return Casa.dados()["ordem"].map(func(id): return [Casa.nome(str(id)), "grupo_obra", func(): dar(str(id))])})
	r.append({"id": "casa_ir", "cat": "mundo", "icone": "icone_mapa", "nome": "casa_lab_ir", "opcoes": func():
		return Casa.dados()["ordem"].map(func(id): return [Casa.nome(str(id)), "icone_mapa", func(): porta(loja, str(id))])})
	return r


static func porta(loja: Loja, id: String) -> void:
	var p := loja.casas.portas[id] as Node3D
	CmdMundo.levar(loja, p.to_global(Vector3(0, 0.2, 1.6)))
	loja.jogador.rotation.y = p.global_rotation.y


static func entrar(loja: Loja) -> void:
	porta(loja, Casa.atual())
	loja.casas.entrar(loja.jogador)


static func dar(id: String) -> void:
	if not Casa.tem(id):
		Casa.estado()["tem"].append(id)
	Casa.mudar(id)


static func convite(loja: Loja) -> void:
	Casa.estado().merge({"conheceu": false, "bilhete": true}, true)
	loja.casas.atualizar()


## O caso da chave da kitnet do começo: o bilhete na calçada, com o jogador na frente dele.
static func bilhete(loja: Loja) -> void:
	Jogo.dia = maxi(Jogo.dia, int(Casa.dados()["convite_dia"]))
	Jogo.tutorial_feito = true
	Casa.estado().merge({"conheceu": false, "bilhete": false}, true)
	Guia.estado().merge({"destino": "", "calados": []}, true)
	loja.casas.atualizar()
	CmdMundo.levar(loja, Vector3(0.8, 0.2, loja.retangulo_lote().end.y + 3.2))
	loja.jogador.rotation.y = 0.0


static func caixas() -> void:
	Casa.estado()["caixas"].append_array(["casa_poltrona", "casa_tapete_fofo", "planta_flor"])
	Casa.sino.mudou.emit()


## Um móvel de cada, onde couber.
static func encher() -> void:
	for g: String in Casa.dados()["loja"]:
		for id: String in Casa.dados()["loja"][g]:
			if Casa.estado()["moveis"].any(func(m): return m["id"] == id) or Casa.peca(id).is_empty():
				continue
			var l := PlantaCasa.lugar_livre(id, Vector2.ZERO)
			if not l.is_empty():
				l["id"] = id
				Casa.estado()["moveis"].append(l)
	Casa.sino.mudou.emit()


static func zerar(loja: Loja) -> void:
	if loja.casas.dentro():
		CmdMundo.levar(loja, loja.casas._de_onde.origin)
		loja.casas._saiu()
	loja.casas._soltar_interior()
	Jogo.extras.erase("casa")
	Casa.esquecer()
	Casa.sino.mudou.emit()
