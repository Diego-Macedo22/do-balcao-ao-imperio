extends Node
## Prints do "Bairro Lembra": conversa nas duas câmeras, caderninho, fim do dia, lousa e folhinha.
## godot --rendering-method gl_compatibility res://tests/prints_bairro.tscn -- <pasta_saida> [toque] [parte1|parte2|parte3]

var _saida := "user://prints"
var loja: Loja
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_saida = args[0]
	DirAccess.make_dir_recursive_absolute(_saida)
	_rng.seed = 7
	Jogo.caminho_save = "user://save_prints_bairro_%d.json" % OS.get_process_id()
	Jogo.controles_toque = 1 if "toque" in args else 0
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dia = 6
	Jogo.xp = Jogo.xp_do_nivel(3)
	Jogo.nivel = 3
	Jogo.dinheiro = 640.0
	Jogo.receitas_vistas = ["x_salada"]
	_historia()
	Jogo.vista = "cima"
	Jogo.evento_dia["mostrado"] = true
	loja = Loja.new()
	add_child(loja)
	await _esperar(0.6)
	if not "parte2" in args and not "parte3" in args:
		await _conversas()
	if not "parte1" in args and not "parte3" in args:
		await _turma()
		await _livro()
	if not "parte1" in args and not "parte2" in args:
		await _fim_do_dia()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _conversas() -> void:
	loja.abrir_loja()
	await _esperar(3.0)
	var c := await _cliente("bruno", "fiado")
	await _foto("1_chamou")
	loja.abrir_conversa(c)
	await _foto("2_conversa_cima")
	(loja._tela_aberta as TelaConversa).escolher(0)
	await _foto("3_resposta")
	loja.fechar_tela()
	loja.trocar_vista()
	c = await _cliente("fr_1", "apelido")
	loja.jogador.global_position = Vector3(c.global_position.x, 0.05, -0.9)
	loja.jogador.rotation.y = PI
	await _esperar(0.3)
	loja.abrir_conversa(c)
	await _foto("4_apelido_primeira")
	loja.fechar_tela()


func _livro() -> void:
	loja.abrir_caderninho("bruno")
	await _foto("5_caderninho")
	(loja._tela_aberta as TelaCaderninho).mostrar(TelaCaderninho.RUA)
	await _foto("6_rua")
	loja.fechar_tela()
	loja.abrir_receitas()
	await _foto("7_receitas")
	loja.fechar_tela()


func _fim_do_dia() -> void:
	_registro()
	Jogo.mudar_fase("balanco")
	Lousa.preparar(_rng, loja.receitas_possiveis())
	loja._abrir_balanco(2, 1)
	await _foto("8_fim")
	(loja._tela_aberta as TelaBalanco)._trocar_lado()
	await _foto("9_contas")
	(loja._tela_aberta as TelaBalanco)._on_proximo()
	await _foto("10_lousa")
	(loja._tela_aberta as TelaLousa).escolher(0)
	(loja._tela_aberta as TelaLousa)._on_abrir()
	await _esperar(3.2)
	await _foto("11_folhinha")


