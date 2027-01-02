extends Node
## O começo da carreira pelos botões: personagem, negócio, fachada e preparo, em cada ramo; a loja abre com a cara escolhida, os
## primeiros passos andam, e tudo volta do save. Também a troca de fachada depois e o boneco com as cores.
## godot --headless --fixed-fps 60 --path . res://tests/teste_inicio.tscn [-- <ramo>|pecas]

var ok := 0
var falhas := 0


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func q(n := 1) -> void:
	for k in n:
		await get_tree().process_frame


func aperta(raiz: Node, nome: String) -> bool:
	var b := raiz.find_child(nome, true, false) as BaseButton
	checar(b != null, "botão " + nome)
	if b != null:
		b.pressed.emit()
	return b != null


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.caminho_save = "user://teste_inicio_%d.json" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args.has("pecas"):
		await _pecas()
	for r: String in Negocio.todos():
		if args.is_empty() or args.has(r):
			for p in (["montar", "pronta"] if Negocio.de(r).eh_varejo() else ["reformar", "pronta"]):
				await _carreira(r, p)
	if FileAccess.file_exists(Jogo.caminho_save):
		DirAccess.remove_absolute(Jogo.caminho_save)
	print("%d/%d checagens do começo passaram" % [ok, ok + falhas])
	get_tree().quit(1 if falhas > 0 else 0)


func _carreira(ramo: String, preparo: String) -> void:
	var t := TelaInicio.new()
	add_child(t)
	await q(3)
	var antes := Jogo.dia
	aperta(t, "Pessoa_masculino")
	await q(3)
	var c := t.find_child("NomeJogador", true, false) as LineEdit
	c.text = "Teo"
	c.text_changed.emit("Teo")
	aperta(t, "Sortear")
	await q(3)
	checar(t.aparencia.has("pele") and t.aparencia.has("avental"), "sorteio muda o personagem")
	aperta(t, "Avancar")
	await q(3)
	if ramo != "lanchonete":
		aperta(t, "Ramo_" + ramo)
		await q(3)
	checar(t.ramo == ramo, ramo + ": escolhido")
	aperta(t, "Avancar")
	await q(3)
	aperta(t, "SugerirNome")
	aperta(t, "ident_let_madeira")
	aperta(t, "ident_enf_baloes")
	await q(3)
	var nome: String = t.nomes[ramo]
	checar(nome != "" and t.idents[ramo]["letreiro"] == "madeira", ramo + ": fachada editada")
	aperta(t, "Avancar")
	await q(3)
	aperta(t, "Preparo_" + preparo)
	await q(3)
	checar(Jogo.dia == antes, "nada muda na partida antes do último botão")
	var foi := [false]
	t.comecar.connect(func(): foi[0] = true)
	aperta(t, "Avancar")
	checar(foi[0], ramo + ": começou")
	t.free()
	checar(Jogo.ramo == ramo and Jogo.personagem == "masculino" and Jogo.nome_jogador == "Teo" and Imperio.nome(Imperio.MATRIZ) == nome, ramo + ": a partida é a escolhida")
	Jogo.carregar()
	checar(Identidade.atual()["letreiro"] == "madeira" and Identidade.atual()["enfeite"] == "baloes" and Jogo.aparencia.has("pele"), ramo + ": identidade e aparência voltam do save")
	var l := Negocio.nova_loja()
	add_child(l)
	await q(4)
	if preparo == "reformar":
		checar(Jogo.dia == 0 and l.fachada == null, "Dia 0: ponto abandonado, sem letreiro")
	else:
		checar(l.fachada != null and (l.fachada.find_child("Nome", true, false) as Label3D).text.to_lower() == nome.to_lower(), ramo + ": o nome está na frente da loja")
		checar(l.camera_jogo.modo == CameraJogo.INCLINADA and l.camera_jogo.mandando(), ramo + ": vista inicial")
		checar(l.camera_jogo._corpo != null and l.camera_jogo._corpo.is_visible_in_tree(), ramo + ": avatar visível")
		l.camera_jogo.trocar(CameraJogo.PRIMEIRA)
		await q(36)
		checar(l.jogador.camera.current, ramo + ": primeira pessoa livre")
	if Negocio.de(ramo).eh_varejo():
		await _varejo(l as LojaVarejo, preparo)
	remove_child(l)
	l.free()


