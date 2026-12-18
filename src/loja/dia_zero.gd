class_name DiaZero
extends Node3D
## Dia 0 (pedido do Diego, 18/12): o jogador chega numa lanchonete abandonada. Luzes apagadas, chão
## sujo, teias nos cantos e mofo nas paredes. Ele acha a vassoura e o balde com pano encostados no canto
## da cozinha, acende a luz no interruptor da entrada, limpa tudo e monta os móveis que esperam em
## caixas no salão (Jogo.encomendas). Com tudo pronto, a porta vira "Abrir no Dia 1".
## Texturas de sujeira, teia e mofo são geradas aqui até a Marin mandar as dela (assets/texturas/dia0/).

const SUJEIRAS := 12
const TEIAS := [  # cantos perto do teto: (x, z) do canto e pra onde a teia olha (centro da sala)
	[Vector3(-5.85, 2.62, -4.85), Vector3(1, 0, 1)], [Vector3(5.85, 2.62, -4.85), Vector3(-1, 0, 1)],
	[Vector3(-5.85, 2.62, 6.85), Vector3(1, 0, -1)], [Vector3(5.85, 2.62, 6.85), Vector3(-1, 0, -1)],
	[Vector3(-5.85, 2.62, -1.95), Vector3(1, 0, 1)], [Vector3(5.85, 2.62, -1.65), Vector3(-1, 0, -1)],
]
const MOFOS := [  # de onde sai o raio (dentro) e pra onde vai (a parede que ele acha)
	[Vector3(-3.6, 1.9, -3.2), Vector3(0, 0, -1)], [Vector3(2.6, 0.7, -3.2), Vector3(0, 0, -1)],
	[Vector3(-3.0, 1.5, 3.0), Vector3(-1, 0, 0)], [Vector3(3.0, 0.8, 4.6), Vector3(1, 0, 0)],
	[Vector3(-2.8, 2.1, 5.0), Vector3(0, 0, 1)], [Vector3(4.2, 1.7, 0.6), Vector3(0, 0, -1)],
]
const AREA_SALAO := Rect2(-5.2, 0.8, 10.4, 5.6)
const AREA_COZINHA := Rect2(-5.2, -4.2, 10.4, 1.9)

var loja: Loja
var luz_acesa := false
var teias: Array = []
var mofos: Array = []
var _po: Array = []  # manchas de pó no chão (somem conforme varre)
var _sujeira_inicial := 1
var _cartao: PanelContainer
var _texto: Label
var _relogio := 0.0
var _avisou_pronto := false
var _rng := RandomNumberGenerator.new()
static var _tex: Dictionary = {}


func iniciar(p_loja: Loja) -> void:
	loja = p_loja
	name = "DiaZero"
	_rng.seed = 2026
	loja.acender_luzes(false)
	for i in SUJEIRAS:
		var s := Sujeira.new()
		s.name = "Sujeira"
		loja.add_child(s)
		s.preparar(loja, "sujeira")
		var area := AREA_SALAO if i % 3 != 0 else AREA_COZINHA
		s.position = Vector3(_rng.randf_range(area.position.x, area.end.x), 0, _rng.randf_range(area.position.y, area.end.y))
		loja.sujeiras.append(s)
	_sujeira_inicial = loja.sujeiras.size()
	for i in 9:
		var area := AREA_SALAO if i % 2 == 0 else AREA_COZINHA
		var po := _quad(textura("po"), Vector2.ONE * _rng.randf_range(1.2, 2.2))
		po.rotation = Vector3(-PI / 2.0, _rng.randf() * TAU, 0)
		po.position = Vector3(_rng.randf_range(area.position.x, area.end.x), 0.012 + i * 0.001, _rng.randf_range(area.position.y, area.end.y))
		add_child(po)
		_po.append(po)
	for t in TEIAS:
		var a := Abandono.new()
		a.criar(self, "teia", t[0], t[1])
		teias.append(a)
	_montar_cartao()
	Eventos.avisar(Dados.t("dia0_chegada"), "info")
	# paredes e interruptor: espera a física enxergar as paredes recém-montadas pros raios acharem a parede
	await get_tree().physics_frame
	await get_tree().physics_frame
	_interruptor()
	var espaco := get_world_3d().direct_space_state
	for m in MOFOS:
		var q := PhysicsRayQueryParameters3D.create(m[0], m[0] + (m[1] as Vector3) * 6.0, 1)
		var hit := espaco.intersect_ray(q)
		if hit.is_empty():
			continue
		var a := Abandono.new()
		a.criar(self, "mofo", hit["position"], hit["normal"])
		mofos.append(a)


## O que ainda falta: {"luz", "sujeira", "teias", "mofo", "moveis"} (0 = feito).
func pendencias() -> Dictionary:
	var montando := 1 if loja.construcao != null and loja.construcao.carregando() else 0
	return {"luz": 0 if luz_acesa else 1, "sujeira": loja.sujeiras.size(), "teias": teias.size(),
		"mofo": mofos.size(), "moveis": Jogo.encomendas.size() + montando}


func pronto() -> bool:
	for v in pendencias().values():
		if int(v) > 0:
			return false
	return true


func acao_porta() -> String:
	if pronto():
		return Dados.t("dia0_acao_abrir")
	return "!" + Dados.t("dia0_falta")


func interagir_porta() -> void:
	if not pronto():
		Eventos.avisar(Dados.t("dia0_falta"), "ruim")
		return
	loja.concluir_dia_zero()


