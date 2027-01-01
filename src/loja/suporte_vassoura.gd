class_name SuporteVassoura
extends ObjetoLoja
## Painel de ferramentas (era o suporte da vassoura): um quadro de pinos em cima da base, com as
## ferramentas que o jogador já liberou penduradas lado a lado. Mira numa e pega; com uma ferramenta
## na mão, mirar no painel guarda. A vassoura vem com a loja; o resto sai na aba Melhorias.

const LARGURA := 0.95
const ALTURA_PAINEL := 1.05
## Encostadas na parede (o pivô do gancho fica no alto e a peça pende inclinada pra fora).
const ENCOSTADAS := ["vassoura", "taco_beisebol", "bandeja_garcom"]
## Lugar de cada uma no canto (x pro lado, z pra fora da parede; y = alto da peça, ou chão).
const LUGARES := {"vassoura": Vector3(-0.32, 1.2, 0.0), "balde_esfregao": Vector3(0.12, 0.0, 0.12),
	"taco_beisebol": Vector3(0.48, 0.86, 0.0), "bandeja_garcom": Vector3(-0.62, 0.4, 0.02),
	"spray_limpeza": Vector3(0.36, 0.0, 0.2), "bloquinho_pedido": Vector3(0.75, 1.45, -0.02),
	"aspirador": Vector3(-0.055, 1.08, 0.15)}

var tem_vassoura := true  # compatibilidade: a vassoura está no painel?
var po_aspirador := 0  # o copo do aspirador não esvazia sozinho quando ele volta pro canto
var fora: Array = []  # ids das ferramentas que estão na mão de alguém
var _ganchos := {}  # id → GanchoFerramenta
var _painel: Node3D
var _frente: Node3D  # gira 180° quando a frente do painel dá pra parede
var _checar := 0.0


func preparar() -> void:
	# pedido do Diego (18/12): nada de quadro de pinos. As ferramentas ficam encostadas no canto da parede,
	# do jeito que alguém largaria: vassoura e taco inclinados, balde no chão, bandeja de pé.
	_frente = Node3D.new()
	_frente.name = "Frente"
	add_child(_frente)
	_painel = _frente
	if visual != null:
		visual.visible = false  # a base quadrada sai; a peça continua (colisão, mover, salvar)
	atualizar()
	if not Eventos.desbloqueio.is_connected(_on_desbloqueio):
		Eventos.desbloqueio.connect(_on_desbloqueio)


func _on_desbloqueio(_tipo: String, _id: String) -> void:
	# remonta tudo: a pá nova aparece do lado da vassoura, a ferramenta nova ganha gancho
	for g in _ganchos.values():
		g.queue_free()
	_ganchos.clear()
	atualizar()


## Monta os ganchos das ferramentas liberadas (chamada de novo quando o jogador libera outra).
func atualizar() -> void:
	var lista: Array = Ferramentas.PAINEL.filter(func(id): return Ferramentas.tem(id))
	for i in lista.size():
		var id: String = lista[i]
		var onde := _onde(id)
		if _ganchos.has(id):
			var velho = _ganchos[id]
			if is_instance_valid(velho) and not velho.is_queued_for_deletion() and velho.get_parent() == onde:
				continue
			if is_instance_valid(velho):
				velho.queue_free()
		var g := GanchoFerramenta.new()
		g.suporte = self
		g.id = id
		_ganchos[id] = g
		onde.add_child(g)
		g.position = _lugar(id) if onde == _frente else NA_PRATELEIRA
		g.rotation = Vector3(-0.17, 0.0, 0.0) if id in ENCOSTADAS and onde == _frente else Vector3.ZERO
		g.montar()
	for i in lista.size():
		var g: GanchoFerramenta = _ganchos[lista[i]]
		g.mostrar(not fora.has(lista[i]))
	tem_vassoura = not fora.has("vassoura")


## O suporte foi embora (vendido, trocado): o que ele pendurou fora dele vai junto.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for g in _ganchos.values():
			if is_instance_valid(g) and not is_ancestor_of(g):
				g.queue_free()


## A bandeja fica em pé no andar de cima da prateleira da cozinha (pedido do Diego); sem prateleira, no canto.
const NA_PRATELEIRA := Vector3(0.0, 1.46, 0.0)


func _onde(id: String) -> Node3D:
	# só o suporte da loja usa a prateleira: a amostra da obra deixava uma bandeja lá, e mirar nela fechava o jogo
	if id == "bandeja_garcom" and loja != null and (not is_instance_valid(loja.suporte_vassoura) or loja.suporte_vassoura == self):
		for o in loja.pecas:
			if is_instance_valid(o) and o is PrateleiraCozinha and not o.is_queued_for_deletion() and o.is_inside_tree():
				return o
	return _frente


