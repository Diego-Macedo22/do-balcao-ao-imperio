class_name VidaCidade
extends Node3D
## A cidade viva: trânsito (Transito), gente (PovoDaCidade), cachorros e gatos (BichosDaCidade) e a praia (VidaPraia).
## Este nó fica no mesmo lugar da cidade (a transform dele é a dela), então aqui dentro tudo é "metros do mapa".
## Regras da casa:
## - só existe vida em volta do jogador, e só se desenha o que está perto e na frente da câmera;
## - de perto é o modelo inteiro; de longe, uma versão de setenta triângulos (a pessoa) ou oitenta e quatro (o carro);
## - a conta de quem está longe é feita de vez em quando;
## - quanta gente e quantos carros é a densidade (Opções): baixa, média ou alta; "auto" acompanha a qualidade gráfica.

const DENSIDADES := ["auto", "baixa", "media", "alta"]
const NIVEL := {
	"baixa": {"carros": 9, "gente": 16, "caes": 3, "gatos": 2, "modelos": 8, "raio_c": 95.0, "raio_g": 58.0, "perto_g": 15.0, "perto_c": 38.0, "praia": 12, "parados": 60.0, "vista": 120.0},
	"media": {"carros": 17, "gente": 32, "caes": 6, "gatos": 3, "modelos": 14, "raio_c": 130.0, "raio_g": 78.0, "perto_g": 25.0, "perto_c": 65.0, "praia": 24, "parados": 85.0, "vista": 170.0},
	"alta": {"carros": 28, "gente": 56, "caes": 10, "gatos": 5, "modelos": 22, "raio_c": 165.0, "raio_g": 100.0, "perto_g": 38.0, "perto_c": 95.0, "praia": 42, "parados": 120.0, "vista": 230.0},
}
const CORPOS_GENTE := 5
const CORPOS_CARRO := 8
const OCUPADAS := 0.42  # das vagas de meio-fio

var loja: Loja
var transito: Transito
var povo: PovoDaCidade
var bichos: BichosDaCidade
var praia: VidaPraia
var fregueses: FreguesesDaRua
var petelecos := {}  # vaga do meio-fio -> Cambalhota do carro parado nela
var multidao: Multidao
var ligada := true
var na_zebra := {}  # travessia -> quantos grupos estão nela

var olho := Vector2.ZERO  # a câmera, no mapa
var jogador_no_mapa := Vector2.ZERO
var jogador_vel := 0.0
var obstaculos: Array[Vector3] = []  # x, z, raio: o que um carro tem que respeitar
var no_patio: Array[Vector3] = []  # x, z, raio: gente a pé no caminho de quem manobra (e o carro do drive-thru)
var obstaculos_a_pe: Array[Vector3] = []  # o que atrapalha na calçada da loja
var estacionados: Array = []  # [vaga (x, z, giro), modelo, cor, chave]
var descartados := 0
var custo_us := 0.0  # média móvel do que a vida custa por quadro (µs)

var _nivel: Dictionary = NIVEL["media"]
var _cam_frente := Vector2.UP
var _cam_cos := 0.0
var _tempo := 0.0
var _montada := false
var _mats: Array[ShaderMaterial] = []
var _corpos: Array[CorpoVida] = []
var _corpos_carro: Array[StaticBody3D] = []
var _quem_carro := []  # de quem é cada corpo de carro: Carro, vaga (Vector3) ou null
var _motores: Array[AudioStreamPlayer3D] = []
var _falas: Array[Label3D] = []
var _antes := Vector2.INF
var _noite := 0.0


static func ligado() -> bool:
	return bool(_cfg().get("ligada", true)) and bool(Dados.cfg("cidade", {}).get("ligada", true)) and Cidade.disponivel()


static func _cfg() -> Dictionary:
	return Dados.cfg("vida_cidade", {})


static var semente := 0


static func sortear(rng: RandomNumberGenerator, qual: int) -> void:
	if semente == 0:
		rng.randomize()
	else:
		rng.seed = semente * 10 + qual


func iniciar(p_loja: Loja) -> VidaCidade:
	loja = p_loja
	name = "VidaCidade"
	Vias.preparar()
	return self


