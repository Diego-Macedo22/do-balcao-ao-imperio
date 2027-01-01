class_name Porta
extends ObjetoLoja
## Porta de aço da frente: subir abre o dia, descer encerra. O pano é uma corrente de lâminas que corre nos trilhos e se
## enrola de verdade no eixo lá em cima: o rolo engorda enquanto ela sobe. Modelo: fontes_blender/portas/porta_enrolar.py
## (as medidas daqui e as de lá são as mesmas).

signal parou  # chegou em cima ou embaixo

const PASSO := 0.08  # de uma lâmina à outra
const LAMINAS := 38
const PANO := -0.045  # z em que o pano corre
const GUIA := 2.56  # altura do trilho
const BARRA := 0.10  # altura da barra de baixo
const CURSO := 2.46  # quanto a barra sobe
const EIXO := Vector2(-0.23, 2.80)  # (z, y) do meio do rolo
const MIOLO := 0.06  # raio do rolo vazio
const ESPESSURA := 0.026  # cada volta engorda isto
const ALTO := 2.97  # do chão ao topo do rolo
const TEMPO := 1.45  # s: a batida no fim do som "porta_enrolar"

var aberta := 0.0  # 0 = no chão, 1 = toda em cima
var teto := INF: set = _definir_teto  # as câmeras de cima cortam a frente da loja nesta altura
var trilhos: Node3D
var _barra: Node3D
var _pano: MultiMeshInstance3D
var _alvo := 0.0
var _tw: Tween
var _treme := 0.0
var _tempo := 0.0
var _eco: Tween  # as lâminas ainda chacoalhando depois da batida


func _desenho_proprio(_opcoes: Dictionary) -> Node3D:
	var raiz := Visuais.modelo("loja", "porta", Jogo.ramo, tamanho, {"cru": true})
	var lamina := raiz.get_node_or_null("lamina") as MeshInstance3D
	if lamina == null:
		return raiz
	trilhos = raiz.get_node("trilhos")
	_barra = raiz.get_node("barra")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = lamina.mesh
	mm.instance_count = LAMINAS
	_pano = MultiMeshInstance3D.new()
	_pano.name = "Pano"
	_pano.multimesh = mm
	_pano.custom_aabb = AABB(Vector3(-1, 0, -0.45), Vector3(2, 3, 0.5))
	raiz.add_child(_pano)
	lamina.free()
	_por(aberta)
	return raiz


func acao(j: Jogador) -> String:
	if j.segura("saco_lixo"):
		return Dados.t("acao_jogar_saco_fora")
	if loja.dia_zero != null:
		return loja.dia_zero.acao_porta()
	if Jogo.fase == "fechada":
		return Dados.t("acao_abrir_loja")
	if Jogo.fase == "fechando" and (loja.hora_da_limpeza or loja.so_falta_a_moto()):
		return Dados.t("acao_encerrar_dia")
	if Jogo.fase == "fechando" and loja.professor() == null and loja.pendentes() > 0:
		return Dados.t("acao_fechar_assim", {"n": loja.pendentes()})
	return ""


func interagir(j: Jogador) -> void:
	if j.segura("saco_lixo"):
		var t := j.usar_ferramenta()
		get_tree().create_timer(t).timeout.connect(func():
			if j.segura("saco_lixo"):
				j.esvaziar_mao()
				Progressao.ganhar("lixo")
				arremessar_saco(j.camera.global_position + Vector3(0, 0.2, 0)))
		return
	if loja.dia_zero != null:
		loja.dia_zero.interagir_porta()
		return
	if Jogo.fase == "fechada":
		loja.abrir_loja()
	elif Jogo.fase == "fechando" and loja.hora_da_limpeza:
		loja.encerrar_dia()
	elif loja.so_falta_a_moto():
		loja.delivery.encerrar_viagens()
	elif Jogo.fase == "fechando" and loja.professor() == null and loja.pendentes() > 0:
		loja.fechar_assim_mesmo()


## O saco sai voando pela porta e cai na calçada (jogador ou zelador).
func arremessar_saco(de: Vector3) -> void:
	var fora: Vector3 = (global_position - loja.ponto_pedido) * Vector3(1, 0, 1)
	fora = fora.normalized() if fora.length() > 0.01 else Vector3.FORWARD
	var saco := RigidBody3D.new()
	saco.collision_layer = 0
	saco.collision_mask = 1
	saco.mass = 2.0
	var cs := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = 0.2
	cs.shape = esfera
	cs.position.y = 0.2
	saco.add_child(cs)
	var vis := Ferramentas.modelo("saco_lixo")
	saco.add_child(vis)
	loja.add_child(saco)
	saco.global_position = de
	saco.apply_central_impulse((fora * 4.5 + Vector3(0, 3.5, 0)) * saco.mass)
	saco.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
	Visuais.tocar("whoosh")
	var tw := saco.create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(vis, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(saco.queue_free)
	Eventos.avisar(Dados.t("aviso_lixo_fora"), "bom")


## Sobe. `ja`: aparece aberta (quem chega numa loja que está funcionando).
func abrir(ja := false) -> void:
	collision_layer = 2  # deixa passar, mas continua clicável
	_mexer(1.0, ja)


## Desce, e só no chão volta a barrar a passagem.
func fechar(ja := false) -> void:
	if not ja and _pano != null and aberta > 0.0:
		_tirar_do_vao()
	_mexer(0.0, ja)


func mexendo() -> bool:
	return _tw != null and _tw.is_valid()


func _mexer(alvo: float, ja: bool) -> void:
	if mexendo():
		if not ja and alvo == _alvo:
			return
		_tw.kill()
	if _eco != null:
		_eco.kill()
		_eco = null
	_tw = null
	_alvo = alvo
	if ja or _pano == null or is_equal_approx(aberta, alvo):
		_chegou()
		return
	_tw = create_tween()
	var dura := maxf(TEMPO * absf(alvo - aberta), 0.2)
	if alvo > 0.5:  # arranca pesada, embala e assenta no batente
		_tw.tween_method(_correr, aberta, 1.0, dura).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tw.tween_method(_por, 1.0, 0.985, 0.09).set_ease(Tween.EASE_OUT)
		_tw.tween_method(_por, 0.985, 1.0, 0.12).set_ease(Tween.EASE_IN)
	else:  # o peso puxa: cada vez mais rápida, bate no chão e quica de leve
		_tw.tween_method(_correr, aberta, 0.0, dura).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tw.tween_callback(_bater_no_chao)
		_tw.tween_method(_por, 0.0, 0.012, 0.06).set_ease(Tween.EASE_OUT)
		_tw.tween_method(_por, 0.012, 0.0, 0.08).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_chegou)
	if alvo <= 0.5 and not Acesso.calma:
		_tw.finished.connect(_ecoar)


