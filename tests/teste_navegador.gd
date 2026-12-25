extends Node
## Testes da Janelinha (navegador do computador): guia, notícias, rede do bairro, pesquisa e os botões da barra.
## godot --headless res://tests/teste_navegador.tscn   (com `-- <pasta>`, em janela, tira uma foto de cada página)

var _falhas := 0
var _total := 0
var _pasta := ""
var _pc: TelaComputador


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_pasta = args[0]
		get_tree().root.size = Vector2i(1600, 900)
	Jogo.caminho_save = "user://save_teste_navegador_%d.json" % OS.get_process_id()
	Dados.arquivo_opcoes = "user://opcoes_teste_navegador_%d.cfg" % OS.get_process_id()
	Dados.definir_idioma("pt", false)
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.novo_jogo("mina")
	var loja := Loja.new()
	add_child(loja)
	await _esperar(0.4)
	_vazio()
	for lingua in ["pt", "en", "es"]:
		Dados.definir_idioma(lingua, false)
		_mundo()
		_pc = TelaComputador.new()
		_pc.loja = loja
		_pc.aba_inicial = "navegador"
		loja.abrir_tela(_pc)
		await _esperar(0.3)
		await _navegar(lingua)
		loja.fechar_tela()
		get_tree().paused = false
		await _esperar(0.1)
	loja.queue_free()
	await _esperar(0.1)
	for c in [Jogo.caminho_save, Dados.arquivo_opcoes]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	print("%d checagens, %d falhas" % [_total, _falhas])
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(ok: bool, nome: String) -> void:
	_total += 1
	if not ok:
		_falhas += 1
	print("  %s %s" % ["ok  " if ok else "FALHOU", nome])


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


## Jogo novo: nada aconteceu, e os sites dizem isso.
func _vazio() -> void:
	print("Jogo novo")
	checar(AppNavegador.posts().is_empty(), "ninguém postou ainda")
	checar(AppNavegador.ranking().size() == 1 and AppNavegador.posicao_no_guia() == 1, "guia só com a sua casa")
	checar(AppNavegador.manchetes().size() == 1 and AppNavegador.previsao().is_empty(), "dia tranquilo e sem previsão")
	checar(AppNavegador.pesquisar("  ").is_empty(), "pesquisa vazia não acha nada")


## Um dia cheio: festival, Bigode em promoção, uma obra, um terreno e três clientes.
func _mundo() -> void:
	Jogo.dia = 9
	Jogo.nivel = 6
	Jogo.reputacao = 4.7
	Jogo.rival = {"aberto": 4, "vitorias": 0, "jogada": "promocao", "proxima": "fechado"}
	Jogo.evento_dia = {"tipo": "festival", "receita": "x_salada", "placar_rival": DiaEspecial.placar_rival(4.6, 8)}
	Jogo.rival["vitorias"] = 0
	Jogo.reputacao = 4.7
	Jogo.fixos = {"bia": {"visitas": 2, "ultima_nota": 4.8, "dia": 9}, "enzo": {"visitas": 3, "ultima_nota": 2.0, "dia": 8}}
	Jogo.registro["clientes"] = [{"nome": "#1", "receita": "x_salada", "nota": 4.9}, {"nome": "Bia", "receita": "x_burger", "nota": 4.8}, {"nome": "#3", "receita": "x_burger", "nota": 1.5}]
	var lotes := Imperio.terrenos().keys()
	Imperio.estado()["terrenos"] = {lotes[0]: {"obra": {"porte": "lanchonete", "pronto": 10}}, lotes[1]: {}}
	Imperio.estado()["fatos"] = [{"chave": "imperio_fato_inaugurou", "args": {"nome": "Teste"}, "tom": "bom"}]