func _lugar(id: String) -> Vector3:
	var l: Vector3 = LUGARES.get(id, Vector3(0, 1, 0))
	return Vector3(l.x, l.y, -tamanho.z / 2.0 + 0.05 + l.z)


## Perto do canto, as ferramentas chegam pro lado em vez de atravessar a parede da loja.
func _caber_no_lote() -> void:
	if loja == null or _frente == null:
		return
	var a := INF
	var b := -INF
	for id in _ganchos:
		if is_instance_valid(_ganchos[id]) and (_ganchos[id] as Node).get_parent() == _frente:
			a = minf(a, _lugar(id).x - 0.14)
			b = maxf(b, _lugar(id).x + 0.14)
	if a > b:
		return
	var r: Rect2 = loja.retangulo_lote().grow(-0.03)
	var melhor := 0.0
	var eixo: Vector3 = (global_transform.basis * _frente.transform.basis).x
	for passo in range(0, 16):  # o menor empurrão que cabe, pra um lado ou pro outro
		var achou := false
		for s in [passo * 0.05, -passo * 0.05]:
			var ok := true
			for x in [a + s, b + s]:
				var p: Vector3 = global_position + eixo * x
				ok = ok and r.has_point(Vector2(p.x, p.z))
			if ok:
				melhor = s
				achou = true
				break
		if achou:
			break
	_frente.position = _frente.transform.basis.x * melhor


## De tempos em tempos (e depois de mover o móvel): se tem parede na frente, vira o painel pro outro lado.
func _physics_process(delta: float) -> void:
	_checar -= delta
	if _checar > 0.0 or _frente == null:
		return
	_checar = 1.0 if not has_meta("em_obra") else 0.1  # na prévia da obra acompanha na hora
	var espaco := get_world_3d().direct_space_state
	var altura := global_position + Vector3(0, tamanho.y + 0.5, 0)
	var livre := func(dir: Vector3) -> bool:
		var q := PhysicsRayQueryParameters3D.create(altura, altura + dir * 0.9, 1)
		q.exclude = [get_rid()]
		return espaco.intersect_ray(q).is_empty()
	var z := global_transform.basis.z.normalized()
	var giro := _frente.rotation.y
	if not livre.call(z) and livre.call(-z):
		giro = PI
	elif livre.call(z):
		giro = 0.0
	if not is_equal_approx(giro, _frente.rotation.y):
		_frente.rotation.y = giro
	_caber_no_lote()


func acao(j: Jogador) -> String:
	var t := str(j.segurando.get("tipo", ""))
	if Ferramentas.eh_ferramenta(t):
		if t == "bandeja" and not (j.segurando.get("itens", []) as Array).is_empty():
			return "!" + Dados.t("aviso_bandeja_cheia")
		return Dados.t("acao_guardar_ferramenta", {"nome": nome_ferramenta(Ferramentas.id_do_tipo(t))})
	if tem_vassoura and j.mao_vazia():
		return Dados.t("acao_pegar_vassoura")
	return ""


func interagir(j: Jogador) -> void:
	var t := str(j.segurando.get("tipo", ""))
	if Ferramentas.eh_ferramenta(t):
		if t == "bandeja" and not (j.segurando.get("itens", []) as Array).is_empty():
			return
		if t == "aspirador":
			receber_po(int(j.segurando.get("po", 0)))
		j.esvaziar_mao()
		guardar(t)
	elif tem_vassoura and j.mao_vazia():
		pegar(j, "vassoura")


func pegar(j: Jogador, id: String) -> void:
	if fora.has(id) or not j.mao_vazia() or not Ferramentas.tem(id):
		return
	fora.append(id)
	var item := {"tipo": Ferramentas.TIPO[id]}
	if id == "bandeja_garcom":
		item["itens"] = []
	elif id == "aspirador":
		item["po"] = po_aspirador
	j.segurar(item)
	Visuais.tocar("pegar")
	atualizar()


## Casa sem lixeira (loja de prateleira): o copo é esvaziado aqui mesmo, no canto da limpeza.
func receber_po(n: int) -> void:
	po_aspirador = n if loja != null and loja.pecas.any(func(o): return is_instance_valid(o) and o is Lixeira) else 0


## A ferramenta volta pro gancho (pelo tipo do item na mão).
func guardar(tipo: String) -> void:
	fora.erase(Ferramentas.id_do_tipo(tipo))
	Visuais.tocar("pegar", -6.0)
	atualizar()


## Compatibilidade (testes antigos e loja.vassoura_devolvida).
func devolver() -> void:
	guardar("vassoura")


static func nome_ferramenta(id: String) -> String:
	return Dados.t("eq_" + id)
