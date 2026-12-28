class_name Chapa
extends ObjetoLoja
## Chapa da lanchonete: até 4 carnes ao mesmo tempo, cada uma no seu lugar.
## Cada lado precisa de `lado` segundos (data/ramos.json → chapa). O jogador vira a carne: ela pula,
## dá duas voltinhas no ar e cai com o lado cru pra baixo. Com os dois lados prontos, há `margem`
## segundos pra tirar; depois queima (fica preta) e só serve pro lixo. Sem virar, o lado de baixo
## também queima depois de lado + margem. Continua fritando com o jogador longe.

const LUGARES := 4  # a chapa grande do catálogo ("lugares" em data/construcao.json) tem 6
const ALTURA_PULO := 0.45
const ESPATULA_ENTRA := 0.12  # a espátula desliza pra baixo da carne antes do pulo
const TEMPO_VIRADA := 0.7
const VOLTAS := 2.5  # duas voltinhas e meia: cai com o outro lado pra baixo
const TAMANHO_CARNE := Vector3(0.2, 0.05, 0.2)
const ESCALA_CARNE := 0.8  # a carne da Marin tem 28 cm; os lugares da chapa, 24 cm
const COR_CRUA := Color("#D98A80")
const COR_PRONTA := Color("#8A4A2A")
const COR_QUEIMADA := Color("#241812")

## Uma entrada por carne na chapa:
## {lugar, lados: [s_a, s_b] (segundos de cada lado), baixo: 0/1 (lado na chapa), virando, no, etiqueta, fumaca}
var carnes: Array = []
var _avisou_queimando := false


func preparar() -> void:
	if visual.name == "Placeholder":
		_placeholder_chapa()
		for rot in visual.find_children("*", "Label3D", false, false):
			rot.queue_free()  # o nome em cima atrapalha as etiquetas das carnes


## Placeholder enquanto a Marin não manda a chapa nova: bancada de inox com a placa preta em cima.
func _placeholder_chapa() -> void:
	var placa := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(tamanho.x - 0.08, 0.04, tamanho.z - 0.12)
	placa.mesh = m
	placa.material_override = Visuais.material(Color("#2A2A2E"))
	placa.position = Vector3(0, tamanho.y + 0.02, -0.02)
	visual.add_child(placa)
	var botao := MeshInstance3D.new()
	var b := CylinderMesh.new()
	b.top_radius = 0.035
	b.bottom_radius = 0.035
	b.height = 0.04
	botao.mesh = b
	botao.material_override = Visuais.material(Color("#D64541"))
	botao.rotation.x = PI / 2.0
	botao.position = Vector3(tamanho.x * 0.35, tamanho.y - 0.15, tamanho.z / 2.0 + 0.02)
	visual.add_child(botao)


# --- Regras ------------------------------------------------------------------------

func limites() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("chapa", {})


func tempo_lado() -> float:
	return float(limites().get("lado", 15.0))


func margem() -> float:
	return float(limites().get("margem", 10.0)) * Ritmo.margem_fogo()


## "cru" (falta algum lado), "ponto" (os dois lados prontos) ou "queimado" (algum lado passou da margem).
static func ponto_de(lados: Array, lado: float, margem_s: float) -> String:
	if float(lados[0]) > lado + margem_s or float(lados[1]) > lado + margem_s:
		return "queimado"
	if float(lados[0]) >= lado and float(lados[1]) >= lado:
		return "ponto"
	return "cru"


func ponto(c: Dictionary) -> String:
	return ponto_de(c["lados"], tempo_lado(), margem())


func precisa_virar(c: Dictionary) -> bool:
	return not c["virando"] and ponto(c) == "cru" and float(c["lados"][c["baixo"]]) >= tempo_lado()


## Segundos até essa carne queimar (pelo lado que está na chapa).
func tempo_ate_queimar(c: Dictionary) -> float:
	return tempo_lado() + margem() - float(c["lados"][c["baixo"]])


func lugares() -> int:
	return int(Dados.peca(id_peca).get("lugares", LUGARES))


func lugar_livre() -> int:
	var ocupados := carnes.map(func(c): return c["lugar"])
	for i in lugares():
		if not ocupados.has(i):
			return i
	return -1


## A carne que mais precisa do jogador agora: a mais perto de queimar entre as que dá pra virar ou tirar;
## depois as queimadas (já era, só ocupam lugar).
## dono: de quem (null = do jogador). O jogador não mexe nas carnes do cozinheiro, e vice-versa.
func mais_urgente(dono: Node = null) -> Dictionary:
	var melhor: Dictionary = {}
	for c in carnes:
		if c["virando"] or c.get("dono") != dono:
			continue
		var p := ponto(c)
		if p == "ponto" or precisa_virar(c):
			if melhor.is_empty() or tempo_ate_queimar(c) < tempo_ate_queimar(melhor):
				melhor = c
	if not melhor.is_empty():
		return melhor
	for c in carnes:
		if not c["virando"] and ponto(c) == "queimado" and c.get("dono") == dono:
			return c
	return {}