func acender() -> void:
	if luz_acesa:
		return
	luz_acesa = true
	Visuais.tocar("pegar")
	loja.acender_luzes(true, true)
	Eventos.avisar(Dados.t("dia0_luz"), "bom")


func limpou(a: Abandono) -> void:
	teias.erase(a)
	mofos.erase(a)
	_conferir()


func _process(delta: float) -> void:
	# o pó do chão some junto com a sujeira varrida
	var f := clampf(float(loja.sujeiras.size()) / maxf(1.0, float(_sujeira_inicial)), 0.0, 1.0)
	for po in _po:
		var m := (po as MeshInstance3D).material_override as StandardMaterial3D
		m.albedo_color.a = lerpf(m.albedo_color.a, f, minf(1.0, delta * 3.0))
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 0.3
		_conferir()


func _conferir() -> void:
	if _texto == null:
		return
	var p := pendencias()
	var linhas: Array = []
	for k in ["luz", "sujeira", "teias", "mofo", "moveis"]:
		var n := int(p[k])
		linhas.append(("✔ " if n == 0 else "• ") + Dados.t("dia0_item_" + k, {"n": n}))
	_texto.text = "\n".join(linhas)
	if pronto() and not _avisou_pronto:
		_avisou_pronto = true
		Visuais.tocar("comemoracao")
		Eventos.avisar(Dados.t("dia0_pronto"), "bom")


func _montar_cartao() -> void:
	_cartao = PanelContainer.new()
	_cartao.name = "CartaoDia0"
	_cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.theme = Tema.criar()
	_cartao.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_cartao.position = Vector2(-380, 110)
	_cartao.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var v := VBoxContainer.new()
	_cartao.add_child(v)
	v.add_child(Tema.rotulo(Dados.t("dia0_titulo"), 24, Tema.DESTAQUE))
	_texto = Tema.rotulo("", 18)
	v.add_child(_texto)
	loja.hud.add_child(_cartao)
	_cartao.offset_left = -360
	_cartao.offset_right = -24
	_cartao.offset_top = 120


func sair() -> void:
	if _cartao != null:
		_cartao.queue_free()
	queue_free()


## Interruptor ao lado da porta, por dentro: acende as luminárias (piscam antes, lâmpada velha).
func _interruptor() -> void:
	var origem := Vector3(1.6, 1.25, 5.6)
	var q := PhysicsRayQueryParameters3D.create(origem, origem + Vector3(0, 0, 3), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var pos: Vector3 = hit["position"] if not hit.is_empty() else Vector3(1.6, 1.25, 6.9)
	var a := Abandono.new()
	a.criar(self, "interruptor", pos, Vector3(0, 0, -1))


func _quad(tex: Texture2D, tam: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = tam
	mi.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Texturas do abandono: da Marin se existir (assets/texturas/dia0/<id>.png), senão geradas uma vez.
static func textura(id: String) -> Texture2D:
	var c := "res://assets/texturas/dia0/%s.png" % id
	if ResourceLoader.exists(c):
		return load(c)
	if _tex.has(id):
		return _tex[id]
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var ruido := FastNoiseLite.new()
	ruido.seed = id.hash()
	ruido.frequency = 0.06
	var centro := Vector2(64, 64)
	match id:
		"po", "mofo":
			var cor := Color("#5E4A36") if id == "po" else Color("#4F5E3A")
			var cor2 := Color("#3E3324") if id == "po" else Color("#2F3A2A")
			for y in 128:
				for x in 128:
					var d := Vector2(x, y).distance_to(centro) / 64.0
					var n := ruido.get_noise_2d(x, y) * 0.5 + 0.5
					var a := clampf((n * 1.4 - d * 0.95) * 1.6, 0.0, 1.0)
					if id == "mofo":
						a = clampf(a + (0.35 if ruido.get_noise_2d(x * 3.0, y * 3.0) > 0.35 and d < 0.8 else 0.0), 0.0, 1.0)
					img.set_pixel(x, y, Color(cor.lerp(cor2, n), a * (0.45 if id == "po" else 0.8)))
		"teia":
			img.fill(Color(1, 1, 1, 0))
			var raios := 9
			for r in raios:
				var ang := TAU * r / raios + 0.2
				for t in 64:
					var p := centro + Vector2(cos(ang), sin(ang)) * t
					img.set_pixelv(p.clamp(Vector2.ZERO, Vector2(127, 127)), Color(1, 1, 1, 0.75))
			for anel in range(8, 64, 7):
				for r in raios:
					var a1 := TAU * r / raios + 0.2
					var a2 := TAU * (r + 1) / raios + 0.2
					var p1 := centro + Vector2(cos(a1), sin(a1)) * anel
					var p2 := centro + Vector2(cos(a2), sin(a2)) * anel
					var meio := (p1 + p2) / 2.0
					meio = meio.lerp(centro, 0.12)  # o fio cede um pouco pro meio
					for k in 12:
						var t := k / 11.0
						var p := p1.lerp(meio, t * 2.0) if t < 0.5 else meio.lerp(p2, (t - 0.5) * 2.0)
						img.set_pixelv(p.clamp(Vector2.ZERO, Vector2(127, 127)), Color(1, 1, 1, 0.6))
	var tex := ImageTexture.create_from_image(img)
	_tex[id] = tex
	return tex
