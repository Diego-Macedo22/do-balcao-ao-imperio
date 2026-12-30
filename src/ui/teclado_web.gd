extends Node

const PASSO := 0.1

var ponte
var _campos := {}
var _retorno
var _enviado := ""
var _t := 0.0
var _aberto := 0
var _proximo := 1
var _escrito := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if OS.has_feature("web"):
		ligar(JavaScriptBridge.get_interface("TecladoJogo"))


func ligar(p) -> void:
	if p == null:
		return
	ponte = p
	_retorno = JavaScriptBridge.create_callback(_do_navegador) if OS.has_feature("web") else _do_navegador
	ponte.ligar(_retorno)
	get_tree().node_added.connect(_entrou)
	for n in get_tree().root.find_children("*", "LineEdit", true, false):
		_entrou(n)
	set_process(true)


func _entrou(n: Node) -> void:
	var e := n as LineEdit
	if e == null or _campos.values().has(e):
		return
	var id := _proximo
	_proximo += 1
	_campos[id] = e
	e.focus_entered.connect(_focou.bind(id))
	e.tree_exited.connect(_saiu.bind(id))


func _saiu(id: int) -> void:
	var e = _campos.get(id)
	if is_instance_valid(e):
		(e as LineEdit).focus_entered.disconnect(_focou)
		(e as LineEdit).tree_exited.disconnect(_saiu)
	_campos.erase(id)
	if _aberto == id:
		_fechar()


func _focou(id: int) -> void:
	_mandar()
	ponte.foco(id)


func _process(delta: float) -> void:
	_t += delta
	if _t < PASSO:
		return
	_t = 0.0
	if _aberto != 0:
		var e: LineEdit = _campos.get(_aberto)
		if e == null or not e.is_visible_in_tree() or not e.editable:
			_fechar()
		elif e.text != _escrito:
			_escrito = e.text
			ponte.trocar(_aberto, e.text)
	_mandar()


func _mandar() -> void:
	var texto := JSON.stringify(retangulos())
	if texto != _enviado:
		_enviado = texto
		ponte.campos(texto)


func retangulos() -> Array:
	var saida := []
	var raiz := get_tree().root
	var tela := Vector2(raiz.size)
	for id: int in _campos:
		var e: LineEdit = _campos[id]
		if not e.is_visible_in_tree() or not e.editable or e.get_viewport() != raiz:
			continue
		var r := _na_tela(e)
		var pai := e.get_parent() as Control
		while pai != null:
			if pai.clip_contents or pai is ScrollContainer:
				r = r.intersection(_na_tela(pai))
			pai = pai.get_parent() as Control
		if not r.has_area():
			continue
		saida.append({"id": id, "x": snappedf(r.position.x / tela.x, 0.0001), "y": snappedf(r.position.y / tela.y, 0.0001),
			"l": snappedf(r.size.x / tela.x, 0.0001), "a": snappedf(r.size.y / tela.y, 0.0001),
			"texto": e.text, "dica": e.placeholder_text, "max": e.max_length, "tudo": e.select_all_on_focus})
	return saida


func _na_tela(c: Control) -> Rect2:
	return get_tree().root.get_final_transform() * c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)


func _do_navegador(a: Array) -> void:
	_receber(str(a[0]), int(a[1]), str(a[2]))


func _receber(tipo: String, id: int, texto: String) -> void:
	var e: LineEdit = _campos.get(id)
	if e == null:
		ponte.fechar(id)
		return
	match tipo:
		"abriu":
			_aberto = id
			_escrito = texto
			_confirmar(id)
		"texto":
			_escrever(e, texto)
		"enviar":
			_escrever(e, texto)
			_aberto = 0
			e.text_submitted.emit(e.text)
			if is_instance_valid(e) and e.is_inside_tree():
				e.release_focus()
		"fim":
			if _aberto == id:
				_aberto = 0
			e.release_focus()


func _escrever(e: LineEdit, texto: String) -> void:
	_escrito = texto
	if e.max_length > 0:
		texto = texto.left(e.max_length)
	if e.text == texto:
		return
	e.text = texto
	e.caret_column = texto.length()
	e.text_changed.emit(texto)


func _confirmar(id: int) -> void:
	await get_tree().create_timer(0.4, true, false, true).timeout
	var e: LineEdit = _campos.get(id)
	if _aberto == id and (e == null or not e.has_focus()):
		_fechar()


func _fechar() -> void:
	var id := _aberto
	_aberto = 0
	ponte.fechar(id)
