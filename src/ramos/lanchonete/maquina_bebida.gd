class_name MaquinaBebida
extends ObjetoLoja
## Estações de bebida da Marin (a peça do catálogo diz os sabores, o tempo e o jeito):
## - máquina de refrigerante: 4 bicos, um sabor em cada, na cor do bico (cola, laranja, guaraná, limão);
## - máquina de café: 1 bico, café na xícara com pires;
## - liquidificador ("bater"): bate o milkshake chacoalhando o copo e serve no copo ao lado.
## Mão vazia mirando um bico: põe o copo embaixo, puxa a alavanca e enche sozinho.
## Cheio: pega o copo. A bebida vai pra bancada ou pro lanche pronto na janela, junto com o lanche.
## Café e liquidificador vão em cima de um balcãozinho (a peça já vem com ele).

const SABORES := ["cola", "laranja", "guarana", "limao"]  # os da máquina de refrigerante
const CORES := {
	"cola": Color("#4A2416"), "guarana": Color("#C9852B"),
	"laranja": Color("#F29A2E"), "limao": Color("#E3D34A"),
	"cafe": Color("#3B2014"), "milkshake": Color("#F4A9C6"),
}
const TEMPO_ENCHER := 2.5  # padrão (a peça pode ter "tempo")
const ALTURA_CHEIO := 0.2  # topo do líquido no copo da Marin (o disco "bebida")
const ALTURA_VAZIO := 0.03
const EXTRAS_DO_CHEIO := ["canudo", "chantilly", "cereja"]  # aparecem quando termina de encher

## Por bico: {"sabor", "no": copo, "t": segundos enchendo (-1 = sem copo), "jato": MeshInstance3D}
var bicos: Array[Dictionary] = []
var sabores: Array = SABORES
var tempo_encher := TEMPO_ENCHER
var modo := "bico"  # "bico" (enche embaixo do bico) ou "bater" (liquidificador)


func preparar() -> void:
	var cat := Dados.peca(id_peca)
	sabores = cat.get("sabores", SABORES)
	tempo_encher = float(cat.get("tempo", TEMPO_ENCHER))
	modo = str(cat.get("modo", "bico"))
	if cat.has("balcaozinho"):
		_montar_balcaozinho(float(cat.get("elevar", 0.9)))
	for i in sabores.size():
		var bico := visual.find_child("bico%d" % i, true, false) as Node3D
		if bico == null and sabores.size() == 1:
			bico = visual.find_child("bico", true, false) as Node3D
		var pos := Vector3(-0.27 + 0.18 * i, 0.72, 0.32)  # placeholder: mesmas medidas do modelo
		if modo == "bater":
			pos = Vector3(0.3, 0.0, 0.08)  # o copo fica do lado do liquidificador
		elif bico != null:
			pos = _pos_relativa(bico)
		var alavanca := visual.find_child("alavanca%d" % i, true, false) as Node3D
		bicos.append({"sabor": str(sabores[i]), "no": null, "t": -1.0, "pos": pos, "alavanca": alavanca, "jato": null})
	var bandeja := visual.find_child("bandeja", true, false) as Node3D
	_altura_bandeja = (_pos_relativa(bandeja).y + 0.025) if bandeja != null else (0.0 if modo == "bater" else 0.36)


