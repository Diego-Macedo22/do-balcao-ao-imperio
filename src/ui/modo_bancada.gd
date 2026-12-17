class_name ModoBancada
extends Node3D
## "Entrar na bancada" (como a bancada de trabalho do The Last of Us): a câmera sobe e olha a bancada de
## cima, os ingredientes ficam em potinhos de verdade no tampo, e o jogador mira, clica pra pegar, leva
## até o lanche (ou a tábua) e solta. Na tábua, clica na faca pra cortar e vê a faca trabalhando.
## Fica como filho da bancada (coordenadas do tampo); a tela de montagem cria e cuida dos botões.

signal soltou(ing: String, ok: bool)

const RAIO_CLIQUE := 70.0  # px em volta do potinho/alvo que conta como clique nele
const ALTURA_CAM := 1.25
const DURACAO_CAMERA := 0.45
const COR_POTE := Color("#F4E6D0")
const COR_ALVO := Color("#7BD389")

var bancada: Node3D  # BancadaMontagem (lanche) ou BancadaPizza
var pizza := false
var ingredientes: Array = []
var _cam: Camera3D
var _cam_antiga: Camera3D
var _potes: Array = []  # [{ing, no, base, rotulo}]
var _segurando := ""
var _fantasma: Node3D
var _alvos: Array = []  # [{nome, no}]
var _dica_faca: Label3D
var _sobre := -1
var _saindo := false
var _mira: MeshInstance3D  # anel amarelo no pote/cuba embaixo do mouse


## Cuba ou bisnaga da própria bancada que guarda esse ingrediente (null se não tem).
func _no_da_bancada(ing: String) -> Node3D:
	if pizza:
		return null
	if bancada.estacao != null and bancada.estacao._cubas.has(ing):
		var c = bancada.estacao._cubas[ing]
		if c is Dictionary and c.get("no") is Node3D:
			return c["no"]
	if bancada._bisnagas.has(ing):
		return bancada._bisnagas[ing]
	return null


func iniciar(p_bancada: Node3D, lista: Array) -> void:
	bancada = p_bancada
	pizza = bancada is BancadaPizza
	ingredientes = lista
	name = "ModoBancada"
	bancada.add_child(self)
	_montar_potes()
	_montar_alvos()
	_montar_camera()


func _tampo() -> float:
	return BancadaPizza.LUGAR_PIZZA.y - 0.004 if pizza else bancada.tamanho.y


## Meio do que a câmera olha (na pizza, entre os potes e a pizza).
func _centro_x() -> float:
	return -0.12 if pizza else 0.0


# --- Câmera -------------------------------------------------------------------------------------

func _montar_camera() -> void:
	_cam_antiga = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 52.0
	add_child(_cam)
	var alvo := Transform3D.IDENTITY
	alvo.origin = Vector3(_centro_x(), _tampo() + ALTURA_CAM, 0.72)
	alvo = alvo.looking_at(Vector3(_centro_x(), _tampo(), 0.2), Vector3.UP)  # mira à frente: a bancada sobe acima da faixa de botões
	if _cam_antiga != null:
		_cam.global_transform = _cam_antiga.global_transform
		_cam.fov = _cam_antiga.fov
	_cam.current = true
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam, "transform", alvo, DURACAO_CAMERA)
	tw.tween_property(_cam, "fov", 52.0, DURACAO_CAMERA)


## Câmera volta pros olhos do jogador e o modo some.
func sair() -> void:
	if _saindo:
		return
	_saindo = true
	_largar()
	if _cam_antiga != null and is_instance_valid(_cam_antiga):
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_cam, "global_transform", _cam_antiga.global_transform, 0.3)
		tw.tween_property(_cam, "fov", _cam_antiga.fov, 0.3)
		tw.chain().tween_callback(_acabar)
	else:
		_acabar()


func _acabar() -> void:
	if _cam_antiga != null and is_instance_valid(_cam_antiga):
		_cam_antiga.current = true
	queue_free()


func _exit_tree() -> void:
	if _cam_antiga != null and is_instance_valid(_cam_antiga) and _cam != null and _cam.current:
		_cam_antiga.current = true


# --- Potinhos -----------------------------------------------------------------------------------

