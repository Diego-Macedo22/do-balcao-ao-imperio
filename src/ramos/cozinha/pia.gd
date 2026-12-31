class_name Pia
extends ObjetoLoja
## Pia da cozinha (PlateUp, Overcooked): a louça suja das mesas chega aqui (na mão do jogador ou do garçom),
## o jogador lava um prato por vez (espuma e barulho de água) e ele vai pro escorredor do lado.
## Louça que dorme suja na pia tira um pouco de reputação no fim do dia.

const MAX_NA_MAO := 4

var suja := 0  # pratos esperando na pia
var copos := 0  # dos sujos, quantos são copo de vidro do bar (quiosque: CoposPraia)
var limpos := 0  # no escorredor (só visual: até 6)
var lavando := false
var _pilha_suja: Node3D
var _pilha_limpa: Node3D
var _escorredor: Array = []  # Empties do modelo, já girados de pé


func preparar() -> void:
	_pilha_suja = Node3D.new()
	_pilha_suja.position = Vector3(-tamanho.x * 0.22, tamanho.y * 0.82, 0.0)
	add_child(_pilha_suja)
	_pilha_limpa = Node3D.new()
	_pilha_limpa.position = Vector3(tamanho.x * 0.3, tamanho.y * 0.82, -0.05)
	add_child(_pilha_limpa)
	# pia_cozinha.glb do Duet: cuba (pilha_suja) e escorredor com 6 lugares de pé (prato_limpo_1..6)
	if visual != null:
		var cuba := visual.get_node_or_null("pilha_suja")
		if cuba is Node3D:
			_pilha_suja.position = visual.position + (cuba as Node3D).position + Vector3(0, 0.12, 0)
		for i in 6:
			var e := visual.get_node_or_null("prato_limpo_%d" % (i + 1))
			if e is Node3D:
				_escorredor.append(e)


func receber(n: int, de_vidro := 0) -> void:
	suja += n
	copos = mini(copos + de_vidro, suja)
	_desenhar()


## Onde fica a cuba e a torneira neste modelo (o minijogo dos copos se arruma por elas).
func ponto_da_cuba() -> Vector3:
	return _pilha_suja.position


func ponto_da_torneira() -> Vector3:
	var t := visual.get_node_or_null("torneira") as Node3D if visual != null else null
	return visual.position + t.position if t != null else ponto_da_cuba() + Vector3(0, 0.3, -0.1)


func mostrar_pilhas(sim: bool) -> void:
	_pilha_suja.visible = sim
	_pilha_limpa.visible = sim


## Um copo a menos na pia, e de volta na prateleira do bar.
func copo_limpo(brilhou := false) -> void:
	if copos <= 0:
		return
	copos -= 1
	suja = maxi(suja - 1, 0)
	Jogo.contar("louca_lavada")
	Progressao.ganhar("louca")
	(loja as LojaQuiosque).copos.lavou(brilhou)
	_desenhar()


## Alguém da equipe precisou de um copo agora mesmo.
func lavar_ja() -> void:
	if copos > 0:
		copos -= 1
		suja = maxi(suja - 1, 0)
		Visuais.tocar_em("agua_pia", global_position, -8.0)
		(loja as LojaQuiosque).copos.lavou()
		_desenhar()


func _lavar_copos() -> void:
	var t := TelaMini.new()
	t.loja = loja
	t.movel = self
	t.mini = MiniLavarCopos.new()
	loja.abrir_tela(t)


func acao(j: Jogador) -> String:
	if lavando:
		return Dados.t("acao_lavando")
	if j.segura("louca"):
		return Dados.t("acao_por_louca", {"n": int(j.segurando.get("n", 1))})
	if j.mao_vazia() and copos > 0:
		return Dados.t("acao_lavar_copos", {"n": copos})
	if j.mao_vazia() and suja > 0:
		return Dados.t("acao_lavar_louca", {"n": suja})
	if suja == 0 and j.mao_vazia():
		return Dados.t("acao_pia_vazia")
	return ""


