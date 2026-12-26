class_name FornoPizza
extends ObjetoLoja
## Forno a lenha de cúpula do Duet. A pizza crua entra na pá, assa em `tempo` segundos e tem `margem`
## segundos pra sair antes de queimar (data/ramos.json → forno_pizza). Cabem `lugares` pizzas.
## O queijo derrete no meio do caminho; pronta, apita; queimando, solta fumaça pela boca.
## Pizza tirada antes da hora volta crua pra mão e continua de onde parou se voltar pro forno.

const ESCALA := 0.85
const CHAO := 0.995 * ESCALA  # piso de dentro do forno
const BOCA_Z := 0.72 * ESCALA  # frente da boca
const FUNDO_Z := 0.2 * ESCALA
const LUGARES := [Vector2(-0.08, 0.02), Vector2(0.08, 0.40)]  # uma no fundo, outra perto da boca: as duas aparecem
const ESCALA_PA := 1.15  # a pá leva a pizza de 36 cm
const BOCA := AABB(Vector3(-0.36, 0.9, 0.22), Vector3(0.72, 0.55, 0.46))  # caixa da boca no modelo cru
const FURO := AABB(Vector3(-0.31, 0.95, 0.1), Vector3(0.62, 0.43, 0.54))  # a cúpula é maciça: abre a frente dela
const CAVIDADE := Vector3(0.42, 0.38, 0.5)  # raios da cúpula de dentro (modelo cru)
const COR_FOGO := Color("#FF8A3D")

## Uma entrada por pizza: {lugar, pizza (dict), t (segundos), no, estagio, etiqueta, fumaca, entrando, dono}
## dono: o cozinheiro que está cuidando dela (o jogador não mexe); sobra: largada por um cozinheiro.
var pizzas: Array = []
var _fogo: OmniLight3D
var _brasas: CPUParticles3D
var _relogio := 0.0
var _avisou := false
static var _malha_aberta: Mesh  # o forno do Duet sem a placa preta da boca

func preparar() -> void:
	_abrir_boca()
	_fogo = OmniLight3D.new()
	_fogo.name = "Fogo"
	_fogo.light_color = COR_FOGO
	_fogo.omni_range = 1.6
	_fogo.light_energy = 0.9
	_fogo.shadow_enabled = false
	_fogo.position = Vector3(0, CHAO + 0.25, 0.15 * ESCALA)
	add_child(_fogo)
	_brasas = CPUParticles3D.new()
	_brasas.name = "Brasas"
	_brasas.amount = 10
	_brasas.lifetime = 1.1
	_brasas.direction = Vector3.UP
	_brasas.spread = 25.0
	_brasas.initial_velocity_min = 0.12
	_brasas.initial_velocity_max = 0.3
	_brasas.gravity = Vector3(0, 0.15, 0)
	_brasas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_brasas.emission_box_extents = Vector3(0.18, 0.01, 0.05)
	var m := SphereMesh.new()
	m.radius = 0.006
	m.height = 0.012
	m.radial_segments = 4
	m.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#FFB347")
	m.material = mat
	_brasas.mesh = m
	_brasas.position = Vector3(0, CHAO + 0.03, -0.15 * ESCALA)
	add_child(_brasas)


## A boca do forno do Duet vem fechada: uma placa preta (a porta) e um bloco escuro tapando o túnel.
## Por dentro o modelo já tem a cúpula (virada pra dentro) e o piso, então é só tirar essas duas peças
## (uma vez, a malha fica guardada) pra ver a pizza assando com a luz do fogo.
func _abrir_boca() -> void:
	var mi := visual.find_child("Mesh", true, false) as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	if _malha_aberta == null:
		_malha_aberta = FornoPizza.sem_porta(mi.mesh)
	mi.mesh = _malha_aberta
	# por dentro: meia esfera virada pra dentro, de tijolo escuro aquecido (só aparece pela boca)
	var cupula := SphereMesh.new()
	cupula.radius = 1.0
	cupula.height = 1.0
	cupula.is_hemisphere = true
	cupula.flip_faces = true
	cupula.radial_segments = 24
	cupula.rings = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#7A3A22")
	mat.emission_enabled = true
	mat.emission = Color("#5A1E0A")
	mat.roughness = 1.0
	cupula.material = mat
	var dentro := MeshInstance3D.new()
	dentro.name = "Cavidade"
	dentro.mesh = cupula
	dentro.position = Vector3(0, 0.99, 0.05)
	dentro.scale = CAVIDADE
	dentro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(dentro)


