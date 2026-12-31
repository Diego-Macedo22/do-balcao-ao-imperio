class_name Carregamento
extends CanvasLayer
## A tela de carregamento, com o andamento de verdade: a barra anda pelo que já foi feito, nunca pelo relógio.
##   1. lê os modelos em segundo plano (metade da barra: arquivos lidos / arquivos que a loja usa);
##   2. monta a loja e a cidade um pedaço por quadro (Loja.respiro), sem o quadro de vários segundos que parecia travamento;
##   3. desenha a loja pronta por trás da tela até os quadros estabilizarem: é quando a placa de vídeo prepara os materiais.
## Quem usa: o menu (main.gd), a ida pra outra unidade (Viagem) e o laboratório (Laboratorio).

const FATIA_MS := 45  # quanto se trabalha antes de deixar a tela respirar (a barra anda a uns 15 quadros por segundo)
const PESO := {"ler": 0.15, "montar": 0.45, "aquecer": 0.40}  # medido no navegador
const LEVAS := 16  # em quantas partes a cena aparece pela primeira vez pra placa de vídeo
const DICAS := 14  # carga_dica_1 ... carga_dica_14
const TROCA_DICA := 6.0
const ARTE := "res://assets/ui/carga/%s.jpg"

var ramo := ""
var valor := 0.0  # 0 a 1, só cresce
var etapa := ""
var tempos: Dictionary = {}  # etapa -> ms, pra medir
var lentos: Array = []  # [etapa, fração, ms] dos pedaços que seguraram a tela por mais de 100 ms
var _pedaco := 0
var aquecidos: Array = []  # ms de cada quadro do aquecimento
var _barra: ProgressBar
var _pct: Label
var _texto: Label
var _dica: Label
var _icone: TextureRect
var _fundo: Control
var _ultimo := 0
var _relogio := 0.0
var _n_dica := 0
var _mostrado := 0.0


static func abrir(arvore: SceneTree, p_ramo: String, titulo: String, linhas: Array = []) -> Carregamento:
	var c := Carregamento.new()
	c.layer = 95
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	c.ramo = p_ramo
	arvore.root.add_child(c)
	c._montar_tela(titulo, linhas)
	return c


func _montar_tela(titulo: String, linhas: Array) -> void:
	var neg := Negocio.de(ramo)
	var cor := neg.cor()
	_fundo = ColorRect.new()
	(_fundo as ColorRect).color = Color("#2A1C16").lerp(cor, 0.18)
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundo.theme = Tema.criar()
	add_child(_fundo)
	var arte := ARTE % ramo
	if ResourceLoader.exists(arte):
		var foto := TextureRect.new()
		foto.texture = load(arte)
		foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fundo.add_child(foto)
		if not Acesso.calma:  # a foto chega devagarinho pra perto
			foto.pivot_offset = get_viewport().get_visible_rect().size / 2.0
			foto.create_tween().tween_property(foto, "scale", Vector2.ONE * 1.06, 14.0)
	var faixa := PanelContainer.new()
	var e := StyleBoxFlat.new()
	e.bg_color = Color(0.14, 0.09, 0.07, 0.88)
	e.border_color = cor
	e.border_width_top = 6
	e.content_margin_left = 48
	e.content_margin_right = 48
	e.content_margin_top = 18
	e.content_margin_bottom = 26
	faixa.add_theme_stylebox_override("panel", e)
	faixa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	faixa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_fundo.add_child(faixa)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	faixa.add_child(h)
	_icone = TextureRect.new()
	_icone.texture = Visuais.icone(str(neg.dados.get("icone", "acao_servir")))
	_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone.custom_minimum_size = Vector2(120, 120)
	_icone.pivot_offset = Vector2(60, 60)
	h.add_child(_icone)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	h.add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var nome := Tema.titulo(titulo, 38, Color("#FFF4E0"))
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.add_theme_constant_override("outline_size", 0)  # letra clara no escuro: o contorno creme borrava
	topo.add_child(nome)
	_pct = Tema.titulo("0%", 38, cor.lightened(0.35))
	_pct.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pct.add_theme_constant_override("outline_size", 0)  # letra clara no escuro: o contorno creme borrava
	topo.add_child(_pct)
	for l: String in linhas:
		if l != "":
			v.add_child(Tema.rotulo(l, 19, Color("#F3E2C7")))
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.step = 0.0
	_barra.custom_minimum_size.y = 22
	var trilho := StyleBoxFlat.new()
	trilho.bg_color = Color(1, 1, 1, 0.16)
	trilho.set_corner_radius_all(11)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = cor.lightened(0.12)
	cheio.set_corner_radius_all(11)
	_barra.add_theme_stylebox_override("background", trilho)
	_barra.add_theme_stylebox_override("fill", cheio)
	v.add_child(_barra)
	_texto = Tema.rotulo(Dados.t("carga_ler"), 18, Color("#D9B98E"))
	v.add_child(_texto)
	_n_dica = randi() % DICAS
	_dica = Tema.rotulo("", 21, Color("#FFF4E0"))
	_dica.custom_minimum_size.y = 58
	v.add_child(_dica)
	_nova_dica()


