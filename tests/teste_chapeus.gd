extends "res://tests/caso.gd"
## Chapéu de cozinheiro só em quem cozinha: em cada loja que não é de comida, o mentor (e a foto dele), a equipe inteira, a estátua,
## o jogador novo, a loja montada e os ícones de ajuda saem sem ele; no salão ninguém usa nem boné. Na lanchonete o cozinheiro continua com o dele.
## godot --headless res://tests/teste_chapeus.tscn [-- _nome_da_prova ...]

const DO_MODELO := ["chapeu_base", "chapeu_topo"]

var _malhas_do_chef := {}


func provas() -> Array:
	return [_id_que_nao_existe, _mentores, _equipes, _salao_sem_bone, _estatua, _jogador, _gente_da_rua, _lojas_montadas, _icones, _quem_cozinha]


func _fora_da_cozinha() -> Array:
	return Negocio.todos(true).filter(func(r): return Negocio.de(r).eh_varejo())


## Os chapéus de cozinheiro à mostra em `raiz`: o que vem no corpo dele, o do vestiário e o feito em código.
func _de_chef(raiz: Node) -> Array:
	if _malhas_do_chef.is_empty():
		var c := RetratoChef.chapeu("chef")
		for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
			_malhas_do_chef[mi.mesh] = true
		c.free()
	var r := []
	for no: Node in raiz.find_children("*", "Node3D", true, false):
		var eh: bool = str(no.name) in DO_MODELO or (no is MeshInstance3D and _malhas_do_chef.has((no as MeshInstance3D).mesh))
		if str(no.name) == "ChapeuEscolhido" and not no.has_meta("escala") and not no.has_meta("modelo"):
			eh = true  # nem peça do guarda-roupa nem modelo pronto: é o de reserva, que era o da Ivete
		if eh and _a_mostra(no, raiz):
			r.append(str(raiz.get_path_to(no)) if raiz.is_inside_tree() else str(no.name))
	return r


func _a_mostra(no: Node, raiz: Node) -> bool:
	while no != null and no != raiz:
		if no is Node3D and not (no as Node3D).visible:
			return false
		no = no.get_parent()
	return true


func _pessoa(funcao: String, sexo: String) -> Dictionary:
	return {"id": "t_%s_%s" % [funcao, sexo], "nome": "Teste", "funcao": funcao, "sexo": sexo}