## Cópia da malha sem as peças soltas que cabem inteiras dentro da boca (porta e bloco escuro).
## O arco da boca (vai até z 0.71), as brasas e o piso passam dessa caixa e ficam.
static func sem_porta(mesh: Mesh) -> Mesh:
	var nova := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if not idx.is_empty():
			idx = _sem_pecas_em(pos, idx, BOCA)
			var fica := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				if not (FURO.has_point(pos[idx[t]]) and FURO.has_point(pos[idx[t + 1]]) and FURO.has_point(pos[idx[t + 2]])):
					fica.append_array([idx[t], idx[t + 1], idx[t + 2]])
			arr[Mesh.ARRAY_INDEX] = fica
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		nova.surface_set_material(s, mesh.surface_get_material(s))
	return nova


## Índices sem os triângulos das peças (ligadas por vértice) que ficam inteiras dentro da caixa.
static func _sem_pecas_em(pos: PackedVector3Array, idx: PackedInt32Array, caixa: AABB) -> PackedInt32Array:
	# vértices na mesma posição são o mesmo ponto (o glb duplica por UV/normal)
	var chave := {}
	var de := PackedInt32Array()
	de.resize(pos.size())
	for i in pos.size():
		var k := Vector3i((pos[i] * 1000.0).round())
		if not chave.has(k):
			chave[k] = chave.size()
		de[i] = chave[k]
	var pai := PackedInt32Array()
	pai.resize(chave.size())
	for i in pai.size():
		pai[i] = i
	for t in range(0, idx.size(), 3):
		var r0 := _raiz(pai, de[idx[t]])
		for j in [1, 2]:
			var r1 := _raiz(pai, de[idx[t + j]])
			if r1 != r0:
				pai[r1] = r0
	var dentro := {}  # raiz -> a peça toda cabe na caixa?
	for i in pos.size():
		var r := _raiz(pai, de[i])
		dentro[r] = dentro.get(r, true) and caixa.has_point(pos[i])
	var fica := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if not dentro.get(_raiz(pai, de[idx[t]]), false):
			fica.append(idx[t])
			fica.append(idx[t + 1])
			fica.append(idx[t + 2])
	return fica


static func _raiz(pai: PackedInt32Array, i: int) -> int:
	while pai[i] != i:
		pai[i] = pai[pai[i]]
		i = pai[i]
	return i


func limites() -> Dictionary:
	return Dados.ramo(Jogo.ramo).get("forno_pizza", {})


func tempo() -> float:
	return float(limites().get("tempo", 16.0))


func margem() -> float:
	return float(limites().get("margem", 10.0))


func lugares() -> int:
	return int(limites().get("lugares", 2))


static func ponto_de(t: float, tempo_s: float, margem_s: float) -> String:
	if t > tempo_s + margem_s:
		return "queimado"
	if t >= tempo_s:
		return "pronto"
	return "cru"


func ponto(e: Dictionary) -> String:
	return ponto_de(float(e["t"]), tempo(), margem())


func lugar_livre() -> int:
	var ocupados := pizzas.map(func(e): return e["lugar"])
	for i in lugares():
		if not ocupados.has(i):
			return i
	return -1