func _nova_dica() -> void:
	var propria := "carga_dica_%s_%d" % [ramo, _n_dica % 3 + 1]
	var usa_propria := _n_dica % 2 == 0 and Dados.t(propria) != propria
	_dica.text = Dados.t("carga_dica", {"d": Dados.t(propria if usa_propria else "carga_dica_%d" % (_n_dica % DICAS + 1))})
	_n_dica += 1


func _process(delta: float) -> void:
	if _barra == null:
		return
	_mostrado = maxf(_mostrado, lerpf(_mostrado, valor, minf(delta * 9.0, 1.0)))
	_barra.value = _mostrado
	_pct.text = "%d%%" % roundi(_mostrado * 100.0)
	if not Acesso.calma:
		_icone.rotation = sin(Time.get_ticks_msec() / 380.0) * 0.09
	_relogio += delta
	if _relogio > TROCA_DICA:
		_relogio = 0.0
		_nova_dica()


## Um pedaço ficou pronto. `f`: quanto da etapa já foi (0 a 1). Só espera um quadro quando a fatia de tempo acabou.
func passo(p_etapa: String, f: float) -> void:
	var agora := Time.get_ticks_msec()
	if _pedaco > 0 and agora - _pedaco > 100:
		lentos.append([p_etapa, snappedf(f, 0.01), agora - _pedaco])
	var base := 0.0
	for k: String in PESO:
		if k == p_etapa:
			break
		base += float(PESO[k])
	valor = maxf(valor, base + float(PESO.get(p_etapa, 0.0)) * clampf(f, 0.0, 1.0))
	if p_etapa != etapa:
		etapa = p_etapa
		tempos[etapa] = Time.get_ticks_msec()
		_texto.text = Dados.t("carga_" + etapa)
	if Time.get_ticks_msec() - _ultimo >= FATIA_MS:
		await get_tree().process_frame
		_ultimo = Time.get_ticks_msec()
	_pedaco = Time.get_ticks_msec()


## Lê, monta e aquece. Devolve a loja pronta, já na árvore e parada até a tela sair.
func carregar_loja(pai: Node) -> Loja:
	await get_tree().process_frame  # a tela aparece antes do primeiro trabalho
	await get_tree().process_frame
	# a loja pela metade não é desenhada atrás da tela: cada respiro da barra custava um quadro 3D inteiro da cidade
	get_viewport().disable_3d = true
	await _ler(recursos())
	var loja := Negocio.nova_loja()
	loja.carga = self
	loja.process_mode = Node.PROCESS_MODE_DISABLED  # ninguém anda numa loja pela metade
	pai.add_child(loja)
	if not loja.pronta:
		await loja.montada
	loja.carga = null
	# pra preparar os materiais o tamanho da imagem não importa: pequena, sai num instante
	var vp := get_tree().root
	vp.scaling_3d_scale = 0.25
	await passo("aquecer", 0.0)
	await _revelar(loja)
	await _aquecer(loja)
	Graficos.voltar_escala()
	return loja


