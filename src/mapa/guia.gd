class_name Guia
extends Node3D
## O navegador do jogo: sabe pra onde o jogador quer ir, por que ruas, o que vem na próxima esquina e quando chegou.
## - Destino: o que ele escolheu no mapa (fica no save, em Jogo.extra("mapa")). Sem escolha, o que o jogo está pedindo agora:
##   o evento ou a missão seguida, o pacote mais perto da bolsa dos Correios, a kitnet que a Dona Lurdes deixou.
## - O alvo é sempre o nó de verdade (a porta, a pessoa), lido na hora: se ele anda, o guia anda junto.
## - A rota (RuasCidade) só é refeita quando ele sai dela, quando o alvo muda ou quando muda de unidade.
## - Na rua: um facho de luz no destino, que se vê por cima dos prédios, a plaquinha com a distância e setas no asfalto.

signal mudou  # destino novo, ou acabou
signal chegou(ref: String)

const RELOGIO := 0.2
const FORA := 15.0  # m longe da linha: errou o caminho
const DE_NOVO := 1.2  # s entre uma conta e outra
const SETAS := 12
const PASSO_SETA := 6.0  # m entre as setas do chão
const PERTO_DO_ALVO := 9.0  # aqui já se vê a porta: as setas e o facho saem da frente

var loja: Loja
var destino: Dictionary = {}  # LugaresMapa; {} = nenhum
var automatico := false  # veio do jogo, não da escolha do jogador
var rota: Dictionary = {}  # RuasCidade.rota
var manobras: Array = []
var andado := 0.0  # m da rota que já ficaram pra trás

var _t := 0.0
var _desde := 99.0
var _pos_da_rota := Vector3.INF
var _facho: MeshInstance3D
var _placa: Node3D
var _metros: Label3D
var _nome: Label3D
var _pino: Sprite3D
var _setas: MultiMeshInstance3D
var _setas_em := -1.0
var _silencio := 0.0


func _ready() -> void:
	name = "Guia"
	process_priority = 5  # depois do jogador e da moto
	_montar_na_rua()


static func estado() -> Dictionary:
	var e := Jogo.extra("mapa")
	if not e.has("destino"):
		e.merge({"destino": "", "calados": [], "zoom": 1, "norte": false, "setas": true})
	return e


func ativo() -> bool:
	return is_instance_valid(loja) and loja.pronta and loja.cidade != null and is_instance_valid(loja.jogador)


# --- Pra onde ---------------------------------------------------------------------------------

## O jogador escolheu este lugar.
func definir(ref: String, avisar := true) -> void:
	var e := estado()
	e["destino"] = ref
	(e["calados"] as Array).erase(ref)
	_atualizar_destino(true)
	if avisar and not destino.is_empty():
		Visuais.tocar("mapa_abrir")
		Eventos.avisar(Dados.t("rota_tracada", {"nome": destino["nome"]}), "info")


## Desliga a rota de agora. A que veio do jogo (missão, kitnet) fica calada até ser escolhida de novo.
func cancelar() -> void:
	if destino.is_empty():
		return
	var e := estado()
	if not (e["calados"] as Array).has(destino["ref"]):
		(e["calados"] as Array).append(destino["ref"])
	e["destino"] = ""
	_atualizar_destino(true)


func _do_jogo() -> Dictionary:
	var calados: Array = estado()["calados"]
	var candidatos := []
	if loja.mundo_vivo != null and loja.mundo_vivo.ativo():
		var alvo = loja.mundo_vivo.alvo()
		if alvo != null:
			candidatos.append(_da_missao(alvo))
	var el := LugaresMapa.entrega_local(loja)
	if el != null:
		var no := el.mais_perto()
		if no != null:
			candidatos.append(LugaresMapa.achar("pacote:%d" % int(el._gente.find_key(no)), loja))
	if Casa.pino_na_porta():
		candidatos.append(LugaresMapa.achar("casa:" + Casa.atual(), loja))
	for c: Dictionary in candidatos:
		if not c.is_empty() and not calados.has(c["ref"]):
			return c
	return {}