func _id_que_nao_existe() -> void:
	for id in ["", "sem", "nao_existe"]:
		checar(RetratoChef.chapeu(id) == null, "\"%s\" é cabeça descoberta" % id)
		for corpo_id in ["mina", "masculino"]:
			var c := Aparencia.boneco(corpo_id, {})
			Acessorios.por_chapeu(c, "chef")
			checar(not _de_chef(c).is_empty(), "%s: com \"chef\" tem chapéu de chef" % corpo_id)
			Acessorios.por_chapeu(c, id)
			checar(_de_chef(c).is_empty() and c.find_child("ChapeuEscolhido", true, false) == null, "%s: \"%s\" tira" % [corpo_id, id])
			c.free()
	for id: String in GuardaRoupa.do_lugar("chapeu"):
		var c := RetratoChef.chapeu(id)
		checar(c != null and not c.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s continua existindo" % id)
		c.free()


func _mentores() -> void:
	for ramo: String in _fora_da_cozinha():
		checar(not MentorLoja.dados(ramo).is_empty(), ramo + ": tem mentor")
		var id := str(MentorLoja.dados(ramo).get("chapeu", ""))
		for c: Node3D in [MentorLoja.corpo(ramo), MentorLoja.da_foto(ramo), Vitrine.modelo_peca("mentor:" + ramo)]:
			var posto := c.find_child("ChapeuEscolhido", true, false)
			checar(_de_chef(c).is_empty() and id != "chef", "%s: mentor sem chapéu de chef %s" % [ramo, _de_chef(c)])
			checar((posto != null) == not GuardaRoupa.peca(id).is_empty(), "%s: usa o que o dado pede (%s)" % [ramo, id])
			c.free()


func _equipes() -> void:
	for ramo: String in _fora_da_cozinha():
		Jogo.novo_jogo("mina", false, ramo)
		for funcao: String in Negocio.de(ramo).cargos():
			for sexo in ["f", "m"]:
				var c := Funcionario.montar_corpo(_pessoa(funcao, sexo))
				checar(c.name != "Placeholder" and _de_chef(c).is_empty() and not "cozinheiro" in Jogo.modelo_funcionario(funcao, sexo),
					"%s: %s (%s) sem chapéu de chef" % [ramo, funcao, sexo])
				c.free()


## O boné é costurado no avental (Avental.costurar): quem está sem ele tem o avental todo abaixo do queixo.
func _topo_do_avental(c: Node3D) -> float:
	var av := c.find_child("Avental", true, false) as MeshInstance3D
	return av.mesh.get_aabb().end.y if av != null else 0.0


func _salao_sem_bone() -> void:
	for ramo in ["salao", "roupas"]:
		Jogo.novo_jogo("mina", false, ramo)
		for funcao: String in Negocio.de(ramo).cargos():
			for sexo in ["f", "m"]:
				var c := Funcionario.montar_corpo(_pessoa(funcao, sexo))
				var bone := c.find_child("bone", true, false) as Node3D
				var sem := (bone == null or not bone.visible) and _topo_do_avental(c) < 0.8
				if ramo == "salao":
					checar(sem, "salão: %s (%s) de cabelo à mostra" % [funcao, sexo])
				elif funcao != "gerente":
					checar(not sem, "roupas: %s (%s) continua de boné" % [funcao, sexo])
				c.free()


func _estatua() -> void:
	for ramo: String in _fora_da_cozinha() + ["lanchonete"]:
		for personagem in ["mina", "masculino"]:
			Jogo.novo_jogo(personagem, false, ramo)
			var c := DecoracaoImperio.desenho("estatua_ouro")
			checar(_de_chef(c).is_empty() == (ramo != "lanchonete"), "%s: estátua (%s) %s chapéu" % [ramo, personagem, "com" if ramo == "lanchonete" else "sem"])
			c.free()


func _jogador() -> void:
	for ramo: String in _fora_da_cozinha():
		for personagem in ["mina", "masculino"]:
			Jogo.novo_jogo(personagem, false, ramo)
			var retrato := RetratoChef.criar()
			add_child(retrato)
			checar(Jogo.chapeu == "" and _de_chef(retrato).is_empty(), "%s: %s começa sem chapéu" % [ramo, personagem])
			retrato.mostrar("sem")
			checar(_de_chef(retrato).is_empty(), "%s: nem com um id estranho" % ramo)
			retrato.mostrar("chef")
			checar(not _de_chef(retrato).is_empty(), "%s: quem escolhe o de chef usa" % ramo)
			retrato.free()


func _gente_da_rua() -> void:
	var n := 0
	for arq in DirAccess.get_files_at("res://assets/personagens"):
		if arq.get_extension() != "glb" or arq.begins_with("funcionario_cozinheiro") or arq.begins_with("praia_cozinheiro"):
			continue
		var c := Visuais.modelo("personagem", arq.get_basename(), "", Vector3(0.6, 1.6, 0.6))
		n += 1
		if not _de_chef(c).is_empty():
			checar(false, arq + " tem chapéu de chef")
		c.free()
	checar(n > 50, "%d bonecos da rua, clientes e equipe sem chapéu de chef" % n)


## A loja de verdade, com um de cada cargo, o mentor e o jogador: procura na cena inteira.
func _lojas_montadas() -> void:
	for ramo: String in _fora_da_cozinha():
		Jogo.novo_jogo("mina", false, ramo)
		Jogo.dia = maxi(Jogo.dia, 1)
		for funcao: String in Negocio.de(ramo).cargos():
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(funcao)
			Jogo.funcionarios.append(Jogo.gerar_candidato(rng, funcao))
		Jogo.tutorial_feito = true
		var loja := Negocio.nova_loja()
		add_child(loja)
		await esperar(0.3)
		var mentor := MentorLoja.new()
		mentor.loja = loja
		mentor.ramo = ramo
		loja.add_child(mentor)
		loja.camera_jogo.trocar("cima")
		await esperar(0.2)
		checar(loja.funcionarios_nos.size() == Negocio.de(ramo).cargos().size(), "%s: a equipe toda na loja (%d)" % [ramo, loja.funcionarios_nos.size()])
		checar(_de_chef(loja).is_empty(), "%s: a loja inteira sem chapéu de chef %s" % [ramo, _de_chef(loja)])
		loja.abrir_ajuda(true)
		await esperar(0.1)
		var chef := Visuais.icone("chapeu_chef")
		checar(loja._tela_aberta is TelaAjuda and loja._tela_aberta.find_child("Assunto_estacoes", true, false) == null, ramo + ": Como jogar sem as estações de cozinha")
		checar(_com_icone(loja, chef).is_empty(), "%s: nenhum ícone de chapéu de chef na tela %s" % [ramo, _com_icone(loja, chef)])
		(loja._tela_aberta as TelaAjuda)._on_fechar()
		loja.queue_free()
		await esperar(0.1)


func _com_icone(raiz: Node, icone: Texture2D) -> Array:
	return raiz.find_children("*", "Control", true, false).filter(func(c): return (c is Button and c.icon == icone) or (c is TextureRect and c.texture == icone)) \
		.map(func(c): return str(raiz.get_path_to(c)))


func _icones() -> void:
	for d: Array in Dicas.LISTA:
		if d[1] == "chapeu_chef":
			checar(d[0] in Dicas.SO_COZINHA, "dica %s só aparece em quem cozinha" % d[0])
	for c: Array in Laboratorio.CATEGORIAS:
		checar(c[1] != "chapeu_chef" and Visuais.icone(c[1]) != null, "laboratório: %s" % c[0])


func _quem_cozinha() -> void:
	for sexo in ["f", "m"]:
		Jogo.novo_jogo("mina", false, "lanchonete")
		var c := Funcionario.montar_corpo(_pessoa("cozinheiro", sexo))
		checar(not _de_chef(c).is_empty(), "lanchonete: cozinheiro (%s) de chapéu de chef" % sexo)
		c.free()
		c = Funcionario.montar_corpo(_pessoa("atendente", sexo))
		checar(_de_chef(c).is_empty() and _topo_do_avental(c) > 1.1, "lanchonete: atendente (%s) de boné" % sexo)
		c.free()
		checar(Negocio.de("quiosque").modelo_da_equipe("cozinheiro", sexo) == "praia_cozinheiro_" + sexo, "quiosque: cozinheiro (%s) com o uniforme da praia" % sexo)
	var loja := await nova_loja()
	loja.abrir_ajuda(true)
	await esperar(0.1)
	checar(loja._tela_aberta.find_child("Assunto_estacoes", true, false) != null, "lanchonete: Como jogar continua com as estações")
	(loja._tela_aberta as TelaAjuda)._on_fechar()