## A pizza que mais precisa sair: a pronta mais perto de queimar, depois as queimadas.
func mais_urgente() -> Dictionary:
	var melhor: Dictionary = {}
	for e in pizzas:
		if e["entrando"] or is_instance_valid(e.get("dono")):
			continue
		var p := ponto(e)
		if p == "pronto" and (melhor.is_empty() or float(e["t"]) > float(melhor["t"])):
			melhor = e
	if not melhor.is_empty():
		return melhor
	for e in pizzas:
		if not e["entrando"] and not is_instance_valid(e.get("dono")) and ponto(e) == "queimado":
			return e
	return {}


# --- Interação ------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("pizza"):
		if str(j.segurando.get("ponto", "cru")) != "cru":
			return Dados.t("acao_mao_cheia")
		if lugar_livre() < 0:
			return Dados.t("acao_forno_cheio")
		return Dados.t("acao_pizza_no_forno")
	if not j.mao_vazia():
		return Dados.t("acao_mao_cheia")
	var e := mais_urgente()
	if not e.is_empty():
		return Dados.t("acao_tirar_pizza_queimada") if ponto(e) == "queimado" else Dados.t("acao_tirar_pizza")
	if not pizzas.is_empty():
		var mais := pizzas[0] as Dictionary
		for x in pizzas:
			if float(x["t"]) > float(mais["t"]):
				mais = x
		return Dados.t("acao_forno_assando", {"barra": "%d%%" % int(clampf(float(mais["t"]) / tempo(), 0.0, 1.0) * 100.0)})
	return ""


func interagir(j: Jogador) -> void:
	if j.segura("pizza"):
		if str(j.segurando.get("ponto", "cru")) == "cru" and lugar_livre() >= 0:
			colocar(j.esvaziar_mao())
		return
	if not j.mao_vazia():
		return
	var e := mais_urgente()
	if e.is_empty() and not pizzas.is_empty():
		return  # ainda assando: a etiqueta mostra quanto falta
	if not e.is_empty():
		j.segurar(tirar(e))


## Pizza crua (da pá) entra no forno. Devolve false se não tem lugar.
func colocar(item: Dictionary) -> bool:
	var lugar := lugar_livre()
	if lugar < 0:
		return false
	var pz := item.duplicate(true)
	pz.erase("tipo")
	var e := {"lugar": lugar, "pizza": pz, "t": float(pz.get("forno_t", 0.0)), "no": null, "estagio": "",
		"etiqueta": null, "fumaca": null, "entrando": true}
	pizzas.append(e)
	var et := SeloFogo.novo(Vector3(_x_lugar(lugar), 1.32 * ESCALA + 0.06 * lugar, BOCA_Z))
	add_child(et)
	e["etiqueta"] = et
	_desenhar(e)
	# a pá entra com a pizza e sai vazia
	var no: Node3D = e["no"]
	var dentro := _pos_lugar(lugar)
	var fora := Vector3(dentro.x, CHAO, BOCA_Z + 0.3)
	no.position = fora
	var pa := FornoPizza.pa()
	pa.position = fora
	add_child(pa)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(no, "position", dentro, 0.38).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pa, "position", dentro, 0.38).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_property(pa, "position", fora + Vector3(0, 0, 0.2), 0.25).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		pa.queue_free()
		e["entrando"] = false)
	Visuais.tocar("whoosh", -8.0)
	_avisou = false
	return true


## Pizza sai na pá (pro jogador). Leva junto o tempo de forno, se voltar crua.
func tirar(e: Dictionary) -> Dictionary:
	pizzas.erase(e)
	var pz: Dictionary = (e["pizza"] as Dictionary).duplicate(true)
	pz["ponto"] = ponto(e)
	pz["forno_t"] = float(e["t"])
	pz["tipo"] = "pizza"
	if e["etiqueta"] != null:
		(e["etiqueta"] as Node).queue_free()
	if e["fumaca"] != null:
		(e["fumaca"] as Node).queue_free()
	var no: Node3D = e["no"]
	if no != null and is_instance_valid(no):
		var tw := no.create_tween()
		tw.tween_property(no, "position", Vector3(no.position.x, CHAO + 0.05, BOCA_Z + 0.35), 0.22).set_ease(Tween.EASE_IN)
		tw.tween_callback(no.queue_free)
	Visuais.tocar("whoosh", -8.0)
	return pz


