class_name PlanoObra
extends Node3D
## A planta do que vai ser feito, desenhada no lugar antes de valer: parede, cômodo (com a medida, o preço e as bolinhas
## de ajustar) e o que uma porta muda na parede. Nada aqui mexe na loja: quem constrói é o ModoObra, no Confirmar.
## Cores: verde (azul pra daltônicos) = vai ser construído; vermelho (laranja) = não dá; branco = já tem parede, aproveita;
## âmbar = pedaço de parede existente que vai ser recortado.

const ALTO := 3.0 * ModoObra.BAIXA

var obra: ModoObra
var tipo := ""  # "parede", "comodo" ou "" (nada planejado)
var de := Vector3.ZERO
var ate := Vector3.ZERO
var trechos: Array = []
var motivo := ""  # por que não dá ("" = dá)
var culpado: ObjetoLoja = null
var custo := 0.0
var metros := 0.0
var pronto := false  # soltou o dedo: está esperando confirmar

var _nos := {}  # chave do trecho -> MeshInstance3D
var _alcas: Array = []
var _rotulo: Label3D
var _rotulo2: Label3D
var _chao: MeshInstance3D
var _assinatura := ""
var _escondidas: Array = []
var _troca: Array = []
var _troca_assinatura := ""
var _mat_novo: StandardMaterial3D
var _mat_erro: StandardMaterial3D
var _mat_tem: StandardMaterial3D
var _mat_muda: StandardMaterial3D
var _mat_alca: StandardMaterial3D
var _guardado := {}


func montar(p_obra: ModoObra) -> PlanoObra:
	obra = p_obra
	name = "Plano"
	# mais forte que o verde das peças: aqui a cor é o próprio desenho da parede
	_mat_novo = obra._material(Color(0.25, 0.55, 1.0, 0.68) if Acesso.cores else Color(0.36, 0.86, 0.42, 0.66))
	_mat_erro = obra._material(Color(1.0, 0.5, 0.05, 0.75) if Acesso.cores else Color(0.96, 0.24, 0.2, 0.75))
	_mat_tem = obra._material(Color(1.0, 1.0, 1.0, 0.75))
	_mat_muda = obra._material(Color(1.0, 0.72, 0.15, 0.8))
	_mat_alca = obra._material(Color("#FFF8EE"))
	_mat_alca.no_depth_test = true
	_rotulo = _novo_rotulo(34)
	_rotulo2 = _novo_rotulo(34)
	return self


func existe() -> bool:
	return tipo != ""


# --- Parede e cômodo ----------------------------------------------------------------------

func definir(p_tipo: String, a: Vector3, b: Vector3) -> void:
	var novos: Array = obra._linha(a, b) if p_tipo == "parede" else obra._perimetro(a, b)
	tipo = p_tipo
	_prender(a, b, novos)
	var nova := p_tipo + str(novos.map(func(t): return [t["pos"], t["comp"], t["estado"]]))
	if nova == _assinatura:
		return
	_assinatura = nova
	trechos = novos
	avaliar()
	_desenhar()
	if obra._arrastou and not novos.is_empty():
		Visuais.tocar("pop_ui", -16.0)


## As pontas já encaixadas na grade.
func _prender(a: Vector3, b: Vector3, novos: Array) -> void:
	de = a
	ate = b
	if novos.is_empty():
		return
	if tipo == "parede":
		var p := Paredes.ponto(novos[0], novos[0]["a"])
		var q := Paredes.ponto(novos[-1], novos[-1]["b"])
		var inverte := a.distance_squared_to(p) > a.distance_squared_to(q)
		de = q if inverte else p
		ate = p if inverte else q
	else:
		var r := Paredes.cantos(obra.loja, a, b, obra.altura())
		de = Vector3(r.position.x if a.x <= b.x else r.end.x, obra.altura(), r.position.y if a.z <= b.z else r.end.y)
		ate = Vector3(r.end.x if a.x <= b.x else r.position.x, obra.altura(), r.end.y if a.z <= b.z else r.position.y)


## Confere tudo de novo (com a loja aberta, alguém pode ter entrado na frente).
func avaliar() -> void:
	motivo = ""
	culpado = null
	metros = 0.0
	var novas := trechos.filter(func(t): return t["estado"] == "nova")
	for t: Dictionary in novas:
		t["motivo"] = obra.motivo_do_trecho(t)
		metros += float(t["comp"])
		if t["motivo"] != "" and motivo == "":
			motivo = t["motivo"]
			culpado = obra.loja.construcao.culpado
	custo = 0.0 if obra.tutorial != null and obra.tutorial.paga(tipo, metros) else roundf(metros * float(ModoObra.cfg().get("preco_parede", 60)))
	if motivo != "":
		return
	if trechos.is_empty():
		motivo = "obra_comodo_pequeno" if tipo == "comodo" else "obra_parede_curta"
	elif novas.is_empty():
		motivo = "obra_ja_tem"
	elif RegrasObra.loja_viva(obra.loja) and RegrasObra.fecha_com(obra.loja, novas):
		motivo = "motivo_caminho"
		for t in novas:
			t["motivo"] = motivo
	elif Jogo.dinheiro < custo:
		motivo = "obra_sem_dinheiro"