func _navegar(lingua: String) -> void:
	print("Navegador em " + lingua)
	checar(AppNavegador.pagina() == "inicio" and _b("Voltar").disabled and _b("Avancar").disabled, "abre no início, sem pra onde voltar")
	await _foto("inicio", lingua)
	await _toque("Site_guia")
	checar(AppNavegador.pagina() == "guia" and _tem(Imperio.nome(Imperio.atual())) and _tem(Dados.t("rival_nome")), "guia mostra a sua casa e o Bigode")
	var l := AppNavegador.ranking()
	checar(l[0]["meu"] and is_equal_approx(l[1]["nota"], 3.9), "4,7 na frente do Bigode (%.2f)" % l[1]["nota"])
	Jogo.reputacao = 2.0
	await _toque("Recarregar")
	checar(AppNavegador.posicao_no_guia() == 2 and _tem(Dados.t("nav_critica_ruim")), "recarregar: reputação 2,0 cai pro 2º lugar e a crítica muda")
	Jogo.reputacao = 4.7
	await _toque("Recarregar")
	await _foto("guia", lingua)
	await _toque("Voltar")
	checar(AppNavegador.pagina() == "inicio" and not _b("Avancar").disabled, "voltar")
	await _toque("Avancar")
	checar(AppNavegador.pagina() == "guia", "avançar")
	await _escrever("Endereco", AppNavegador.endereco("noticias"))
	checar(AppNavegador.pagina() == "noticias" and _b("Avancar").disabled, "endereço escrito na barra abre o site")
	checar(_tem(Dados.t("nav_man_festival", {"receita": Dados.nome_receita("x_salada")})) and _tem(Dados.t("nav_man_rival_promocao", {"nome": Dados.t("rival_nome")})), "manchetes do festival e da promoção do Bigode")
	checar(AppNavegador.manchetes().size() == 6 and AppNavegador.previsao().size() == 2, "placar, obra, terreno e notícia da rede; amanhã: Bigode fechado e inauguração (%d, %d)" % [AppNavegador.manchetes().size(), AppNavegador.previsao().size()])
	await _foto("noticias", lingua)
	await _escrever("Endereco", Dados.t("nav_site_rede"))
	var posts := AppNavegador.posts()
	checar(AppNavegador.pagina() == "rede" and posts.size() == 4, "rede: três de hoje e o Enzo, que veio ontem (%d)" % posts.size())
	checar(posts[0]["nota"] == 1.5 and posts[3]["quando"] == Dados.t("nav_ontem") and _tem(Dados.t("nav_cliente", {"n": "3"})), "o mais novo primeiro, o fixo de ontem no fim")
	await _foto("rede", lingua)
	Jogo.registro["clientes"] = []
	Jogo.fixos = {}
	await _toque("Recarregar")
	checar(_tem(Dados.t("nav_rede_vazia")), "sem cliente: avisa que ninguém postou")
	await _toque("Inicio")
	var nome := Dados.nome_ingrediente("tomate")
	await _escrever("Busca", nome.to_upper())
	checar(AppNavegador.pagina().begins_with("busca:") and str(AppNavegador.pesquisar(nome)[0]["id"]) == "tomate", "pesquisa acha %s" % nome)
	await _foto("busca", lingua)
	await _toque("Achado0")
	checar(_pc._aba in ["estoque", "melhorias"], "e abre o app do ingrediente (%s)" % _pc._aba)
	_pc._mostrar_aba("navegador")
	await _esperar(0.05)
	await _escrever("Endereco", Dados.nome_receita("x_salada"))
	await _toque("Achado0")
	checar(_pc._aba == "cardapio", "receita abre o cardápio")
	var fora: Array = AppNavegador.pesquisar("a", _pc.loja).filter(func(a): return a["tipo"] == "receita" and a["aba"] == "melhorias")
	checar(not fora.is_empty(), "receita que falta liberar aponta pras Melhorias")
	AppNavegador.abrir_achado(_pc, fora[0])
	checar(_pc._aba == "melhorias", "e abre as Melhorias")
	var lote: String = Imperio.terrenos().keys()[3]
	_pc._mostrar_aba("navegador")
	await _esperar(0.05)
	await _escrever("Endereco", Imperio.nome_terreno(lote))
	await _toque("Achado0")
	checar(_pc._aba == "imoveis" and AppImoveis.escolhido == lote, "terreno abre a ficha do lote certo")
	_pc._mostrar_aba("navegador")
	await _esperar(0.05)
	await _escrever("Endereco", "xyzw")
	checar(_tem(Dados.t("nav_achou_nada", {"o": "xyzw"})), "nada encontrado: diz o que procurou")
	AppNavegador.ir(_pc, "guia")
	await _esperar(0.05)
	await _toque("Administrar_" + Imperio.atual())
	checar(_pc._aba == "rede", "administrar abre a rede")


func _b(nome: String) -> Button:
	for n in _pc._area.find_children(nome, "Button", true, false):
		var p: Node = n
		while p != null and p != _pc._area and not p.is_queued_for_deletion():
			p = p.get_parent()
		if p == _pc._area:
			return n
	return null


func _toque(nome: String) -> void:
	var b := _b(nome)
	if b == null or b.disabled:
		checar(false, "botão %s existe e está ligado" % nome)
		return
	b.pressed.emit()
	await _esperar(0.05)
	_conferir_textos()


func _escrever(campo: String, texto: String) -> void:
	var e := _pc._area.find_child(campo, true, false) as LineEdit
	e.text = texto
	e.text_submitted.emit(texto)
	await _esperar(0.05)
	_conferir_textos()


func _tem(texto: String) -> bool:
	return _pc._area.find_children("*", "Label", true, false).any(func(l): return str(l.text).contains(texto))


## Chave sem texto ou marcador que sobrou.
func _conferir_textos() -> void:
	var ruins: Array = []
	for n in _pc._area.find_children("*", "", true, false):
		if n is Label or n is Button or n is LineEdit:
			var t := str(n.text)
			if t.contains("{") or t.contains("\\") or t.begins_with("nav_") or t.contains("rival_jogada"):
				ruins.append(t)
	if not ruins.is_empty():
		checar(false, "textos quebrados em %s: %s" % [AppNavegador.pagina(), ruins])


func _foto(nome: String, lingua: String) -> void:
	if _pasta == "":
		return
	await _esperar(1.0)
	DirAccess.make_dir_recursive_absolute(_pasta)
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_pasta, nome, lingua])