## Os potes ficam na metade direita do tampo, atrás das cubas (a esquerda é da tábua e do lanche).
func _montar_potes() -> void:
	var colunas := 4
	var passo_x := 0.13
	var passo_z := 0.12
	var extra := 0  # potinhos novos (só pro que não tem cuba nem bisnaga)
	for i in ingredientes.size():
		var ing := str(ingredientes[i])
		var rotulo := Label3D.new()
		rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		rotulo.pixel_size = 0.0011
		rotulo.font_size = 30
		rotulo.outline_size = 10
		rotulo.no_depth_test = true
		rotulo.modulate = Color.WHITE
		rotulo.outline_modulate = Color("#4A3428")
		var de_verdade := _no_da_bancada(ing)
		if de_verdade != null:
			# a cuba (ou bisnaga) de verdade é o pote: clica nela
			var base_real := to_local(de_verdade.global_position)
			base_real.y = maxf(base_real.y, _tampo())
			add_child(rotulo)
			rotulo.position = base_real + Vector3(0, 0.07, 0.04)
			_potes.append({"ing": ing, "no": null, "base": base_real, "rotulo": rotulo})
			continue
		var col := extra % colunas
		var lin := extra / colunas
		extra += 1
		var base := Vector3(0.12 + col * passo_x, _tampo() + 0.005, -0.31 + lin * passo_z)
		if pizza:  # metade esquerda da bancada de pizza, na frente dos pães de massa
			# uma fileira na beirada de trás (atrás da bandeja de massas); o que sobrar, na beirada da frente
			var k := extra - 1
			base = Vector3(-0.58 + (k % 9) * 0.09, _tampo() + 0.005, -0.2 if k < 9 else 0.21)
		var no := Node3D.new()
		no.position = base
		add_child(no)
		# potinho de cerâmica do Duet (boca Ø 0,111; o ingrediente assenta no fundo, a 0,006)
		var pote := Visuais.modelo("loja", "pote_ingrediente", Jogo.ramo, Vector3(0.111, 0.032, 0.111), {"cor": COR_POTE, "forma": "cilindro"})
		no.add_child(pote)
		var peca := _modelo(ing, 0.08)
		peca.position.y = 0.012
		no.add_child(peca)
		rotulo.position = Vector3(0, 0.075, 0.035)
		no.add_child(rotulo)
		_potes.append({"ing": ing, "no": no, "base": base, "rotulo": rotulo})
	_mira = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.07
	t.outer_radius = 0.08
	t.rings = 20
	t.ring_segments = 4
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color("#FFD23F")
	mm.no_depth_test = true
	t.material = mm
	_mira.mesh = t
	_mira.visible = false
	add_child(_mira)
	_atualizar_rotulos()


## Modelo do ingrediente cabendo num quadrado de `lado` metros.
func _modelo(ing: String, lado: float) -> Node3D:
	var raiz := Node3D.new()
	var peca := LancheVisual._peca(ing, Jogo.ramo)
	raiz.add_child(peca)
	var caixa := Vitrine.caixa_de(raiz)
	var maior := maxf(caixa.size.x, caixa.size.z)
	if maior > 0.0:
		raiz.scale = Vector3.ONE * minf(lado / maior, 3.0)
	peca.position -= Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
	return raiz


func _atualizar_rotulos() -> void:
	for p in _potes:
		var n := int(Jogo.estoque_estacao.get(p["ing"], 0))
		var txt := "%s ×%d" % [Dados.nome_ingrediente(p["ing"]), n] if p == _pote(_sobre) or n <= 0 else "×%d" % n
		var prontas := int(Jogo.precortado.get(p["ing"], 0))
		if prontas > 0:
			txt += "  ✂%d" % prontas  # porções cortadas de manhã
		(p["rotulo"] as Label3D).text = txt
		(p["rotulo"] as Label3D).modulate = Color.WHITE if n > 0 else Color("#FF8A80")


func _pote(i: int) -> Dictionary:
	return _potes[i] if i >= 0 and i < _potes.size() else {}


# --- Alvos (onde soltar) e a faca ---------------------------------------------------------------

func _montar_alvos() -> void:
	for nome in ["pilha", "tabua"]:
		var anel := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = (0.15 if pizza else 0.085) if nome == "pilha" else 0.1
		t.outer_radius = t.inner_radius + 0.012
		t.rings = 24
		t.ring_segments = 6
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = COR_ALVO
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		t.material = mat
		anel.mesh = t
		anel.visible = false
		anel.position = _lugar_alvo(nome) + Vector3(0, 0.008, 0)
		add_child(anel)
		_alvos.append({"nome": nome, "no": anel})
	_dica_faca = Label3D.new()
	_dica_faca.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_dica_faca.pixel_size = 0.0012
	_dica_faca.font_size = 34
	_dica_faca.outline_size = 12
	_dica_faca.no_depth_test = true
	_dica_faca.modulate = Color("#FFF8EE")
	_dica_faca.outline_modulate = Color("#E4572E")
	_dica_faca.text = Dados.t("bancada_clique_faca")
	_dica_faca.visible = false
	add_child(_dica_faca)