## Balcãozinho de madeira embaixo da máquina de café / liquidificador (a peça fica elevada).
func _montar_balcaozinho(altura: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Balcaozinho"
	var caixa := BoxMesh.new()
	caixa.size = Vector3(maxf(tamanho.x + 0.25, 0.75), altura, maxf(tamanho.z + 0.1, 0.55))
	mi.mesh = caixa
	mi.material_override = Visuais.material(Color("#B07A4E"))
	mi.position = Vector3(0, -altura / 2.0, 0)
	visual.add_child(mi)
	var tampo := MeshInstance3D.new()
	var t := BoxMesh.new()
	t.size = caixa.size + Vector3(0.04, -altura + 0.04, 0.04)
	tampo.mesh = t
	tampo.material_override = Visuais.material(Color("#EDE3D3"))
	tampo.position = Vector3(0, -0.02, 0)
	visual.add_child(tampo)


var _altura_bandeja := 0.36


func _pos_relativa(no: Node3D) -> Vector3:
	var xf := Transform3D.IDENTITY
	var atual: Node = no
	while atual != null and atual != visual and atual is Node3D:
		xf = (atual as Node3D).transform * xf
		atual = atual.get_parent()
	return xf.origin  # no espaço do visual (os copos e o jato são filhos dele)


static func nome(sabor: String) -> String:
	return Dados.t("bebida_" + sabor)


## O copo da bebida: os da Marin com a cor do sabor (o suco de laranja usa o copo de suco), o
## milkshake com chantilly e cereja, e o café na xícara com pires. cheio: 0..1.
static func copo(sabor: String, cheio := 1.0) -> Node3D:
	var v: Node3D
	var altura := Vector2(ALTURA_VAZIO, ALTURA_CHEIO)
	if sabor == "cafe":
		v = _xicara()
		altura = Vector2(0.03, 0.075)
	else:
		var modelo := "milkshake" if sabor == "milkshake" else ("copo_suco" if sabor == "laranja" else "copo_refrigerante")
		v = Visuais.modelo("produto", modelo, Jogo.ramo, Vector3(0.15, 0.32, 0.15),
			{"cru": true, "forma": "cilindro", "cor": Color("#F4F1EA")})
	v.set_meta("altura_liquido", altura)
	var liquido := v.find_child("bebida", true, false) as MeshInstance3D
	if liquido != null:
		if sabor != "milkshake":  # o milkshake já vem rosinha da Marin
			var m := StandardMaterial3D.new()
			m.albedo_color = CORES.get(sabor, Color.WHITE)
			m.roughness = 0.3
			liquido.material_override = m
		liquido.position.y = lerpf(altura.x, altura.y, cheio)
		liquido.visible = cheio > 0.02
	for extra in EXTRAS_DO_CHEIO:
		var no := v.find_child(extra, true, false) as Node3D
		if no != null:
			no.visible = cheio >= 1.0
	return v


## Xícara branca com asa, em cima do pires do Kenney (`xicara`, que é só o pires). ~12 cm.
static func _xicara() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Xicara"
	var branco := Visuais.material(Color("#FAF6EF"))
	var pires := Visuais.modelo("produto", "xicara", Jogo.ramo, Vector3(0.14, 0.015, 0.14), {"cru": true, "forma": "cilindro", "cor": Color("#FAF6EF")})
	if pires.name != "Placeholder":
		pires.scale = Vector3.ONE * 0.4
	for mi in pires.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = branco  # a textura do kit não veio junto
	raiz.add_child(pires)
	var corpo := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.042
	cil.bottom_radius = 0.032
	cil.height = 0.07
	cil.radial_segments = 14
	cil.rings = 1
	corpo.mesh = cil
	corpo.material_override = branco
	corpo.position.y = 0.015 + 0.035
	raiz.add_child(corpo)
	var asa := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.014
	toro.outer_radius = 0.024
	toro.rings = 10
	toro.ring_segments = 6
	asa.mesh = toro
	asa.material_override = branco
	asa.rotation_degrees = Vector3(90, 0, 0)
	asa.position = Vector3(0.045, 0.052, 0)
	raiz.add_child(asa)
	var liquido := MeshInstance3D.new()
	liquido.name = "bebida"
	var disco := CylinderMesh.new()
	disco.top_radius = 0.039
	disco.bottom_radius = 0.039
	disco.height = 0.004
	disco.radial_segments = 14
	disco.rings = 1
	liquido.mesh = disco
	raiz.add_child(liquido)
	return raiz


func _process(delta: float) -> void:
	for b in bicos:
		if b["no"] == null or float(b["t"]) < 0.0 or float(b["t"]) >= tempo_encher:
			continue
		b["t"] = minf(float(b["t"]) + delta, tempo_encher)
		var f := float(b["t"]) / tempo_encher
		var c := b["no"] as Node3D
		var altura: Vector2 = c.get_meta("altura_liquido", Vector2(ALTURA_VAZIO, ALTURA_CHEIO))
		var liquido := c.find_child("bebida", true, false) as Node3D
		if liquido != null:
			liquido.visible = modo != "bater" or f >= 1.0
			liquido.position.y = lerpf(altura.x, altura.y, f if modo != "bater" else 1.0)
		if modo == "bater":
			_chacoalhar(f)
		if f >= 1.0:
			_parar_jato(b)
			for extra in EXTRAS_DO_CHEIO:
				var no := c.find_child(extra, true, false) as Node3D
				if no != null:
					no.visible = true
					var escala := no.scale
					no.scale = escala * 0.2
					no.create_tween().tween_property(no, "scale", escala, 0.2) \
						.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Visuais.tocar("sininho", -8.0)


var _base_copo_liq := {}  # liquidificador: posição de repouso das peças que chacoalham


## Liquidificador batendo: o copo, o conteúdo e a tampa tremem, as luzinhas piscam.
func _chacoalhar(f: float) -> void:
	# um tremor só pro conjunto todo (copo, conteúdo, tampa e alça juntos): se cada peça tremer
	# do seu jeito, o conteúdo atravessa o vidro e a textura pisca
	var t := Time.get_ticks_msec() / 1000.0
	var forca := 0.0 if f >= 1.0 else clampf(f * 6.0, 0.0, 1.0) * clampf((1.0 - f) * 8.0, 0.0, 1.0)
	var desloc := Vector3(sin(t * 41.0) * 0.0035, absf(sin(t * 67.0)) * 0.0025, cos(t * 37.0) * 0.0035) * forca
	for nome_no in ["copo", "conteudo", "tampa", "puxador"]:
		var no := visual.find_child(nome_no, true, false) as Node3D
		if no == null:
			continue
		if not _base_copo_liq.has(nome_no):
			_base_copo_liq[nome_no] = no.position
		no.position = (_base_copo_liq[nome_no] as Vector3) + desloc
	for i in 3:
		var luz := visual.find_child("luz%d" % i, true, false) as Node3D
		if luz != null:
			luz.visible = f >= 1.0 or int(f * 12.0 + i) % 3 != 0


## Qual bico a mira aponta (o mais perto do ponto do raio, na largura da máquina).
func bico_mirado(j: Jogador) -> int:
	var x := 0.0
	if j != null and j._raio != null and j._raio.is_colliding():
		x = visual.to_local(j._raio.get_collision_point()).x if visual.is_inside_tree() else 0.0
	var melhor := 0
	for i in bicos.size():
		if absf(float(bicos[i]["pos"].x) - x) < absf(float(bicos[melhor]["pos"].x) - x):
			melhor = i
	return melhor


func cheio(i: int) -> bool:
	return bicos[i]["no"] != null and float(bicos[i]["t"]) >= tempo_encher


func acao(j: Jogador) -> String:
	var i := bico_mirado(j)
	var b := bicos[i]
	var sabor := nome(str(b["sabor"]))
	if b["no"] == null:
		return Dados.t("acao_servir_bebida", {"bebida": sabor}) if j.mao_vazia() else Dados.t("acao_mao_cheia")
	if not cheio(i):
		return Dados.t("acao_enchendo_bebida", {"bebida": sabor})
	return Dados.t("acao_pegar_bebida", {"bebida": sabor}) if j.mao_vazia() else Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if not j.mao_vazia():
		return
	var i := bico_mirado(j)
	if bicos[i]["no"] == null:
		servir(i)
	elif cheio(i):
		j.segurar(tirar(i))
		Visuais.tocar("pegar")


## Põe o copo no bico e começa a encher (jogador e testes).
func servir(i: int) -> bool:
	var b := bicos[i]
	if b["no"] != null:
		return false
	var c := copo(str(b["sabor"]), 0.0)
	c.scale = Vector3.ONE * (1.0 if str(b["sabor"]) == "cafe" else 0.8)
	visual.add_child(c)
	var alvo := Vector3(float(b["pos"].x), _altura_bandeja, float(b["pos"].z) + (0.02 if modo == "bico" else 0.0))
	c.position = alvo + Vector3(0, 0.08, 0.12)
	c.create_tween().tween_property(c, "position", alvo, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b["no"] = c
	b["t"] = 0.0
	_puxar_alavanca(b)
	if modo == "bico":
		_abrir_jato(b, alvo)
	Visuais.tocar("fritando" if modo == "bater" else "repor", -6.0 if modo == "bater" else 0.0)
	return true


## Tira o copo cheio: {"tipo": "bebida", "sabor": ...}.
func tirar(i: int) -> Dictionary:
	var b := bicos[i]
	if b["no"] == null:
		return {}
	(b["no"] as Node3D).queue_free()
	b["no"] = null
	b["t"] = -1.0
	_parar_jato(b)
	return {"tipo": "bebida", "sabor": str(b["sabor"])}


## Primeiro bico com o sabor (o cozinheiro e os testes procuram por sabor).
func bico_do_sabor(sabor: String) -> int:
	return sabores.find(sabor)


func _puxar_alavanca(b: Dictionary) -> void:
	var a := b["alavanca"] as Node3D
	if a == null:
		return
	var tw := a.create_tween()
	tw.tween_property(a, "rotation:x", 0.45, 0.12)
	tw.tween_interval(tempo_encher - 0.3)
	tw.tween_property(a, "rotation:x", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Fiozinho de bebida caindo do bico até o copo.
func _abrir_jato(b: Dictionary, alvo: Vector3) -> void:
	var jato := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.008
	cil.bottom_radius = 0.008
	cil.radial_segments = 6
	cil.rings = 1
	var topo := float(b["pos"].y) - 0.08
	var base := alvo.y + (0.07 if str(b["sabor"]) == "cafe" else 0.12)
	cil.height = maxf(0.02, topo - base)
	jato.mesh = cil
	var m := StandardMaterial3D.new()
	m.albedo_color = CORES.get(str(b["sabor"]), Color.WHITE)
	jato.material_override = m
	jato.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jato.position = Vector3(alvo.x, (topo + base) / 2.0, alvo.z)
	visual.add_child(jato)
	b["jato"] = jato


func _parar_jato(b: Dictionary) -> void:
	if b["jato"] != null and is_instance_valid(b["jato"]):
		(b["jato"] as Node3D).queue_free()
	b["jato"] = null