## Uma semana de vizinhança, do jeito que o jogo grava.
func _historia() -> void:
	for id in ["bia", "bruno", "gabi", "enzo"]:
		Jogo.fixos[id] = {"visitas": 3, "dia": 5, "antes": 3, "ultima_nota": 4.5}
	Bairro.pessoa("bia")["vinculo"] = 7.2
	Bairro.pessoa("bruno")["vinculo"] = 4.6
	Bairro.pessoa("bia")["pedido"] = {"receita": "x_salada", "sem": ["tomate"], "fritas": true, "bebida": ""}
	Bairro.pendurar("enzo", 22.0)
	Jogo.dia = 3
	Bairro.anotar("bruno", Dados.t("fato_fiado", {"valor": "13,00"}))
	Jogo.dia = 5
	Bairro.anotar("bruno", Dados.t("fato_pagou"))
	Jogo.dia = 6
	for par in [["fr_1", "", "cliente_normal_13"], ["fr_2", "Molho Extra", "cliente_normal_19"]]:
		Bairro.estado()["pessoas"][par[0]] = {"vinculo": 2.5, "palavra": 70, "deve": 0.0, "modelo": par[2], "nome": par[1],
			"rosto": par[1] == "", "tipo": "normal", "pistas": ["sem:picles", "chuva", "receita:x_salada"], "pedido": {}}
		Jogo.fixos[par[0]] = {"visitas": 2, "dia": 5, "ultima_nota": 4.5}
	Bairro.lembranca("bia_dragao")
	Bairro.lembranca("primeiro_apelido", {"nome": "Molho Extra"})
	Bairro.boato(Dados.t("boato_indicacao", {"nome": "Bruno"}), 0.1, 0.0, 3)
	Bairro.agendar(1, {"quem": "gabi", "tipo": "causo", "causo": "fiado"})
	Bairro.estado()["fama"] = {"rapida": 22.0, "caprichada": 58.0, "coracao": 41.0, "barata": 0.0}
	Bairro.estado()["titulo"] = "caprichada"


func _registro() -> void:
	Jogo.registro.merge({"vendas": 214.0, "gorjetas": 38.5, "compras": 52.0, "atendidos": 9, "perdidos": 1, "queimados": 1, "fiado": 13.0,
		"notas": [5.0, 5.0, 4.5, 3.5, 5.0, 4.8, 2.9, 5.0, 4.4], "clientes": []}, true)
	var i := 0
	for n in Jogo.registro["notas"]:
		i += 1
		Jogo.registro["clientes"].append({"nome": "Bruno" if i == 2 else "#%d" % i, "receita": "x_salada", "nota": n, "gorjeta": 2.5 if n > 4 else 0.0,
			"folga": 0.7, "etapas": {"espera": 4.6, "ponto": 2.5 if i == 7 else 5.0, "montagem": 3.0 if i == 4 else 5.0}})
	Jogo.reputacao = float(Jogo.registro["reputacao_inicio"]) + 0.3


func _cliente(id: String, causo: String) -> Cliente:
	for c in loja.clientes.duplicate():
		loja.fila_pedido.erase(c)
		loja.clientes.erase(c)
		c.queue_free()
	var f := ClientesFixos.por_id(id)
	var p := Pedido.new()
	p.receita = "x_salada"
	var novo := Cliente.new()
	novo.fixo = f
	novo.conversa = Bairro.montar_conversa(causo, id, _rng)
	loja.add_child(novo)
	novo.preparar(loja, 90 + _rng.randi() % 9, "normal", p, _rng)
	novo.global_position = Vector3(-1.0, 0.05, 1.2)
	loja.clientes.append(novo)
	loja.fila_pedido.append(novo)
	loja._atualizar_filas()
	await _esperar(1.5)
	return novo


func _foto(nome: String) -> void:
	await _esperar(0.7)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_saida, nome])


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _turma() -> void:
	loja.abrir_loja()
	loja._proximo_cliente = 999.0
	var t := loja.chegar_turma(3)
	loja.jogador.global_position.x = loja.ponto_pedido.x + 1.0
	await _esperar(9.0)
	await _foto("12_turma_balcao")
	Jogo.receitas_vistas = Jogo.receitas_disponiveis()
	loja.anotar_pedido(t.lider(), "jogador")
	for c in t.membros:
		c.recalcular_rota()
	loja.jogador.global_position = Vector3(1.2, 0.05, 3.6)
	loja.jogador.segurar({"tipo": "ferramenta", "id": "bandeja"})
	loja.jogador.esvaziar_mao()
	await _esperar(8.0)
	await _foto("13_turma_mesa")
	for c in t.membros:
		c.receber_lanche({"ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"]}, 1.0)
	await _esperar(1.0)
	await _foto("14_turma_brinde")
	Jogo.fase = "fechada"
