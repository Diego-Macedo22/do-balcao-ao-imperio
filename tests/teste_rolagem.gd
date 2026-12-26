extends Node
## Rolar com o dedo em cima de qualquer coisa: abre as telas que têm lista, encosta em cada botão, cartão e ficha que aparece nela e
## arrasta. A lista tem que andar, nada pode ser apertado sem querer e nenhum botão pode ficar amassado. Toque curto continua apertando.
## godot --headless --fixed-fps 60 --path . res://tests/teste_rolagem.tscn [-- obra|pc|varejo|telas|inicio]

const PASSO := 150.0  # px que o dedo anda
const POR_LISTA := 14  # pontos de partida por lista

var ok := 0
var falhas := 0
var listas := 0
var _apertos: Array[String] = []


func checar(cond: bool, nome: String) -> void:
	if cond:
		ok += 1
	else:
		falhas += 1
		print("  FALHOU  ", nome)


func q(n := 1) -> void:
	for k in n:
		await get_tree().process_frame


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://teste_rolagem_%d.json" % OS.get_process_id()
	Laboratorio.save = "user://teste_rolagem_lab_%d.json" % OS.get_process_id()
	Input.emulate_touch_from_mouse = true  # a máquina de teste não tem tela de toque: assim as listas acham que tem
	Engine.max_fps = 0
	var args := OS.get_cmdline_user_args()
	for parte: String in ["obra", "pc", "varejo", "telas", "inicio"]:
		if args.is_empty() or args.has(parte):
			await call("_" + parte)
	for a in [Jogo.caminho_save, Laboratorio.save]:
		if FileAccess.file_exists(a):
			DirAccess.remove_absolute(a)
	checar(listas > 0, "achou lista pra rolar")
	print("%d/%d checagens de rolagem passaram (%d listas)" % [ok, ok + falhas, listas])
	get_tree().quit(1 if falhas > 0 else 0)


# --- O dedo --------------------------------------------------------------------------------------

