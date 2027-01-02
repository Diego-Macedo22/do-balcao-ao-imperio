class_name EntregaLocal
extends Node3D
## As entregas da vizinhança que o próprio jogador leva: a bolsa sai da gaiola do bairro, cada pacote tem um endereço de verdade na
## cidade, com o dono esperando no portão. A seta mostra o mais perto; a pé ou de moto, tanto faz.
## De caminhão é o mesmo mapa e a mesma gente: as paradas são o que tem no baú pro bairro. Estaciona perto, abre atrás, desce a
## encomenda no carrinho e entrega. Batida, freada e curva no limite estragam o que está lá dentro (Volume.sacudir).

const PERTO := 1.7  # escala do pino
const MODELOS := 30

var loja: Node
var _gente := {}  # id do pacote -> Node3D no endereço
var _seta: Apontador
var _rotulo: Label
var _t := 0.0
var caminhao: CaminhaoJogador  # null = entregas a pé, de bolsa
var bau_aberto := false
var _carga_nota := ""  # como a carga foi arrumada
var _desde := 0.0  # s desde a última parada
var _avisou_dano := 0.0
var _mole := 0.0  # tranco pequeno acumulado (freada, curva)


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


## Um endereço só dele, perto mas fora da nossa calçada. Fica no pacote: sobrevive ao save.
func enderecar(p: Dictionary) -> void:
	if not endereco(p).is_empty():
		return
	var usados := Correio.pacotes().values().map(func(q): return str(q.get("end", "")))
	var livres := enderecos().slice(0, 12).filter(func(e): return not usados.has(str(e["id"])))
	if livres.is_empty():
		livres = enderecos().slice(0, 12)
	if livres.is_empty():
		return
	var e: Dictionary = livres[int(p["id"]) % livres.size()]
	p["end"] = str(e["id"])
	p["longe"] = snappedf((e["pos"] as Vector3).length(), 1.0)


## O que ainda tem de chegar na mão de alguém.
func a_entregar() -> Array:
	var l := Correio.em("bolsa")
	if na_rua():
		l += Correio.em("van").filter(func(p): return p.has("end")) + Correio.em("mao").filter(func(p): return p.has("end"))
		l += Correio.em("chao").filter(func(p): return p.has("end") and Volume.eh(p) and p["etapa"] == "pronto")
	return l


func na_rua() -> bool:
	return is_instance_valid(caminhao) and not caminhao.is_queued_for_deletion()


func refazer() -> void:
	if not na_rua():
		caminhao = null
	var lista := a_entregar()
	var ids := lista.map(func(p): return int(p["id"]))
	for id in _gente.keys():
		if not ids.has(int(id)):
			_gente[id].queue_free()
			_gente.erase(id)
	for p: Dictionary in lista:
		var id := int(p["id"])
		var e := endereco(p)
		if _gente.has(id) or e.is_empty():
			continue
		var no := dono(self, e["pos"], id, func(): return _acao_do_dono(p), func(_j): entregar(p))
		_gente[id] = no


## Alguém esperando a entrega no endereço, com o pino em cima.
static func dono(pai: Node3D, pos: Vector3, id: int, texto: Callable, ao_tocar: Callable) -> Node3D:
	var no := Node3D.new()
	no.name = "Dono%d" % id
	pai.add_child(no)
	no.global_position = pos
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
	PontoToque.criar(no, Vector3(1.3, 1.9, 1.3), Vector3(0, 0.95, 0), texto, ao_tocar)
	return no


func mais_perto() -> Node3D:
	var melhor: Node3D = null
	for id in _gente:
		if melhor == null or _gente[id].global_position.distance_to(loja.jogador.global_position) < melhor.global_position.distance_to(loja.jogador.global_position):
			melhor = _gente[id]
	return melhor


func _acao_do_dono(p: Dictionary) -> String:
	if p["onde"] == "bolsa" or _na_mao(p) and not Volume.eh(p):
		return Dados.t("cor_acao_entregar", {"c": Correio.codigo(p)})
	if _na_mao(p):
		return Dados.t("vol_acao_entregar", {"o": Correio.conteudo(p)})
	return "!" + Dados.t("vol_dono_espera") if p["onde"] == "van" else ""


func _na_mao(p: Dictionary) -> bool:
	var j: Jogador = loja.jogador
	return p["onde"] == "mao" and (j.segura("pacote") or j.segura("volume")) and int(j.segurando["id"]) == int(p["id"])


# --- De caminhão ------------------------------------------------------------------------------------

## O jogador pegou o volante: tudo que vai pro bairro ganha endereço e dono.
func comecar(c: CaminhaoJogador, nota: String) -> void:
	caminhao = c
	_carga_nota = nota
	bau_aberto = false
	_desde = 0.0
	_mole = 0.0
	for p: Dictionary in Correio.em("van", "bairro"):
		enderecar(p)
	c.corpo.mostrar(Correio.em("van"))
	c.ocupacao = func(): return Correio.peso_na_van() / float(Correio.veiculo()["kg"])
	c.acao_bau = _acao_bau
	c.usar_bau = _usar_bau
	c.tranco.connect(_sacudiu)
	refazer()
	Eventos.avisar(Dados.t("vol_dica_dirigir" if not _gente.is_empty() else "vol_sem_volume"), "info")


