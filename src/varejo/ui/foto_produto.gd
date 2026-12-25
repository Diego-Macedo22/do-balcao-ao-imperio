class_name FotoProduto
extends TextureRect
## A foto de um produto (na cor pedida). A primeira vez, um palquinho escondido fotografa o modelo; depois fica guardada
## (Vitrine.fotos), então catálogo, estoque e caixa abrem na hora.

static var _palco: Vitrine
var chave := ""


static func criar(id: String, c := 0, lado := 96.0) -> FotoProduto:
	var f := FotoProduto.new()
	f.custom_minimum_size = Vector2(lado, lado)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.chave = ModeloMercadoria.foto(id, c)
	return f


func trocar(id: String, c: int) -> void:
	chave = ModeloMercadoria.foto(id, c)
	texture = null
	_pedir()


func _ready() -> void:
	_pedir()


func _pedir() -> void:
	if Vitrine.fotos.has(chave):
		texture = Vitrine.fotos[chave]
		return
	if DisplayServer.get_name() == "headless":
		return
	if _palco == null or not is_instance_valid(_palco):
		_palco = Vitrine.new(Vector2i(224, 224))
		_palco.name = "FotosDeProduto"
		_palco.ready.connect(_palco.fotografar.bind([]))  # até ele entrar na cena os pedidos esperam na fila, em ordem
		get_tree().root.add_child.call_deferred(_palco)
	if not _palco.foto_pronta.is_connected(_chegou):
		_palco.foto_pronta.connect(_chegou)
	_palco.fotografar([chave])


func _chegou(id: String, t: Texture2D) -> void:
	if id == chave:
		texture = t
		_palco.foto_pronta.disconnect(_chegou)