# --- Interação ---------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing == "":
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(str(j.segurando["ingrediente"]))})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if _cru_na_mao(j):
		return Dados.t("acao_chapa_cheia") if lugar_livre() < 0 else Dados.t("arr_por_cru")
	if not j.mao_vazia():
		return Dados.t("acao_mao_cheia")
	var c := mais_urgente()
	if not c.is_empty():
		match ponto(c):
			"ponto":
				return Dados.t("acao_tirar_carne")
			"queimado":
				return Dados.t("acao_tirar_queimada")
			_:
				return Dados.t("acao_virar_carne")
	if Escola.segura_fogo(loja) and carnes.any(func(m): return m.get("dono") == null):
		return "!" + Dados.t("diag_cozinhando")  # numa lição, uma de cada vez
	if lugar_livre() < 0:
		return Dados.t("acao_chapa_cheia")
	var n := int(Jogo.estoque_estacao.get("carne", 0))
	if n <= 0:
		return Dados.t("acao_sem_carne")
	return Dados.t("acao_por_carne", {"n": n})


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing != "":
			j.usar_caixa(ing)
			Jogo.repor_estacao(ing)
			Progressao.ganhar("repor_estacao")
			Visuais.tocar("repor")
		return
	if _por_cru_da_mao(j) or not j.mao_vazia():
		return
	var c := mais_urgente()
	if not c.is_empty():
		if precisa_virar(c):
			virar(c)
		else:
			j.segurar(tirar(c))
		return
	colocar_carne()


## Peça crua que o jogador pegou pra arremessar (Arremesso): de perto também dá pra só pôr.
func _cru_na_mao(j: Jogador) -> bool:
	return Arremessaveis.eh_cru(j.segurando) and Arremessaveis._da_loja(loja, self, j.segurando, "carne")


func _por_cru_da_mao(j: Jogador) -> bool:
	return _cru_na_mao(j) and Arremessaveis.entregar(loja, self, j.esvaziar_mao(), global_position, j).is_empty()


# --- Ações (jogador, testes e quem mais usar) --------------------------------------

## dono: quem pôs (null = jogador); o cozinheiro só mexe nas dele.
func colocar_carne(dono: Node = null, ing := "carne") -> bool:
	var lugar := lugar_livre()
	if lugar < 0 or not Jogo.usar_da_estacao(ing):
		return false
	var no: Node3D
	if ing != "carne":
		no = Proteina.criar(ing)
	elif Visuais.comida_kaykit:
		no = Node3D.new()  # suporte: o modelo de dentro troca conforme o ponto (crua, pronta, queimada)
		no.set_meta("kaykit", true)  # (nome não serve: irmãos com o mesmo nome são renomeados)
	else:
		no = Visuais.modelo("produto", "carne", Jogo.ramo, TAMANHO_CARNE,
			{"forma": "cilindro", "cor": COR_CRUA, "cru": true})
		if no.name != "Placeholder":
			no.scale = Vector3.ONE * ESCALA_CARNE
	no.position = _posicao_lugar(lugar)
	add_child(no)
	Perspectiva.marcar(no, 1.35)
	var etiqueta := SeloFogo.novo(_posicao_lugar(lugar) + Vector3(0, 0.17 + 0.05 * (lugar % 2), 0.02))
	add_child(etiqueta)
	var c := {"lugar": lugar, "lados": [0.0, 0.0], "baixo": 0, "virando": false, "no": no,
		"etiqueta": etiqueta, "fumaca": null, "dono": dono, "ing": ing}
	carnes.append(c)
	_pintar(c)
	_avisou_queimando = false
	Visuais.tocar("chapa_chiando")
	return true


## Vira a carne: pulinho com duas voltinhas, e o lado de cima passa a ficar na chapa.
func virar(c: Dictionary) -> void:
	if c["virando"] or not carnes.has(c):
		return
	c["virando"] = true
	var no: Node3D = c["no"]
	var base := _posicao_lugar(int(c["lugar"]))
	var tw := _animar_virada(c, no, base)
	tw.tween_callback(func():
		if not carnes.has(c):
			return
		c["virando"] = false
		c["baixo"] = 1 - int(c["baixo"])
		no.rotation.x = 0.0
		no.position = base
		_pintar(c)
		Visuais.tocar("chapa_chiando"))
	Visuais.tocar("virar_carne_som")