func interagir(j: Jogador) -> void:
	if lavando:
		return
	if j.segura("louca"):
		var pilha := j.esvaziar_mao()
		receber(int(pilha.get("n", 1)), int(pilha.get("copos", 0)))
		Visuais.tocar("pratos_louca", -6.0)
		return
	if j.mao_vazia() and copos > 0:
		_lavar_copos()
	elif j.mao_vazia() and suja > 0:
		lavar()


## Lava um prato (ou copo do bar): ~1,2 s de espuma e água, depois ele vai pro escorredor.
func lavar(da_equipe := false) -> void:
	if suja <= 0 or lavando:
		return
	lavando = true
	Visuais.tocar("agua_pia", -4.0)
	var boca := global_position + Vector3(0, tamanho.y * 0.95, 0)
	var torneira := visual.get_node_or_null("torneira") if visual != null else null
	if torneira is Node3D:
		boca = (torneira as Node3D).global_position
	var espuma := Efeitos.rajada(self, boca, Color("#FFFFFF"), 14, 0.05, 0.6, 0.8, 1.0)
	if espuma != null:
		espuma.direction = Vector3.UP
	await get_tree().create_timer(float(Dados.cfg("tempo_lavar_prato", 1.2))).timeout
	if not is_inside_tree():
		return
	lavando = false
	suja = maxi(suja - 1, 0)
	if copos > 0:
		copos -= 1
		(loja as LojaQuiosque).copos.lavou()
	else:
		limpos = mini(limpos + 1, 6)
	if not da_equipe:
		Jogo.contar("louca_lavada")
		Progressao.ganhar("louca")
	Visuais.tocar("pop_ui", -5.0)
	_desenhar()


func _desenhar() -> void:
	for p in [_pilha_suja, _pilha_limpa]:
		for f in p.get_children():
			f.queue_free()
	for i in mini(copos, 6):
		var copo := Pia.copo_sujo()
		copo.position = Vector3(-0.1 + 0.1 * (i % 3), 0.02, 0.1 * int(i / 3) - 0.05)
		_pilha_suja.add_child(copo)
	for i in mini(suja - copos, 8):
		var prato := Visuais.modelo("produto", "prato_sujo", Jogo.ramo, Vector3(0.26, 0.04, 0.26), {"cor": Color("#F4F1EA")})
		prato.scale *= 0.85
		prato.position.y = i * 0.03
		prato.rotation.y = i * 0.7
		_pilha_suja.add_child(prato)
	for i in limpos:
		if i < _escorredor.size():
			var de_pe := Visuais.modelo("produto", "prato_limpo", Jogo.ramo, Vector3(0.26, 0.04, 0.26), {"cor": Color("#FFFDF6")})
			de_pe.transform = (_escorredor[i] as Node3D).transform
			de_pe.position += visual.position - _pilha_limpa.position
			_pilha_limpa.add_child(de_pe)
			continue
		var limpo := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.11
		c.bottom_radius = 0.09
		c.height = 0.015
		limpo.mesh = c
		limpo.material_override = Visuais.material(Color("#FFFDF6"))
		limpo.position.y = i * 0.018
		_pilha_limpa.add_child(limpo)


static func copo_sujo() -> Node3D:
	var v := Node3D.new()
	v.add_child(PratosMundo.peca("copo_alto"))
	v.add_child(Drinks._parte(ModelosPraia.cil(0.026, 0.028, 0.02, 14), Color("#F2A93B"), Vector3(0, 0.016, 0)))
	return v


## Visual da louça empilhada na mão.
static func visual_na_mao(n: int, de_vidro := 0) -> Node3D:
	var raiz := Node3D.new()
	for i in de_vidro:
		var copo := copo_sujo()
		copo.position = Vector3(-0.06 + 0.075 * (i % 2), 0.025 * (n - de_vidro), -0.04 + 0.075 * int(i / 2))
		raiz.add_child(copo)
	for i in n - de_vidro:
		var prato := Visuais.modelo("produto", "prato_sujo", Jogo.ramo, Vector3(0.26, 0.04, 0.26), {"cor": Color("#F4F1EA")})
		prato.scale *= 0.6
		prato.position.y = i * 0.025
		prato.rotation.y = i * 0.9
		raiz.add_child(prato)
	return raiz