## O alvo da missão seguida ou do evento. Na loja mesmo não se traça rota.
func _da_missao(alvo: Vector3) -> Dictionary:
	if loja.retangulo_lote().grow(6.0).has_point(Vector2(alvo.x, alvo.z)):
		return {}
	var ev := loja.mundo_vivo.evento
	var id := "" if ev != null else str(Missoes.estado()["seguindo"])
	var nome: String = Dados.t("mv_ev_" + ev.id) if ev != null else Missoes.titulo(id)
	return {"ref": "seguida:" + (ev.id if ev != null else id), "cat": "missoes", "icone": "missao", "cor": LugaresMapa.CORES["missoes"] if ev != null else Missoes.cor(id),
		"nome": nome, "sub": "", "pos": alvo, "peso": 3, "chegar": 0.0, "pino": str(ev.cfg["icone"]) if ev != null else "pino_" + Missoes.icone(id)}


func _atualizar_destino(ja := false) -> void:
	if not ativo():
		return
	var e := estado()
	var novo := {}
	var do_jogo := false
	if str(e["destino"]) != "":
		novo = LugaresMapa.achar(str(e["destino"]), loja)
		if novo.is_empty():
			e["destino"] = ""  # o pacote foi entregue, a missão acabou
	if novo.is_empty():
		novo = _do_jogo()
		do_jogo = true
	var outro: bool = str(novo.get("ref", "")) != str(destino.get("ref", ""))
	destino = novo
	automatico = do_jogo and not novo.is_empty()
	if outro:
		rota = {}
		manobras = []
		andado = 0.0
		_setas_em = -1.0
	if outro or ja:
		if not destino.is_empty():
			_tracar()
		_mostrar_na_rua()
		mudou.emit()


# --- Por onde ---------------------------------------------------------------------------------

func _eu() -> Vector3:
	var p := loja.jogador.global_position
	# de dentro da loja (ou de casa) a rota sai da porta
	if loja.casas != null and loja.casas.dentro():
		return (loja.casas.portas[Casa.atual()] as Node3D).to_global(Vector3(0, 0, 0.9))
	var lote := loja.retangulo_lote()
	return Vector3(0, 0, lote.end.y + 1.0) if lote.has_point(Vector2(p.x, p.z)) else p


## O lote da nossa loja no mapa: a cidade deixa o lugar vazio, mas pra quem está na rua ele é parede.
static func lote_no_mapa(p_loja: Loja) -> PackedVector2Array:
	var l := p_loja.retangulo_lote()
	var r := PackedVector2Array()
	for q: Vector2 in [l.position, Vector2(l.end.x, l.position.y), l.end, Vector2(l.position.x, l.end.y)]:
		r.append(MapaCidade.para_o_mapa(Vector3(q.x, 0, q.y), p_loja))
	return r


## Tudo que foi construído no jogo e a foto da cidade não tem: a nossa loja, a matriz (pra quem está numa filial), as
## outras unidades e as obras. O caminho dá a volta neles e o mapa desenha o telhado.
static func lotes_no_mapa(p_loja: Loja) -> Array:
	var r := [lote_no_mapa(p_loja)]
	var marcas: Dictionary = MapaCidade.dados()["marcas"]
	if Imperio.atual() != Imperio.MATRIZ:
		r.append(_retangulo(marcas[Imperio.terreno_da_matriz()], Rect2(-7, -14, 14, 13) if Imperio.terreno_da_matriz() == "loja" else Rect2(-7, -8.4, 14, 15.4)))
	for id: String in Imperio.meus_terrenos():
		if id != Imperio.atual() and marcas.has(id) and Imperio.situacao(id) in ["obra", "filial"]:
			r.append(_retangulo(marcas[id], Rect2(-7, -8.4, 14, 15.4)))
	return r


## Um retângulo no chão de um marcador (a frente é +Z), virado em mapa.
static func _retangulo(marca: Array, q: Rect2) -> PackedVector2Array:
	var t := Transform2D(-float(marca[3]), Vector2(marca[0], marca[2]))
	return t * PackedVector2Array([q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)])


