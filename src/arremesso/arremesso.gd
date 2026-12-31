class_name Arremesso
extends Node3D
## Arremessar, do lado do jogador. Segura o botão (G, RB ou o botão da tela): aparece o arco e o anel de onde vai cair; solta:
## joga. Mirou perto de um lugar que aceita o que está na mão (a chapa, a geladeira, a lixeira, quem pediu o lanche), o anel
## gruda nele e a coisa cai certinha: a pontaria é ajudada, ninguém precisa acertar pixel.
##   carne crua: de mão vazia, na frente da chapa ou do fogão, o mesmo botão pega uma peça crua pra jogar de onde quiser.
##   vassoura e taco: o mesmo botão bate (Golpe).

const PONTOS := 26
const PASSO := 0.055  # s entre um ponto do arco e o outro
const COR_LIVRE := Color("#FFF3DC")
const COR_ALVO := Color("#7BE08A")

var loja: Loja
var j: Jogador
var mirando := false
var alvo: Node = null
var _t := 0.0
var _busca := 0.0
var _lista: Array = []
var _arco: MultiMeshInstance3D
var _anel: MeshInstance3D
var _mat: StandardMaterial3D
var seguidos := 0  # acertos seguidos, sem errar
var ultimo: Projetil = null


func montar(p_loja: Loja) -> void:
	loja = p_loja
	j = loja.jogador
	name = "Arremesso"
	loja.add_child(self)
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = COR_LIVRE
	_mat.no_depth_test = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var e := SphereMesh.new()
	e.radius = 0.028
	e.height = 0.056
	e.radial_segments = 6
	e.rings = 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = e
	mm.instance_count = PONTOS
	_arco = MultiMeshInstance3D.new()
	_arco.multimesh = mm
	_arco.material_override = _mat
	_arco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arco.top_level = true
	_arco.visible = false
	_arco.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 40, 120))
	add_child(_arco)
	_anel = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.17
	t.outer_radius = 0.22
	t.rings = 20
	t.ring_segments = 5
	_anel.mesh = t
	_anel.material_override = _mat
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anel.top_level = true
	_anel.visible = false
	add_child(_anel)


# --- O que o botão faz agora ------------------------------------------------------------------------

## O texto do botão ("" = não faz nada). Também é o que o HUD mostra.
func acao() -> String:
	if loja == null or j.bloqueado or j.moto != null or loja.tem_tela_aberta():
		return ""
	if j.mao_vazia():
		return Dados.t("arr_pegar_cru") if _de_onde_pega_cru() != null else ""
	var t := str(j.segurando.get("tipo", ""))
	if (Arremessaveis.cfg()["ferramentas"] as Dictionary).has(t):
		return Dados.t("arr_bater_" + t)
	return Dados.t("arr_arremessar") if Arremessaveis.pode(j.segurando) else ""


## A chapa (ou fogão) na mira, com peça crua no balcão dela e sem nada pedindo a mão.
func _de_onde_pega_cru() -> Chapa:
	var c := j.alvo as Chapa
	return c if c != null and _cru_de(c) != "" and not Escola.ainda_aprendendo() else null


func _cru_de(c: Chapa) -> String:
	if c is Fogao:
		return (c as Fogao).ingrediente_para_por()
	return "carne" if int(Jogo.estoque_estacao.get("carne", 0)) > 0 else ""


func apertar() -> void:
	if acao() == "":
		return
	if j.mao_vazia():
		var c := _de_onde_pega_cru()
		var ing := _cru_de(c)
		if Jogo.usar_da_estacao(ing):
			j.segurar({"tipo": "carne", "ponto": "cru", "ingrediente": ing})
			Visuais.tocar("pegar")
		return
	if not Arremessaveis.pode(j.segurando):
		Golpe.dar(j)
		return
	mirando = true
	_t = 0.0
	_busca = 0.0
	alvo = null


func soltar() -> void:
	if not mirando:
		return
	mirando = false
	_esconder()
	if not j.bloqueado and Arremessaveis.pode(j.segurando):
		jogar()


func cancelar() -> void:
	mirando = false
	_esconder()


func _esconder() -> void:
	_arco.visible = false
	_anel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("arremessar") and not event.is_echo():
		apertar()
	elif event.is_action_released("arremessar"):
		soltar()


# --- Mira -------------------------------------------------------------------------------------------

func forca() -> float:
	var f := clampf(_t / Arremessaveis.num("tempo_carga"), 0.0, 1.0)
	return lerpf(Arremessaveis.num("forca_min"), Arremessaveis.num("forca_max"), f)