func _ready() -> void:
	transito = Transito.new()
	povo = PovoDaCidade.new()
	bichos = BichosDaCidade.new()
	praia = VidaPraia.new()
	fregueses = FreguesesDaRua.new()
	for n: Node in [transito, povo, bichos, praia, fregueses]:
		n.set("vida", self)
		add_child(n)
	Graficos.mudou.connect(func(_q: String): definir_densidade())
	Graficos.vida_mudou.connect(definir_densidade)


func densidade() -> String:
	var d := Graficos.vida
	if d == "auto":
		return {"desempenho": "baixa", "normal": "media"}.get(Graficos.qualidade, "alta")
	return d


func definir_densidade() -> void:
	_nivel = NIVEL[densidade()]
	povo.definir_modelos(int(_nivel["modelos"]))


func nivel() -> Dictionary:
	return _nivel


func _montar() -> void:
	_montada = true
	transform = MapaCidade.encaixe(loja)
	multidao = Multidao.new()
	add_child(multidao)
	var gente := MalhasVida.material_gente()
	var longe := MalhasVida.material_gente(true)
	for id: String in MalhasVida.gente:
		multidao.criar(id, MalhasVida.malha(id), gente, 24)
	multidao.criar("longe", MalhasVida.malha("longe"), longe, 160)
	var cao := MalhasVida.material_bicho(9.0)
	var gato := MalhasVida.material_bicho(2.2)
	multidao.criar("cachorro", MalhasVida.malha("cachorro"), cao, 40)
	multidao.criar("gato", MalhasVida.malha("gato"), gato, 16)
	var carros := MalhasVida.material_veiculos()
	for id: String in MalhasVida.veiculos:
		multidao.criar("carro_" + id, MalhasVida.malha("carro_" + id), carros, 32)
	multidao.criar("carro_longe", MalhasVida.malha("carro_longe"), carros, 96)
	multidao.criar("carro_longe_alto", MalhasVida.malha("carro_longe_alto"), carros, 48)
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	var sombra := ShaderMaterial.new()
	sombra.shader = load("res://src/loja/sombra_contato.gdshader")
	sombra.set_shader_parameter("cor", SombraContato.COR)
	sombra.render_priority = -1
	multidao.criar("sombra", plano, sombra, 220)
	var facho := ShaderMaterial.new()
	facho.shader = load("res://src/vida/facho.gdshader")
	multidao.criar("facho", plano, facho, 40)
	var guia := StandardMaterial3D.new()
	guia.albedo_color = Color("#7A2F2A")
	guia.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var fio := BoxMesh.new()
	fio.size = Vector3(0.018, 0.018, 1.0)
	multidao.criar("guia", fio, guia, 24)
	_mats = [gente, longe, cao, gato, carros, facho]
	praia.montar()
	for i in CORPOS_GENTE:
		var c := CorpoVida.new()
		c.vida = self
		add_child(c)
		_corpos.append(c)
	for i in CORPOS_CARRO:
		var c := StaticBody3D.new()
		c.collision_layer = 0
		c.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		c.add_child(cs)
		add_child(c)
		_corpos_carro.append(c)
		_quem_carro.append(null)
	for i in 2:
		var m := AudioStreamPlayer3D.new()
		m.stream = SonsGerados.som("motor")
		m.unit_size = 3.0
		m.max_distance = 30.0
		m.volume_db = -16.0
		m.bus = "Efeitos"
		add_child(m)
		_motores.append(m)
	for i in 2:
		var l := MiniJogo.letreiro("", 52)
		l.pixel_size = 0.0036
		l.no_depth_test = false
		l.visible = false
		add_child(l)
		_falas.append(l)
	definir_densidade()
	_olhar_em_volta()
	_ajustar(true)


## A cidade andou (outra unidade): a vida recomeça em volta da loja nova.
func recomecar() -> void:
	na_zebra.clear()
	if loja.patio != null:
		loja.patio.limpar()
		loja.patio._faixa_rua = -2
	transito.limpar()
	povo.limpar()
	bichos.limpar()
	praia.limpar()
	fregueses.limpar()
	if _montada:
		transform = MapaCidade.encaixe(loja)
		_olhar_em_volta()
		_ajustar(true)


func montada() -> bool:
	return _montada


func ativa() -> bool:
	return ligada and is_instance_valid(loja) and loja.pronta and is_instance_valid(loja.cidade) and Vias.conferir()