func _exit_tree() -> void:
	if get_viewport() != null:
		get_viewport().disable_3d = false


## Os arquivos grandes que a loja da vez usa. O que faltar aqui não quebra nada: é lido na hora, como sempre.
func recursos() -> Array:
	var r := {}
	var guardar := func(c: String) -> void:
		var pronto := ModelosProntos.arquivo(c)  # já juntado na exportação: lê esse no lugar do .glb
		if pronto != "":
			r[pronto] = true
		elif c != "" and ResourceLoader.exists(c):
			r[c] = true
	if bool(Dados.cfg("cidade", {}).get("ligada", true)) and Cidade.disponivel():
		for c in [Cidade.CHAO, Cidade.LOJAS, Cidade.NIVEIS, Cidade.ATLAS, Cidade.COLISAO_CHAO] + Cidade.arquivos():
			guardar.call(c)
	var lay: Dictionary = Jogo.layout
	if lay.is_empty():
		lay = Dados.layout_inicial(Jogo.ramo)
	for e: Dictionary in lay.get("pecas", []):
		var cat := Dados.peca(str(e.get("id", "")))
		if not cat.is_empty():
			guardar.call(Visuais.caminho(str(cat.get("categoria", "loja")), str(cat.get("modelo", e["id"])), Jogo.ramo))
	guardar.call(Visuais.caminho("personagem", Jogo.personagem))
	for f in Jogo.funcionarios:
		guardar.call(Visuais.caminho("personagem", str(f.get("modelo", ""))))
	return r.keys()


func _ler(lista: Array) -> void:
	await passo("ler", 0.0)
	var falta: Array = lista.filter(func(c): return not Visuais.tem_cena(c) and not ResourceLoader.has_cached(c))
	var total := maxi(falta.size(), 1)
	var fora: Array = falta.duplicate()
	var lendo: Array = []
	var feitos := 0
	while not fora.is_empty() or not lendo.is_empty():
		while lendo.size() < 6 and not fora.is_empty():
			var c: String = fora.pop_front()
			if ResourceLoader.load_threaded_request(c) == OK:
				lendo.append(c)
			else:
				feitos += 1
		for c: String in lendo.duplicate():
			var como := ResourceLoader.load_threaded_get_status(c)
			if como == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			lendo.erase(c)
			feitos += 1
			if como == ResourceLoader.THREAD_LOAD_LOADED:
				var res := ResourceLoader.load_threaded_get(c)
				if res is PackedScene:
					Visuais.guardar_cena(c, res)
				else:
					_segura.append(res)
		valor = maxf(valor, float(PESO["ler"]) * feitos / total)
		await get_tree().process_frame
	_ultimo = Time.get_ticks_msec()


var _segura: Array = []  # o que foi lido e a loja ainda vai usar


## A loja pronta é desenhada por trás: os materiais compilam aqui. Sai quando três quadros seguidos ficam leves (ou em 40).
## Antes, uma câmera olha em volta de quatro lugares, com uma amostra de cada efeito na frente: a placa só prepara o que já
## apareceu na tela, e a primeira virada de câmera travava o jogo por mais de um segundo.
func _aquecer(loja: Loja) -> void:
	await _olhar_em_volta(loja)  # com a loja ainda parada: ninguém entra nem anda enquanto a tela está fechada
	loja.process_mode = Node.PROCESS_MODE_INHERIT
	var bons := 0
	var antes := 0
	for k in 40:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		# leve, ou pelo menos igual ao anterior (aparelho lento não vai melhorar esperando mais)
		var levou := Time.get_ticks_msec() - t
		aquecidos.append(levou)
		bons = bons + 1 if levou < 60 or absi(levou - antes) < antes * 0.15 else 0
		antes = levou
		valor = maxf(valor, 1.0 - float(PESO["aquecer"]) * 0.1 * (1.0 - maxf(k / 40.0, bons / 3.0)))
		if bons >= 3:
			break
	valor = 1.0


