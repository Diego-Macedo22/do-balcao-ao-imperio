class_name PortaParede
extends ObjetoLoja
## Porta instalada numa parede de dentro: o pedaço de parede com o vão (na cor de cada lado, como as outras paredes), a
## moldura e as folhas, que abrem sozinhas pra quem chega. É uma peça só: mover, trocar ou vender leva tudo junto.
## Quem abre o lugar na parede e fecha de volta é Paredes. Cada modelo descreve a porta em data/construcao.json:
##   "porta": {"vao": [largura, altura], "centro": x do vão, "moldura": glb, "tipo": como abre, "folhas": [[glb, x, lado]],
##             "livre": [x0, x1] por onde se passa, "curso": quanto a de correr anda}
## tipo: "gira" (pro lado contrário de quem chega), "balanca" (vai-e-vem), "corre" e "aberta" (arco, sem folha).

const DISTANCIA := 1.35
const ABERTURA := 1.5  # radianos
## A mola de cada tipo: [rigidez, freio] abrindo e fechando. Vai-e-vem passa do ponto e balança até parar; a de girar fecha
## devagar, no braço, e encosta no batente; a de correr freia antes do fim.
const MOLAS := {"balanca": [85.0, 11.5, 40.0, 3.4], "gira": [72.0, 14.0, 17.0, 7.0], "corre": [62.0, 15.5, 26.0, 9.8]}

var _cfg := {}
var _folhas: Array = []  # [nó, x fechado, lado]
var _parede: MeshInstance3D
var _tintas: Array = []  # o ladrilho de cada lado
## Na maquete da Obra as paredes ficam baixas: o pedaço em cima do vão desceria pro meio da porta. Lá ele não aparece.
var sem_verga := false:
	set(v):
		if v != sem_verga:
			sem_verga = v
			_esticar_pontas()
## Numa parede original quem tem o vão é a parede: aqui ficam só a moldura e as folhas.
var na_casca := false:
	set(v):
		if v != na_casca:
			na_casca = v
			_esticar_pontas()
var _abertura := 0.0
var _vel := 0.0
var _atras := 0.0  # a segunda folha vai um tiquinho depois
var _sentido := 1.0
var _alvo := 0.0
var _olhar := 0.0

static var _malhas := {}


func preparar() -> void:
	# o que sobra de parede dos lados do vão é sólido (porta de correr, automática)
	for f in PortaParede.faixas_solidas(id_peca, tamanho.x):
		var corpo := StaticBody3D.new()
		corpo.collision_mask = 0
		var forma := CollisionShape3D.new()
		var caixa := BoxShape3D.new()
		caixa.size = Vector3(f[1] - f[0], tamanho.y, tamanho.z)
		forma.shape = caixa
		corpo.position = Vector3((f[0] + f[1]) / 2.0, tamanho.y / 2.0, 0)
		corpo.add_child(forma)
		add_child(corpo)


static func dados_porta(id: String) -> Dictionary:
	return Dados.peca(id).get("porta", {})


## [x0, x1] de cada pedaço da porta por onde não se passa (só os que dão pra trombar).
static func faixas_solidas(id: String, comp: float) -> Array:
	var livre: Array = dados_porta(id).get("livre", [])
	if livre.is_empty():
		return []
	return [[-comp / 2.0, float(livre[0])], [float(livre[1]), comp / 2.0]].filter(func(f): return f[1] - f[0] > 0.25)


func _desenho_proprio(opcoes: Dictionary) -> Node3D:
	_folhas.clear()
	return PortaParede.desenhar(str(opcoes.get("porta", "parede_porta")), opcoes, tamanho, self)