func _process(delta: float) -> void:
	if not ativa():
		if _montada:
			multidao.visible = false
		return
	var t0 := Time.get_ticks_usec()
	if not _montada:
		_montar()
	multidao.visible = true
	passo(minf(delta, 0.1))
	desenhar()
	custo_us = lerpf(custo_us, float(Time.get_ticks_usec() - t0), 0.05)


## Um passo da simulação (o teste chama direto).
func passo(dt: float) -> void:
	_olhar_em_volta()
	if _antes != Vector2.INF and dt > 0.0:
		jogador_vel = lerpf(jogador_vel, jogador_no_mapa.distance_to(_antes) / dt, 0.2)
	_antes = jogador_no_mapa
	_tempo -= dt
	if _tempo <= 0.0:  # um pedaço por vez, todos a cada 0,4 s: os oito no mesmo quadro davam um tranco
		_tempo += 0.4 / AJUSTES
		_vez = (_vez + 1) % AJUSTES
		_ajustar_um(_vez, false)
	transito.passo(dt)
	if loja.patio != null:
		loja.patio.passo(dt)
	povo.passo(dt)
	bichos.passo(dt)
	praia.passo(dt)
	_encostar_corpos()


# --- O que há em volta ---------------------------------------------------------------------------------------------

func no_mapa(p: Vector3) -> Vector2:
	var q := transform.affine_inverse() * p
	return Vector2(q.x, q.z)


func no_mundo(q: Vector2, y := 0.0) -> Vector3:
	return transform * Vector3(q.x, y, q.y)


func _olhar_em_volta() -> void:
	var inv := transform.affine_inverse()
	var j := loja.jogador
	if j != null and is_instance_valid(j):
		var p := inv * j.global_position
		jogador_no_mapa = Vector2(p.x, p.z)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var c := inv * cam.global_position
		olho = Vector2(c.x, c.z)
		var f := inv.basis * -cam.global_basis.z
		var plana := Vector2(f.x, f.z)
		if plana.length() < 0.35:  # olhando de cima: vale tudo em volta
			_cam_cos = -1.0
		else:
			_cam_frente = plana.normalized()
			var tam := get_viewport().get_visible_rect().size
			var meia := atan(tan(deg_to_rad(cam.fov * 0.5)) * maxf(tam.x / maxf(tam.y, 1.0), 1.0))
			_cam_cos = cos(minf(meia / maxf(plana.length(), 0.5) + 0.12, PI))
	else:
		olho = jogador_no_mapa
	obstaculos.clear()
	if j != null and is_instance_valid(j):
		obstaculos.append(Vector3(jogador_no_mapa.x, jogador_no_mapa.y, 0.95 if j.moto != null else 0.35))
	if is_instance_valid(loja.moto) and (j == null or j.moto == null) and loja.moto.is_inside_tree():
		_obstaculo(inv, loja.moto.global_position, 0.7)
	var van: Variant = loja.get("van_correio")
	# Siga o eixo real do caminhão, mesmo antes da primeira entrada e durante uma curva.
	var caminhao := van as CaminhaoJogador
	if is_instance_valid(j) and j.moto is CaminhaoJogador:
		caminhao = j.moto
	elif loja.frete != null and is_instance_valid(loja.frete.caminhao):
		caminhao = loja.frete.caminhao
	if is_instance_valid(caminhao) and caminhao.visible:
		var t := caminhao.corpo.medida()
		for lado in [-1.0, 0.0, 1.0]:
			_obstaculo(inv, caminhao.to_global(Vector3(0, 0, lado * (t.x - t.z) / 2.0)), t.z / 2.0)
	if van is Node3D and is_instance_valid(van) and van != caminhao and (van as Node3D).visible:
		for dx: float in [-1.3, 0.0, 1.3]:
			_obstaculo(inv, (van as Node3D).global_position + Vector3(dx, 0, 0), 0.75)
	for k: Dictionary in loja.entregas.caminhoes:
		if is_instance_valid(k["no"]):
			for dx: float in [-1.7, 0.0, 1.7]:
				_obstaculo(inv, (k["no"] as Node3D).global_position + Vector3(dx, 0, 0), 0.9)
	if loja.delivery != null:
		for m in loja.delivery.motoboys:
			if m.moto.visible and m._andando.visible:
				_obstaculo(inv, m.moto.global_position, 0.35)
	no_patio.clear()
	if loja.patio != null and not loja.patio.visitas.is_empty():
		for c: Node3D in loja.clientes + loja.funcionarios_nos:
			if is_instance_valid(c) and c.visible and not loja.retangulo_lote().has_point(Vector2(c.global_position.x, c.global_position.z)):
				_no_patio(inv, c.global_position, 0.3)
		_no_patio(inv, Vector3.INF if j == null else j.global_position, 0.45)
		for p in povo.gente:
			if p.dist < 60.0 and p.visivel():
				var w := no_mundo(p.pos)
				if absf(w.x) < 22.0 and w.z > 8.0 and w.z < 13.5:
					no_patio.append(Vector3(p.pos.x, p.pos.y, 0.3))
	if loja.drive != null:
		for c: CarroDrive in loja.drive.carros:
			for dx: float in [-0.9, 0.9]:
				_no_patio(inv, c.to_global(Vector3(dx, 0, 0)), 0.75)
	_noite = float(loja.ceu.estado.get("noite", 0.0)) if loja.ceu != null else 0.0


