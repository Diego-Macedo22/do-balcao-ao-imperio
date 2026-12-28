class_name MundoVivo
extends Node3D
## O que a cidade tem de vivo em volta da loja: quem pede ajuda na calçada, o que se perdeu, as figurinhas escondidas e o
## evento do dia. As regras são do Missoes; aqui elas ganham corpo. Um relógio de 0,25 s cuida de tudo (nada por quadro) e
## a lista do que existe só é refeita quando alguma coisa muda.

const PASSO := 0.25
const VER_GENTE := 80.0  # m: mais longe que isso a pessoa é só o pino
const VER_FIGURINHA := 45.0
const PEGAR := 1.7
const LUGAR_PERTO := 12.0  # da entrada: já conta como visita
const LONGE_DA_LOJA := 40.0  # o evento espera o jogador voltar

const EVENTOS := {
	"excursao": preload("res://src/mundo/eventos/excursao.gd"), "influenciador": preload("res://src/mundo/eventos/influenciador.gd"),
	"queda_luz": preload("res://src/mundo/eventos/queda_luz.gd"), "moedas": preload("res://src/mundo/eventos/moedas.gd"),
	"cachorro": preload("res://src/mundo/eventos/cachorro.gd"), "feira": preload("res://src/mundo/eventos/feira.gd"),
	"relampago": preload("res://src/mundo/eventos/relampago.gd"), "desafio_rua": preload("res://src/mundo/eventos/desafio_rua.gd")}

var loja: Loja
var evento: EventoVivo = null
var cartao: CartaoMundo
var _coisas := {}  # chave -> CoisaMissao
var _figs := {}  # id -> Node3D
var _mudou := true
var _dia := -1
var _conta := 0
var _pacote: Node3D = null  # a encomenda na frente dos olhos
var _avisou_fig := {}


func _ready() -> void:
	name = "MundoVivo"
	Missoes.loja = loja
	Eventos.mundo_mudou.connect(func(): _mudou = true)
	Eventos.mundo_contou.connect(func(tipo: String, d: Dictionary):
		if evento != null:
			evento.contou(tipo, d))
	Eventos.servico_feito.connect(func(id: String, _nota: String): Missoes.contar("servico", {"id": id, "ramo": Jogo.ramo}))
	cartao = CartaoMundo.new()
	cartao.mundo = self
	loja.hud.add_child(cartao)
	loja.hud.montar_missoes(self)
	var t := Timer.new()
	t.wait_time = PASSO
	t.autostart = true
	t.timeout.connect(passo.bind(PASSO))
	add_child(t)


func _exit_tree() -> void:
	if evento != null:  # viajou no meio: o evento acaba e não volta hoje
		Missoes.estado()["evento"]["fim"] = true
		evento.encerrar()
		evento = null
	if is_instance_valid(_pacote):
		_pacote.queue_free()


## Já dá pra sair ajudando? (nunca no Dia 0 nem no tutorial)
func ativo() -> bool:
	return Missoes.ligado() and loja.pronta and loja.dia_zero == null and not is_instance_valid(loja.tutorial)


func passo(dt: float) -> void:
	if not ativo():
		if not _coisas.is_empty() or evento != null:
			limpar()
		return
	if _dia != Jogo.dia:
		_dia = Jogo.dia
		_mudou = true
	if not loja.tem_tela_aberta() and loja.modo_obra == null:
		Missoes.passar_tempo(dt)
		_passo_evento(dt)
	if _mudou:
		_mudou = false
		refazer()
	var eu := loja.jogador.global_position
	for c: CoisaMissao in _coisas.values():
		var d := Vector2(c.global_position.x - eu.x, c.global_position.z - eu.z).length()
		c.perto(d < VER_GENTE)
		c.longe(d)
		if c.papel == "ponto" and d < PEGAR:
			_visitar(c)
		elif c.papel == "area" and c.pino != null:
			c.pino.visible = d > 9.0  # chegou: agora é procurar com os olhos
	_conta += 1
	if _conta % 2 == 0:
		_passo_figurinhas(eu)
	if _conta % 5 == 0:
		_passo_lugares(eu)
	cartao.atualizar()


func limpar() -> void:
	for c: CoisaMissao in _coisas.values():
		tirar(c)
	_coisas.clear()
	for f: Node3D in _figs.values():
		f.queue_free()
	_figs.clear()
	if evento != null:
		terminar_evento(false)
	if is_instance_valid(_pacote):
		_pacote.queue_free()
	cartao.atualizar()


