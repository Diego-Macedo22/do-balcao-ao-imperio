class_name Laboratorio
extends RefCounted
## Demo & Testes: uma partida à parte pra experimentar tudo, e o único lugar em que o Mod Menu existe.
##
## O isolamento não é um botão escondido, são três travas:
## 1. o save é outro arquivo (SAVE). `entrar` aponta Jogo.caminho_save pra ele e `sair` devolve pro da carreira;
## 2. todo comando passa por `executar`, que recusa se a partida não é de testes E não está gravando no arquivo de testes;
## 3. Jogo.salvar() se recusa a gravar uma partida de testes em cima da carreira, venha de onde vier.
##
## Comando novo: uma função `static func comandos(loja) -> Array` em src/laboratorio/cmd_*.gd, com a classe em `modulos()`.
## Cada comando: {id, cat, icone, nome (chave de texto), acao: Callable} ou, com sub-lista, `opcoes: Callable` que devolve
## [[texto, ícone, Callable]]. Se quer que a tela feche ao tocar: "fecha": true. "se": false esconde (ramo errado).

const SAVE := "user://laboratorio.json"
const CATEGORIAS := [["personagem", "ramo_roupas", "#E07A5F"], ["economia", "moeda", "#3E8A5E"], ["progressao", "estrela", "#D9A021"], ["construcao", "grupo_obra", "#8A5A34"],
	["negocios", "app_vendas", "#2F7FD6"], ["npcs", "conquista_freguesia", "#7B4BB7"], ["eventos", "alerta", "#C0392B"], ["minigames", "acao_mexer", "#0E9AA7"], ["mundo", "icone_mapa", "#4E8F3A"]]

static var save := SAVE  # os testes trocam
static var _voltar_pra := ""  # o caminho de save que estava valendo


## A partida de agora é a de testes, gravando no arquivo de testes?
static func ativo() -> bool:
	return Jogo.demo and _voltar_pra != "" and Jogo.caminho_save == save


static func entrar() -> void:
	if _voltar_pra == "":
		_voltar_pra = Jogo.caminho_save
	Jogo.caminho_save = save


static func sair() -> void:
	if _voltar_pra != "":
		Jogo.caminho_save = _voltar_pra
	_voltar_pra = ""


## Começa uma partida de testes no ramo. `rede`: com filiais, banco e nível máximo.
static func comecar(ramo: String, personagem := "mina", rede := false) -> void:
	entrar()
	var praia := bool(Negocio.de(ramo).dados.get("so_na_praia", false))
	Jogo.novo_jogo(personagem, false, Negocio.PADRAO if praia else ramo)
	Jogo.aplicar_demo(rede and ramo == Negocio.PADRAO)
	if not rede or ramo != Negocio.PADRAO:
		Jogo.xp = Jogo.xp_do_nivel((Dados.progressao.get("niveis", [0]) as Array).size())
		Jogo.nivel = Jogo.nivel_de_xp(Jogo.xp)
		Jogo.dinheiro = 50000.0
	if not praia and not (rede and ramo == Negocio.PADRAO):  # a placa da rua com o nome de exemplo do ramo
		Imperio.renomear(Imperio.MATRIZ, str((Identidade.padrao(ramo)["nomes"] as Array)[0]))
	Jogo.tutorial_feito = true
	if praia:  # o ponto de praia é sempre uma segunda casa: a matriz continua na rua
		var id := lote_livre(ramo)
		Imperio.montar_demo(id, str(Negocio.de(ramo).portes()[0]))
		Imperio.trocar(id)
	Jogo.salvar()


## O primeiro terreno livre que serve pro ramo: ponto de praia pro quiosque, lote pros outros.
static func lote_livre(ramo: String) -> String:
	var praia := bool(Negocio.de(ramo).dados.get("so_na_praia", false))
	for t: String in Imperio.terrenos():
		if Imperio.situacao(t) == "livre" and Imperio.eh_praia(t) == praia:
			return t
	return ""


static func tem_partida() -> bool:
	return FileAccess.file_exists(save)


## Volta pra última partida de testes.
static func continuar() -> bool:
	entrar()
	if Jogo.carregar() and Jogo.demo:
		return true
	sair()
	return false


## A demo antiga gravava em cima da carreira. Se o save da carreira é uma dessas, ele muda pro arquivo certo (nada se perde).
static func separar_demo_antiga() -> void:
	if not FileAccess.file_exists(Jogo.CARREIRA):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(Jogo.CARREIRA))
	if d is Dictionary and bool(d.get("demo", false)):
		var destino := save if not FileAccess.file_exists(save) else save.replace(".json", "_antigo.json")
		if DirAccess.rename_absolute(Jogo.CARREIRA, destino) != OK:
			push_warning("Laboratorio: a demo antiga continua no lugar da carreira")


# --- Comandos -------------------------------------------------------------------------------------

static func modulos() -> Array:
	return [CmdGerais, CmdLoja, CmdMinijogos, CmdOficina, CmdEncontro, CmdMundo, CmdMundoVivo, CmdVida, CmdBairro, CmdSocial, CmdCorreios, CmdCasa, CmdSeguranca, CmdEmbalagem, CmdRobotica]


static func comandos(loja: Loja) -> Array:
	var r := []
	if not ativo():
		return r
	for m in modulos():
		for c: Dictionary in m.comandos(loja):
			if bool(c.get("se", true)):
				r.append(c)
	return r


## O único caminho até um comando. Fora da partida de testes não acontece nada.
static func executar(loja: Loja, c: Dictionary) -> bool:
	if not ativo():
		push_warning("Mod Menu fora do Demo & Testes: comando recusado (%s)" % c.get("id", "?"))
		return false
	var f: Callable = c.get("acao", Callable())
	if not f.is_valid():
		return false
	f.call()
	if is_instance_valid(loja) and loja.is_inside_tree():
		Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
	return true


## Monta a loja de novo com o que mudou no Jogo (ramo, layout, personagem), com a tela de carregamento.
static func recarregar(loja: Loja) -> void:
	if not ativo() or not loja.is_inside_tree():
		return
	var pai := loja.get_parent()
	var arvore := loja.get_tree()
	loja.fechar_tela()
	loja.jogador.bloqueado = true
	var carga := Carregamento.abrir(arvore, Jogo.ramo, Dados.t("lab_titulo"))
	for k in 3:
		await arvore.process_frame
	loja.guardar_soltos()
	pai.remove_child(loja)
	loja.queue_free()
	await arvore.process_frame
	await carga.carregar_loja(pai)
	carga.fechar()


## Leva o jogador pra uma loja do ramo; se a empresa de testes ainda não tem uma, ela aparece pronta, com equipe.
static func ir_pro_ramo(loja: Loja, ramo: String) -> void:
	if not ativo():
		return
	if Jogo.ramo == ramo:
		Eventos.avisar(Dados.t("lab_ja_aqui"), "info")
		return
	var id := ""
	for u: String in Imperio.unidades():
		if Imperio.ramo_de(u) == ramo:
			id = u
	if id == "":
		id = lote_livre(ramo)
		if id == "":
			Eventos.avisar(Dados.t("lab_sem_terreno"), "ruim")
			return
		var portes := Negocio.de(ramo).portes()
		Imperio.montar_demo(id, str(portes[mini(1, portes.size() - 1)]))
	loja.fechar_tela()
	for c in loja.clientes.duplicate():
		if is_instance_valid(c):
			c.queue_free()
	loja.clientes.clear()
	loja.jogador.esvaziar_mao()
	loja.jogador.esvaziar_mao_caixas()
	Viagem.ir(loja, id, true)