## A animação da virada (a chapa usa a espátula; o fogão sacode a frigideira). Devolve o tween,
## que no fim recebe o callback que troca o lado.
func _animar_virada(_c: Dictionary, no: Node3D, base: Vector3) -> Tween:
	_espatula(base)
	var tw := create_tween()
	tw.tween_interval(ESPATULA_ENTRA)
	tw.tween_method(func(t: float):
		if is_instance_valid(no):
			no.position = base + Vector3(0, 4.0 * ALTURA_PULO * t * (1.0 - t), 0)
			no.rotation.x = t * VOLTAS * TAU, 0.0, 1.0, TEMPO_VIRADA)
	return tw


## A espátula entra por baixo da carne (do lado de quem opera), dá o tranco pra cima e sai.
func _espatula(base: Vector3) -> void:
	var piv := Node3D.new()
	piv.name = "Espatula"
	var e := Visuais.modelo("loja", "espatula", Jogo.ramo, Vector3(0.4, 0.02, 0.16), {"cor": Color("#B8BEC4")})
	e.rotation.y = PI / 2.0  # lâmina pra -Z, pra dentro da chapa; cabo pro operador
	piv.add_child(e)
	add_child(piv)
	var fora := base + Vector3(0, 0.01, 0.45)
	var dentro := base + Vector3(0, 0.01, 0.14)
	piv.position = fora
	var tw := piv.create_tween()
	tw.tween_property(piv, "position", dentro, ESPATULA_ENTRA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(piv, "rotation:x", 0.7, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(piv, "rotation:x", 0.0, 0.14)
	tw.tween_property(piv, "position", fora, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(piv.queue_free)


## Tira a carne da chapa e devolve o item pra mão ({"tipo": "carne", "ponto": ...}).
func tirar(c: Dictionary) -> Dictionary:
	if not carnes.has(c):
		return {}
	var p := ponto(c)
	carnes.erase(c)
	(c["no"] as Node).queue_free()
	(c["etiqueta"] as Node).queue_free()
	if c["fumaca"] != null:
		(c["fumaca"] as Node).queue_free()
	return {"tipo": "carne", "ponto": p, "ingrediente": str(c.get("ing", "carne"))}


## Centro do lugar `lugar` (0..3) no tampo: Empty slot_N da chapa da Marin, ou calculado.
## Com a chapa grande (6 lugares), os lugares se espalham na mesma área dos slots da Marin.
func _posicao_lugar(lugar: int) -> Vector3:
	var n := lugares()
	var slots: Array[Vector3] = []
	for i in LUGARES:
		var s := visual.find_child("slot_%d" % (i + 1), true, false) as Node3D
		if s != null:
			slots.append(visual.transform * s.position)
	if slots.size() == LUGARES:
		if n <= LUGARES:
			return slots[lugar]
		var minimo := slots[0]
		var maximo := slots[0]
		for s in slots:
			minimo = minimo.min(s)
			maximo = maximo.max(s)
		# duas fileiras (frente e fundo da placa), três carnes em cada
		var colunas := int(ceil(float(n) / 2.0))
		var col := lugar % colunas
		var fil := lugar / colunas
		var z0 := minimo.z - 0.11
		var z1 := maximo.z + 0.11
		if maximo.z - minimo.z > 0.08:  # os slots já são em duas fileiras
			z0 = minimo.z
			z1 = maximo.z
		var x := lerpf(minimo.x, maximo.x, float(col) / maxf(colunas - 1, 1))
		return Vector3(x, minimo.y, z0 if fil == 0 else z1)
	var passo := (tamanho.x - 0.2) / float(n)
	return Vector3(-(tamanho.x - 0.2) / 2.0 + passo * (lugar + 0.5), tamanho.y + 0.045, -0.02)


# --- Fritando --------------------------------------------------------------------------

func _process(delta: float) -> void:
	for c in carnes:
		if c["virando"]:
			continue
		var antes := ponto(c)
		var antes_lado := float(c["lados"][c["baixo"]])
		c["lados"][c["baixo"]] = float(c["lados"][c["baixo"]]) + delta
		if c.get("dono") == null and Escola.segura_fogo(loja):
			c["lados"][c["baixo"]] = minf(float(c["lados"][c["baixo"]]), tempo_lado() + margem() * 0.5)
		if antes_lado < tempo_lado() and float(c["lados"][c["baixo"]]) >= tempo_lado():
			Visuais.tocar("apito_pronto", -3.0)  # lado pronto: hora de virar (ou tirar)
		var agora := ponto(c)
		if agora == "queimado" and antes != "queimado":
			_queimou(c)
			Jogo.registro["queimados"] = int(Jogo.registro.get("queimados", 0)) + 1
		_pintar(c)
		if not _avisou_queimando and agora != "queimado" and tempo_ate_queimar(c) < 3.0 \
				and not (loja != null and loja.montagem_aberta()):
			_avisou_queimando = true
			var ing := str(c.get("ing", "carne"))
			Eventos.avisar(Dados.t("aviso_carne_queimando") if ing == "carne"
				else Dados.t("aviso_proteina_queimando", {"ing": Dados.nome_ingrediente(ing)}), "ruim")


static func cor_do_lado(segundos: float, lado: float, margem_s: float) -> Color:
	if segundos < lado:
		return COR_CRUA.lerp(COR_PRONTA, segundos / lado)
	if segundos <= lado + margem_s:
		return COR_PRONTA.lerp(COR_PRONTA.darkened(0.35), (segundos - lado) / margem_s)
	return COR_QUEIMADA


## A carne mostra a cor do lado de cima (e um pouco do de baixo, que vai cozinhando por dentro).
## O selo em cima diz o que fazer: anel enchendo (cozinhando), virar, pronta ou queimou.
func _pintar(c: Dictionary) -> void:
	var lado := tempo_lado()
	var m := margem()
	var ing := str(c.get("ing", "carne"))
	var cima := Proteina.cor_do_lado(ing, float(c["lados"][1 - int(c["baixo"])]), lado, m)
	var baixo := Proteina.cor_do_lado(ing, float(c["lados"][c["baixo"]]), lado, m)
	if ponto(c) == "queimado":  # queimou: preta dos dois lados
		cima = cima.lerp(Proteina.cor_queimada(ing), 0.85)
		baixo = baixo.lerp(Proteina.cor_queimada(ing), 0.85)
	if ing != "carne":
		Proteina.pintar(c["no"], cima, baixo)
	elif (c["no"] as Node).has_meta("kaykit"):
		_trocar_carne_kaykit(c, lado)
	else:
		_pintar_malhas(c, cima, baixo)
	_etiqueta(c, lado, m)


## KayKit: um modelo por ponto. Fica crua até os dois lados passarem da metade; queimou, vira carvão.
func _trocar_carne_kaykit(c: Dictionary, lado: float) -> void:
	var p := ponto(c)
	var estado := "queimado" if p == "queimado" else ("" if p == "ponto" \
		or minf(float(c["lados"][0]), float(c["lados"][1])) >= lado * 0.5 else "cru")
	if c.get("kk_estado", "-") == estado:
		return
	c["kk_estado"] = estado
	var no: Node3D = c["no"]
	for filho in no.get_children():
		filho.queue_free()
	var v := Visuais.carne(estado, TAMANHO_CARNE, COR_CRUA, COR_PRONTA, COR_QUEIMADA)
	v.scale *= ESCALA_CARNE
	no.add_child(v)


func _pintar_malhas(c: Dictionary, cima: Color, baixo: Color) -> void:
	var malhas := (c["no"] as Node).find_children("*", "MeshInstance3D", true, false)
	var dois_lados := malhas.any(func(m): return str(m.name).begins_with("carne_cima"))
	for mi in malhas:
		var cor := cima.lerp(baixo, 0.25)  # placeholder: um lado só, com um pouco do de baixo
		if dois_lados:
			cor = baixo if str(mi.name).begins_with("carne_baixo") else cima
		(mi as MeshInstance3D).material_override = Visuais.material(_arredondar(cor))


func _etiqueta(c: Dictionary, lado: float, m: float) -> void:
	(c["etiqueta"] as SeloFogo).mostrar(PainelReceita.no_fogo(str(c.get("ing", "carne")), ponto(c), float(c["lados"][c["baixo"]]),
		lado, m, precisa_virar(c)))


## Cores arredondadas: Visuais.material guarda um material por cor, não um por quadro.
static func _arredondar(cor: Color) -> Color:
	return Color(snappedf(cor.r, 0.04), snappedf(cor.g, 0.04), snappedf(cor.b, 0.04))


func _queimou(c: Dictionary) -> void:
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 1.2
	p.direction = Vector3.UP
	p.spread = 15.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, 0.15, 0)
	p.scale_amount_min = 0.6
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5))
	curva.add_point(Vector2(1, 1.8))
	p.scale_amount_curve = curva
	var cor := Gradient.new()
	cor.set_color(0, Color(0.25, 0.24, 0.24, 0.85))
	cor.set_color(1, Color(0.45, 0.45, 0.45, 0.0))
	p.color_ramp = cor
	var m := SphereMesh.new()
	m.radius = 0.05
	m.height = 0.1
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	p.position = _posicao_lugar(int(c["lugar"])) + Vector3(0, 0.04, 0)
	add_child(p)
	c["fumaca"] = p
	var ing := str(c.get("ing", "carne"))
	Eventos.avisar(Dados.t("aviso_carne_queimou") if ing == "carne"
		else Dados.t("aviso_proteina_queimou", {"ing": Dados.nome_ingrediente(ing)}), "ruim")