## O desenho inteiro da porta (a loja, a miniatura do catálogo e a vitrine usam o mesmo). `dona` recebe as folhas pra mexer.
static func desenhar(id: String, opcoes: Dictionary, t: Vector3, dona: PortaParede = null) -> Node3D:
	var cfg := dados_porta(id)
	if cfg.has("janela"):
		return JanelaParede.montar_desenho(id, opcoes, t, dona)
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var frente := str(opcoes.get("ladrilho", "parede_creme_cozy"))
	var tras := str(opcoes.get("ladrilho_tras", frente))
	var parede := MeshInstance3D.new()
	parede.name = "ParedeComVao"
	parede.mesh = malha_com_vao(frente, tras, t, cfg, dona._pontas if dona != null else Vector2.ZERO)
	raiz.add_child(parede)
	if cfg.has("moldura"):
		raiz.add_child(_parte(str(cfg["moldura"])))
	if dona != null:
		dona._cfg = cfg
		dona._parede = parede
		dona._tintas = [frente, tras]
	for f: Array in cfg.get("folhas", []):
		var pivo := Node3D.new()
		pivo.position = Vector3(float(f[1]), float(cfg.get("alto_folha", 0.0)), float(cfg.get("z_folha", 0.0)))
		var v := _parte(str(f[0]))
		v.scale.x = float(cfg.get("escala_folha", 1.0))
		if float(f[2]) < 0.0 and f.size() < 4:
			v.rotation.y = PI  # a folha da direita é a mesma, virada (a não ser que já venha "pronta")
		pivo.add_child(v)
		raiz.add_child(pivo)
		if dona != null:
			dona._folhas.append([pivo, float(f[1]), float(f[2])])
	return raiz


## Na quina, a parede em volta do vão encurta ou cresce como as outras. A moldura e as folhas não saem do lugar.
func _esticar_pontas() -> void:
	if _parede == null:
		return
	if na_casca:
		if _parede.mesh.get_surface_count() > 0:  # já vazia: fica a mesma
			_parede.mesh = ArrayMesh.new()
			_parede.remove_meta(CorteMalha.META)
		return
	var cfg := _cfg
	if sem_verga:
		cfg = _cfg.duplicate()
		cfg["vao"] = [(_cfg.get("vao", [0.9, 2.3]) as Array)[0], tamanho.y + 1.0]
	_parede.mesh = malha_com_vao(_tintas[0], _tintas[1], tamanho, cfg, _pontas)
	_parede.remove_meta("altura_corte")  # malha nova, inteira: a câmera corta de novo
	_parede.remove_meta(CorteMalha.META)


static func _parte(id: String) -> Node3D:
	var v := Visuais.modelo("construcao", id, "", Vector3(0.4, 1.0, 0.05), {"cor": Color("#B98A5C")})
	v.name = id
	return v


## Obra vista de cima: só a parede baixa. A moldura e a folha ficam em pé, pra se ver de longe onde tem porta.
func nos_da_parede() -> Node3D:
	return _parede


# --- Abrir --------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _folhas.is_empty():
		set_process(false)
		return
	_olhar -= delta
	if _olhar <= 0.0:
		_olhar = 0.08
		_alvo = 1.0 if _tem_gente() else 0.0
	if _abertura == _alvo and _vel == 0.0 and _atras == _alvo:
		return
	_balancar(minf(delta, 0.1))
	_por_folhas()


func _balancar(delta: float) -> void:
	var tipo := str(_cfg.get("tipo", "gira"))
	var mola: Array = MOLAS.get(tipo, MOLAS["gira"])
	var i := 0 if _alvo > 0.5 else 2
	var freio := 9.0 if i == 2 and tipo == "balanca" and Acesso.calma else float(mola[i + 1])
	for _n in 4:  # passinhos curtos: a mola não estoura quando o quadro engasga
		var dt := delta / 4.0
		_vel += ((_alvo - _abertura) * float(mola[i]) - _vel * freio) * dt
		_abertura += _vel * dt
		if tipo != "balanca" and _abertura < 0.0:  # o batente: encosta e devolve um tiquinho
			if tipo == "gira" and _vel < -0.35:
				_encostou()
			_abertura = 0.0
			_vel = -_vel * 0.18 if _vel < -0.35 else 0.0
		elif tipo == "corre" and _abertura > 1.0:
			_abertura = 1.0
			_vel = 0.0
	_atras = lerpf(_atras, _abertura, 1.0 - exp(-16.0 * delta))
	if absf(_abertura - _alvo) < 0.003 and absf(_vel) < 0.03 and absf(_atras - _alvo) < 0.01:
		_abertura = _alvo
		_atras = _alvo
		_vel = 0.0


