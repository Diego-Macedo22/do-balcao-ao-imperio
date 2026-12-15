class_name MaquinaBebida
extends ObjetoLoja
## Máquina de refrigerante da Marin: 4 bicos, um sabor em cada, na cor do bico (cola, laranja, guaraná, limão).
## Mão vazia mirando um bico: põe o copo embaixo, puxa a alavanca e enche sozinho (uns 2,5 s).
## Cheio: pega o copo. A bebida vai pra bancada ou pro lanche pronto na janela, junto com o lanche.

const SABORES := ["cola", "laranja", "guarana", "limao"]
const CORES := {
	"cola": Color("#4A2416"), "guarana": Color("#C9852B"),
	"laranja": Color("#F29A2E"), "limao": Color("#E3D34A"),
}
const TEMPO_ENCHER := 2.5
const ALTURA_CHEIO := 0.2  # topo do líquido no copo da Marin (o disco "bebida")
const ALTURA_VAZIO := 0.03

## Por bico: {"sabor", "no": copo, "t": segundos enchendo (-1 = sem copo), "jato": MeshInstance3D}
var bicos: Array[Dictionary] = []


func preparar() -> void:
	for i in SABORES.size():
		var bico := visual.find_child("bico%d" % i, true, false) as Node3D
		var pos := Vector3(-0.27 + 0.18 * i, 0.72, 0.32)  # placeholder: mesmas medidas do modelo
		if bico != null:
			pos = _pos_relativa(bico)
		var alavanca := visual.find_child("alavanca%d" % i, true, false) as Node3D
		bicos.append({"sabor": SABORES[i], "no": null, "t": -1.0, "pos": pos, "alavanca": alavanca, "jato": null})
	var bandeja := visual.find_child("bandeja", true, false) as Node3D
	_altura_bandeja = (_pos_relativa(bandeja).y + 0.025) if bandeja != null else 0.36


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


## O copo da Marin com a cor do sabor (o suco de laranja usa o copo de suco). cheio: 0..1.
static func copo(sabor: String, cheio := 1.0) -> Node3D:
	var modelo := "copo_suco" if sabor == "laranja" else "copo_refrigerante"
	var v := Visuais.modelo("produto", modelo, Jogo.ramo, Vector3(0.15, 0.32, 0.15),
		{"cru": true, "forma": "cilindro", "cor": Color("#F4F1EA")})
	var liquido := v.find_child("bebida", true, false) as MeshInstance3D
	if liquido != null:
		var m := StandardMaterial3D.new()
		m.albedo_color = CORES.get(sabor, Color.WHITE)
		m.roughness = 0.3
		liquido.material_override = m
		liquido.position.y = lerpf(ALTURA_VAZIO, ALTURA_CHEIO, cheio)
		liquido.visible = cheio > 0.02
	var canudo := v.find_child("canudo", true, false) as Node3D
	if canudo != null:
		canudo.visible = cheio >= 1.0
	return v


func _process(delta: float) -> void:
	for b in bicos:
		if b["no"] == null or float(b["t"]) < 0.0 or float(b["t"]) >= TEMPO_ENCHER:
			continue
		b["t"] = minf(float(b["t"]) + delta, TEMPO_ENCHER)
		var f := float(b["t"]) / TEMPO_ENCHER
		var liquido := (b["no"] as Node3D).find_child("bebida", true, false) as Node3D
		if liquido != null:
			liquido.visible = true
			liquido.position.y = lerpf(ALTURA_VAZIO, ALTURA_CHEIO, f)
		if f >= 1.0:
			_parar_jato(b)
			var canudo := (b["no"] as Node3D).find_child("canudo", true, false) as Node3D
			if canudo != null:
				canudo.visible = true
				canudo.scale = Vector3.ONE * 0.2
				canudo.create_tween().tween_property(canudo, "scale", Vector3.ONE, 0.2) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Visuais.tocar("sininho", -8.0)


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
	return bicos[i]["no"] != null and float(bicos[i]["t"]) >= TEMPO_ENCHER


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
	c.scale = Vector3.ONE * 0.8
	visual.add_child(c)
	var alvo := Vector3(float(b["pos"].x), _altura_bandeja, float(b["pos"].z) + 0.02)
	c.position = alvo + Vector3(0, 0.08, 0.12)
	c.create_tween().tween_property(c, "position", alvo, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b["no"] = c
	b["t"] = 0.0
	_puxar_alavanca(b)
	_abrir_jato(b, alvo)
	Visuais.tocar("repor")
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
	return SABORES.find(sabor)


func _puxar_alavanca(b: Dictionary) -> void:
	var a := b["alavanca"] as Node3D
	if a == null:
		return
	var tw := a.create_tween()
	tw.tween_property(a, "rotation:x", 0.45, 0.12)
	tw.tween_interval(TEMPO_ENCHER - 0.3)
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
	var base := alvo.y + 0.12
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