func limpar() -> void:
	tipo = ""
	trechos = []
	motivo = ""
	culpado = null
	pronto = false
	_assinatura = ""
	for k in _nos:
		_nos[k].queue_free()
	_nos.clear()
	for a in _alcas:
		a.queue_free()
	_alcas.clear()
	if _chao != null:
		_chao.visible = false
	_rotulo.visible = false
	_rotulo2.visible = false


## Dois dedos na tela no meio do desenho: volta pro plano de antes do toque.
func guardar() -> void:
	_guardado = {"tipo": tipo, "de": de, "ate": ate, "pronto": pronto}


func voltar() -> void:
	if str(_guardado.get("tipo", "")) == "":
		limpar()
	else:
		definir(_guardado["tipo"], _guardado["de"], _guardado["ate"])
		pronto = _guardado["pronto"]
		_por_alcas()


## Tocou numa bolinha? Devolve [a ponta (ou o canto) dela, a oposta, que fica parada enquanto esta anda]. [] = não pegou nenhuma.
## A conta é na tela, onde a bolinha aparece: ela fica no topo da parede, longe do ponto do chão que está embaixo do dedo.
func pegar_alca(tela: Vector2) -> Array:
	var r := []
	if not pronto:
		return r
	var d := 46.0 if Jogo.usar_toque() else 34.0
	for a in _pontos():
		var dist := minf(obra.cam.unproject_position(a[0] + Vector3(0, ALTO + 0.05, 0)).distance_to(tela),
			obra.cam.unproject_position(a[0]).distance_to(tela) + 10.0)  # vale também o pé do canto
		if dist < d:
			d = dist
			r = a
	return r


## [ponta, oposta]
func _pontos() -> Array:
	if trechos.is_empty():
		return []
	if tipo == "parede":
		return [[de, ate], [ate, de]]
	var p := Vector3(ate.x, de.y, de.z)
	var q := Vector3(de.x, de.y, ate.z)
	return [[de, ate], [ate, de], [p, q], [q, p]]


func soltar() -> void:
	pronto = true
	_por_alcas()


func medidas() -> Vector2:
	return Vector2(absf(ate.x - de.x), absf(ate.z - de.z))


# --- Desenho ------------------------------------------------------------------------------

func _desenhar() -> void:
	var vistos := {}
	for t: Dictionary in trechos:
		var tem: bool = t["estado"] == "tem"
		var k := "%s|%.2f|%.2f|%.2f|%s" % [t["em_x"], t["linha"], t["a"], t["b"], t["estado"]]
		vistos[k] = true
		var mi: MeshInstance3D = _nos.get(k)
		if mi == null:
			mi = _caixa(t, 0.04 if tem else ALTO, _mat_tem, tipo == "comodo")
			if tem:
				mi.position.y += ALTO + 0.02
			elif not Acesso.calma:  # levanta do chão
				mi.scale.y = 0.05
				mi.position.y -= ALTO * 0.475
				var tw := mi.create_tween().set_parallel()
				tw.tween_property(mi, "scale:y", 1.0, 0.12).set_ease(Tween.EASE_OUT)
				tw.tween_property(mi, "position:y", mi.position.y + ALTO * 0.475, 0.12).set_ease(Tween.EASE_OUT)
			_nos[k] = mi
		mi.material_override = _mat_tem if tem else (_mat_erro if str(t.get("motivo", "")) != "" or motivo == "obra_sem_dinheiro" else _mat_novo)
	for k in _nos.keys():
		if not vistos.has(k):
			_nos[k].queue_free()
			_nos.erase(k)
	var m := medidas()
	var meio := (de + ate) / 2.0
	if tipo == "comodo" and not trechos.is_empty():
		if _chao == null:
			_chao = MeshInstance3D.new()
			_chao.mesh = PlaneMesh.new()
			_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_chao)
		(_chao.mesh as PlaneMesh).size = m
		_chao.material_override = _mat_novo if motivo == "" else _mat_erro
		_chao.position = Vector3(meio.x, obra.altura() + 0.03, meio.z)
		_chao.visible = true
		_escrever(_rotulo, "%s m" % _num(m.x), Vector3.ZERO)
		_escrever(_rotulo2, "%s m" % _num(m.y), Vector3.ZERO)
		_por_medidas()
	else:
		if _chao != null:
			_chao.visible = false
		_rotulo2.visible = false
		if trechos.is_empty():
			_rotulo.visible = false
		else:
			_escrever(_rotulo, "%s m" % _num(maxf(m.x, m.y)), meio)
	_por_alcas()


## As medidas do cômodo ficam do lado de fora, nos dois lados virados pra câmera (ela gira e elas trocam de lado).
func _por_medidas() -> void:
	if tipo != "comodo" or not _rotulo2.visible:
		return
	var meio := (de + ate) / 2.0
	var m := medidas()
	var folga := 0.35 * _escala_alca()
	var olho := obra.cam.global_position - meio
	var alto := Vector3(0, ALTO * 0.5, 0)
	_rotulo.position = meio + Vector3(0, 0, (1.0 if olho.z >= 0.0 else -1.0) * (m.y / 2.0 + folga)) + alto
	_rotulo2.position = meio + Vector3((1.0 if olho.x >= 0.0 else -1.0) * (m.x / 2.0 + folga), 0, 0) + alto