func _x_lugar(lugar: int) -> float:
	if lugares() <= 1:
		return 0.0
	return LUGARES[lugar % LUGARES.size()].x


func _pos_lugar(lugar: int) -> Vector3:
	return Vector3(_x_lugar(lugar), CHAO, FUNDO_Z if lugares() <= 1 else LUGARES[lugar % LUGARES.size()].y)


static func pa() -> Node3D:
	var raiz := Node3D.new()
	var m := Visuais.modelo("loja", "pa_pizza", PizzaVisual.RAMO, Vector3(0.34, 0.035, 0.75), {"cor": Color("#C89B62")})
	m.scale = Vector3.ONE * ESCALA_PA
	m.position = Vector3(0, -0.012, 0.23 * ESCALA_PA)  # o apoio da pizza (Empty) no centro do nó
	raiz.add_child(m)
	return raiz


static func estagio_de(t: float, tempo_s: float, margem_s: float) -> String:
	var p := ponto_de(t, tempo_s, margem_s)
	if p != "cru":
		return p
	return "assando" if t >= tempo_s * 0.55 else "cru"


func _desenhar(e: Dictionary) -> void:
	var est := estagio_de(float(e["t"]), tempo(), margem())
	if est == e["estagio"] and e["no"] != null:
		return
	e["estagio"] = est
	var pos := _pos_lugar(int(e["lugar"]))
	if e["no"] != null and is_instance_valid(e["no"]):
		pos = (e["no"] as Node3D).position
		(e["no"] as Node).queue_free()
	var v := PizzaVisual.criar(e["pizza"], est)
	v.position = pos
	add_child(v)
	Perspectiva.marcar(v, 1.15)
	e["no"] = v


# --- Assando -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_relogio += delta
	if _fogo != null:
		_fogo.light_energy = 0.8 + 0.18 * sin(_relogio * 11.0) + 0.1 * sin(_relogio * 23.7)
	for e in pizzas:
		if e["entrando"]:
			continue
		var antes := ponto(e)
		e["t"] = float(e["t"]) + delta
		var agora := ponto(e)
		if agora == "pronto" and antes == "cru":
			Visuais.tocar("apito_pronto", -2.0)
			Efeitos.brilho(self, to_global(Vector3(_x_lugar(int(e["lugar"])), CHAO + 0.25, BOCA_Z)))
		if agora == "queimado" and antes != "queimado":
			_queimou(e)
		_desenhar(e)
		_etiqueta(e)
		if not _avisou and agora == "pronto" and float(e["t"]) > tempo() + margem() - 3.0 \
				and not (loja != null and loja.has_method("montagem_aberta") and loja.montagem_aberta()):
			_avisou = true
			Eventos.avisar(Dados.t("aviso_pizza_queimando"), "ruim")


func _etiqueta(e: Dictionary) -> void:
	if e["etiqueta"] != null:
		(e["etiqueta"] as SeloFogo).mostrar(PainelReceita.no_fogo("pizza", ponto(e), float(e["t"]), tempo(), margem(), false))


func _queimou(e: Dictionary) -> void:
	Jogo.registro["queimados"] = int(Jogo.registro.get("queimados", 0)) + 1
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 1.6
	p.direction = Vector3(0, 1, 0.6)
	p.spread = 15.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, 0.2, 0)
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5))
	curva.add_point(Vector2(1, 2.0))
	p.scale_amount_curve = curva
	var cor := Gradient.new()
	cor.set_color(0, Color(0.22, 0.21, 0.21, 0.85))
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
	p.position = Vector3(_x_lugar(int(e["lugar"])), CHAO + 0.3, BOCA_Z - 0.05)
	add_child(p)
	e["fumaca"] = p
	Eventos.avisar(Dados.t("aviso_pizza_queimou"), "ruim")