func _lugar_alvo(nome: String) -> Vector3:
	if pizza:
		return BancadaPizza.LUGAR_PIZZA
	return bancada._no_tampo(BancadaMontagem.LUGAR_PILHA if nome == "pilha" else BancadaMontagem.LUGAR_CORTE)


## Pra onde vai o ingrediente: os de cortar vão pra tábua; o resto, pro lanche.
func alvo_de(ing: String) -> String:
	if pizza:
		return "pilha"  # tudo vai pra pizza (as coberturas inteiras a bancada corta sozinha)
	if bancada.precisa_cortar(ing) and int(Jogo.precortado.get(ing, 0)) > 0 and not bancada.eh_de_fritar(ing) and ing != "pao":
		return "pilha"  # já cortado de manhã
	return "tabua" if bancada.precisa_cortar(ing) else "pilha"


# --- Mouse --------------------------------------------------------------------------------------

func _na_tela(local: Vector3) -> Vector2:
	return _cam.unproject_position(to_global(local))


## Índice do pote mais perto do mouse (ou -1).
func pote_em(mouse: Vector2) -> int:
	var melhor := -1
	var dist := RAIO_CLIQUE
	for i in _potes.size():
		var d := mouse.distance_to(_na_tela(_potes[i]["base"] + Vector3(0, 0.03, 0)))
		if d < dist:
			dist = d
			melhor = i
	return melhor


func perto_de(mouse: Vector2, local: Vector3, raio := RAIO_CLIQUE * 1.4) -> bool:
	return mouse.distance_to(_na_tela(local)) < raio


## Ponto do tampo debaixo do mouse (pra o ingrediente seguir a mão).
func _no_tampo_do_mouse(mouse: Vector2, altura: float) -> Vector3:
	var origem := _cam.project_ray_origin(mouse)
	var dir := _cam.project_ray_normal(mouse)
	var plano := Plane(Vector3.UP, to_global(Vector3(0, altura, 0)).y)
	var p = plano.intersects_ray(origem, dir)
	return to_local(p) if p != null else Vector3(0, altura, 0)


func clicar(mouse: Vector2) -> void:
	if _saindo or _cam == null:
		return
	if _segurando != "":
		var alvo := alvo_de(_segurando)
		if perto_de(mouse, _lugar_alvo(alvo)):
			_soltar_em(alvo)
		else:
			_largar()
		return
	# faca: corta o que está na tábua
	if not pizza and bancada.na_tabua != "" and not bancada.cortando:
		if perto_de(mouse, bancada._faca.position) or perto_de(mouse, _lugar_alvo("tabua")):
			bancada.cortar()
			return
	var i := pote_em(mouse)
	if i >= 0:
		_pegar(i)