## Some com uma coisa da rua. Apaga dois passos de física depois: até lá o raio do jogador já largou dela (apagar na hora, num
## toque, deixava a mira apontando pra uma coisa que não existe mais).
func tirar(no: Node3D) -> void:
	no.visible = false
	no.process_mode = Node.PROCESS_MODE_DISABLED
	for c in no.find_children("*", "CollisionObject3D", true, false):
		(c as CollisionObject3D).collision_layer = 0
	var j := loja.jogador
	if is_instance_valid(j.alvo) and no.is_ancestor_of(j.alvo):
		j.alvo = null
		j.acao_atual = ""
	for k in 2:
		await get_tree().physics_frame
	if is_instance_valid(no):
		no.queue_free()


# --- Missões na rua -------------------------------------------------------------------------------

## Põe na cidade o que falta e tira o que não vale mais.
func refazer() -> void:
	var quero := {}
	if loja.cidade != null:
		for o: Dictionary in Missoes.ofertas():
			quero["oferta:" + str(o["id"])] = ["oferta", o["id"], o["p"], Missoes.def(o["id"])["quem"]]
		for a: Dictionary in Missoes.ativas():
			_querer(a, quero)
	for k: String in _coisas.keys():
		if not quero.has(k):
			tirar(_coisas[k])
			_coisas.erase(k)
	for k: String in quero:
		if not _coisas.has(k):
			var c := CoisaMissao.new()
			c.loja = loja
			c.papel = quero[k][0]
			c.id = quero[k][1]
			c.p = quero[k][2]
			c.quem = quero[k][3]
			_coisas[k] = c
			add_child(c)
			c.montar()
	_mostrar_pacote()
	if not quero.is_empty() and not Jogo.dicas_vistas.has("mundo_vivo"):
		Jogo.dicas_vistas["mundo_vivo"] = true
		Eventos.avisar(Dados.t("mv_primeira"), "info")


func _querer(a: Dictionary, quero: Dictionary) -> void:
	var id := str(a["id"])
	var m := Missoes.def(id)
	match str(m["obj"]["tipo"]):
		"entrega": quero["entregar:" + id] = ["entregar", id, a["alvo"], m["obj"]["para"]]
		"foto": quero["foto:" + id] = ["foto", id, a["alvo"], ""]
		"ajudar": quero["ajudar:" + id] = ["ajudar", id, a["p"], m["quem"]]
		"achar":
			if a["etapa"] == "voltar":
				quero["devolver:" + id] = ["devolver", id, a["p"], m["quem"]]
			else:
				quero["espera:" + id] = ["espera", id, a["p"], m["quem"]]
				quero["area:" + id] = ["area", id, a["area"], ""]
				quero["coisa:" + id] = ["coisa", id, a["alvo"], ""]
		"pontos":
			for p: Array in a["pontos"]:
				quero["ponto:%s:%d:%d" % [id, int(p[0]), int(p[2])]] = ["ponto", id, p, ""]


## A caixa que se está levando, no canto da vista (não ocupa a mão: dá pra ir de moto).
func _mostrar_pacote() -> void:
	var leva := Missoes.ativas().any(func(a): return a.has("resta"))
	if leva == is_instance_valid(_pacote):
		return
	if not leva:
		_pacote.queue_free()
		_pacote = null
		return
	_pacote = Visuais._instanciar("res://assets/modelos/entrega/caixa_p.glb")
	_pacote.scale = Vector3.ONE * 0.2
	_pacote.position = Vector3(-0.30, -0.33, -0.62)
	_pacote.rotation_degrees = Vector3(8, 24, 0)
	loja.jogador.camera.add_child(_pacote)


## Falou com alguém da rua.
func falar_com(c: CoisaMissao) -> void:
	match c.papel:
		"oferta": conversar(c.id, c.p)
		"entregar", "devolver": agradecer(c.id, c.quem, c)
		"ajudar": abrir_ajuda(c.id)


func conversar(id: String, p: Array) -> void:
	var t := TelaConversa.new()
	t.loja = loja
	t.id = id
	t.quem = str(Missoes.def(id)["quem"])
	t.ao_aceitar = func(): aceitar(id, p)
	loja.abrir_tela(t)