func direcao() -> Vector3:
	if j.de_cima():
		return (-j.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
	return -j.camera.global_transform.basis.z


func origem() -> Vector3:
	var d := (direcao() * Vector3(1, 0, 1)).normalized()
	return j.global_position + Vector3(0, 1.18, 0) + d * 0.42 + d.cross(Vector3.UP) * 0.14


func _process(delta: float) -> void:
	if not mirando:
		return
	if j.bloqueado or not Arremessaveis.pode(j.segurando):
		cancelar()
		return
	_t += delta
	_busca -= delta
	if _busca <= 0.0:
		_busca = 0.15
		_lista = Arremessaveis.candidatos(loja, _item_da_vez())
		_lista.append_array(get_tree().get_nodes_in_group(Arremessaveis.GENTE))
	alvo = escolher(_lista)
	_desenhar()


## O candidato mais perto da mira, dentro do cone. Gente fugindo tem um pouco mais de ajuda.
func escolher(lista: Array) -> Node:
	var de := origem()
	var olho := j.camera.global_position if not j.de_cima() else de
	var d := direcao()
	var plano := j.de_cima()
	var melhor: Node = null
	var menor := INF
	var item := _item_da_vez()
	for n in lista:
		if not is_instance_valid(n) or not n.is_inside_tree():
			continue
		var p := Arremessaveis.ponto(n, item)
		var v := p - olho
		var dist := v.length()
		if dist > Arremessaveis.num("alcance") or dist < 0.5:
			continue
		var a := rad_to_deg((v * Vector3(1, 0, 1)).angle_to(d) if plano else v.angle_to(d))
		var cone := Arremessaveis.num("cone_graus") * (1.5 if n.is_in_group(Arremessaveis.GENTE) else 1.0) * (1.6 if plano else 1.0)
		if a > cone:
			continue
		var nota := a + dist * 0.8 - (6.0 if n == alvo else 0.0)  # o travado não fica trocando
		if nota < menor and _livre(de, p, n):
			menor = nota
			melhor = n
	return melhor


## Tem parede no meio? (o arco passa por cima de balcão e gente: confere no alto do arco)
func _livre(de: Vector3, p: Vector3, no: Node) -> bool:
	var meio := (de + p) / 2.0 + Vector3(0, 0.55, 0)
	var espaco := j.get_world_3d().direct_space_state
	for par in [[de, meio], [meio, p + (de - p).normalized() * 0.3]]:
		var q := PhysicsRayQueryParameters3D.create(par[0], par[1], 1)
		q.exclude = [j.get_rid()]
		var h := espaco.intersect_ray(q)
		if h.is_empty():
			continue
		var c := h["collider"] as Node
		if c == no or c is Cliente or c is Funcionario or (no is Node and no.is_ancestor_of(c)):
			continue
		return false
	return true


## A velocidade que cai exatamente em `p` (o tempo de voo cresce com a distância).
static func conta(de: Vector3, p: Vector3, rapidez := 7.6) -> Vector3:
	var t := clampf(de.distance_to(p) / rapidez, 0.45, 1.5)
	return (p - de) / t - Vector3(0, -9.8, 0) * t * 0.5


func velocidade() -> Vector3:
	if is_instance_valid(alvo):
		var p := Arremessaveis.ponto(alvo, _item_da_vez())
		var de := origem()
		if alvo.has_method("velocidade_agora"):  # quem corre: mira onde ele vai estar
			p += alvo.velocidade_agora() * clampf(de.distance_to(p) / 7.6, 0.45, 1.5)
		return conta(de, p + desvio(de))
	var d := direcao()
	return d * forca() + Vector3(0, 2.4 if j.de_cima() else 1.6, 0)


## Alvo que balança a mira de longe (LixeiraPraia): o quanto sai torto se soltar agora. ZERO = entra.
func desvio(de: Vector3) -> Vector3:
	return alvo.desvio(de, _t) if is_instance_valid(alvo) and alvo.has_method("desvio") else Vector3.ZERO


func _desenhar() -> void:
	var de := origem()
	var v := velocidade()
	var espaco := j.get_world_3d().direct_space_state
	var fim := Vector3.INF
	var normal := Vector3.UP
	var mm := _arco.multimesh
	var antes := de
	var n := 0
	for i in range(1, PONTOS + 1):
		var t := PASSO * i
		var p := de + v * t + Vector3(0, -4.9, 0) * t * t
		var q := PhysicsRayQueryParameters3D.create(antes, p, 1)
		q.exclude = [j.get_rid()]
		var h := espaco.intersect_ray(q)
		if not h.is_empty() and i > 1:
			fim = h["position"]
			normal = h["normal"]
			break
		mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * (0.7 + 0.03 * i)), p))
		n += 1
		antes = p
	mm.visible_instance_count = n
	_arco.global_transform = Transform3D()
	_arco.visible = true
	var certo := is_instance_valid(alvo)
	if certo:
		fim = Arremessaveis.ponto(alvo, _item_da_vez())
		normal = Vector3.UP
	var aberto: float = alvo.abertura(de, _t) if certo and alvo.has_method("abertura") else 0.0
	_mat.albedo_color = Color(COR_ALVO if certo and aberto < 0.3 else COR_LIVRE, 0.95)
	_anel.visible = fim != Vector3.INF
	if _anel.visible:
		var pulso := 1.0 + (0.12 * sin(_t * 9.0) if certo and not Acesso.calma else 0.0)
		_anel.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)).scaled(Vector3.ONE * pulso * (1.25 if certo else 1.0) * (1.0 + 2.2 * aberto)), fim + normal * 0.03)