func _tracar() -> void:
	_desde = 0.0
	_pos_da_rota = destino["pos"]
	rota = RuasCidade.rota(MapaCidade.para_o_mapa(_eu(), loja), MapaCidade.para_o_mapa(destino["pos"], loja), lotes_no_mapa(loja))
	manobras = RuasCidade.manobras(rota) if not rota.is_empty() else []
	andado = 0.0
	_setas_em = -1.0


## Metros que faltam, pelo caminho (ou em linha reta, sem rota).
func falta() -> float:
	if destino.is_empty():
		return 0.0
	if rota.is_empty():
		return _reta()
	return maxf(float(rota["m"]) - andado, 0.0) if _reta() > 12.0 else _reta()


func _reta() -> float:
	var d: Vector3 = destino["pos"] - loja.jogador.global_position
	return Vector2(d.x, d.z).length()


## A próxima manobra: {tipo, rua, em: metros até ela}.
func proxima() -> Dictionary:
	for m: Dictionary in manobras:
		if float(m["m"]) > andado + 3.0 and m["tipo"] != "frente":
			return {"tipo": m["tipo"], "rua": m["rua"], "em": float(m["m"]) - andado}
	return {"tipo": "chegada", "rua": "", "em": falta()} if not destino.is_empty() else {}


## O que falta da rota, em pontos do mapa, a partir de onde se está.
func adiante() -> PackedVector2Array:
	var r := PackedVector2Array()
	if rota.is_empty():
		return r
	var pts: PackedVector2Array = rota["pts"]
	r.append(RuasCidade.ponto_a(pts, andado))
	var m := 0.0
	for i in range(1, pts.size()):
		m += pts[i - 1].distance_to(pts[i])
		if m > andado + 0.5:
			r.append(pts[i])
	return r


func _process(delta: float) -> void:
	if not ativo():
		visible = false
		return
	visible = true
	_desde += delta
	_silencio = maxf(0.0, _silencio - delta)
	_animar(delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = RELOGIO
	_atualizar_destino()
	if destino.is_empty():
		return
	var eu := MapaCidade.para_o_mapa(_eu(), loja)
	if (destino["pos"] as Vector3).distance_to(_pos_da_rota) > 5.0 and _desde > DE_NOVO:
		_tracar()
	elif not rota.is_empty():
		var p := RuasCidade.progresso(rota["pts"], eu, andado)
		if float(p["d"]) > FORA and _desde > DE_NOVO:
			_tracar()
		elif float(p["d"]) <= FORA:
			andado = p["m"]
	elif _desde > 4.0:
		_tracar()
	_conferir_chegada()
	_mostrar_na_rua()


## Entrou em casa: quem seguia a rota até a porta dela chegou.
func entrou_em_casa() -> void:
	if str(estado()["destino"]) == "casa:" + Casa.atual():
		estado()["destino"] = ""
	_atualizar_destino(true)


func _conferir_chegada() -> void:
	var fora := loja.casas == null or not loja.casas.dentro()
	if not fora or float(destino["chegar"]) <= 0.0 or _reta() > float(destino["chegar"]):
		return
	if automatico:
		return  # a missão, o pacote e a porta de casa sabem quando acabaram
	var ref := str(destino["ref"])
	var nome := str(destino["nome"])
	if ref == "casa:" + Casa.atual() and Casa.pino_na_porta():
		return  # só acaba quando ele entra
	estado()["destino"] = ""
	Visuais.tocar("contratou")
	Eventos.avisar(Dados.t("rota_chegou", {"nome": nome}), "bom")
	chegou.emit(ref)
	_atualizar_destino(true)


# --- Na rua -----------------------------------------------------------------------------------

func _montar_na_rua() -> void:
	_facho = MeshInstance3D.new()
	_facho.name = "Facho"
	_facho.mesh = _malha_do_facho()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	mat.no_depth_test = false
	_facho.material_override = mat
	_facho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_facho)
	_placa = Node3D.new()
	_placa.name = "Placa"
	add_child(_placa)
	_pino = Sprite3D.new()
	_metros = Label3D.new()
	_nome = Label3D.new()
	for s: SpriteBase3D in [_pino]:
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pino.fixed_size = true
	_pino.no_depth_test = true
	_pino.shaded = false
	_pino.render_priority = 10
	_pino.pixel_size = 0.0005
	_placa.add_child(_pino)
	for l: Label3D in [_metros, _nome]:
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.fixed_size = true
		l.no_depth_test = true
		l.font = Tema.fonte(true)
		l.font_size = 40
		l.outline_size = 14
		l.pixel_size = 0.0007
		l.outline_modulate = Color(0.16, 0.09, 0.05, 0.92)
		l.render_priority = 11
		l.outline_render_priority = 10
		_placa.add_child(l)
	_metros.offset = Vector2(0, -52)
	_nome.font_size = 30
	_nome.offset = Vector2(0, -92)
	_setas = MultiMeshInstance3D.new()
	_setas.name = "Setas"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _malha_da_seta()
	mm.instance_count = SETAS
	mm.visible_instance_count = 0
	_setas.multimesh = mm
	var ms := StandardMaterial3D.new()
	ms.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ms.vertex_color_use_as_albedo = true
	ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ms.cull_mode = BaseMaterial3D.CULL_DISABLED
	ms.render_priority = 1
	_setas.material_override = ms
	_setas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_setas)
	_facho.visible = false  # nasce apagado: sem destino, _mostrar_na_rua nem chega a ser chamado
	_placa.visible = false