func aceitar(id: String, p: Array) -> void:
	if Missoes.ativas().size() >= int(Missoes.num("ativas_max")):
		Eventos.avisar(Dados.t("mv_cheio"), "ruim")
		return
	Missoes.aceitar(id, p)
	_mudou = true
	if str(Missoes.def(id)["obj"]["tipo"]) == "ajudar":
		abrir_ajuda.call_deferred(id)


## Entregou ou devolveu: a pessoa agradece e o prêmio cai na hora.
func agradecer(id: String, quem: String, c: CoisaMissao = null) -> void:
	var premio := Missoes.texto_premio(Missoes.def(id)["premio"])
	if c != null:
		c.reagir("feliz")
		Efeitos.coracoes(self, c.global_position + Vector3(0, 1.8, 0))
	Missoes.concluir(id)
	var t := TelaConversa.new()
	t.loja = loja
	t.id = id
	t.quem = quem
	t.fim = true
	t.premio = premio
	loja.abrir_tela(t)


func abrir_ajuda(id: String) -> void:
	var t := TelaDesafio.new()
	t.loja = loja
	t.modo = str(Missoes.def(id)["obj"]["mini"])
	t.nome = Missoes.titulo(id)
	t.ao_vencer = func(): agradecer(id, str(Missoes.def(id)["quem"]))
	loja.abrir_tela(t)


func pegar_coisa(c: CoisaMissao) -> void:
	Efeitos.brilho(self, c.global_position + Vector3(0, 0.6, 0))
	Visuais.tocar("pop_ui")
	Missoes.achou(c.id)


func _visitar(c: CoisaMissao) -> void:
	Efeitos.brilho(self, c.global_position + Vector3(0, 1.0, 0))
	Visuais.tocar("pop_ui", 0.0, 1.0 + 0.08 * int(Missoes.ativa(c.id).get("n", 0)))
	Missoes.visitou(c.id, c.p)


## Pinos, roda no chão e caixa somem no instante do clique: a foto é da cidade.
func na_foto(mostra: bool) -> void:
	visible = mostra
	if is_instance_valid(_pacote):
		_pacote.visible = mostra


## Clique: um clarão e a foto de verdade, que fica um instante na tela como cartão.
func tirar_foto(id: String) -> void:
	if Missoes.ativa(id).is_empty():
		return
	Visuais.tocar("pop_ui")
	if DisplayServer.get_name() != "headless":
		FotoInstantanea.tirar(loja)
	Missoes.concluir(id)


func abrir_missoes() -> void:
	if loja.modo_obra != null or loja.tem_tela_aberta():
		return
	var t := TelaMissoes.new()
	t.loja = loja
	loja.abrir_tela(t)


# --- Figurinhas -----------------------------------------------------------------------------------

## Conhecer a cidade: chegar pela primeira vez na porta de um lugar do mapa (praça, estádio, praia...) vale XP.
func _passo_lugares(eu: Vector3) -> void:
	if loja.cidade == null:
		return
	for l: Dictionary in MapaCidade.dados()["lugares"]:
		if Progressao.ja_pagou("lugar_novo", str(l["id"])):
			continue
		var q := MapaCidade.para_o_mundo(Vector2(l["entrada"][0], l["entrada"][1]), loja)
		if Vector2(q.x - eu.x, q.z - eu.z).length() < LUGAR_PERTO:
			Progressao.ganhar("lugar_novo", 1, str(l["id"]))
			Eventos.avisar(Dados.t("evo_lugar_novo", {"nome": Dados.t("mapa_l_" + str(l["nome"]))}), "bom")
			return


func _passo_figurinhas(eu: Vector3) -> void:
	if loja.cidade == null:
		return
	var lugares: Dictionary = Missoes.pontos()["figurinhas"]
	for id: String in Missoes.figurinhas_que_faltam():
		var q := Missoes.lugar(lugares[id])
		var d := Vector2(q.x - eu.x, q.z - eu.z).length()
		if d < PEGAR:
			if _figs.has(id):
				(_figs[id] as Node3D).queue_free()
				_figs.erase(id)
			Efeitos.brilho(self, q + Vector3(0, 0.8, 0))
			Missoes.ganhar_figurinha(id)
			return
		if d < VER_FIGURINHA and not _figs.has(id):
			_figs[id] = _nova_figurinha(id, q)
		elif d > VER_FIGURINHA + 8.0 and _figs.has(id):
			(_figs[id] as Node3D).queue_free()
			_figs.erase(id)
		if d < 16.0 and not _avisou_fig.has(id):
			_avisou_fig[id] = true
			Eventos.avisar(Dados.t("mv_album_perto"), "info")
	for id: String in _figs.keys():  # ganhou por outro caminho
		if Missoes.album().has(id):
			(_figs[id] as Node3D).queue_free()
			_figs.erase(id)


