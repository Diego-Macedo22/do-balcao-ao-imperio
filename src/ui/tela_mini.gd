class_name TelaMini
extends TelaBase
## Um minijogo avulso em cima de um móvel, com a câmera e o cartão do PalcoMini: quebrar o ovo na chapa, limpar o peixe,
## montar um drink. Quem abre diz o móvel e o minijogo; `ao_acabar` recebe a nota ("" = saiu sem nota).

var movel: Node3D
var mini: MiniJogo
var bancada_da_receita: Node3D  # != null: mostra a receita do pedido à esquerda
var ao_acabar := Callable()
var palco: PalcoMini
var _ui: Dictionary = {}


func montar() -> void:
	titulo.text = ""
	_fundo.color = Color(0, 0, 0, 0.0)
	esconder_painel()
	if bancada_da_receita != null:
		_ui = LayoutBancada.criar(self, bancada_da_receita, false)


func _ready() -> void:
	super._ready()
	if loja != null and loja.hud != null:
		loja.hud.mostrar_tickets(false)
	palco = PalcoMini.new()
	palco.volta = PalcoMini.de_verdade(get_viewport().get_camera_3d())
	palco.iniciar(self, _ui, movel, mini)
	palco.acabou.connect(func(nota: String):
		if _fechando:
			return
		if ao_acabar.is_valid():
			ao_acabar.call(nota)
		fechar())


func _process(_delta: float) -> void:
	if movel == null or not is_instance_valid(movel):
		fechar()
		return
	if _ui.has("receita"):
		var meus: Array = loja.tickets.filter(func(t): return t is Pedido and not PratosChef.eh_receita(t.receita))
		(_ui["receita"] as PainelReceita).atualizar(meus[0] if not meus.is_empty() else null, meus.size())


func _input(event: InputEvent) -> void:
	if palco != null and not _fechando and palco.entrada(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func fechar() -> void:
	if loja != null and is_instance_valid(loja) and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if palco != null and is_instance_valid(palco):
		palco.sair()
	palco = null
	super.fechar()
