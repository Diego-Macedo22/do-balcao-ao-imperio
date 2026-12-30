class_name MaquinaBebida
extends ObjetoLoja
## Estações de bebida da Marin (a peça do catálogo diz os sabores, o tempo e o jeito):
## - máquina de refrigerante: 4 bicos, um sabor em cada, na cor do bico (cola, laranja, guaraná, limão);
## - máquina de café: 1 bico, café na xícara com pires;
## - liquidificador ("bater"): bate o milkshake chacoalhando o copo e serve no copo ao lado.
## - refresqueira: água e sucos nos tanques transparentes.
## Refrigerante, água e suco são na mão: pega o copo da pilha (gasta 1 copo), põe embaixo do bico do sabor, aperta
## (gasta 1 dose de xarope ou polpa), espera encher e leva. Café e milkshake saem com um toque só.
## Sem copo ou sem xarope não sai nada: a caixa vem da Feira Express e se repõe aqui mesmo (Bebidas).
## A bebida cheia vai pra bancada ou pro lanche pronto na janela, junto com o lanche.
## Café e liquidificador vão em cima de um balcãozinho (a peça já vem com ele).

const SABORES := ["cola", "laranja", "guarana", "limao"]  # os da máquina de refrigerante
const TEMPO_ENCHER := 2.5  # padrão (a peça pode ter "tempo")
const ALTURA_CHEIO := 0.2  # topo do líquido no copo da Marin (o disco "bebida")
const ALTURA_VAZIO := 0.03
const EXTRAS_DO_CHEIO := ["canudo", "chantilly", "cereja"]  # aparecem quando termina de encher

## Por bico: {"sabor", "no": copo, "t": segundos enchendo (-1 = sem copo ou copo vazio esperando), "jato", "luz"}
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
		bicos.append({"sabor": str(sabores[i]), "no": null, "t": -1.0, "pos": pos, "alavanca": alavanca, "jato": null, "luz": null})
	var bandeja := visual.find_child("bandeja", true, false) as Node3D
	Bebidas.liberar(sabores)
	_copos = visual.find_child("copos", true, false) as Node3D
	for i in bicos.size():
		_por_luz(i)
	if not Eventos.estoque_mudou.is_connected(_ver_estoque):
		Eventos.estoque_mudou.connect(_ver_estoque)
	_ver_estoque()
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


static func icone(sabor: String) -> String:
	return Bebidas.icone(sabor)


## O copo da bebida: os da Marin com a cor do sabor (os sucos usam o copo de suco), o
## milkshake com chantilly e cereja, e o café na xícara com pires. cheio: 0..1.
static func copo(sabor: String, cheio := 1.0) -> Node3D:
	var v: Node3D
	var altura := Vector2(ALTURA_VAZIO, ALTURA_CHEIO)
	if sabor == "cafe":
		v = _xicara()
		altura = Vector2(0.02, 0.055)
	else:
		v = Visuais.modelo("produto", Bebidas.modelo(sabor), Jogo.ramo, Vector3(0.15, 0.32, 0.15),
			{"cru": true, "forma": "cilindro", "cor": Color("#F4F1EA")})
	v.set_meta("altura_liquido", altura)
	var liquido := v.find_child("bebida", true, false) as MeshInstance3D
	if liquido != null:
		if sabor != "milkshake":  # o milkshake já vem rosinha da Marin
			var m := StandardMaterial3D.new()
			m.albedo_color = Bebidas.cor(sabor)
			m.roughness = 0.3
			liquido.material_override = m
		liquido.position.y = lerpf(altura.x, altura.y, cheio)
		liquido.visible = cheio > 0.02
	for extra in EXTRAS_DO_CHEIO:
		var no := v.find_child(extra, true, false) as Node3D
		if no != null:
			no.visible = cheio >= 1.0
	if cheio >= 1.0:
		_xicara_cheia(v)
	return v


## Xícara terminou de encher: some o disco e aparece o corpo com o café da Marin.
static func _xicara_cheia(v: Node3D) -> void:
	var cheio := v.find_child("corpo_cheio", true, false) as Node3D
	if cheio == null:
		return
	cheio.visible = true
	var vazio := v.find_child("corpo_vazio", true, false) as Node3D
	if vazio != null:
		vazio.visible = false
	var liquido := v.find_child("bebida", true, false) as Node3D
	if liquido != null:
		liquido.visible = false