func _varejo(l: LojaVarejo, preparo: String) -> void:
	checar(l.tutorial is TutorialVarejo, "varejo tem os primeiros passos dele")
	if preparo == "pronta":
		checar(TutorialVarejo.expostas() > 20, "%s pronta: prateleira com mercadoria (%d)" % [Jogo.ramo, TutorialVarejo.expostas()])
		return
	checar(Mercadoria.expositores().is_empty() and Jogo.dinheiro > 3000.0, "montar: salão vazio e dinheiro na mão")
	checar(l.porta != null and l.caixa != null, "montar: porta e caixa já estão lá")
	var t := l.tutorial as TutorialVarejo
	checar(t.id_passo() == "v_ver", "o primeiro passo é conhecer a loja")
	for o in t._pontos():
		l.jogador.global_position = l.ponto_livre_perto(t._peca(o).global_position)
		await q(110)
	await q(70)
	checar(t.id_passo() == "v_moveis", "depois, escolher os móveis (%s)" % t.id_passo())
	l.tutorial.atalho("v_moveis")
	await q(3)
	checar(l.modo_obra != null, "o atalho abre a obra")
	if l.modo_obra != null:
		var ids := TelaComputador.pecas_do_grupo("varejo").filter(func(i): return str(Dados.peca(i).get("script", "")) == "expositor" and Jogo.nivel_aqui() >= int(Dados.progressao["moveis"].get(i, 1)))
		ids.sort_custom(func(a, b): return float(Dados.peca(a)["preco"]) < float(Dados.peca(b)["preco"]))
		var x := -2.6
		for k in 6:
			if Mercadoria.expositores().size() >= 4:
				break
			if l.modo_obra.comprar(str(ids[k % ids.size()])):
				await q(2)
				l.modo_obra.confirmar()
				await q(2)
			x += 2.0
		l.modo_obra.fechar()
	await q(4)
	checar(Mercadoria.expositores().size() >= 3, "comprar na obra põe o móvel na loja na hora, sem caixa (%d)" % Mercadoria.expositores().size())
	checar(Jogo.encomendas.is_empty(), "nenhuma caixa largada")
	t.arrumar_pra_mim("v_moveis")  # o que falta da lista, o mentor põe
	await q(80)
	checar(l.tutorial.id_passo() == "v_comprar", "segundo passo: a primeira leva (%s)" % l.tutorial.id_passo())
	l.tutorial.atalho("v_comprar")
	await q(4)
	checar(l._tela_aberta is TelaComputador, "o atalho abre os fornecedores")
	var s := Fornecedores.sugestao(4.0, Jogo.dinheiro * 0.7, 0.75)
	var foi := false
	for f: String in s:
		foi = Fornecedores.pedir(f, s[f]) or foi
	checar(foi and TutorialVarejo.do_setor("") > 10 and TutorialVarejo.expostas() == 0, "a primeira compra chega na hora no estoque (%d)" % TutorialVarejo.do_setor(""))
	l.fechar_tela()
	t.arrumar_pra_mim("v_comprar")
	await q(80)
	checar(t.id_passo() == "v_encher", "terceiro passo: encher a vitrine (%s)" % t.id_passo())
	l.estantes()[0].interagir(l.jogador)
	for m: Expositor in l.moveis_de_expor():
		if l.jogador.segura("reposicao"):
			m.interagir(l.jogador)
	await q(80)
	checar(TutorialVarejo.expostas() > 12 and l.jogador.mao_vazia(), "o jogador começa e o mentor termina (%d)" % TutorialVarejo.expostas())
	checar(l.tutorial.id_passo() == "v_abrir" and not TutorialVarejo.abrindo(), "quarto passo: abrir; o fornecedor volta ao prazo normal")


func _pecas() -> void:
	for pessoa: String in Aparencia.CORPOS:
		for k in 3:
			var ap := Aparencia.sortear()
			ap["corpo"] = k
			var b := Aparencia.boneco(pessoa, ap)
			var cab := b.find_child("head-mesh", true, false) as MeshInstance3D
			var pele := Color(str(ap["pele"]))
			var achou := false
			for s in cab.mesh.get_surface_count():
				var m := cab.get_surface_override_material(s) as StandardMaterial3D
				if m == null:
					continue
				var img := m.albedo_texture.get_image()
				for q0: Array in Aparencia.PARTES[Aparencia.corpo_id(pessoa, ap)]["head"]["pele"]:
					achou = achou or img.get_pixel(int(q0[0]) * 64 + 10, int(q0[1]) * 128 + 4).is_equal_approx(pele)
			checar(achou, "%s %d: a pele fica da cor escolhida" % [pessoa, k])
			b.free()
	for r: String in Negocio.todos():
		for k in 12:
			var f := Fachada.criar(Identidade.sortear(r), "Loja %d" % k, -4.6, 4.6, k % 2 == 0)
			var n := f.find_children("*", "GeometryInstance3D", true, false).size()
			checar(n > 4 and n <= 24, "%s: fachada com poucos desenhos (%d)" % [r, n])
			f.noite(1.0)
			f.free()
	await q()
