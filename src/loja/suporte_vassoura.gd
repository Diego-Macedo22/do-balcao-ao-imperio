class_name SuporteVassoura
extends ObjetoLoja
## Painel de ferramentas (era o suporte da vassoura): um quadro de pinos em cima da base, com as
## ferramentas que o jogador já liberou penduradas lado a lado. Mira numa e pega; com uma ferramenta
## na mão, mirar no painel guarda. A vassoura vem com a loja; o resto sai na aba Melhorias.

const LARGURA := 0.95
const ALTURA_PAINEL := 1.05

var tem_vassoura := true  # compatibilidade: a vassoura está no painel?
var fora: Array = []  # ids das ferramentas que estão na mão de alguém
var _ganchos := {}  # id → GanchoFerramenta
var _painel: Node3D
var _frente: Node3D  # gira 180° quando a frente do painel dá pra parede
var _checar := 0.0


func preparar() -> void:
	_frente = Node3D.new()
	_frente.name = "Frente"
	add_child(_frente)
	_painel = Node3D.new()
	_painel.name = "Painel"
	_frente.add_child(_painel)
	var tabua := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(LARGURA, ALTURA_PAINEL, 0.03)
	tabua.mesh = caixa
	tabua.material_override = Visuais.material(Color("#D9B98A"))
	tabua.position = Vector3(0, tamanho.y + ALTURA_PAINEL / 2.0, -tamanho.z / 2.0 + 0.02)
	_painel.add_child(tabua)
	# furinhos do quadro de pinos: 81 furos num MultiMesh só (um draw call, não 81)
	var c := CylinderMesh.new()
	c.top_radius = 0.008
	c.bottom_radius = 0.008
	c.height = 0.005
	c.radial_segments = 8
	c.rings = 0
	c.material = Visuais.material(Color("#A8865C"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = c
	mm.instance_count = 81
	var deitado := Basis(Vector3.RIGHT, PI / 2.0)
	for ix in 9:
		for iy in 9:
			var pos := tabua.position + Vector3(-LARGURA / 2.0 + 0.07 + ix * (LARGURA - 0.14) / 8.0,
				-ALTURA_PAINEL / 2.0 + 0.07 + iy * (ALTURA_PAINEL - 0.14) / 8.0, 0.016)
			mm.set_instance_transform(ix * 9 + iy, Transform3D(deitado, pos))
	var furos := MultiMeshInstance3D.new()
	furos.name = "Furos"
	furos.multimesh = mm
	furos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_painel.add_child(furos)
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
		if _ganchos.has(id):
			continue
		var g := GanchoFerramenta.new()
		g.suporte = self
		g.id = id
		_ganchos[id] = g
		_frente.add_child(g)
		g.position.y = tamanho.y + ALTURA_PAINEL - 0.12
		g.montar()
	# distribui na largura do painel
	var n := lista.size()
	for i in n:
		var g: GanchoFerramenta = _ganchos[lista[i]]
		g.position = Vector3(-LARGURA / 2.0 + (i + 0.5) * LARGURA / n, tamanho.y + ALTURA_PAINEL - 0.12, -tamanho.z / 2.0 + 0.06)
		g.mostrar(not fora.has(lista[i]))
	tem_vassoura = not fora.has("vassoura")


## De tempos em tempos (e depois de mover o móvel): se tem parede na frente, vira o painel pro outro lado.
func _physics_process(delta: float) -> void:
	_checar -= delta
	if _checar > 0.0 or _frente == null:
		return
	_checar = 1.0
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
	j.segurar(item)
	Visuais.tocar("pegar")
	atualizar()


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