func _sacudiu(f: float, batida: bool) -> void:
	_mole += f
	if not batida and _mole < 0.12:
		return
	var total := _mole
	_mole = 0.0
	var pior := 0.0
	for p: Dictionary in Correio.em("van"):
		if Volume.eh(p):
			pior = maxf(pior, Volume.sacudir(p, total, _carga_nota, float(caminhao.corpo.ficha()["estavel"])))
		elif batida and p["fragil"] and total > 0.7:  # a caixinha frágil também sente
			p["protege"] = maxf(float(p.get("protege", 1.0)) - 0.12 * total, 0.0)
	if pior > 0.02 and _avisou_dano <= 0.0:
		_avisou_dano = 2.5
		Eventos.avisar(Dados.t("vol_estrago", {"p": roundi(integridade() * 100.0)}), "ruim")


## O pior estado entre as encomendas do baú: 1 = tudo inteiro.
func integridade() -> float:
	var v := 1.0
	for p: Dictionary in a_entregar():
		v = minf(v, 1.0 - float(p.get("dano", 0.0)))
	return v


## O que desce aqui: a encomenda do dono mais perto do caminhão.
func _desce_aqui() -> Dictionary:
	var melhor := {}
	var d := float(Volume.cfg()["entrega"]["alcance"])
	for p: Dictionary in Correio.em("van"):
		if _gente.has(int(p["id"])):
			var q: float = _gente[int(p["id"])].global_position.distance_to(caminhao.global_position)
			if q < d:
				d = q
				melhor = p
	return melhor


func _acao_bau(j: Jogador) -> String:
	if j.segura("volume") or j.segura("pacote"):
		return Dados.t("vol_acao_guardar") if bau_aberto and Correio.pacote(j.segurando["id"]).get("etapa", "") == "pronto" else ""
	if not j.mao_vazia():
		return ""
	if not bau_aberto:
		return Dados.t("vol_acao_abrir_bau")
	var p := _desce_aqui()
	return Dados.t("vol_acao_descarregar", {"o": Correio.conteudo(p)}) if not p.is_empty() else Dados.t("vol_acao_fechar_bau")


func _usar_bau(j: Jogador) -> void:
	if j.segura("volume") or j.segura("pacote"):
		var p := Correio.pacote(j.esvaziar_mao()["id"])
		Correio.por(p, "van", str(p["selo"]))
		Visuais.tocar_em("caixa_batendo", caminhao.global_position, -2.0, 0.6)
	elif not bau_aberto:
		_abrir_bau(true)
	else:
		var p := _desce_aqui()
		if p.is_empty():
			_abrir_bau(false)
		elif Volume.eh(p):
			loja.pegar_volume(j, p)
		else:
			loja.pegar_pacote(j, p)
	caminhao.corpo.mostrar(Correio.em("van"))


func _abrir_bau(sim: bool) -> void:
	bau_aberto = sim
	caminhao.corpo.abrir(1.0 if sim else 0.0)
	Visuais.tocar_em("caixa_batendo", caminhao.global_position, -6.0, 1.1 if sim else 0.8)


## O dono recebeu a encomenda grande. Veio desmontada? Ele pergunta quem monta: dá pra fazer ali mesmo, e vale mais.
func _entregar_volume(p: Dictionary) -> void:
	var no: Node3D = _gente[int(p["id"])]
	loja.jogador.esvaziar_mao()
	var lugar := Node3D.new()
	no.add_child(lugar)
	var d: Vector3 = (loja.jogador.global_position - no.global_position) * Vector3(1, 0, 1)
	lugar.global_position = no.global_position + d.normalized() * 0.9
	lugar.global_rotation.y = atan2(d.x, d.z)
	p["reservado"] = true
	if p.get("solto", false) and not Volume.quebrada(p) and not loja.tem_tela_aberta():
		var v := Correio.num("montagem", 28.0)
		_falar(no, Dados.t("vol_fala_monta", {"v": Dados.reais(v)}))
		var t := TelaCorreio.new()
		t.loja = loja
		t.movel = lugar
		t.pacote = p
		t.passos = ["montar"]
		t.ao_sair = func(): _fechar_entrega(p, no, lugar)
		t.ao_fim = func(fez: Dictionary, _notas: Array):
			p["solto"] = bool(fez.get("solto", false))
			p["montado_la"] = true
			Jogo.receber(v, "gorjetas")
			_fechar_entrega(p, no, lugar)
		loja.abrir_tela(t)
	else:
		_fechar_entrega(p, no, lugar)


func _falar(no: Node3D, texto: String) -> void:
	var fala := no.get_node_or_null("Fala") as Label3D
	if fala == null:
		fala = MiniJogo.letreiro("", 52)
		fala.name = "Fala"
		fala.pixel_size = 0.004
		fala.position.y = 2.2
		no.add_child(fala)
	fala.text = texto