## O primeiro quadro em 3D prepara todos os materiais de uma vez: no navegador eram 10 segundos com a barra parada, parecendo
## travamento. A cena aparece em levas: a mesma conta, em pedaços, com a barra andando.
## Some só o desenho, direto no servidor de vídeo: o `visible` dos nós não muda, porque a loja já está viva e pergunta por ele (cadeira
## escondida não recebe freguês, esteira escondida sai da rede).
func _revelar(loja: Loja) -> void:
	var nos: Array[Node3D] = []
	for n in loja.get_children():
		if n is Cidade:
			for m in n.get_children():
				if m is Node3D and (m as Node3D).visible:
					nos.append(m)
		elif n is Node3D and not n is Light3D and not n is Ceu and (n as Node3D).visible and not n.is_ancestor_of(get_viewport().get_camera_3d()):
			nos.append(n)
	var desenhos: Array = []  # o que cada nó desenha
	for n in nos:
		var d := n.find_children("*", "VisualInstance3D", true, false)
		if n is VisualInstance3D:
			d.append(n)
		_mostrar(d, false)
		desenhos.append(d)
	get_viewport().disable_3d = false
	var por_leva := maxi(1, ceili(nos.size() / float(LEVAS)))
	for i in range(0, nos.size(), por_leva):
		for k in range(i, mini(i + por_leva, nos.size())):
			_mostrar(desenhos[k], true)
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		aquecidos.append(Time.get_ticks_msec() - t)
		valor = maxf(valor, 1.0 - float(PESO["aquecer"]) * (1.0 - 0.55 * (i + por_leva) / nos.size()))


static func _mostrar(quais: Array, sim: bool) -> void:
	for v in quais:
		if is_instance_valid(v) and (v as Node).is_inside_tree():
			RenderingServer.instance_set_visible((v as VisualInstance3D).get_instance(), sim and (v as Node3D).is_visible_in_tree())