## O clique da porta no batente, só pra quem está do lado.
func _encostou() -> void:
	if loja != null and is_instance_valid(loja.jogador) and loja.jogador.global_position.distance_to(global_position) < 4.0:
		Visuais.tocar_em("caixa_batendo", global_position + Vector3.UP, -24.0, 1.3)


func _por_folhas() -> void:
	for i in _folhas.size():
		var f: Array = _folhas[i]
		var no: Node3D = f[0]
		if str(_cfg.get("tipo", "gira")) == "corre":
			no.position.x = float(f[1]) + _abertura * float(_cfg.get("curso", 0.45)) * -float(f[2])
		else:
			no.rotation.y = (_abertura if i == 0 else _atras) * ABERTURA * _sentido * float(f[2])


func _tem_gente() -> bool:
	if loja == null or has_meta("em_obra"):
		return false
	# a porta numa parede original é a sua entrada: o freguês usa a da frente, e quem passa na calçada não mexe nela
	for lista in ([[loja.jogador]] if na_casca else [[loja.jogador], loja.funcionarios_nos, loja.clientes]):
		for p in lista:
			if not is_instance_valid(p):
				continue
			var l := to_local((p as Node3D).global_position) - Vector3(float(_cfg.get("centro", 0.0)), 0, 0)
			if absf(l.y) < 1.5 and absf(l.x) < float((_cfg.get("vao", [0.9]) as Array)[0]) / 2.0 + 0.4 and absf(l.z) < DISTANCIA:
				if _alvo < 0.5 and absf(_abertura) < (0.25 if str(_cfg.get("tipo", "")) == "balanca" else 0.05):
					var para := 1.0 if l.z >= 0.0 else -1.0  # abre pro lado contrário e não volta em cima de quem passa
					if para != _sentido:  # a folha fica onde está; muda só de que lado se conta
						_sentido = para
						_abertura = -_abertura
						_atras = -_atras
						_vel = -_vel
				return true
	return false


# --- A parede com o vão -------------------------------------------------------------------

## O mesmo módulo das paredes lisas, repetido e recortado em volta do vão. Uma cor de cada lado. `pontas`: quanto passa
## (ou falta) em cada ponta, pra fechar a quina.
static func malha_com_vao(frente: String, tras: String, t: Vector3, cfg: Dictionary, pontas := Vector2.ZERO) -> ArrayMesh:
	var vao: Array = cfg.get("vao", [0.9, 2.3])
	var vao_l := float(vao[0])
	var vao_h := float(vao[1])
	var centro := float(cfg.get("centro", 0.0))
	var chave := "%s|%s|%s|%.2f|%.2f|%.2f|%.2f|%s|%s" % [frente, tras, t, vao_l, vao_h, centro, float(cfg.get("peitoril", 0.0)), Graficos.erro_ladrilho(), pontas]
	if _malhas.has(chave):
		return _malhas[chave]
	var saida := ArrayMesh.new()
	var partes := [[frente, 1.0]] if frente == tras else [[frente, 1.0], [tras, -1.0]]
	for lado in partes:
		_recortar(saida, str(lado[0]), 0.0 if partes.size() == 1 else float(lado[1]), t, [_ret_do_vao(centro, vao_l, vao_h, float(cfg.get("peitoril", 0.0)))], pontas)
	_malhas[chave] = saida
	return saida


## O vão na parede (x, y). Porta: passa do chão. Janela: começa no peitoril.
static func _ret_do_vao(centro: float, larg: float, alto: float, peitoril: float) -> Rect2:
	return Rect2(centro - larg / 2.0, -1.0, larg, alto + 1.0) if peitoril <= 0.0 else Rect2(centro - larg / 2.0, peitoril, larg, alto - peitoril)


