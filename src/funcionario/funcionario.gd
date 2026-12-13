class_name Funcionario
extends StaticBody3D
## Cozinheiro(a) contratado(a): anota, prepara e entrega sozinho(a), no ritmo do trait.
## Leva pro caixa o dinheiro esquecido no balcão depois de alguns segundos. Gasta o estoque da chapa igual ao jogador.

var loja: Node = null
var dados: Dictionary = {}  # {nome, trait, funcao, salario}
var trait_dados: Dictionary = {}
var funcao_dados: Dictionary = {}
var estado := "livre"  # livre, anotando, cozinhando, sem_estoque, dormindo
var cliente: Cliente = null
var _tempo := 0.0
var _rotulo: Label3D
var _rng := RandomNumberGenerator.new()


func preparar(p_loja: Node, p_dados: Dictionary) -> void:
	loja = p_loja
	dados = p_dados
	trait_dados = Dados.funcionarios["traits"].get(str(dados["trait"]), {})
	funcao_dados = Dados.funcionarios["funcoes"].get(str(dados["funcao"]), {})
	_rng.randomize()
	collision_layer = 1 | 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	var corpo := Visuais.modelo("personagem", "funcionario_" + str(dados["funcao"]), "", Vector3(0.6, 1.6, 0.6),
		{"forma": "capsula", "cor": Color("#FFF1D6")})
	add_child(corpo)
	_corpo = corpo
	if corpo.name == "Placeholder":
		var chapeu := Visuais.placeholder(Vector3(0.4, 0.25, 0.4), {"cor": Color("#D64541")})
		chapeu.position.y = 1.6
		add_child(chapeu)
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.pixel_size = 0.004
	_rotulo.font_size = 36
	_rotulo.outline_size = 12
	_rotulo.position.y = 1.8
	add_child(_rotulo)


var _corpo: Node3D


func nome() -> String:
	return str(dados.get("nome", "?"))


func _process(delta: float) -> void:
	_tempo -= delta
	# cozinhando/anotando: repete o gesto de pegar; senão fica parado
	Visuais.animar(_corpo, "pegando" if estado in ["cozinhando", "anotando"] else "parado")
	match estado:
		"livre":
			_rotulo.text = nome()
			if Jogo.fase == "aberta" or Jogo.fase == "fechando":
				if _rng.randf() < float(trait_dados.get("chance_dormir", 0.0)) * delta:
					estado = "dormindo"
					_tempo = 15.0
					Eventos.avisar(Dados.t("aviso_funcionario_dormiu", {"nome": nome()}), "ruim")
					return
				var c: Cliente = loja.cliente_aguardando_anotacao()
				if c != null:
					cliente = c
					cliente.reservado = true
					estado = "anotando"
					_tempo = float(funcao_dados.get("tempo_anotar", 1.5))
		"anotando":
			_rotulo.text = nome() + "\n✎"
			if not _cliente_valido(["balcao"]):
				_largar()
			elif _tempo <= 0.0:
				loja.anotar_pedido(cliente, "funcionario")
				_tentar_cozinhar()
		"sem_estoque":
			_rotulo.text = nome() + "\n!"
			if not _cliente_valido(["esperando"]):
				_largar()
			elif _tempo <= 0.0:
				_tentar_cozinhar()
		"cozinhando":
			_rotulo.text = nome() + ("\n♪" if str(dados["trait"]) == "cantor" else "\n…")
			if not _cliente_valido(["esperando"]):
				_largar()
			elif _tempo <= 0.0:
				cliente.receber_lanche(_fazer_lanche(), float(trait_dados.get("gorjeta_mult", 1.0)))
				_largar()
		"dormindo":
			_rotulo.text = nome() + "\nZzz"
			if _tempo <= 0.0:
				acordar()


func _cliente_valido(estados: Array) -> bool:
	return is_instance_valid(cliente) and estados.has(cliente.estado)


func _largar() -> void:
	if is_instance_valid(cliente):
		cliente.reservado = false
	cliente = null
	estado = "livre"


func _tentar_cozinhar() -> void:
	var precisa := cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	if cliente.pedido.fritas:
		precisa.append("batata")
	var conta := Pedido.contar(precisa)
	for ing in conta:
		if not Jogo.tem_na_estacao(ing, int(conta[ing])):
			if estado != "sem_estoque":
				Eventos.avisar(Dados.t("aviso_funcionario_sem_estoque",
					{"nome": nome(), "ing": Dados.nome_ingrediente(ing).to_lower()}), "ruim")
			estado = "sem_estoque"
			_tempo = 1.0
			return
	for ing in conta:
		Jogo.usar_da_estacao(ing, int(conta[ing]))
	estado = "cozinhando"
	_tempo = float(funcao_dados.get("tempo_preparo", 9.0)) * float(trait_dados.get("tempo_mult", 1.0))


func _fazer_lanche() -> Dictionary:
	var ingredientes: Array = cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	var pontos := ["ponto"]
	if _rng.randf() < float(trait_dados.get("chance_erro", 0.0)):
		# erro de desastrado: esquece um ingrediente ou passa a carne do ponto
		if _rng.randf() < 0.5 and ingredientes.size() > 2:
			ingredientes.remove_at(ingredientes.size() - 1)
		else:
			pontos = ["queimado"]
	return {"tipo": "lanche", "ingredientes": ingredientes, "pontos_carne": pontos,
		"fritas": "ponto" if cliente.pedido.fritas else ""}


func acao(_j: Jogador) -> String:
	if estado == "dormindo":
		return Dados.t("acao_acordar", {"nome": nome()})
	return ""


func interagir(_j: Jogador) -> void:
	if estado == "dormindo":
		acordar()


func acordar() -> void:
	estado = "livre"