func _nova_figurinha(id: String, q: Vector3) -> Node3D:
	var no := Node3D.new()
	add_child(no)
	no.position = q + Vector3(0, 0.8, 0)
	no.scale = Vector3.ONE * 1.3
	var moldura := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.50, 0.50, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#FFD23F")
	mat.emission_enabled = true
	mat.emission = Color("#FFB800")
	mat.emission_energy_multiplier = 0.35
	caixa.material = mat
	moldura.mesh = caixa
	moldura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(moldura)
	for lado in [1.0, -1.0]:
		var s := Sprite3D.new()
		s.texture = Missoes.imagem(id)
		s.pixel_size = 0.42 / 256.0
		s.double_sided = false
		s.position.z = 0.018 * lado
		s.rotation.y = 0.0 if lado > 0.0 else PI
		no.add_child(s)
	if not Acesso.calma:
		no.create_tween().set_loops().tween_property(no, "rotation:y", TAU, 3.2).from(0.0)
	return no


# --- Evento do dia --------------------------------------------------------------------------------

func _passo_evento(dt: float) -> void:
	if evento != null:
		if Jogo.fase != "aberta":
			terminar_evento(false)
		else:
			evento.andar(dt)
		return
	if Jogo.fase != "aberta":
		return
	var h := Missoes.evento_de_hoje()
	if str(h["id"]) == "" or bool(h["fim"]):
		return
	var f := loja.fracao_do_dia()
	if f > 0.8:
		h["fim"] = true
	elif f >= float(h["hora"]) and _jogador_perto() and not is_instance_valid(loja.fiscal):
		comecar_evento(str(h["id"]))


func _jogador_perto() -> bool:
	var p := loja.jogador.global_position
	return loja.jogador.moto == null and Vector2(p.x, p.z).length() < LONGE_DA_LOJA


func comecar_evento(id: String) -> void:
	if evento != null:
		terminar_evento(false)
	Missoes.estado()["evento"] = {"dia": Jogo.dia, "id": id, "hora": loja.fracao_do_dia(), "fim": false}
	evento = EVENTOS[id].new()
	evento.preparar(id, self)
	add_child(evento)
	evento.comecar()
	Eventos.avisar(Dados.t("mv_ev_%s_chega" % id), "info")
	Visuais.tocar("contratou", -4.0)
	Eventos.mundo_mudou.emit()


func terminar_evento(venceu: bool) -> void:
	if evento == null:
		return
	var e := evento
	evento = null
	Missoes.estado()["evento"]["fim"] = true
	var nome := Dados.t("mv_ev_" + e.id)
	e.encerrar()
	tirar(e)
	if venceu:
		Eventos.avisar(Dados.t("mv_ev_venceu", {"nome": nome, "premio": Missoes.pagar(e.cfg["premio"])}), "bom")
		Visuais.tocar("comemoracao", -4.0)
		Jogo.contar("eventos_mundo")
		Progressao.ganhar("evento_cidade")
	elif e.avisa_fim:
		Eventos.avisar(Dados.t("mv_ev_fim", {"nome": nome}), "info")
	Eventos.mundo_mudou.emit()


# --- Pra onde ir ----------------------------------------------------------------------------------

## O lugar que a HUD aponta agora: o do evento ou o da missão seguida (ou de quem se escolheu ver no mapa). null = nenhum.
func alvo() -> Variant:
	if evento != null:
		return evento.alvo()
	var a := Missoes.seguida()
	if not a.is_empty():
		var d := Missoes.destino(a, loja.jogador.global_position)
		return Missoes.lugar(d) if not d.is_empty() and loja.cidade != null else null
	for o: Dictionary in Missoes.ofertas():
		if o["id"] == Missoes.estado()["seguindo"]:
			return Missoes.lugar(o["p"])
	return null


## Os pinos pro mapa: [[lugar, ícone]].
func no_mapa() -> Array:
	var r := []
	for c: CoisaMissao in _coisas.values():
		if c.pino != null:
			r.append([c.global_position, "pino_" + Missoes.icone(c.id)])
	return r
