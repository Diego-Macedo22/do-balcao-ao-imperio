extends Node
## Quanto demora cada passo que o jogador espera: abrir a loja, comprar terreno, erguer a filial, virar o dia e viajar.
## O número que importa é o maior quadro (o que se sente como travada).
##   xvfb-run godot --rendering-method gl_compatibility res://tests/medir_carga.tscn

var _t := 0
var _maior := 0
var _antes := 0


func _process(_d: float) -> void:
	var agora := Time.get_ticks_msec()
	if _antes > 0:
		_maior = maxi(_maior, agora - _antes)
	_antes = agora


func marca(nome: String) -> void:
	print("%-34s %6d ms   maior quadro %6d ms" % [nome, Time.get_ticks_msec() - _t, _maior])
	_t = Time.get_ticks_msec()
	_maior = 0


func quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _ready() -> void:
	Jogo.caminho_save = "user://medir_carga.json"
	await quadros(3)
	_t = Time.get_ticks_msec()
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo(true)
	marca("novo jogo (demo da rede)")
	var carga := Carregamento.abrir(get_tree(), Jogo.ramo, "medindo")
	var l: Loja = await carga.carregar_loja(self)
	carga.fechar()
	print(carga.tempos, " fim ", Time.get_ticks_msec())

	marca("tela de carregamento inteira")
	await quadros(2)
	marca("2 primeiros quadros")
	await quadros(60)
	marca("60 quadros seguintes")
	var livre := ""
	for id: String in Imperio.terrenos():
		if Imperio.situacao(id) == "livre":
			livre = id
			break
	print("comprou ", Imperio.comprar_terreno(livre), " ", livre)
	marca("comprar terreno (chamada)")
	await quadros(20)
	marca("20 quadros depois")
	print("construiu ", Imperio.construir(livre, "esp_mega"))
	marca("construir (chamada)")
	await quadros(20)
	marca("20 quadros depois")
	Imperio.meus_terrenos()[livre]["obra"]["pronto"] = Jogo.dia
	Imperio.inaugurar(livre)
	marca("inaugurar (chamada)")
	await quadros(20)
	marca("20 quadros depois")
	var rng := RandomNumberGenerator.new()
	Imperio.virar_dia(Jogo.calcular_balanco(), rng)
	marca("virar o dia da rede")
	var v := Viagem.ir(l, livre, true)
	if v != null:
		var nova: Loja = await v.chegou
		marca("viagem até a megaloja")
		await quadros(30)
		marca("30 quadros depois")
		v = Viagem.ir(nova, "matriz", true)
		if v != null:
			await v.chegou
			marca("volta pra matriz")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://medir_carga.json"))
	get_tree().quit()