## Xícara da Marin (Kenney CC0 + alça em arco), com pires: a vazia enquanto enche (o café sobe num disco)
## e, quando termina, troca o corpo pelo da `xicara_cafe` (com o café dentro). ~14 cm de pires.
const ESCALA_XICARA := 0.39


static func _xicara() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Xicara"
	var vazia := Visuais.modelo("produto", "xicara_vazia", Jogo.ramo, Vector3(0.14, 0.06, 0.14), {"cru": true, "forma": "cilindro", "cor": Color("#FAF6EF")})
	if vazia.name != "Placeholder":
		vazia.scale = Vector3.ONE * ESCALA_XICARA
		var corpo := vazia.find_child("xicara_cafe", true, false)
		if corpo != null:
			corpo.name = "corpo_vazio"
		var cheia := Visuais.modelo("produto", "xicara_cafe", Jogo.ramo, Vector3.ONE * 0.1, {"cru": true})
		var corpo_cheio := cheia.find_child("xicara_cafe", true, false) as Node3D
		if corpo != null and corpo_cheio != null:
			corpo_cheio.get_parent().remove_child(corpo_cheio)
			corpo_cheio.owner = null
			corpo_cheio.name = "corpo_cheio"
			corpo_cheio.visible = false
			corpo.get_parent().add_child(corpo_cheio)
		cheia.free()
	raiz.add_child(vazia)
	var liquido := MeshInstance3D.new()
	liquido.name = "bebida"
	var disco := CylinderMesh.new()
	disco.top_radius = 0.036
	disco.bottom_radius = 0.036
	disco.height = 0.004
	disco.radial_segments = 14
	disco.rings = 1
	liquido.mesh = disco
	raiz.add_child(liquido)
	return raiz


func _process(delta: float) -> void:
	_piscar(delta)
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
			_xicara_cheia(c)
			for extra in EXTRAS_DO_CHEIO:
				var no := c.find_child(extra, true, false) as Node3D
				if no != null:
					no.visible = true
					var escala := no.scale
					no.scale = escala * 0.2
					no.create_tween().tween_property(no, "scale", escala, 0.2) \
						.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Visuais.tocar("sininho", -4.0)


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
	if j != null and j._raio != null and j._raio.is_colliding() and _eh_meu(j._raio.get_collider()):
		x = visual.to_local(j._raio.get_collision_point()).x if visual.is_inside_tree() else 0.0
	else:  # câmera de cima: sem mira, vale o bico que pede atenção (cheio, com copo esperando, ou o do pedido)
		return bico_da_vez()
	var melhor := 0
	for i in bicos.size():
		if absf(float(bicos[i]["pos"].x) - x) < absf(float(bicos[melhor]["pos"].x) - x):
			melhor = i
	return melhor


func cheio(i: int) -> bool:
	return bicos[i]["no"] != null and float(bicos[i]["t"]) >= tempo_encher


## Sem mira fina: copo cheio, depois copo esperando, depois o sabor que os seus pedidos querem.
func bico_da_vez() -> int:
	for i in bicos.size():
		if cheio(i):
			return i
	for i in bicos.size():
		if esperando(i):
			return i
	var quer := _pedidos()
	for i in bicos.size():
		if quer.has(bicos[i]["sabor"]) and bicos[i]["no"] == null:
			return i
	for i in bicos.size():
		if quer.has(bicos[i]["sabor"]):
			return i  # enchendo: espera esse
	for i in bicos.size():
		if bicos[i]["no"] == null:
			return i
	return 0


func _eh_meu(n: Variant) -> bool:
	return n is Node and (n == self or is_ancestor_of(n))


## Sabores dos pedidos que são do jogador.
func _pedidos() -> Array:
	return loja.tickets.map(func(t): return t.bebida if t is Pedido else "") if loja != null else []


## O copo se põe à mão (refrigerante, água, suco); café e milkshake saem com um toque só.
func na_mao() -> bool:
	return modo != "bater" and sabores.any(func(s): return bool(Bebidas.dados(str(s)).get("copo", false)))


## Copo vazio embaixo do bico, esperando apertar.
func esperando(i: int) -> bool:
	return bicos[i]["no"] != null and float(bicos[i]["t"]) < 0.0


func _aceita_caixa(ing: String) -> bool:
	return sabores.any(func(s): return Bebidas.gasta(str(s)).has(ing))


