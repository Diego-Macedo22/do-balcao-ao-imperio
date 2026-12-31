class_name EntregaLocal
extends Node3D
## As entregas da vizinhança que o próprio jogador leva: a bolsa sai da gaiola do bairro, cada pacote tem um endereço de verdade na
## cidade, com o dono esperando no portão. A seta mostra o mais perto; a pé ou de moto, tanto faz.

const PERTO := 1.7  # escala do pino
const MODELOS := 30

var loja: Node
var _gente := {}  # id do pacote -> Node3D no endereço
var _seta: Apontador
var _rotulo: Label
var _t := 0.0


func _ready() -> void:
	name = "EntregaLocal"
	_seta = Apontador.new()
	loja.ui.add_child(_seta)
	loja.ui.move_child(_seta, 0)
	_rotulo = Tema.rotulo("", 22, Color.WHITE)
	_rotulo.add_theme_constant_override("outline_size", 8)
	_rotulo.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05, 0.9))
	_rotulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	_rotulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_rotulo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rotulo.offset_top = 124
	_rotulo.theme = Tema.criar()
	loja.ui.add_child(_rotulo)
	loja.ui.move_child(_rotulo, 0)
	refazer()


func enderecos() -> Array:
	var l: Array = loja.delivery.enderecos() if loja.delivery != null else []
	l = l.duplicate()
	l.sort_custom(func(a, b): return (a["pos"] as Vector3).length() < (b["pos"] as Vector3).length())
	return l


func endereco(p: Dictionary) -> Dictionary:
	for e: Dictionary in enderecos():
		if str(e["id"]) == str(p.get("end", "")):
			return e
	return {}


## Pôs na bolsa: cada um ganha o seu endereço, entre os mais perto.
func levar(lista: Array) -> void:
	var livres := enderecos().slice(0, 8).filter(func(e): return not Correio.em("bolsa").any(func(p): return str(p.get("end", "")) == str(e["id"])))
	livres.shuffle()
	for i in lista.size():
		var p: Dictionary = lista[i]
		if livres.is_empty():
			break
		p["end"] = str((livres.pop_back() as Dictionary)["id"])
		Correio.por(p, "bolsa", "bairro")
	Visuais.tocar("pegar")
	refazer()
	Eventos.avisar(Dados.t("cor_bolsa_cheia", {"n": Correio.em("bolsa").size()}), "info")


func refazer() -> void:
	for id in _gente.keys():
		if str(Correio.pacote(id).get("onde", "")) != "bolsa":
			_gente[id].queue_free()
			_gente.erase(id)
	for p: Dictionary in Correio.em("bolsa"):
		var id := int(p["id"])
		var e := endereco(p)
		if _gente.has(id) or e.is_empty():
			continue
		var no := Node3D.new()
		no.name = "Dono%d" % id
		add_child(no)
		no.global_position = e["pos"]
		var b := Visuais.modelo("personagem", "cliente_normal_%d" % (1 + (id * 7) % MODELOS), "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#7B4BB7")})
		b.name = "Corpo"
		Perspectiva.marcar(b, Perspectiva.GENTE)
		no.add_child(b)
		var pino := Sprite3D.new()
		pino.texture = Visuais.icone("pino_pacote")
		pino.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		pino.pixel_size = 0.0036
		pino.shaded = false
		pino.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		pino.visibility_range_end = 160.0
		pino.offset = Vector2(0, 124)
		pino.position.y = 1.85
		pino.name = "Pino"
		no.add_child(pino)
		PontoToque.criar(no, Vector3(1.3, 1.9, 1.3), Vector3(0, 0.95, 0), func(): return Dados.t("cor_acao_entregar", {"c": Correio.codigo(p)}) if p["onde"] == "bolsa" else "",
			func(_j): entregar(p))
		_gente[id] = no


func mais_perto() -> Node3D:
	var melhor: Node3D = null
	for id in _gente:
		if melhor == null or _gente[id].global_position.distance_to(loja.jogador.global_position) < melhor.global_position.distance_to(loja.jogador.global_position):
			melhor = _gente[id]
	return melhor