func _no_patio(inv: Transform3D, p: Vector3, raio: float) -> void:
	if p != Vector3.INF:
		var q := inv * p
		no_patio.append(Vector3(q.x, q.z, raio))


func _obstaculo(inv: Transform3D, p: Vector3, raio: float) -> void:
	var q := inv * p
	obstaculos.append(Vector3(q.x, q.z, raio))


## Aparece na tela? (cone da câmera no chão; parede não conta)
func na_vista(q: Vector2, folga := 2.0) -> bool:
	var d := q - olho
	return _no_cone(d, d.length(), folga)


func _no_cone(d: Vector2, l: float, folga: float) -> bool:
	return l < folga + 3.0 or d.dot(_cam_frente) + folga > l * _cam_cos


func hora() -> float:
	return loja.hora_atual()


func noite() -> float:
	return _noite


func chovendo() -> bool:
	return DiaEspecial.tipo() == "chuva"


func alvo_gente() -> int:
	var h := hora()
	var f := lerpf(1.0, 0.42, _noite) * (0.8 if h < 9.0 else 1.0) * (0.45 if chovendo() else 1.0)
	return int(float(_nivel["gente"]) * f)


func alvo_carros() -> int:
	return int(float(_nivel["carros"]) * lerpf(1.0, 0.5, _noite))


## 0 a 1: quanta gente a praia tem nesta hora. Cheia do meio da manhã até a tarde, passeio no pôr do sol, quase vazia à noite.
func praia_cheia() -> float:
	var h := hora()
	var f := clampf(remap(h, 8.0, 10.5, 0.35, 1.0), 0.35, 1.0)
	if h > 16.5:
		f = clampf(remap(h, 16.5, 19.5, 1.0, 0.45), 0.45, 1.0)
	return f * lerpf(1.0, 0.3, _noite) * (0.05 if chovendo() else 1.0)


func jogador_dentro() -> bool:
	var p := loja.jogador.global_position
	return loja.retangulo_lote().has_point(Vector2(p.x, p.z))


func no_lote(q: Vector2) -> bool:
	return Cidade.no_lote(no_mundo(q))


func altura(q: Vector2) -> float:
	if q.y < -11.0 and q.y > -101.0:
		return 0.2 if q.y > -23.5 else Vias.altura_da_areia(q)
	if MapaCidade.chao_em(q) != MapaCidade.RUA:
		return 0.19
	for d: Vector2 in [Vector2(0.55, 0), Vector2(-0.55, 0), Vector2(0, 0.55), Vector2(0, -0.55)]:
		if MapaCidade.chao_em(q + d) != MapaCidade.RUA:
			return 0.19
	return 0.0


## Quem sai da rua sobe a guia rebaixada até o chão do pátio.
func altura_do_carro(q: Vector2) -> float:
	var z := no_mundo(q).z
	return (inverso_y(PistaDrive.altura(z, loja.altura_rua()))) if z < 15.0 else 0.0


func inverso_y(y: float) -> float:
	return y - position.y


func carro_na_faixa(_c: Carro) -> void:
	pass


func pet_do_cliente(b: Bicho, dt: float) -> float:
	return fregueses.acompanhar(b, dt)


# o pátio (estacionamento) entra nestas três quando existe
func patio_traz(c: Cliente) -> bool:
	return loja.patio != null and loja.patio.quer(c)


func patio_leva(c: Cliente) -> bool:
	return loja.patio != null and loja.patio.leva(c)


func patio_espera(c: Cliente) -> bool:
	return loja.patio != null and loja.patio.volta(c)