## Uma parede original inteira com todas as portas e janelas que estão nela, uma cor de cada lado, e o batente por dentro do vão.
static func casca_com_vaos(opcoes: Dictionary, t: Vector3, vaos: Array) -> Node3D:
	var em_z := t.z > t.x
	var medida := Vector3(t.z, t.y, t.x) if em_z else t
	var frente := str(opcoes["ladrilho"])
	var tras := str(opcoes.get("ladrilho_tras", frente))
	var chave := "casca|%s|%s|%s|%s|%s" % [frente, tras, medida, vaos, em_z]
	if not _malhas.has(chave):
		var saida := ArrayMesh.new()
		# deitada no eixo X e virada depois: o +Z do desenho é a frente (+X na parede de lado, como em ObjetoLoja._ladrilho)
		var rets := vaos.map(func(v): return _ret_do_vao(-(v[0] + v[1]) / 2.0 if em_z else (v[0] + v[1]) / 2.0, v[1] - v[0], v[3], v[2]))
		for lado in ([[frente, 0.0]] if frente == tras else [[frente, 1.0], [tras, -1.0]]):
			_recortar(saida, str(lado[0]), float(lado[1]), medida, rets, Vector2.ZERO)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r: Rect2 in rets:
			_batente(st, r, t.x if em_z else t.z)
		st.commit(saida)
		saida.surface_set_material(saida.get_surface_count() - 1, Visuais.material(Color("#EFE4CF")))
		_malhas[chave] = saida
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var mi := MeshInstance3D.new()
	mi.name = "ParedeOriginal"
	mi.mesh = _malhas[chave]
	mi.rotation.y = PI / 2.0 if em_z else 0.0
	raiz.add_child(mi)
	return raiz


## Os lados do buraco: sem isto se veria o oco da parede.
static func _batente(st: SurfaceTool, r: Rect2, esp: float) -> void:
	var z := esp / 2.0
	var y0 := maxf(r.position.y, 0.0)
	for f in [[Vector3(r.position.x, y0, z), Vector3(r.position.x, y0, -z), Vector3(r.position.x, r.end.y, -z), Vector3(r.position.x, r.end.y, z), Vector3.RIGHT],
			[Vector3(r.end.x, y0, -z), Vector3(r.end.x, y0, z), Vector3(r.end.x, r.end.y, z), Vector3(r.end.x, r.end.y, -z), Vector3.LEFT],
			[Vector3(r.position.x, r.end.y, z), Vector3(r.position.x, r.end.y, -z), Vector3(r.end.x, r.end.y, -z), Vector3(r.end.x, r.end.y, z), Vector3.DOWN],
			[Vector3(r.position.x, y0, -z), Vector3(r.position.x, y0, z), Vector3(r.end.x, y0, z), Vector3(r.end.x, y0, -z), Vector3.UP]]:
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_normal(f[4])
			st.add_vertex(f[k])


