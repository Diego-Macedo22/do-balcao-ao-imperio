extends Node
## A pizza inteira na mão, com eventos de mouse de verdade: abrir a massa, molho, queijo, coberturas, pá, forno, corte e suporte.
## godot --headless --fixed-fps 60 res://tests/teste_pizza.tscn

var ok := 0
var total := 0


func checar(c: bool, nome: String) -> void:
	total += 1
	if c:
		ok += 1
	else:
		print("  FALHOU  ", nome)


func q(n := 1) -> void:
	for k in n:
		await get_tree().process_frame


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	Jogo.caminho_save = "user://teste_pizza_%d.json" % OS.get_process_id()
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Jogo.controles_toque = 0
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	var l := Negocio.nova_loja()
	add_child(l)
	await q(20)
	var bp: BancadaPizza = l.bancada_pizza
	var forno: FornoPizza = l.forno_pizza
	bp.descartar()
	for ing in TelaPizza.ingredientes_da_tela():
		Jogo.estoque_estacao[ing] = 9
	var robo := RoboPizza.new()
	add_child(robo)
	l.abrir_pizza(bp)
	robo.tela = l._tela_aberta
	await q(40)
	for ing in ["massa", "molho_tomate", "queijo", "calabresa", "azeitona"]:
		checar(await robo.por(ing), "%s entra com o mouse (%s)" % [ing, robo.falhou])
		robo.falhou = ""
	checar(bp.pizza.get("mira", []).size() == 3 and not (bp.pizza["mira"] as Array).has("torto"), "massa, molho e queijo dão nota %s" % [bp.pizza.get("mira")])
	var o: Array = bp.pizza.get("oval", [9, 9])
	checar(absf(float(o[0]) - 1.0) <= 0.05 and absf(float(o[1]) - 1.0) <= 0.05, "a forma da massa fica guardada %s" % [o])
	(l._tela_aberta as TelaPizza)._on_forno()
	await q(30)
	checar(l.jogador.segura("pizza") and not bp.na_mao, "crua na pá, e a bancada volta pro cozinheiro")
	checar(FornoPizza.LUGARES[0].distance_to(FornoPizza.LUGARES[1]) > 0.32 * PizzaVisual.ESCALA, "duas pizzas cabem no forno sem se cruzar")
	forno.interagir(l.jogador)
	await q(60)
	forno.pizzas[0]["t"] = forno.tempo() + 0.5
	await q(3)
	forno.interagir(l.jogador)
	bp.interagir(l.jogador)
	await q(20)
	checar(bp.assada() and bp._vapor != null and bp._vapor.emitting, "assada na tábua, soltando vapor")
	l.abrir_pizza(bp)
	robo.tela = l._tela_aberta
	await q(40)
	bp.por_oregano()
	await robo.cortar(8)
	checar(robo.falhou == "" and CortePizza.contar(bp.pizza["cortes"]) == 8, "8 pedaços no dedo (%d %s)" % [CortePizza.contar(bp.pizza.get("cortes", [])), robo.falhou])
	robo.falhou = ""
	await robo.servir()
	var na_mao: Dictionary = l.jogador.segurando
	checar(robo.falhou == "" and na_mao.get("prato", "") == "pizza", "a pizza passa da tábua pro suporte e vai pra mão (%s)" % robo.falhou)
	checar((na_mao.get("mira", []) as Array).size() == 4 and na_mao["mira"][-1] != "torto", "levar pro suporte também dá nota %s" % [na_mao.get("mira")])
	checar(na_mao.has("oval"), "a forma da massa vai junto pra mesa")
	# na mesa: tamanho de pizza de verdade, em cima do suporte
	var prato := PratoNaMesa.new()
	add_child(prato)
	prato.preparar(l, na_mao, null)
	await q(30)
	var caixa := Vitrine.caixa_de(prato._comida)
	checar(caixa.size.x > 0.27 and prato._comida.position.y > 0.07, "na mesa ela tem %d cm, em cima do suporte" % int(caixa.size.x * 100))
	prato.comer(0.5)
	checar(int(na_mao.get("comidos", 0)) == 4, "comer some com os pedaços um a um")
	# saiu no meio: nada se perde
	l.jogador.esvaziar_mao()
	l.abrir_pizza(bp)
	robo.tela = l._tela_aberta
	await q(40)
	bp.escolher("massa")
	l._tela_aberta._soltou("massa", true)
	await q(20)
	l._tela_aberta._on_fechar()
	await q(10)
	checar(l._tela_aberta != null and l._tela_aberta.palco == null and bp._visual_pizza.visible and bp.pode("molho_tomate"), "sair no meio deixa a massa pronta pra seguir")
	l.fechar_tela()
	print("%d/%d checagens da pizza passaram" % [ok, total])
	if FileAccess.file_exists(Jogo.caminho_save):
		DirAccess.remove_absolute(Jogo.caminho_save)
	get_tree().quit(0 if ok == total else 1)