## O gato só passeia por chão de verdade: nem parede, nem rua.
func chao_de_gato(a: Vector2, b: Vector2) -> bool:
	for i in range(1, 6):
		if MapaCidade.chao_em(a.lerp(b, i / 5.0)) in [MapaCidade.PAREDE, MapaCidade.RUA]:
			return false
	return true


func carro_perto(q: Vector2, raio: float) -> bool:
	for c in transito.carros:
		if c.v > 1.0 and absf(c.frente.x - q.x) < raio and absf(c.frente.y - q.y) < raio and (q - c.frente).dot(c.frente - c.tras) > 0.0:
			return true
	return false


func lugar_ocupado(q: Vector2, raio: float) -> bool:
	for o in obstaculos:
		if Vector2(o.x, o.y).distance_to(q) < raio:
			return true
	return false


const AJUSTES := 8
var _vez := 0


func _ajustar(primeira: bool) -> void:
	for i in AJUSTES:
		_ajustar_um(i, primeira)


func _ajustar_um(qual: int, primeira: bool) -> void:
	match qual:
		0: transito.ajustar(alvo_carros(), float(_nivel["raio_c"]), primeira)
		1: _ver_estacionados()
		2: povo.ajustar(alvo_gente(), float(_nivel["raio_g"]), primeira)
		3: bichos.ajustar(int(_nivel["caes"]), int(_nivel["gatos"]), float(_nivel["raio_g"]), primeira)
		4: praia.ajustar(primeira)
		5: _ver_calcada_da_loja()
		6: _escolher_corpos()
		7:
			_sons_de_motor()
			for m in _mats:
				m.set_shader_parameter("noite", _noite)


## Os carros parados no meio-fio: quem está em cada vaga muda de um dia pro outro, e nunca na frente da loja.
func _ver_estacionados() -> void:
	estacionados.clear()
	var r := float(_nivel["parados"])
	MalhasVida.fichas()
	var tipos := ["popular", "seda", "suv", "popular", "picape", "seda", "van", "popular", "seda", "suv"]
	for i in Vias.vagas_perto(olho, r):
		var v := Vias.vagas[i]
		var h := absi(hash(Vector2i(i, Jogo.dia)))
		if float(h % 100) / 100.0 > OCUPADAS or Vector2(v.x, v.y).distance_to(olho) > r:
			continue
		var p := no_mundo(Vector2(v.x, v.y))
		if absf(p.x) < 42.0 and p.z > 6.0 and p.z < 32.0:
			continue
		var m: String = tipos[(h / 100) % tipos.size()]
		estacionados.append([v, m, (h / 1000) % MalhasVida.PINTURAS.size(), "carro_" + m])


## Cavalete, mesa e moto na calçada da loja: quem passa contorna.
func _ver_calcada_da_loja() -> void:
	obstaculos_a_pe.clear()
	if jogador_no_mapa.distance_to(no_mapa(Vector3(0, 0, 11))) > 45.0:
		return
	var inv := transform.affine_inverse()
	for o: ObjetoLoja in loja.pecas:
		if is_instance_valid(o) and o.global_position.z > 9.2 and o.global_position.z < 13.2 and o.tamanho.y > 0.3:
			var q := inv * o.global_position
			obstaculos_a_pe.append(Vector3(q.x, q.z, maxf(o.tamanho.x, o.tamanho.z) * 0.5))
	for c: Node3D in loja.clientes:
		if is_instance_valid(c) and c.global_position.z > 9.2:
			var q := inv * c.global_position
			obstaculos_a_pe.append(Vector3(q.x, q.z, 0.3))


# --- Desenhar ----------------------------------------------------------------------------------------------------------

