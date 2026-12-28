class_name DiaZero
extends Node3D
## Dia 0 (pedido do Diego, 18/12): o jogador chega numa lanchonete abandonada. Luzes apagadas, chão
## sujo, teias nos cantos e mofo nas paredes. Ele acha a vassoura e o balde com pano encostados no canto
## da cozinha, acende a luz no interruptor da entrada, limpa tudo e monta os móveis que esperam em
## caixas no salão (Jogo.encomendas). Com tudo pronto, a porta vira "Abrir no Dia 1".
## Tudo que aparece sujo dá pra limpar e está na lista: nada de mancha só de enfeite. O desenho é do VisualSujeira.

const SUJEIRAS := 12
const MANCHAS := 7  # encardido no chão: sai com o esfregão
const N_MOFOS := 6
const FORRO := 2.93
const LONGE := 1.05  # m entre uma sujeira do chão e outra: cada uma se vê e se mira sozinha
const LONGE_MOFO := 1.7
const ICONES := {"luz": "lampada", "sujeira": "vassoura", "teias": "vassoura", "manchas": "esfregao", "mofo": "esfregao", "moveis": "obra_mover"}

var loja: Loja
var luz_acesa := false
var teias: Array = []
var mofos: Array = []
var _cartao: PanelContainer
var _agora: Label  # o que fazer agora
var _linhas := {}  # item da lista -> Label
var _luz: Abandono
var _guia: GuiaDiaZero
var _relogio := 0.0
var _avisou_pronto := false
var _rng := RandomNumberGenerator.new()


func iniciar(p_loja: Loja) -> void:
	loja = p_loja
	name = "DiaZero"
	_rng.seed = 2026
	loja.acender_luzes(false)
	_sujar_chao()
	for q in _quinas():
		var a := Abandono.new()
		a.criar(self, "teia", q[0], q[1])
		teias.append(a)
	_montar_cartao()
	_guia = GuiaDiaZero.new()
	_guia.dia = self
	add_child(_guia)
	Eventos.avisar(Dados.t("dia0_chegada"), "info")
	Eventos.mao_mudou.connect(_destacar)
	# paredes e interruptor: espera a física enxergar as paredes recém-montadas pros raios acharem a parede
	await get_tree().physics_frame
	await get_tree().physics_frame
	_interruptor()
	for i in N_MOFOS:
		var p := _parede_livre()
		if p.is_empty():
			break
		var a := Abandono.new()
		a.criar(self, "mofo", p[0], p[1])
		mofos.append(a)


func sorte() -> RandomNumberGenerator:
	return _rng


# --- Onde a sujeira fica -----------------------------------------------------------------
# Tudo sai do tamanho da loja e das peças de agora (nunca de coordenada fixa): com a loja menor, as posições
# escritas à mão tinham ficado do lado de fora, dentro da parede ou embaixo de móvel.

func _sujar_chao() -> void:
	var caixas := loja.entregas.caixas if loja.entregas != null else []
	# fora do pé dos móveis e das caixas de papelão: já na chegada dá pra ver tudo
	var livres: Array = loja.nav.celulas_livres_em(loja.retangulo_lote().grow(-0.55)).filter(func(c):
		return caixas.all(func(k): return Vector2(k.position.x - c.x, k.position.z - c.z).length() > 0.75))
	for i in range(livres.size() - 1, 0, -1):
		var k := _rng.randi() % (i + 1)
		var t: Vector3 = livres[i]
		livres[i] = livres[k]
		livres[k] = t
	var z := loja.z_cozinha()
	var na_cozinha := livres.filter(func(c): return c.z < z - 0.4)
	var no_salao := livres.filter(func(c): return c.z > z + 0.4)
	for i in SUJEIRAS + MANCHAS:
		var mancha := i % 3 == 2 and loja.sujeiras.filter(func(s): return s.eh_mancha()).size() < MANCHAS or i >= SUJEIRAS + MANCHAS - 1
		var onde: Array = na_cozinha if i % 4 == 0 else no_salao
		var c = _celula_longe(onde)
		if c == null:
			c = _celula_longe(livres)
		if c == null:
			break  # loja lotada de móvel: menos sujeira, mas nenhuma escondida
		var s := Sujeira.new()
		s.name = "Mancha" if mancha else "Sujeira"
		loja.add_child(s)
		s.preparar(loja, "encardido" if mancha else "sujeira", _rng.randf_range(0.8, 1.05) if mancha else 0.7)
		s.position = c
		loja.sujeiras.append(s)