func entregar(p: Dictionary) -> void:
	if p["onde"] != "bolsa" or not _gente.has(int(p["id"])):
		return
	var no: Node3D = _gente[int(p["id"])]
	_gente.erase(int(p["id"]))
	for c in no.get_children():
		if c is PontoToque or c.name == "Pino":
			c.queue_free()
	var porque := "rota" if str(p["destino"]) != "bairro" and str(p["selo"]) == str(p["destino"]) else ("carimbo" if str(p["selo"]) != str(p["destino"]) else ("etiqueta" if str(p.get("erro", "")) != "" else ""))
	var certo := porque == ""
	var quebrou: bool = p["fragil"] and not p["bolha"]
	var fala := MiniJogo.letreiro("", 52)
	fala.pixel_size = 0.004
	fala.position.y = 2.2
	no.add_child(fala)
	Efeitos.pulinho(no, 0.16)
	if not certo:  # veio parar na bolsa errada: volta pro balcão pra carimbar de novo
		fala.text = Dados.t("cor_fala_nao_moro")
		Correio.devolver(p, porque)
		Correio.por(p, "chao", "", Correio.lugar_na_calcada(Correio.em("chao").size()))
		Jogo.penalizar_reputacao(0.02)
		Visuais.tocar_em("resmungo_medio", no.global_position)
	elif quebrou:
		fala.text = Dados.t("cor_fala_quebrou")
		Correio.tirar(p)
		Jogo.dinheiro -= float(p["preco"])
		Jogo.lancar("compras", -float(p["preco"]))
		Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
		Jogo.penalizar_reputacao(0.05)
		Acontecimentos.registrar("pacote_perdido", {"cont": p["cont"], "destino": "bairro", "como": "quebrou"})
		Efeitos.rajada(loja, no.global_position + Vector3(0, 1.0, 0), Color("#F4F1EA"), 18, 0.06, 2.4)
	else:
		Correio.tirar(p)
		var longe := clampf(no.global_position.length() / 90.0, 0.6, 2.2)
		var gorjeta := snappedf(Correio.num("gorjeta_local", 5.0) * longe * (1.2 if p["expresso"] else 1.0), 0.5)
		Jogo.receber(gorjeta, "gorjetas")
		Eventos.avisar(Dados.t("aviso_gorjeta", {"valor": Dados.reais(gorjeta)}), "bom")
		Jogo.reputacao = minf(Jogo.reputacao + 0.03, 5.0)
		Correio.hoje("entregas", 1)
		Progressao.ganhar("entrega_carta", 1, "", 8.0 + 4.0 * longe)
		Progressao.contar("pacotes")
		fala.text = Dados.t("cor_fala_chegou_%d" % (1 + int(p["id"]) % 3), {"o": Correio.conteudo(p).to_lower()})
		Efeitos.coracoes(loja, no.global_position + Vector3.UP * 2.0)
		Visuais.tocar("moedas", -6.0)
		Acontecimentos.registrar("pacote_entregue", {"cont": p["cont"], "destino": "bairro", "em_maos": true, "cod": Correio.codigo(p)})
		if longe > 1.0 and randf() < 0.25:
			Acontecimentos.registrar("correio_elogio", {"cont": p["cont"], "destino": "bairro"})
	var tw := no.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(no, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(no.queue_free)


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		if _gente.size() != Correio.em("bolsa").size():
			refazer()
	var no := mais_perto() if loja.jogador != null else null
	var mostra: bool = no != null and not loja.tem_tela_aberta()
	_rotulo.visible = mostra
	_seta.alvo = no.global_position + Vector3(0, 1.6, 0) if mostra else null
	if not mostra:
		return
	var d: Vector3 = (no.global_position - loja.jogador.global_position) * Vector3(1, 0, 1)
	var p := Correio.pacote(_gente.find_key(no))
	_rotulo.text = "📦 %s · %s · %d m" % [Correio.codigo(p), endereco(p).get("nome", ""), int(d.length())]
	if d.length() < 12.0 and d.length() > 0.3:
		(no.get_node("Corpo") as Node3D).global_rotation.y = lerp_angle((no.get_node("Corpo") as Node3D).global_rotation.y, atan2(-d.x, -d.z), minf(delta * 6.0, 1.0))


func _exit_tree() -> void:
	for x in [_seta, _rotulo]:
		if is_instance_valid(x):
			x.queue_free()