func _falta_texto(ing: String) -> String:
	var tem: bool = int(Jogo.estoque_reserva.get(ing, 0)) > 0
	return "!" + Dados.t("acao_falta_na_maquina" if tem else "acao_acabou_na_maquina", {"ing": Dados.nome_ingrediente(ing).to_lower()})


func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := j.caixa_para(_aceita_caixa)
		if ing != "":
			return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
		var topo := str(j.segurando["ingrediente"])
		return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(topo)}) if _aceita_caixa(topo) else Dados.t("acao_mao_cheia")
	var i := bico_mirado(j)
	var b := bicos[i]
	var sabor := nome(str(b["sabor"]))
	if j.segura("copo"):
		return Dados.t("acao_por_copo", {"bebida": sabor}) if b["no"] == null else Dados.t("acao_bico_ocupado")
	if esperando(i):
		if not j.mao_vazia():
			return Dados.t("acao_mao_cheia")
		var f := Bebidas.falta(str(b["sabor"]), false)
		return _falta_texto(f) if f != "" else Dados.t("acao_encher_copo", {"bebida": sabor})
	if b["no"] == null:
		if not j.mao_vazia():
			return Dados.t("acao_mao_cheia")
		var f := Bebidas.falta(str(b["sabor"]))
		if na_mao():
			var n := int(Jogo.estoque_estacao.get(Bebidas.COPO, 0))
			return Dados.t("acao_pegar_copo", {"n": n}) if n > 0 else _falta_texto(Bebidas.COPO)
		return _falta_texto(f) if f != "" else Dados.t("acao_servir_bebida", {"bebida": sabor})
	if not cheio(i):
		return Dados.t("acao_enchendo_bebida", {"bebida": sabor})
	return Dados.t("acao_pegar_bebida", {"bebida": sabor}) if j.mao_vazia() else Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := j.caixa_para(_aceita_caixa)
		if ing != "":
			j.usar_caixa(ing)
			Jogo.repor_estacao(ing)
			Progressao.ganhar("repor_estacao")
			Visuais.tocar("repor")
		return
	var i := bico_mirado(j)
	if j.segura("copo"):
		if bicos[i]["no"] == null:
			j.esvaziar_mao()
			por_copo(i)
		return
	if not j.mao_vazia():
		return
	if esperando(i):
		encher(i)
	elif bicos[i]["no"] == null:
		if not na_mao():
			servir(i)
		elif Jogo.usar_da_estacao(Bebidas.COPO):
			j.segurar({"tipo": "copo"})
			Visuais.tocar("pegar")
	elif cheio(i):
		j.segurar(tirar(i))
		Visuais.tocar("pegar")