func _celula_longe(lista: Array) -> Variant:
	for c: Vector3 in lista:
		if loja.sujeiras.all(func(s): return s.position.distance_to(c) >= LONGE):
			return c
	return null


## [quina no alto, pra onde a teia olha]: as quatro da loja e uma de cada lado da parede da cozinha.
func _quinas() -> Array:
	var r := loja.retangulo_lote()
	var z := loja.z_cozinha()
	var res := []
	for canto in [[r.position.x, r.position.y, 1, 1], [r.end.x, r.position.y, -1, 1], [r.position.x, r.end.y, 1, -1],
			[r.end.x, r.end.y, -1, -1], [r.position.x, z + 0.1, 1, 1], [r.end.x, z - 0.1, -1, -1]]:
		res.append([Vector3(canto[0], FORRO, canto[1]), Vector3(canto[2], 0, canto[3])])
	return res


## [ponto na face da parede, normal] num pedaço de parede à vista (nada na frente), longe dos outros mofos. [] = não achou.
func _parede_livre() -> Array:
	var r := loja.retangulo_lote()
	var z := loja.z_cozinha()
	for tentativa in 80:
		var cozinha := tentativa % 3 == 0
		var z0 := r.position.y if cozinha else z
		var z1 := z if cozinha else r.end.y
		var de := Vector3(_rng.randf_range(r.position.x + 1.0, r.end.x - 1.0), _rng.randf_range(1.45, 2.05), _rng.randf_range(z0 + 1.0, z1 - 1.0))
		var dir: Vector3 = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][_rng.randi() % 4]
		var p := _ponto_na_parede(de, dir)
		if p.is_empty():
			continue
		if mofos.all(func(m): return m.global_position.distance_to(p[0]) >= LONGE_MOFO):
			return p
	return []


## Raio até a parede: só vale parede inteira (não porta, janela nem móvel) com espaço pro mofo dos dois lados.
func _ponto_na_parede(de: Vector3, dir: Vector3) -> Array:
	var espaco := get_world_3d().direct_space_state
	var lado := dir.cross(Vector3.UP) * 0.5
	var res := []
	for d in [Vector3.ZERO, lado, -lado]:
		var q := PhysicsRayQueryParameters3D.create(de + d, de + d + dir * 12.0, 1)
		q.exclude = [loja.jogador.get_rid()]
		var hit := espaco.intersect_ray(q)
		var o := hit.get("collider") as ObjetoLoja
		if o == null or not (o.id_peca == "parede" or o.id_peca in Loja.CASCA) or (hit["normal"] as Vector3).dot(dir) > -0.9:
			return []
		var face: Vector3 = hit["position"] - (hit["normal"] as Vector3) * o.recuo_da_face()
		if res.is_empty():
			res = [face, hit["normal"]]
		elif absf((face - (res[0] as Vector3)).dot(dir)) > 0.02:
			return []  # quina: metade do mofo ficaria no ar
	return res


## Móvel montado (ou parede mudada) em cima da sujeira: ela vai pro lugar livre mais perto, senão o Dia 0 não acaba.
func arrumar() -> void:
	await get_tree().physics_frame  # a colisão do móvel novo já conta
	await get_tree().physics_frame
	if loja == null or not is_inside_tree():
		return
	var espaco := get_world_3d().direct_space_state
	for m: Abandono in mofos.duplicate():
		var n := m.global_basis.z
		var q := PhysicsRayQueryParameters3D.create(m.global_position + n * 0.9, m.global_position - n * 0.3, 1)
		q.exclude = [loja.jogador.get_rid()]
		var hit := espaco.intersect_ray(q)
		var o := hit.get("collider") as ObjetoLoja
		if o != null and (o.id_peca == "parede" or o.id_peca in Loja.CASCA):
			continue
		mofos.erase(m)
		var p := _parede_livre()
		if p.is_empty():
			mofos.append(m)
			continue
		var novo := Abandono.new()
		novo.criar(self, "mofo", p[0], p[1])
		mofos.append(novo)
		m.queue_free()