## Um cone fino de 70 m: forte no pé, some no alto.
static func _malha_do_facho() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := 14
	var aneis := [[0.0, 1.15, 0.62], [5.0, 1.0, 0.42], [28.0, 0.85, 0.24], [70.0, 0.6, 0.0]]
	for i in faces:
		var a := TAU * i / faces
		var b := TAU * (i + 1) / faces
		for k in aneis.size() - 1:
			var p: Array = aneis[k]
			var q: Array = aneis[k + 1]
			var v := [Vector3(cos(a) * p[1], p[0], sin(a) * p[1]), Vector3(cos(b) * p[1], p[0], sin(b) * p[1]), Vector3(cos(b) * q[1], q[0], sin(b) * q[1]), Vector3(cos(a) * q[1], q[0], sin(a) * q[1])]
			for x: Array in [[0, p[2]], [1, p[2]], [2, q[2]], [0, p[2]], [2, q[2]], [3, q[2]]]:
				st.set_color(Color(1, 1, 1, x[1]))
				st.add_vertex(v[x[0]])
	return st.commit()


## Uma divisa deitada no asfalto, com a ponta pra -Z.
static func _malha_da_seta() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for camada: Array in [[1.22, 0.0, Color(0.25, 0.12, 0.06, 0.55)], [1.0, 0.012, Color.WHITE]]:
		var k: float = camada[0]
		var y: float = camada[1]
		var g := 0.12 * (k - 1.0) / 0.22
		var pts := [Vector3(0, y, -0.85 - g), Vector3(1.05 * k, y, 0.25), Vector3(1.05 * k, y, 0.85 + g), Vector3(0, y, -0.25 + g), Vector3(-1.05 * k, y, 0.85 + g), Vector3(-1.05 * k, y, 0.25)]
		for t: Array in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5]]:
			for i: int in t:
				st.set_color(camada[2])
				st.add_vertex(pts[i])
	return st.commit()