static func _recortar(saida: ArrayMesh, ladrilho: String, lado: float, t: Vector3, vaos: Array, pontas: Vector2) -> void:
	var c := Visuais.caminho("construcao", ladrilho)
	if not ResourceLoader.exists(c):
		c = Visuais.caminho("construcao", "parede_creme_cozy")
	var base := Visuais._instanciar(c)
	for mi: MeshInstance3D in base.find_children("*", "MeshInstance3D", true, false):
		var m := Visuais._uv_de_parede_em_pe(mi.mesh)
		var xf := Visuais._transform_ate(mi, base)
		var caixa := xf * m.get_aabb()
		var n := maxi(1, roundi(t.x / caixa.size.x))
		var passo := t.x / n
		var esc := Vector3(passo / caixa.size.x, t.y / caixa.size.y, t.z / caixa.size.z)
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var idx := PackedInt32Array(range(v.size()))
			if arr[Mesh.ARRAY_INDEX] != null and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
				idx = arr[Mesh.ARRAY_INDEX]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var algum := false
			for i in n:
				var x0 := -t.x / 2.0 + passo * (i + 0.5)
				for k in range(0, idx.size(), 3):
					var tri := []
					for q in 3:
						var p := xf * v[idx[k + q]] - caixa.get_center()
						p = Vector3(p.x * esc.x + x0, (p.y + caixa.size.y / 2.0) * esc.y, p.z * esc.z)
						tri.append([p, (xf.basis * nor[idx[k + q]]).normalized(), uv[idx[k + q]]])
					var frente_z: float = (tri[0][1] as Vector3).z
					if lado != 0.0:
						if absf(frente_z) > 0.5 and signf(frente_z) != lado:
							continue  # a face do outro lado é da outra cor
						for q in tri:  # topo e pontas: metade pra cada cor
							q[0].z = q[0].z / 2.0 + lado * t.z / 4.0
					var pedacos := [tri]
					for vao: Rect2 in vaos:
						if vao.position.x > x0 + passo or vao.end.x < x0 - passo:
							continue  # longe deste módulo
						var sobra := []
						for q in pedacos:
							sobra.append_array(_fora_do_vao(q, vao))
						pedacos = sobra
					for pedaco in pedacos:
						pedaco = _acertar_pontas(pedaco, t.x / 2.0, pontas)
						if pedaco.size() < 3:
							continue
						algum = true
						for q in range(1, pedaco.size() - 1):
							for w in [pedaco[0], pedaco[q], pedaco[q + 1]]:
								st.set_normal(w[1])
								st.set_uv(w[2])
								st.add_vertex(w[0])
			if algum:
				st.index()
				st.commit(saida)
				var mat := mi.get_active_material(s)
				saida.surface_set_material(saida.get_surface_count() - 1, mat if mat != null else m.surface_get_material(s))
	base.free()


## Ponta que falta: corta. Ponta que passa: leva junto quem está bem na borda.
static func _acertar_pontas(pol: Array, meia: float, pontas: Vector2) -> Array:
	if pontas.x < 0.0:
		pol = _cortar(pol, 0, -meia - pontas.x, 1.0)
	if pontas.y < 0.0:
		pol = _cortar(pol, 0, meia + pontas.y, -1.0)
	if pontas.x <= 0.0 and pontas.y <= 0.0:
		return pol
	return pol.map(func(q):
		var p: Vector3 = q[0]
		if pontas.x > 0.0 and p.x < -meia + 0.002:
			p.x -= pontas.x
		elif pontas.y > 0.0 and p.x > meia - 0.002:
			p.x += pontas.y
		return [p, q[1], q[2]])


## O polígono menos o retângulo do vão (x, y): o que fica à esquerda, à direita e em cima dele.
static func _fora_do_vao(tri: Array, vao: Rect2) -> Array:
	var r := []
	var esq := _cortar(tri, 0, vao.position.x, -1.0)
	var resto := _cortar(tri, 0, vao.position.x, 1.0)
	var dir := _cortar(resto, 0, vao.end.x, 1.0)
	var coluna := _cortar(resto, 0, vao.end.x, -1.0)
	var meio := _cortar(coluna, 1, vao.end.y, 1.0)
	var baixo := _cortar(coluna, 1, vao.position.y, -1.0) if vao.position.y > 0.0 else []
	for p in [esq, dir, meio, baixo]:
		if p.size() >= 3:
			r.append(p)
	return r


## Fica com o lado `sinal` do plano eixo = v (Sutherland-Hodgman).
static func _cortar(pol: Array, eixo: int, v: float, sinal: float) -> Array:
	var r := []
	for i in pol.size():
		var a: Array = pol[i]
		var b: Array = pol[(i + 1) % pol.size()]
		var da := ((a[0] as Vector3)[eixo] - v) * sinal
		var db := ((b[0] as Vector3)[eixo] - v) * sinal
		if da >= 0.0:
			r.append(a)
		if (da > 0.0001 and db < -0.0001) or (da < -0.0001 and db > 0.0001):
			var k := da / (da - db)
			r.append([(a[0] as Vector3).lerp(b[0], k), a[1], (a[2] as Vector2).lerp(b[2], k)])
	return r