func _olhar_em_volta(loja: Loja) -> void:
	var de := get_viewport().get_camera_3d()
	if de == null or not is_instance_valid(loja.jogador):
		return
	var palco := Node3D.new()
	palco.name = "Aquecimento"
	palco.process_mode = Node.PROCESS_MODE_ALWAYS
	loja.add_child(palco)
	var cam := Camera3D.new()
	cam.fov = 95.0
	cam.near = de.near
	cam.far = de.far
	palco.add_child(cam)
	cam.current = true
	var olho := loja.jogador.global_position + Vector3.UP * 1.5
	var amostras := Node3D.new()
	cam.add_child(amostras)
	amostras.position = Vector3(0, 0, -2.5)
	loja.construcao.amostra(amostras)
	amostras.add_child(MiniJogo.anel(0.1, 0.02, Color(1, 1, 1, 0.5), 2))
	var realce := MeshInstance3D.new()
	realce.mesh = BoxMesh.new()
	(realce.mesh as BoxMesh).size = Vector3.ONE * 0.1
	realce.material_override = RealceObjeto.material()
	amostras.add_child(realce)
	if QueimaFogos.hoje() >= 0:
		var fogo: MultiMeshInstance3D = QueimaFogos.boca(amostras)["no"]
		QueimaFogos.por_pontos(fogo.multimesh, QueimaFogos.figura("bola"))
		fogo.visible = true
		fogo.scale = Vector3.ONE * 0.02
	if loja is LojaVarejo:  # o que os minijogos das bancadas têm de seu: peça lisa, película, marca no chão, letreiro e o monte de cabelo
		for v: Node3D in [Forma.caixa(Vector3.ONE * 0.1, Color.WHITE), Forma.caixa(Vector3.ONE * 0.1, Color(1, 1, 1, 0.5)), MiniJogo.letreiro("★ 1")]:
			amostras.add_child(v)
		if Jogo.ramo == "salao":
			var tufo := BonecoSalao.monte(BonecoSalao.bola_barata(0.05), 2)
			amostras.add_child(tufo)
			BonecoSalao.por(tufo, 0, Vector3.ZERO, Vector3.ONE, Color.WHITE)
	if loja is LojaQuiosque:  # opaco e vidro dos modelos da praia: o primeiro lixo e o primeiro copo
		for id: String in ["lixo_copo", "tulipa", "copo_prateleira"]:
			var v := ModelosPraia.peca(id)
			v.scale = Vector3.ONE * 0.3
			amostras.add_child(v)
	var tralha := CoisasBigode.fazer("assinatura")  # o Seu Bigode chega com as coisas dele: o material já está pronto
	tralha.scale = Vector3.ONE * 0.2
	amostras.add_child(tralha)
	if loja.drive != null and loja.drive.ativo():  # o primeiro carro não pode travar a tela
		for id: String in CarroDrive.MODELOS:
			if ResourceLoader.exists(CarroDrive.caminho(id)):
				var c: Node3D = (load(CarroDrive.caminho(id)) as PackedScene).instantiate()
				amostras.add_child(c)
				c.scale = Vector3.ONE * 0.05
	if loja.patio != null and loja.patio.total() > 0:  # nem o primeiro freguês que vem de carro
		var chao := loja.patio._malha.duplicate() as MeshInstance3D
		var luzes := loja.patio._luzes.duplicate() as MultiMeshInstance3D
		for n: Node3D in [chao, luzes]:
			amostras.add_child(n)
			n.scale = Vector3.ONE * 0.03
	if loja is LojaCorreios:  # a borracha das esteiras e a caixa que anda nela
		for m: Mesh in [RedeEsteiras.amostra(), RedeEsteiras.malha_do_grupo("corpo_p")]:
			var am := MeshInstance3D.new()
			am.mesh = m
			amostras.add_child(am)
	var lugares: Array = [olho, olho] if is_instance_valid(loja.dia_zero) else [olho]
	if is_instance_valid(loja.porta):
		lugares.append(Vector3(loja.porta.global_position.x, olho.y, loja.porta.global_position.z + 2.5))
		lugares.append(Vector3(loja.porta.global_position.x, olho.y, loja.porta.global_position.z + 7.0))
		lugares.append(Vector3(loja.porta.global_position.x, olho.y, loja.porta.global_position.z - 2.0))
	var no_breu := is_instance_valid(loja.dia_zero)  # Dia 0: a loja acesa também tem de estar pronta
	if no_breu:
		loja.acender_luzes(true)
	for k in lugares.size() * 4:
		if no_breu and k == 4:
			loja.acender_luzes(false)
		cam.global_position = lugares[k / 4]
		cam.rotation = Vector3(-0.12, (k % 4) * PI / 2.0, 0)
		if k == 0:
			for f: Callable in [Efeitos.poeira, Efeitos.brilho, Efeitos.coracoes, Efeitos.moedas]:
				f.call(palco, amostras.global_position)
			for q in 3:  # a partícula só nasce no quadro seguinte
				await get_tree().process_frame
		if is_instance_valid(de) and not cam.current:
			cam.current = true  # a câmera do jogo se escolheu de novo
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		aquecidos.append(Time.get_ticks_msec() - t)
		valor = maxf(valor, 1.0 - float(PESO["aquecer"]) * (0.45 - 0.35 * k / (lugares.size() * 4.0)))
	if is_instance_valid(de):
		de.current = true
	palco.queue_free()


func fechar() -> void:
	_mostrado = 1.0
	_segura.clear()
	var tw := create_tween()
	tw.tween_interval(0.12)
	tw.tween_property(_fundo, "modulate:a", 0.0, 0.4)
	tw.tween_callback(queue_free)