func _chegou() -> void:
	_tw = null
	_treme = 0.0
	_por(_alvo)
	collision_layer = 2 if _alvo > 0.5 else 1 | 2
	parou.emit()


## A pancada sobe pela chapa e morre em meio segundo.
func _ecoar() -> void:
	_eco = create_tween()
	_eco.tween_method(func(k: float):
		_tempo = (1.0 - k) * 0.5
		_treme = 0.006 * k * k
		_por(aberta), 1.0, 0.0, 0.5)


func _bater_no_chao() -> void:
	_treme = 0.0
	for x in [-0.6, 0.6]:
		Efeitos.poeira(loja, to_global(Vector3(x, 0, PANO)))


## Quem está bem embaixo dela dá um passo pra dentro antes de ela chegar.
func _tirar_do_vao() -> void:
	var j := loja.jogador as Jogador if loja != null else null
	if j == null or j.moto != null:
		return
	var p := to_local(j.global_position)
	if absf(p.x) < tamanho.x / 2.0 + 0.3 and absf(p.z) < 0.5 and absf(p.y) < 1.0:
		p.z = -0.6
		j.create_tween().tween_property(j, "global_position", to_global(p), 0.35).set_trans(Tween.TRANS_SINE)


# --- O pano ---------------------------------------------------------------------------------------------

func _correr(k: float) -> void:
	_treme = minf(absf(k - aberta) * 0.12, 0.003)  # as lâminas chacoalham no trilho conforme a pressa
	_por(k)


func _por(k: float) -> void:
	aberta = k
	if _pano == null:
		return
	var y := k * CURSO
	_barra.position = Vector3(0, y, PANO)
	_barra.visible = y + BARRA * 0.5 < teto
	var pts := corrente(k)
	var mm := _pano.multimesh
	var vistas := LAMINAS
	for i in LAMINAS:
		var de: Vector3 = pts[i]
		if de.y < GUIA:
			de.z += sin(i * 2.4 + y * 45.0 - _tempo * 70.0) * _treme
		if vistas == LAMINAS and de.y + PASSO * 0.5 > teto:
			vistas = i  # o que passa do corte não se vê
		var sobe := (pts[i + 1] as Vector3 - de).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, sobe, Vector3.RIGHT.cross(sobe)), de))
	mm.visible_instance_count = vistas


## Os encaixes da corrente, da barra pra cima (LAMINAS + 1 pontos): reto no trilho, reto até encostar no rolo e em espiral.
static func corrente(k: float) -> PackedVector3Array:
	var pe := k * CURSO + BARRA - 0.004
	var total := LAMINAS * PASSO
	var boca := Vector2(PANO, GUIA)
	var v := boca - EIXO
	var d := v.length()
	# quanto está enrolado depende do raio do rolo, que depende de quanto está enrolado: três voltas bastam
	var raio := MIOLO
	var vao := 0.0
	var enrolado := 0.0
	for _n in 3:
		vao = sqrt(maxf(d * d - raio * raio, 0.0))
		enrolado = total - (GUIA - pe) - vao
		raio = _raio(enrolado)
	var ang := v.angle() + acos(minf(raio / d, 1.0))  # onde ele encosta no rolo, do lado da rua
	var toca := EIXO + Vector2.from_angle(ang) * raio
	var r := PackedVector3Array()
	for i in LAMINAS + 1:
		var s := i * PASSO
		var p: Vector2
		if s <= GUIA - pe:
			p = Vector2(PANO, pe + s)
		elif s <= GUIA - pe + vao:
			p = boca.lerp(toca, (s - (GUIA - pe)) / vao)
		else:
			var rr := _raio(total - s)
			p = EIXO + Vector2.from_angle(ang + TAU / ESPESSURA * (raio - rr)) * rr
		r.append(Vector3(0, p.y, p.x))
	return r


static func _raio(enrolado: float) -> float:
	return sqrt(MIOLO * MIOLO + maxf(enrolado, 0.0) * ESPESSURA / PI)


func _definir_teto(h: float) -> void:
	if h != teto:
		teto = h
		_por(aberta)