func _mostrar_na_rua() -> void:
	var dentro := loja.casas != null and loja.casas.dentro() or loja.rival != null and loja.rival.visitante != null
	var tem := not destino.is_empty() and not dentro and loja.modo_obra == null
	var d := _reta() if tem else 0.0
	_facho.visible = tem and d > PERTO_DO_ALVO
	_placa.visible = tem and d > PERTO_DO_ALVO * 0.6 and not _na_loja()
	if tem:
		var p: Vector3 = destino["pos"]
		_facho.global_position = p
		(_facho.material_override as StandardMaterial3D).albedo_color = Color(destino["cor"].lightened(0.15), clampf((d - PERTO_DO_ALVO) / 12.0, 0.0, 1.0))
		_placa.global_position = p + Vector3(0, clampf(d * 0.06, 2.9, 16.0), 0)
		_pino.texture = _textura_do_pino()
		_metros.text = distancia_curta(falta())
		_nome.text = str(destino["nome"])
	_por_setas(tem and bool(estado()["setas"]) and not _na_loja() and d > PERTO_DO_ALVO)


func _na_loja() -> bool:
	var p := loja.jogador.global_position
	return loja.retangulo_lote().has_point(Vector2(p.x, p.z))


func _textura_do_pino() -> Texture2D:
	return PinoMapa.textura(destino)


## As divisas ficam paradas no asfalto (de 6 em 6 metros da rota) e a luz corre por elas: nada escorrega junto com o jogador.
func _por_setas(mostra: bool) -> void:
	var mm := _setas.multimesh
	if not mostra or rota.is_empty():
		mm.visible_instance_count = 0
		_setas_em = -1.0
		return
	var primeira := ceilf((andado + 4.0) / PASSO_SETA)
	if primeira == _setas_em:
		return
	_setas_em = primeira
	var espaco := get_world_3d().direct_space_state
	var enc := MapaCidade.encaixe(loja)
	var pts: PackedVector2Array = rota["pts"]
	var total := float(rota["m"])
	var n := 0
	for i in SETAS:
		var m := (primeira + i) * PASSO_SETA
		if m > total - 2.0:
			break
		var a := enc * _no_chao(RuasCidade.ponto_a(pts, m - 1.2))
		var b := enc * _no_chao(RuasCidade.ponto_a(pts, m + 1.2))
		var meio := (a + b) / 2.0
		if a.distance_to(b) < 0.3:
			continue
		var y := Chao.altura(espaco, meio, meio.y + 2.5, meio.y - 2.5)
		if is_nan(y):
			continue
		var ya := Chao.altura(espaco, a, meio.y + 2.5, meio.y - 2.5)
		var yb := Chao.altura(espaco, b, meio.y + 2.5, meio.y - 2.5)
		a.y = y if is_nan(ya) or absf(ya - y) > 0.5 else ya
		b.y = y if is_nan(yb) or absf(yb - y) > 0.5 else yb
		meio.y = maxf(y, (a.y + b.y) / 2.0) + 0.045
		mm.set_instance_transform(n, Transform3D(Basis.looking_at(b - a, Vector3.UP), meio))
		n += 1
	mm.visible_instance_count = n


static func _no_chao(q: Vector2) -> Vector3:
	return Vector3(q.x, 0.2, q.y)


var _pulso := 0.0


func _animar(delta: float) -> void:
	var mm := _setas.multimesh
	if mm.visible_instance_count > 0:
		_pulso = fmod(_pulso + (0.0 if Acesso.calma else delta * 9.0), SETAS + 3.0)
		var cor: Color = destino.get("cor", Tema.DESTAQUE)
		for i in mm.visible_instance_count:
			var luz := clampf(1.0 - absf(i - _pulso) / 2.0, 0.0, 1.0)
			mm.set_instance_color(i, Color(cor.lightened(0.12 + 0.55 * luz), (0.88 if Acesso.calma else 0.62 + 0.36 * luz) * (1.0 - 0.6 * float(i) / SETAS)))
	if _facho.visible and not Acesso.calma:
		var k := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 260.0)
		_facho.scale = Vector3(k, 1, k)


## "340 m", "1,2 km" (o ponto e a vírgula são os da língua).
static func distancia_curta(m: float) -> String:
	if m < 20.0:
		return "%d m" % ceili(m)
	if m < 1000.0:
		return "%d m" % (roundi(m / 10.0) * 10 if m > 100.0 else roundi(m / 5.0) * 5)
	var t := "%.1f km" % (m / 1000.0)
	return t if Dados.idioma == "en" else t.replace(".", ",")
