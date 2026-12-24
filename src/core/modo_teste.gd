class_name ModoTeste
extends CanvasLayer
## Cozinha de teste, só pra desenvolvimento: pede qualquer prato na hora, com tudo liberado e estoque cheio.
## Liga com   godot -- --cozinha-teste   (versão de depuração; no jogo exportado não existe).
##   F7/F8 escolhe o prato · F9 chega um cliente pedindo ele · F10 repõe o estoque · F11 põe os equipamentos que faltam
## As funções estáticas também servem pros testes automáticos (tests/testes.gd, _teste_chef).

const EQUIPAMENTOS := {"forno_pizza": ["forno_cupula", [-6.6, 0, -5.3]], "bancada_pizza": ["bancada_massa", [-5.25, 0, -5.65]],
	"estacao_chef": ["estacao_chef", [6.5, 0, -5.55]]}
## Cozinhas do Mundo: uma de cada, no pátio da frente (a cozinha não tem parede pra tudo isso).
const ESTACOES := {"estacao_doces": [-6.0, 0, 9.0], "estacao_discos": [-4.0, 0, 9.0], "estacao_frituras": [-2.0, 0, 9.0],
	"estacao_sushi": [0.0, 0, 9.0], "estacao_massas": [2.2, 0, 9.0], "estacao_wok": [4.4, 0, 9.0]}

var loja: Loja
var _i := 0
var _texto: Label


static func ligado() -> bool:
	return OS.is_debug_build() and OS.get_cmdline_user_args().has("--cozinha-teste")


static func receitas() -> Array:
	return Dados.ramo(Jogo.ramo).get("cardapio", {}).keys()


## Tudo que o cardápio usa: liberado e com a estação cheia.
static func encher() -> void:
	for ing in Dados.ramo(Jogo.ramo).get("ingredientes", []):
		if not Jogo.liberados.has(ing):
			Jogo.liberados.append(ing)
		Jogo.estoque_estacao[ing] = Jogo.capacidade_estacao()
	Jogo.equipamentos = Jogo.equipamentos + ["cubas_refrigerada"] if not Jogo.equipamentos.has("cubas_refrigerada") else Jogo.equipamentos
	Eventos.estoque_mudou.emit()


static func equipar(loja: Loja) -> void:
	for papel in EQUIPAMENTOS:
		if loja.get(papel) == null:
			loja.colocar_peca({"id": EQUIPAMENTOS[papel][0], "pos": EQUIPAMENTOS[papel][1]})
	for id in ESTACOES:
		if not is_instance_valid(loja.estacoes.get(id)):
			loja.colocar_peca({"id": id, "pos": ESTACOES[id]})


## Chega no balcão um cliente que pede exatamente essa receita. `ajustes` muda o pedido (sem, bebida, pedacos...).
static func pedir(loja: Loja, receita: String, ajustes := {}) -> Cliente:
	if Jogo.fase != "aberta":
		loja.abrir_loja()
	loja._novo_cliente()
	var c: Cliente = loja.clientes[-1]
	var p := Pedido.new()
	p.numero = c.pedido.numero
	p.receita = receita
	if PizzaVisual.eh_receita(receita):
		p.pedacos = 8
	for k in ajustes:
		p.set(k, ajustes[k])
	p.fala = p.resumo()
	c.pedido = p
	loja.fila_pedido.erase(c)  # fura a fila: é o teste
	loja.fila_pedido.push_front(c)
	loja._atualizar_filas()
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	return c


func iniciar(p_loja: Loja) -> ModoTeste:
	loja = p_loja
	layer = 90
	_texto = Label.new()
	_texto.position = Vector2(12, 690)
	_texto.add_theme_font_size_override("font_size", 15)
	_texto.add_theme_color_override("font_outline_color", Color.BLACK)
	_texto.add_theme_constant_override("outline_size", 5)
	add_child(_texto)
	equipar(loja)
	encher()
	_escrever()
	return self


func _escrever() -> void:
	_texto.text = "TESTE  F7/F8: %s (%d/%d)   F9: pedir   F10: estoque   F11: equipamentos" % [Dados.nome_receita(receitas()[_i]), _i + 1, receitas().size()]


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.keycode:
		KEY_F7: _i = posmod(_i - 1, receitas().size())
		KEY_F8: _i = posmod(_i + 1, receitas().size())
		KEY_F9: pedir(loja, receitas()[_i])
		KEY_F10: encher()
		KEY_F11: equipar(loja)
		_: return
	_escrever()
	get_viewport().set_input_as_handled()