func _toque(p: Vector2, desce: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = get_viewport().get_screen_transform() * p
	e.pressed = desce
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _arrasta(de: Vector2, ate: Vector2, passos := 8) -> void:
	_toque(de, true)
	await q()
	var x := get_viewport().get_screen_transform()
	for k in passos:
		var e := InputEventScreenDrag.new()
		e.position = x * de.lerp(ate, (k + 1.0) / passos)
		e.relative = x.basis_xform((ate - de) / passos)
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await q()
	_toque(ate, false)
	await q()


## Todo canto onde o dedo pode cair: o meio de cada controle que aparece dentro da lista (os deslizantes ficam de fora: eles arrastam).
func _pontos(rol: ScrollContainer) -> Array:
	var r := rol.get_global_rect().intersection(get_viewport().get_visible_rect()).grow(-6.0)
	var achou := []
	for c: Control in rol.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.mouse_filter == Control.MOUSE_FILTER_IGNORE or c is Range or c.get_child_count() > 40:
			continue
		var p := c.get_global_rect().get_center()
		if r.has_point(p):
			achou.append([p, c])
	if achou.size() <= POR_LISTA:
		return achou
	var alguns := []
	for k in POR_LISTA:
		alguns.append(achou[k * achou.size() / POR_LISTA])
	return alguns


func varrer(onde: String, raiz: Node) -> void:
	await q(4)
	for rol: ScrollContainer in raiz.find_children("*", "ScrollContainer", true, false):
		if not is_instance_valid(rol) or not rol.is_visible_in_tree() or rol.get_child_count() == 0:
			continue
		var dentro: Control = null
		for c in rol.get_children():
			if c is Control:
				dentro = c
		if dentro == null:
			continue
		var deitada := rol.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED
		var sobra := dentro.size.x - rol.size.x if deitada else dentro.size.y - rol.size.y
		if sobra < 20.0:
			continue
		listas += 1
		var ouvindo := []
		for b: BaseButton in rol.find_children("*", "BaseButton", true, false):
			var f := func(): _apertos.append(str(b.name))
			b.pressed.connect(f)
			ouvindo.append([b, f])
		var presos := {}
		for par: Array in _pontos(rol):
			if not is_instance_valid(par[1]):
				break
			rol.scroll_horizontal = 0
			rol.scroll_vertical = 0
			await q()
			_apertos.clear()
			var p: Vector2 = par[0]
			await _arrasta(p, p - (Vector2(PASSO, 0) if deitada else Vector2(0, PASSO)))
			if not is_instance_valid(rol):
				checar(false, "%s: arrastar em %s fechou a lista" % [onde, p])
				return
			var andou := rol.scroll_horizontal if deitada else rol.scroll_vertical
			if andou < minf(sobra, PASSO) * 0.5:
				presos[(par[1] as Control).get_class()] = presos.get((par[1] as Control).get_class(), 0) + 1
			checar(andou >= minf(sobra, PASSO) * 0.5 and _apertos.is_empty(), "%s: arrastar em cima de %s (%s) anda %d de %d, apertou %s" % [onde, par[1].name, par[1].get_class(), andou, sobra, _apertos])
			await q(3)
		await q(30)  # o pulinho dos botões termina
		if not is_instance_valid(rol):
			return
		checar(rol.find_children("*", "BaseButton", true, false).all(func(b): return (b as BaseButton).scale.is_equal_approx(Vector2.ONE)), onde + ": nenhum botão fica amassado")
		for par in ouvindo:
			if is_instance_valid(par[0]):
				(par[0] as BaseButton).pressed.disconnect(par[1])
		print("  %s: lista %s, sobra %d px, presos %s" % [onde, "deitada" if deitada else "em pé", sobra, presos])


## Dedo de verdade treme: um toque com 6 px de tremida ainda aperta, e aperta uma vez só.
func toque_curto(onde: String, b: BaseButton) -> void:
	checar(b != null, onde + ": tem botão pra tocar")
	if b == null:
		return
	var p := b.get_global_rect().get_center()
	await _arrasta(p, p + Vector2(0, 60))  # arrastou, voltou pro lugar e aí tocou
	await _arrasta(p, p - Vector2(0, 60))
	await q(90)
	var rol := b.get_parent()
	while not rol is ScrollContainer:
		rol = rol.get_parent()
	print("  %s: o arrasto deixou a lista em %d" % [onde, (rol as ScrollContainer).scroll_vertical])
	(rol as ScrollContainer).ensure_control_visible(b)  # o embalo pode ter levado o botão pra fora da vista
	await q(3)
	p = b.get_global_rect().get_center()
	var n := [0]
	var conta := func(): n[0] += 1
	b.pressed.connect(conta)
	await _arrasta(p, p + Vector2(4, 4), 2)
	await q(2)
	checar(n[0] == 1, "%s: toque curto aperta uma vez (%d)" % [onde, n[0]])
	if is_instance_valid(b):
		b.pressed.disconnect(conta)


# --- As telas --------------------------------------------------------------------------------------

func _loja(ramo: String) -> Loja:
	Laboratorio.comecar(ramo)
	var l := Negocio.nova_loja()
	add_child(l)
	await q(6)
	return l


func _fim(l: Loja) -> void:
	l.fechar_tela()
	remove_child(l)
	l.free()
	Laboratorio.sair()


func _obra() -> void:
	var l := await _loja("lanchonete")
	l.abrir_obra()
	var m := l.modo_obra
	checar(m != null, "obra abre")
	if m == null:
		return
	await q(6)
	for g in ["cozinha", "salao", "decoracao", "obra"]:
		m._catalogo(g)
		var antes := m.alvo
		await varrer("catálogo da obra, " + g, m._ui)
		checar(m.alvo.is_equal_approx(antes), "catálogo da obra, " + g + ": a planta não anda junto com a lista")
	for t in ["pinturas", "pisos"]:
		m._paleta(t)
		await varrer("obra, " + t, m._ui)
	m._prateleira_portas()
	await varrer("obra, portas", m._ui)
	m._paleta("pinturas")
	await q(3)
	var tintas := m._ui.find_children("*", "ScrollContainer", true, false).filter(func(r): return r.is_visible_in_tree())
	await toque_curto("obra, pinturas", (tintas[0] as Node).find_children("*", "Button", true, false)[2] if not tintas.is_empty() else null)
	m.fechar()
	_fim(l)


func _computador(ramo: String) -> void:
	var l := await _loja(ramo)
	for app: String in TelaComputador.APPS:
		for aba: String in TelaComputador.APPS[app]["abas"]:
			l.abrir_computador(aba)
			await varrer("%s, computador, %s" % [ramo, aba], l._tela_aberta)
	l.abrir_computador("moveis")
	await q(4)
	var cards := (l._tela_aberta as TelaComputador)._cards
	await toque_curto(ramo + ", catálogo do computador", cards.values()[1] if cards.size() > 1 else null)
	_fim(l)


func _pc() -> void:
	await _computador("lanchonete")


func _varejo() -> void:
	await _computador("tecnologia")
	var l := await _loja("esportes") as LojaVarejo
	l.bancada_servico().abrir()
	await varrer("bancada de serviço", l._tela_aberta)
	_fim(l)


func _telas() -> void:
	var l := await _loja("lanchonete")
	for t: TelaBase in [TelaMissoes.new(), TelaReceitas.new(), TelaConquistas.new(), TelaMods.new(), TelaVisuais.new(), TelaOpcoes.new()]:
		t.loja = l
		l.abrir_tela(t)
		await varrer(t.get_script().get_global_name(), t)
	_fim(l)


func _inicio() -> void:
	var t := TelaInicio.new()
	add_child(t)
	for n in TelaInicio.PASSOS.size():
		t.mostrar(n)
		await varrer("começo, " + TelaInicio.PASSOS[n], t)
	t.free()