## 1º passo da máquina: o copo vazio embaixo do bico (já saiu do estoque quando foi pra mão).
func por_copo(i: int) -> bool:
	var b := bicos[i]
	if b["no"] != null:
		return false
	var c := copo(str(b["sabor"]), 0.0)
	c.scale = Vector3.ONE * (1.0 if str(b["sabor"]) == "cafe" else 0.8)
	visual.add_child(c)
	var alvo := _embaixo(b)
	c.position = alvo + Vector3(0, 0.08, 0.12)
	c.create_tween().tween_property(c, "position", alvo, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	b["no"] = c
	b["t"] = -1.0
	Visuais.tocar("repor", -8.0)
	return true


## 2º passo: aperta o sabor. Gasta a dose; sem xarope, nada sai.
func encher(i: int) -> bool:
	if not esperando(i) or not Bebidas.gastar(str(bicos[i]["sabor"]), false):
		return false
	_comecar_a_encher(i)
	return true


func _comecar_a_encher(i: int) -> void:
	var b := bicos[i]
	b["t"] = 0.0
	_puxar_alavanca(b)
	if modo == "bico":
		_abrir_jato(b, _embaixo(b))
		if str(Bebidas.dados(str(b["sabor"])).get("familia", "")) == "refrigerante":
			_gas(b)
	# cada um no seu tempo: o som é esticado de leve pra acabar junto com o copo cheio
	if modo == "bater":
		Visuais.tocar("liquidificador", -2.0, clampf(3.7 / tempo_encher, 0.75, 1.3))
	else:
		Visuais.tocar("servir_bebida", -2.0, clampf(2.4 / tempo_encher, 0.75, 1.3))


## Tudo de uma vez (equipe, café, liquidificador e testes): copo, dose e bico aberto.
func servir(i: int, da_equipe := false) -> bool:
	var sabor := str(bicos[i]["sabor"])
	if bicos[i]["no"] != null or not (Bebidas.gastar_da_equipe(sabor) if da_equipe else Bebidas.gastar(sabor)):
		return false
	por_copo(i)
	_comecar_a_encher(i)
	return true


func _embaixo(b: Dictionary) -> Vector3:
	return Vector3(float(b["pos"].x), _altura_bandeja, float(b["pos"].z) + (0.02 if modo == "bico" else 0.0))


## Bolhinhas subindo no copo enquanto o refrigerante cai.
func _gas(b: Dictionary) -> void:
	if Acesso.calma:
		return
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.5
	p.one_shot = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.022
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.22
	var m := SphereMesh.new()
	m.radius = 0.0035
	m.height = 0.007
	m.radial_segments = 5
	m.rings = 2
	m.material = Visuais.material(Bebidas.cor(str(b["sabor"])).lightened(0.55))
	p.mesh = m
	p.position = Vector3(0, 0.1, 0)
	(b["no"] as Node3D).add_child(p)
	get_tree().create_timer(tempo_encher).timeout.connect(func():
		if is_instance_valid(p):
			p.emitting = false)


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


# --- O estoque à vista: a pilha de copos, o nível dos tanques e a luzinha de cada bico -----------------------

const LUZ_OK := Color("#7ED957")
const LUZ_POUCO := Color("#FFB13D")
const LUZ_VAZIO := Color("#D64541")
const POUCAS_DOSES := 5

var _copos: Node3D
var _t_luz := 0.0


func _por_luz(i: int) -> void:
	if modo == "bater":
		return
	var luz := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 0.012
	e.height = 0.024
	e.radial_segments = 8
	e.rings = 4
	luz.mesh = e
	luz.material_override = StandardMaterial3D.new()
	(luz.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var marca := visual.find_child("luz_bico%d" % i, true, false) as Node3D
	luz.position = _pos_relativa(marca) if marca != null else (bicos[i]["pos"] as Vector3) + Vector3(0, 0.075, 0.035)
	visual.add_child(luz)
	bicos[i]["luz"] = luz


func doses(i: int) -> int:
	var menos := 999
	for ing in Bebidas.gasta(str(bicos[i]["sabor"])):
		if ing != Bebidas.COPO:
			menos = mini(menos, int(Jogo.estoque_estacao.get(ing, 0)))
	return menos


func _ver_estoque() -> void:
	for i in bicos.size():
		var n := doses(i)
		var luz := bicos[i].get("luz") as MeshInstance3D
		if luz != null:
			(luz.material_override as StandardMaterial3D).albedo_color = LUZ_VAZIO if n <= 0 else (LUZ_POUCO if n <= POUCAS_DOSES else LUZ_OK)
		var tanque := visual.find_child("nivel%d" % i, true, false) as Node3D
		if tanque != null:
			var cap := float(Jogo.capacidade_estacao(str(Bebidas.gasta(str(bicos[i]["sabor"]))[0])))
			tanque.visible = n > 0
			tanque.scale.y = clampf(n / cap, 0.06, 1.0)
	if _copos != null:
		var c := int(Jogo.estoque_estacao.get(Bebidas.COPO, 0))
		_copos.visible = c > 0
		_copos.scale.y = clampf(c / 30.0, 0.15, 1.0)


## A luz do sabor que um pedido seu quer fica pulsando: dá pra achar o bico sem ler.
func _piscar(delta: float) -> void:
	_t_luz += delta
	if Engine.get_process_frames() % 4 != 0:
		return
	var quer := _pedidos()
	for b in bicos:
		var luz := b.get("luz") as Node3D
		if luz != null:
			luz.scale = Vector3.ONE * (1.5 + (0.0 if Acesso.calma else 0.4 * sin(_t_luz * 6.0)) if b["no"] == null and quer.has(b["sabor"]) else 1.0)


func _exit_tree() -> void:
	if Eventos.estoque_mudou.is_connected(_ver_estoque):
		Eventos.estoque_mudou.disconnect(_ver_estoque)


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
	m.albedo_color = Bebidas.cor(str(b["sabor"]))
	jato.material_override = m
	jato.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jato.position = Vector3(alvo.x, (topo + base) / 2.0, alvo.z)
	visual.add_child(jato)
	b["jato"] = jato


func _parar_jato(b: Dictionary) -> void:
	if b["jato"] != null and is_instance_valid(b["jato"]):
		(b["jato"] as Node3D).queue_free()
	b["jato"] = null