func desenhar() -> void:
	descartados = 0
	multidao.comecar()
	var perto_c := float(_nivel["perto_c"])
	var vista := float(_nivel["vista"])
	var de_noite := _noite > 0.3
	var calma := Acesso.calma
	for c in transito.carros:
		var q := c.meio()
		var d := q.distance_to(olho)
		if d > vista + 40.0 or not _no_cone(q - olho, d, 3.0):
			descartados += 1
			continue
		var t := c.transform(calma)
		_por_carro("carro_" + c.modelo, t, c.dados(de_noite), d < perto_c, c.modelo in ["van", "bau"])
		if d < 60.0:
			_por_sombra(t, c.larg * 1.15, c.comp * 1.04, 0.3, 0.55)
		if de_noite and d < 75.0:
			var f := Basis(Vector3.UP, c.giro)
			multidao.por("facho", Transform3D(f * Basis.from_scale(Vector3(4.2, 1.0, 9.0)), t.origin + f * Vector3(0, 0.05, -c.comp * 0.5 - 4.4)), Color(0, 0, 0, 0))
	for e: Array in estacionados:
		var v: Vector3 = e[0]
		var q := Vector2(v.x, v.y)
		var d := q.distance_to(olho)
		if not _no_cone(q - olho, d, 3.0):
			descartados += 1
			continue
		var t := Transform3D(Basis(Vector3.UP, v.z), Vector3(v.x, 0.0, v.y))
		if not petelecos.is_empty() and petelecos.has(v):
			t = (petelecos[v] as Cambalhota).aplicar(t)
		_por_carro(e[3], t, Color(0, 0, float(e[2]), 0), d < perto_c * 0.75, e[1] == "van")
		if d < 45.0:
			_por_sombra(t, 1.8, 3.6, 0.3, 0.55)
	for p in povo.gente:
		if p.visivel():
			por_pessoa(p)
	var guia_perto := 22.0
	for b in bichos.bichos:
		if b.estado == Bicho.FORA:
			continue
		var d := b.pos.distance_to(olho)
		if d > vista * 0.55 or not _no_cone(b.pos - olho, d, 1.0):
			descartados += 1
			continue
		var t := b.transform()
		multidao.por(b.especie, t, b.dados())
		if d < 30.0 and b.no_alto <= 0.0:
			_por_sombra(t, 0.34 * b.escala, 0.6 * b.escala, 0.12, 0.5)
		if b.dono != null and d < guia_perto and b.dono.visivel():
			_por_guia(b)
	praia.desenhar()
	multidao.fechar()


func _por_carro(chave: String, t: Transform3D, dados: Color, perto: bool, alto: bool) -> void:
	multidao.por(chave if perto else ("carro_longe_alto" if alto else "carro_longe"), t, dados)


func _por_sombra(t: Transform3D, larg: float, comp: float, borda: float, forca: float) -> void:
	var w := larg + borda * 2.0
	var l := comp + borda * 2.0
	var o := t.origin
	o.y += 0.03
	multidao.por("sombra", Transform3D(Basis(Vector3.UP, t.basis.get_euler().y) * Basis.from_scale(Vector3(w, 1.0, l)), o), Color(w, l, borda, forca * (1.0 - _noite * 0.4)))


## Trabalho de mão na calçada: ninguém é desenhado entre a câmera e o que se faz. [de, até] em x, z; vazio = todo mundo.
var sem_gente: Array[Vector2] = []


func por_pessoa(p: Pessoa) -> void:
	if not sem_gente.is_empty() and Geometry2D.get_closest_point_to_segment(p.pos, sem_gente[0], sem_gente[1]).distance_to(p.pos) < 1.25:
		return
	var d := p.pos.distance_to(olho)
	if d > float(_nivel["vista"]) * 0.8 or not _no_cone(p.pos - olho, d, 1.0):
		descartados += 1
		return
	var perto := d < float(_nivel["perto_g"])
	var t := p.transform()
	if Perspectiva.k > 0.0:  # nas vistas de cima gente fica menor, na rua como na loja
		t.basis = t.basis.scaled_local(Vector3.ONE * lerpf(1.0, Perspectiva.GENTE, Perspectiva.k))
	multidao.por(p.modelo if perto else "longe", t, p.dados(not perto))
	if d < 34.0 and p.deitar == 0.0 and p.sobe == 0.0:
		_por_sombra(Transform3D(Basis(), Vector3(p.pos.x, p.y, p.pos.y)), 0.42, 0.42, 0.16, 0.5)


## A guia: um fio da mão do dono até a coleira.
func _por_guia(b: Bicho) -> void:
	var p := b.dono
	var dir := Vector2(-cos(p.giro), sin(p.giro)) * -0.3
	var a := Vector3(p.pos.x + dir.x, p.y + 0.52 * p.escala, p.pos.y + dir.y)
	var f := Vector2(-sin(b.giro), -cos(b.giro)) * 0.14 * b.escala
	var c := Vector3(b.pos.x + f.x, b.y + 0.34 * b.escala, b.pos.y + f.y)
	var l := a.distance_to(c)
	if l > 0.05 and l < 4.0:
		var eixo := (c - a) / l
		var base := Basis.looking_at(eixo, Vector3.UP if absf(eixo.y) < 0.95 else Vector3.RIGHT)
		multidao.por("guia", Transform3D(base * Basis.from_scale(Vector3(1, 1, l)), (a + c) * 0.5), Color(0, 0, 0, 0))