func _process(_delta: float) -> void:
	_por_medidas()


static func _num(v: float) -> String:
	return str(roundi(v)) if absf(v - roundf(v)) < 0.02 else Dados.decimal(snappedf(v, 0.1))


func _escrever(r: Label3D, texto: String, p: Vector3) -> void:
	r.text = texto
	r.position = p + Vector3(0, ALTO + 0.45, 0)
	r.visible = true


func _novo_rotulo(tam: int) -> Label3D:
	var r := Label3D.new()
	r.font = Tema.fonte(true)
	r.font_size = tam
	r.outline_size = 14
	r.modulate = Color("#FFF8EE")
	r.outline_modulate = Color("#4A3428")
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.no_depth_test = true
	r.fixed_size = true
	r.pixel_size = 0.0014
	r.render_priority = 5
	r.outline_render_priority = 4
	r.visible = false
	add_child(r)
	return r


func _caixa(t: Dictionary, alto: float, mat: Material, cobre := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var a := float(t["a"])
	var b := float(t["b"])
	if cobre and t["em_x"]:  # nas quinas do cômodo, a que corre em X cobre o canto
		a -= Paredes.MEIA if absf(a - minf(de.x, ate.x)) < 0.02 else 0.0
		b += Paredes.MEIA if absf(b - maxf(de.x, ate.x)) < 0.02 else 0.0
	elif cobre:
		a += Paredes.MEIA if absf(a - minf(de.z, ate.z)) < 0.02 else 0.0
		b -= Paredes.MEIA if absf(b - maxf(de.z, ate.z)) < 0.02 else 0.0
	bm.size = Vector3(b - a, alto, Paredes.ESPESSURA + 0.02) if t["em_x"] else Vector3(Paredes.ESPESSURA + 0.02, alto, b - a)
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Paredes.ponto(t, (a + b) / 2.0) + Vector3(0, alto / 2.0, 0)
	add_child(mi)
	return mi


func _escala_alca() -> float:
	return clampf(obra.distancia / 13.0, 0.7, 2.2)


func _por_alcas() -> void:
	var ps := _pontos() if pronto else []
	while _alcas.size() > ps.size():
		_alcas.pop_back().queue_free()
	while _alcas.size() < ps.size():
		var a := Node3D.new()
		for par in [[0.27, 0.05, Color("#4A3428")], [0.21, 0.07, Color("#FFF8EE")], [0.10, 0.09, Tema.DESTAQUE]]:
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = par[0]
			cm.bottom_radius = par[0]
			cm.height = par[1]
			mi.mesh = cm
			var mat := _mat_alca.duplicate() as StandardMaterial3D
			mat.albedo_color = par[2]
			mat.render_priority = 2 + a.get_child_count()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.add_child(mi)
		add_child(a)
		_alcas.append(a)
	for i in ps.size():
		_alcas[i].position = ps[i][0] + Vector3(0, ALTO + 0.05, 0)
		_alcas[i].scale = Vector3.ONE * _escala_alca()


# --- Porta numa parede --------------------------------------------------------------------

## O que muda na parede se a abertura ficar em `enc`: some o pedaço que ela ocupa, o que sobra fica âmbar, e o lugar de onde
## ela saiu aparece fechado.
func abertura(enc: Dictionary, objeto: ObjetoLoja, de_onde: Dictionary) -> void:
	var nova := str([enc.get("motivo"), enc.get("pos"), enc.get("giro")])
	if nova == _troca_assinatura:
		return
	limpar_abertura()
	_troca_assinatura = nova
	var cabe: bool = str(enc.get("motivo", "x")) == ""
	if cabe:
		for c in Paredes.cede(obra.loja, enc, objeto):
			var v: Node3D = c["obj"].visual
			v.visible = false
			_escondidas.append(v)
			for s in c["sobras"]:
				_troca.append(_caixa(s, ALTO, _mat_muda))
	if not de_onde.is_empty() and not (cabe and de_onde["em_x"] == enc["em_x"] and absf(de_onde["linha"] - enc["linha"]) < 0.05 and absf(de_onde["a"] - enc["a"]) < 0.05):
		_troca.append(_caixa(de_onde, ALTO, _mat_tem))


## O pedaço de parede que está sendo levado deixa um vão: marca no chão.
func vao(t: Dictionary) -> void:
	var nova := "vao" + str(t.get("pos", ""))
	if nova == _troca_assinatura:
		return
	limpar_abertura()
	_troca_assinatura = nova
	_troca.append(_caixa(t, 0.05, _mat_muda))


func limpar_abertura() -> void:
	for v in _escondidas:
		if is_instance_valid(v):
			v.visible = true
	_escondidas.clear()
	for m in _troca:
		m.queue_free()
	_troca.clear()
	_troca_assinatura = ""


func muda_parede() -> bool:
	return not _escondidas.is_empty()