## Com a ferramenta na mão, o que ela limpa pulsa de leve: dá pra achar o que falta sem caçar.
func _destacar() -> void:
	var j := loja.jogador
	VisualSujeira.destacar(["sujeira", "teia"], 1.0 if j.segura("vassoura") else 0.0)
	VisualSujeira.destacar(["mancha", "mancha_chao", "mofo"], 1.0 if j.segura("esfregao") or j.segura("spray") else 0.0)


## O que ainda falta: {"luz", "sujeira", "manchas", "teias", "mofo", "moveis"} (0 = feito).
func pendencias() -> Dictionary:
	var montando := 1 if loja.construcao != null and loja.construcao.carregando() else 0
	var manchas := loja.sujeiras.filter(func(s): return s.eh_mancha()).size()
	return {"luz": 0 if luz_acesa else 1, "sujeira": loja.sujeiras.size() - manchas, "manchas": manchas, "teias": teias.size(),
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
	Visuais.tocar("lampada_acende")
	loja.acender_luzes(true, true)
	Eventos.avisar(Dados.t("dia0_luz"), "bom")


func limpou(a: Abandono) -> void:
	teias.erase(a)
	mofos.erase(a)
	Progressao.ganhar("faxina_inicial")
	_conferir()


func _process(delta: float) -> void:
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 0.3
		_conferir()


func _conferir() -> void:
	if _cartao == null:
		return
	var p := pendencias()
	for k: String in _linhas:
		var n := int(p[k])
		var l: Label = _linhas[k]
		var t := Dados.t("dz_i_" + k, {"n": n if n > 0 else "✔"}) + (" ✔" if n == 0 and k == "luz" else "")
		if t != l.text:
			l.text = t
			(l.get_parent() as Control).modulate.a = 0.55 if n == 0 else 1.0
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
	v.add_child(Tema.rotulo(Dados.t("dia0_titulo"), 20, Tema.DESTAQUE))
	_agora = Tema.rotulo("", 19)
	_agora.add_theme_font_override("font", Tema.fonte(true))
	_agora.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_agora.custom_minimum_size.x = 300.0
	v.add_child(_agora)
	# do lado de cada item, a ferramenta que resolve. Em duas colunas: mais alto que isto, no celular cobre os botões da direita
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 2)
	v.add_child(grade)
	for k: String in ICONES:
		var linha := HBoxContainer.new()
		linha.custom_minimum_size.x = 145.0
		linha.add_theme_constant_override("separation", 6)
		linha.add_child(PainelReceita.imagem(ICONES[k], 26))
		var l := Tema.rotulo("", 18)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		linha.add_child(l)
		_linhas[k] = l
		grade.add_child(linha)
	loja.hud.add_child(_cartao)
	_cartao.offset_left = -360
	_cartao.offset_right = -24
	_cartao.offset_top = 186  # embaixo do botão Obra (ele ficava escondido atrás do cartão)


func sair() -> void:
	VisualSujeira.destacar(["sujeira", "teia", "mancha", "mancha_chao", "mofo"], 0.0)
	if _cartao != null:
		_cartao.queue_free()
	queue_free()


## O guia mudou de passo: a frase do alto do cartão.
func dizer(texto: String) -> void:
	if _agora != null and _agora.text != texto:
		_agora.text = texto


## Interruptor ao lado da porta, por dentro: acende as luminárias (piscam antes, lâmpada velha).
func _interruptor() -> void:
	var origem := Vector3(1.6, 1.25, 5.6)
	var q := PhysicsRayQueryParameters3D.create(origem, origem + Vector3(0, 0, 3), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var pos: Vector3 = hit["position"] if not hit.is_empty() else Vector3(1.6, 1.25, 6.9)
	var a := Abandono.new()
	a.criar(self, "interruptor", pos, Vector3(0, 0, -1))
	_luz = a