# --- Encostar, falar e fazer carinho --------------------------------------------------------------------------------------

## Só quem está ao alcance da mão tem corpo: cinco pessoas/bichos e seis carros.
func _escolher_corpos() -> void:
	var perto := []
	for p in povo.gente + praia.gente:
		var d := p.pos.distance_squared_to(jogador_no_mapa)
		if d < 30.0 and p.visivel():
			perto.append([d, p])
	for b in bichos.bichos + praia.caes:
		var d := b.pos.distance_squared_to(jogador_no_mapa)
		if d < 30.0 and b.estado != Bicho.FORA:
			perto.append([d - 0.6, b])
	perto.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _corpos.size():
		_corpos[i].vestir(perto[i][1] if i < perto.size() else null)
	var carros := []
	for c in transito.carros:
		var d := c.meio().distance_squared_to(jogador_no_mapa)
		if d < 200.0:
			carros.append([d, c, c.modelo])
	for e: Array in estacionados:
		var d := Vector2(e[0].x, e[0].y).distance_squared_to(jogador_no_mapa)
		if d < 120.0:
			carros.append([d, e[0], e[1]])
	carros.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in _corpos_carro.size():
		var corpo := _corpos_carro[i]
		var quem: Variant = carros[i][1] if i < carros.size() else null
		_quem_carro[i] = quem
		corpo.collision_layer = 0 if quem == null else 1
		if quem != null:
			var f: Dictionary = MalhasVida.veiculos[carros[i][2]]
			var cs := corpo.get_child(0) as CollisionShape3D
			(cs.shape as BoxShape3D).size = Vector3(f["larg"], f["alt"], f["comp"])
			cs.position.y = float(f["alt"]) * 0.5
			if quem is Vector3:
				corpo.transform = Transform3D(Basis(Vector3.UP, quem.z), Vector3(quem.x, 0, quem.y))


func _encostar_corpos() -> void:
	for c in _corpos:
		c.acompanhar()
	for i in _corpos_carro.size():
		if _quem_carro[i] is Carro:
			_corpos_carro[i].transform = (_quem_carro[i] as Carro).transform(true, true)


func dizer(q: Vector3, texto: String) -> void:
	var l := _falas[0]
	_falas.push_back(_falas.pop_front())
	l.text = texto
	l.position = q
	l.visible = true
	l.modulate.a = 1.0
	var tw := l.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): l.visible = false)


func buzinar(c: Carro) -> void:
	Visuais.tocar_em("buzina", no_mundo(c.meio(), 1.0), -6.0, 0.9 + float(c.cor) * 0.03)


func latir(b: Bicho) -> void:
	Visuais.tocar_em("latido", no_mundo(b.pos, 0.4), -6.0, 1.35 - b.escala * 0.35)


func miar(b: Bicho) -> void:
	Visuais.tocar_em("miado", no_mundo(b.pos, 0.3), -8.0)


func _sons_de_motor() -> void:
	var perto := transito.carros.filter(func(c: Carro) -> bool: return c.dist < 26.0)
	perto.sort_custom(func(a: Carro, b: Carro) -> bool: return a.dist < b.dist)
	for i in _motores.size():
		var m := _motores[i]
		if i < perto.size():
			var c: Carro = perto[i]
			m.position = Vector3(c.frente.x, 0.5, c.frente.y)
			m.pitch_scale = lerpf(m.pitch_scale, 0.75 + c.v * 0.055, 0.5)
			if not m.playing:
				m.play()
		elif m.playing:
			m.stop()


# --- Pro teste e pra medir ------------------------------------------------------------------------------------------------

func contas() -> Dictionary:
	return {"carros": transito.carros.size(), "estacionados": estacionados.size(), "gente": povo.gente.size(), "bichos": bichos.bichos.size(),
		"praia": praia.gente.size(), "desenhados": multidao.desenhados if multidao != null else 0, "draw_calls": multidao.malhas_usadas if multidao != null else 0, "us": custo_us}