func _pegar(i: int) -> void:
	var p: Dictionary = _potes[i]
	var ing: String = p["ing"]
	if int(Jogo.estoque_estacao.get(ing, 0)) <= 0 or (pizza and not bancada.pode(ing)):
		if p["no"] is Node3D:
			_tremer(p["no"])
		Visuais.tocar("erro_pedido", -10.0)
		return
	_segurando = ing
	_fantasma = _modelo(ing, 0.08)
	_fantasma.position = p["base"] + Vector3(0, 0.08, 0)
	add_child(_fantasma)
	var tw := _fantasma.create_tween()
	var escala := _fantasma.scale
	_fantasma.scale = escala * 0.6
	tw.tween_property(_fantasma, "scale", escala, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Visuais.tocar("pop_ui", -8.0)


func _soltar_em(alvo: String) -> void:
	var ing := _segurando
	var destino := _lugar_alvo(alvo) + Vector3(0, 0.03, 0)
	var f := _fantasma
	_fantasma = null
	_segurando = ""
	var ok: bool = bancada.escolher(ing)
	if f != null:
		var tw := f.create_tween()
		if ok:
			tw.tween_property(f, "position", destino, 0.12).set_ease(Tween.EASE_IN)
			tw.tween_callback(f.queue_free)
		else:
			_tremer(f)
			tw.tween_interval(0.2)
			tw.tween_callback(f.queue_free)
	if not ok:
		Visuais.tocar("erro_pedido", -10.0)
	soltou.emit(ing, ok)


## Larga o que está na mão: volta pro pote.
func _largar() -> void:
	if _fantasma != null:
		var f := _fantasma
		var volta := Vector3.ZERO
		for p in _potes:
			if p["ing"] == _segurando:
				volta = p["base"] + Vector3(0, 0.03, 0)
		var tw := f.create_tween()
		tw.tween_property(f, "position", volta, 0.15).set_ease(Tween.EASE_IN)
		tw.tween_callback(f.queue_free)
	_fantasma = null
	_segurando = ""


func _tremer(no: Node3D) -> void:
	var x := no.position.x
	var tw := no.create_tween()
	for k in 3:
		tw.tween_property(no, "position:x", x + 0.012, 0.035)
		tw.tween_property(no, "position:x", x - 0.012, 0.035)
	tw.tween_property(no, "position:x", x, 0.03)


# --- Som da estação: debruçado na bancada, a chapa e a fritadeira ao lado chiam alto ------------

var _chiado: AudioStreamPlayer


func _som_da_estacao(delta: float) -> void:
	var loja: Node = bancada.loja if bancada != null else null
	var fritando := false
	if loja != null:
		if loja.chapa != null and is_instance_valid(loja.chapa) and not loja.chapa.carnes.is_empty():
			fritando = true
		if loja.fritadeira != null and is_instance_valid(loja.fritadeira) and loja.fritadeira.fritando_algo():
			fritando = true
	var alvo := -4.0 if fritando and not _saindo else -60.0
	if _chiado == null:
		var c := Visuais.caminho("sfx", "carne_chapa")
		if not ResourceLoader.exists(c):
			return
		_chiado = AudioStreamPlayer.new()
		_chiado.name = "ChiadoEstacao"
		_chiado.stream = load(c)
		_chiado.volume_db = -60.0
		_chiado.finished.connect(func(): if _chiado.volume_db > -55.0: _chiado.play())  # loop
		add_child(_chiado)
	_chiado.volume_db = move_toward(_chiado.volume_db, alvo, delta * 40.0)
	if alvo > -55.0 and not _chiado.playing:
		_chiado.play()


func segurando() -> String:
	return _segurando


func _process(_delta: float) -> void:
	_som_da_estacao(_delta)
	if _cam == null or _saindo:
		return
	var mouse := get_viewport().get_mouse_position()
	# o que está na mão segue o mouse, flutuando em cima do tampo
	if _fantasma != null:
		var alvo := _no_tampo_do_mouse(mouse, _tampo() + 0.1)
		_fantasma.position = _fantasma.position.lerp(alvo, 0.45)
	# pote embaixo do mouse cresce e mostra o nome
	var sobre := -1 if _segurando != "" else pote_em(mouse)
	if sobre != _sobre:
		_sobre = sobre
		_atualizar_rotulos()
	for i in _potes.size():
		var no = _potes[i]["no"]
		if no is Node3D:
			var quer := 1.18 if i == _sobre else 1.0
			no.scale = no.scale.lerp(Vector3.ONE * quer, 0.3)
	_mira.visible = _sobre >= 0
	if _mira.visible:
		_mira.position = _potes[_sobre]["base"] + Vector3(0, 0.012, 0)
	# alvos piscando enquanto segura algo
	var alvo_agora := alvo_de(_segurando) if _segurando != "" else ""
	var pulso := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 160.0)
	for a in _alvos:
		var anel: MeshInstance3D = a["no"]
		anel.visible = a["nome"] == alvo_agora
		if anel.visible:
			((anel.mesh as TorusMesh).material as StandardMaterial3D).albedo_color.a = pulso
	# dica da faca
	var cortar: bool = not pizza and bancada.na_tabua != "" and not bancada.cortando
	_dica_faca.visible = cortar
	if cortar:
		_dica_faca.position = bancada._faca.position + Vector3(0, 0.09, 0)
		_dica_faca.scale = Vector3.ONE * (1.0 + 0.08 * sin(Time.get_ticks_msec() / 120.0))
	if Engine.get_process_frames() % 15 == 0:
		_atualizar_rotulos()
	Input.set_default_cursor_shape(Input.CURSOR_DRAG if _segurando != "" else (Input.CURSOR_POINTING_HAND if _sobre >= 0 or cortar else Input.CURSOR_ARROW))