# --- Jogar ------------------------------------------------------------------------------------------

## Da pilha de caixas (ou do punhado de lixo) vai só a de cima.
func _item_da_vez() -> Dictionary:
	if j.segura("lixo_praia"):
		return {"tipo": "lixo_praia", "qual": str(j.segurando.get("qual", ""))}
	if j.segura("caixa"):
		var it := {"tipo": "caixa", "ingrediente": str(j.segurando["ingrediente"])}
		if j.segurando.get("entrega", false):
			it["entrega"] = true
		return it
	return j.segurando


## Joga o que está na mão com a mira de agora (`no`: força o alvo, pros testes e pro toque rápido).
func jogar(no: Node = null) -> Projetil:
	if no != null:
		alvo = no
	elif not is_instance_valid(alvo):  # toque rápido: não chegou a mirar
		var l := Arremessaveis.candidatos(loja, _item_da_vez())
		l.append_array(get_tree().get_nodes_in_group(Arremessaveis.GENTE))
		alvo = escolher(l)
	var v := velocidade()
	var de := origem()
	var item := _item_da_vez()
	var torto := desvio(de) != Vector3.ZERO
	var visuais := j.mao.get_children()
	var vis := Arremessaveis.visual(item, visuais)
	if j.segura("lixo_praia"):
		var sobra := LixoAreia.na_mao(j.segurando).slice(1)
		j.esvaziar_mao()
		if not sobra.is_empty():
			j.segurar({"tipo": "lixo_praia", "qual": sobra[0], "pilha": sobra.slice(1)})
	elif j.segura("caixa"):
		var resto := j.caixas().slice(1)
		j.esvaziar_mao()
		if not resto.is_empty():
			j._segurar_caixas(resto)
			if item.has("entrega"):
				j.segurando["entrega"] = true
	else:
		j.esvaziar_mao()
	Visuais.tocar("whoosh", -2.0, 1.1)
	ultimo = Projetil.lancar(loja, item, vis, de, v, j, alvo if is_instance_valid(alvo) and not torto else null)
	ultimo.terminou.connect(_terminou.bind(ultimo.alvo != null or torto))
	Jogo.contar("arremessos")
	alvo = null
	return ultimo


func _terminou(como: String, tinha_alvo: bool) -> void:
	if como in ["caiu", "derramou", "quebrou"] and tinha_alvo:
		seguidos = 0
		if loja is LojaQuiosque:
			(loja as LojaQuiosque).areia.errou()


## Encaixou: brilho, e três seguidos viram festa.
func acertou(no: Node, item: Dictionary, onde: Vector3) -> void:
	seguidos += 1
	Jogo.contar("arremessos_certos")
	Progressao.ganhar("arremesso")
	var longe := onde.distance_to(j.global_position)
	if no is Cliente:
		(no as Cliente).falar(Dados.t("arr_fala_pegou"), 2.0, "feliz")
	if seguidos in [3, 6, 10]:
		Eventos.avisar(Dados.t("arr_seguidos", {"n": seguidos}), "bom")
		Visuais.tocar("comemoracao", -6.0)
		Progressao.ganhar("arremesso_certo")
	if longe > 6.0:
		Acontecimentos.registrar("arremesso_longo", {"item": str(item.get("tipo", "")), "m": int(longe)}, Acontecimentos.testemunhas(loja, onde))


func contar_golpe(tipo: String, n: int) -> void:
	Jogo.contar("golpes_" + tipo, n)
