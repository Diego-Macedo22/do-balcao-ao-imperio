class_name FotoPeca
extends TextureRect
## A fotinho 3D de uma peça de robô. A primeira vez que um modelo aparece numa tela, um estúdio (Vitrine) pendurado nela tira a foto;
## depois ela fica em Vitrine.fotos.

var modelo := ""


static func criar(p_modelo: String, lado: float) -> FotoPeca:
	var f := FotoPeca.new()
	f.modelo = p_modelo
	f.custom_minimum_size = Vector2(lado, lado)
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return f


func _enter_tree() -> void:
	var id := "rob:" + modelo
	if Vitrine.fotos.has(id):
		texture = Vitrine.fotos[id]
		return
	if DisplayServer.get_name() == "headless":
		return
	var dona: Node = self
	while dona.get_parent() is Control:
		dona = dona.get_parent()
	var e := dona.get_node_or_null("EstudioRobo") as Vitrine
	if e == null:
		e = Vitrine.new()
		e.name = "EstudioRobo"
		dona.add_child(e)
	if not e.foto_pronta.is_connected(_chegou):
		e.foto_pronta.connect(_chegou)
	e.fotografar.call_deferred([id])


func _chegou(id: String, tex: Texture2D) -> void:
	if id == "rob:" + modelo:
		texture = tex