func _fechar_entrega(p: Dictionary, no: Node3D, lugar: Node3D) -> void:
	_gente.erase(int(p["id"]))
	for c in no.get_children():
		if c is PontoToque or c.name == "Pino":
			c.queue_free()
	for k in ["postos", "cinta", "engradado", "travas", "vacuo", "escorrido"]:  # ele desembrulha na hora
		p.erase(k)
	p["selo"] = ""
	var coisa := Volume.visual(p)
	lugar.add_child(coisa)
	Correio.tirar(p)
	var calma := float(Volume.cfg()["entrega"]["calma"]) + float(p.get("longe", 100.0)) * 0.35
	var r := Volume.avaliar(p, float(p.get("longe", 100.0)), clampf((_desde - calma) / 120.0, 0.0, 1.0))
	_desde = 0.0
	if Volume.quebrada(p):
		_falar(no, Dados.t("vol_fala_quebrou"))
		coisa.rotation.z = 0.22
		Jogo.dinheiro -= float(p["preco"])
		Jogo.lancar("compras", -float(p["preco"]))
		Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
		Jogo.penalizar_reputacao(0.06)
		Acontecimentos.registrar("pacote_perdido", {"cont": p["cont"], "destino": "bairro", "como": "quebrou"})
		Visuais.tocar_em("caramelo_quebra", no.global_position)
		Efeitos.rajada(loja, lugar.global_position + Vector3(0, 0.6, 0), Color("#F4F1EA"), 18, 0.06, 2.4)
	else:
		var nota := float(r["nota"])
		_falar(no, Dados.t("vol_fala_%d" % clampi(roundi(nota), 1, 5)))
		if float(r["gorjeta"]) > 0.0:
			Jogo.receber(float(r["gorjeta"]), "gorjetas")
			Eventos.avisar(Dados.t("aviso_gorjeta", {"valor": Dados.reais(float(r["gorjeta"]))}), "bom")
		Jogo.reputacao = clampf(Jogo.reputacao + (nota - 3.0) * 0.03, 0.0, 5.0)
		Correio.hoje("entregas", 1)
		Correio.estado()["volumes_entregues"] = int(Correio.estado().get("volumes_entregues", 0)) + 1
		Progressao.ganhar("entrega_volume", 1, "", 14.0 + 8.0 * nota)
		Progressao.contar("pacotes")
		Eventos.avisar(Dados.t("vol_entregue", {"o": Correio.conteudo(p), "e": "★".repeat(roundi(nota)) + "☆".repeat(5 - roundi(nota)), "m": ", ".join((r["motivos"] as Array).map(func(m): return Dados.t(m)))}), "bom" if nota >= 3.0 else "ruim")
		if nota >= 4.0:
			Efeitos.coracoes(loja, no.global_position + Vector3.UP * 2.0)
			Acontecimentos.registrar("pacote_entregue", {"cont": p["cont"], "destino": "bairro", "em_maos": true, "cod": Correio.codigo(p)})
		Visuais.tocar("moedas", -6.0)
	ultima = r.merged({"quebrou": Volume.quebrada(p), "id": int(p["id"])})
	ir_embora(no, 6.0)
	_acabou_a_rota()


var ultima := {}  # como foi a última entrega de caminhão


func _acabou_a_rota() -> void:
	if na_rua() and a_entregar().is_empty():
		Eventos.avisar(Dados.t("vol_volta"), "bom")


static func ir_embora(no: Node3D, espera: float) -> void:
	var tw := no.create_tween()
	tw.tween_interval(espera)
	tw.tween_property(no, "scale", Vector3.ONE * 0.01, 0.25)
	tw.tween_callback(no.queue_free)


func entregar(p: Dictionary) -> void:
	if not (p["onde"] == "bolsa" or _na_mao(p)) or not _gente.has(int(p["id"])):
		return
	if Volume.eh(p):
		_entregar_volume(p)
		return
	if _na_mao(p):
		loja.jogador.esvaziar_mao()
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
	ir_embora(no, 3.5)
	_acabou_a_rota()


func _process(delta: float) -> void:
	_t -= delta
	_avisou_dano -= delta
	if na_rua():
		_desde += delta
		if bau_aberto and caminhao.piloto != null:
			bau_aberto = false
	if _t <= 0.0:
		_t = 0.5
		if _gente.size() != a_entregar().size():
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
	if na_rua():
		_rotulo.text += " · " + Dados.t("vol_hud", {"n": _gente.size(), "p": roundi(integridade() * 100.0)})
	if d.length() < 12.0 and d.length() > 0.3:
		(no.get_node("Corpo") as Node3D).global_rotation.y = lerp_angle((no.get_node("Corpo") as Node3D).global_rotation.y, atan2(-d.x, -d.z), minf(delta * 6.0, 1.0))


func _exit_tree() -> void:
	for x in [_seta, _rotulo]:
		if is_instance_valid(x):
			x.queue_free()
