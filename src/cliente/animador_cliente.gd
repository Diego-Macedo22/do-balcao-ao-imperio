class_name AnimadorCliente
extends Node
## O jeito do cliente: come de verdade (pega o lanche, leva à boca, a cabeça vem ao encontro, morde, mastiga,
## reage, dá gole, limpa a boca) e espera de verdade (olha em volta, troca o peso, vê a hora, bate o pé).
## Sorteia gestos e durações, então dois clientes nunca comem igual. O corpo fica com a PoseCliente.
## Sinais no quadro certo, pro som: `mordeu` e `bebeu`.

signal mordeu
signal bebeu

const UMA_MAO := ["pizza", "asinhas", "chef"]  # come com uma mão só (fatia, asinha); o resto é com as duas
## Quanto dura cada pedaço de uma mordida (s).
const MORDIDA := {"levar": 0.55, "morder": 0.34, "baixar": 0.42}

const ALTURA_MAO := 0.046  # do tampo até o meio da mão

var cliente: Cliente
var acao := "nada"
var _t := 0.0
var _dur := 0.0
var _fila: Array = []  # [[ação, duração], ...]
var _rng := RandomNumberGenerator.new()
var _ritmo := 1.0  # cada um come e espera no seu ritmo
var _jeito := 1.0  # gestos mais contidos ou mais largos
var _lado := 1.0  # pra que lado ele tomba e olha primeiro
var _poses := {}  # corpo -> PoseCliente
var _pose: PoseCliente
var _corpo: Node3D
var _relogio := 0.0
var _comendo := false
var _reagiu := false
var _golou := false
var _marca := false  # o instante da mordida/gole desta ação já passou
var _comida: Node3D  # o que está na mão
var _copo: Node3D
var _uma_mao := false
var _olhar := 0.0
var _zangado := false
var _pisca := 2.0  # quanto falta pra piscar; negativo = olho fechado
var _olhos_fechados := false
var _cabeca: MeshInstance3D  # do corpo que está aparecendo


func preparar(p_cliente: Cliente) -> void:
	cliente = p_cliente
	name = "Animador"
	_rng.randomize()
	_ritmo = _rng.randf_range(0.88, 1.18)
	_jeito = _rng.randf_range(0.85, 1.15)
	_lado = 1.0 if _rng.randf() < 0.5 else -1.0
	_relogio = _rng.randf() * 10.0


## O esqueleto do corpo que está aparecendo (em pé ou sentado).
func _trocar_corpo() -> bool:
	var sentado := cliente._corpo_sentado != null and cliente._corpo_sentado.visible
	var c: Node3D = cliente._corpo_sentado if sentado else cliente._corpo
	if c == _corpo:
		return _pose != null
	_soltar()
	if _corpo != null and is_instance_valid(_corpo):
		Olho.parar(_corpo)
	_corpo = c
	_olhos_fechados = false  # cada corpo tem o seu rosto: refaz no próximo quadro
	_cabeca = Cara._cabeca(c)
	_zangado = Cara.esta_zangado(c)
	_pose = _poses.get(c)
	_nova("nada", 0.2)
	_fila.clear()
	if _pose == null and c != null:
		for no in c.find_children("*", "Skeleton3D", true, false):
			var sk := no as Skeleton3D
			if sk.find_bone("torso") < 0:
				continue
			_pose = PoseCliente.new()
			sk.add_child(_pose)
			_pose.preparar_rosto(_cabeca)
			_poses[c] = _pose
	return _pose != null


var _devendo := 0.0  # tempo que passou sem animar (Olho: quem está longe ou atrás da câmera anima menos vezes)


func _process(delta: float) -> void:
	_devendo += delta
	if cliente == null:
		return
	var ritmo := Olho.ritmo(cliente.global_position)
	if (Engine.get_process_frames() + cliente.numero) % ritmo != 0 or not _trocar_corpo():
		return
	delta = _devendo
	_devendo = 0.0
	Olho.boneco(_corpo, ritmo, delta)
	_relogio += delta
	_t += delta
	_pose.zerar()
	_expressoes(delta)
	if cliente.has_meta("pacote"):
		_maos_juntas(-34.0, 0.0, 0.13)  # leva o pacote com as duas mãos
	elif cliente.has_meta("selfie") and not is_instance_valid(_copo):
		_fazer_selfie()
	elif cliente.estado == "comendo" and cliente.sentado:
		if not _comendo:
			_comecar_a_comer()
		_comer()
	else:
		if _comendo:
			_comendo = false
			_soltar()
			_fila.clear()
			_nova("nada", 0.3)
		if cliente.estado in ["fila", "balcao", "esperando", "grupo"] and not cliente._andando:
			_esperar()
	_pose.alvo["tronco_x"] *= 0.68 if cliente.sentado else 1.0  # sentado dobra menos: o quadril não sai da cadeira
	_pose.avancar(delta)


## Pisca de vez em quando, fecha os olhos quando a comida é boa e perde o sorriso quando demora ou estranha.
func _expressoes(delta: float) -> void:
	_pisca -= delta
	if _pisca < -0.11:
		_pisca = _rng.randf_range(1.8, 5.2) if _rng.randf() > 0.15 else 0.18  # às vezes pisca duas
	var k := _t / maxf(_dur, 0.01)
	var fecha := _pisca < 0.0 or (_comendo and acao == "reagir" and _nota() >= 4.0 and k > 0.12 and k < 0.72)
	if fecha != _olhos_fechados:
		_olhos_fechados = fecha
		Cara.fechar_olhos(_corpo, fecha)
	var serio: bool = _nota() < 4.0 and _reagiu if _comendo else (cliente.estado in ["fila", "balcao", "esperando", "grupo"] and _calma() < 0.4)
	# olha a cara de verdade: o Cliente também mexe nela (zangar), e a zanga manda mais
	if _cabeca != null and str(_cabeca.get_meta("humor", "normal")) == ("normal" if serio else "serio"):
		Cara.ficar_serio(_corpo, serio)


func _nova(nome: String, dur: float) -> void:
	acao = nome
	_t = 0.0
	_dur = dur
	_marca = false


func _fim_da_acao() -> bool:
	return _t >= _dur


## 0 a 1 dentro da ação, macio nas pontas.
func _k() -> float:
	return smoothstep(0.0, 1.0, _t / maxf(_dur, 0.01))


func _soltar() -> void:
	if _pose != null:
		_pose.largar_tudo()
	_comida = null
	_copo = null
	if is_instance_valid(cliente.prato):
		cliente.prato.na_mao("", false)


# --- Braços ---------------------------------------------------------------------

## As duas mãos juntas: `sobe` em graus (0 = na altura do ombro), `x` pro lado, `abre` = distância do meio.
func _maos_juntas(sobe: float, x := 0.0, abre := 0.045, peso := 1.0) -> void:
	for l in ["d", "e"]:
		_uma(l, sobe, x, abre, peso)


func _uma(l: String, sobe: float, x := 0.0, abre := 0.045, peso := 1.0) -> void:
	var s := -1.0 if l == "d" else 1.0
	var lado := clampf(x + s * abre - s * PoseCliente.OMBRO.x, -0.19, 0.19)
	var r := sqrt(PoseCliente.BRACO * PoseCliente.BRACO - lado * lado)
	var a := deg_to_rad(maxf(sobe, _sobe_minimo(r)))
	_pose.alvo_braco[l] = Vector3(lado, r * sin(a), r * cos(a))
	_pose.alvo["peso_" + l] = peso


## Sentado, a mão descansa em cima do tampo: nunca passa por dentro da mesa.
func _sobe_minimo(braco := PoseCliente.BRACO) -> float:
	var mesa = cliente.assento.get("mesa") if cliente.sentado else null
	if mesa == null or not is_instance_valid(mesa):
		return -80.0
	var o := mesa as ObjetoLoja
	var tampo := _pose.get_skeleton().to_local(o.global_position + Vector3(0, float(cliente.assento.get("tampo", o.tamanho.y)), 0)).y
	return rad_to_deg(asin(clampf((tampo + ALTURA_MAO - _pose.ombro_y) / braco, -0.95, 0.6)))


## Ângulo e lado de um ponto do mundo, visto do ombro.
func _mira(p: Vector3) -> Vector2:
	var sk := _pose.get_skeleton()
	var d := sk.to_local(p) - Vector3(0, _pose.ombro_y, PoseCliente.OMBRO.z)
	return Vector2(clampf(rad_to_deg(atan2(d.y, maxf(d.z, 0.05))), -58.0, 10.0), clampf(d.x, -0.14, 0.14))


# --- Comer ----------------------------------------------------------------------

func _comecar_a_comer() -> void:
	_comendo = true
	_reagiu = false
	_golou = false
	var tipo := ""
	if is_instance_valid(cliente.prato):
		tipo = "pizza" if PizzaVisual.eh_lanche_pizza(cliente.prato.lanche) else ("chef" if PratosChef.eh_lanche(cliente.prato.lanche) else Pratos.prato(cliente.prato.lanche.get("ingredientes", [])))
	_uma_mao = tipo in UMA_MAO
	_nova("olhar_prato", 0.55 * _ritmo)
	_fila = [["pegar", 0.5]]
	_enfileirar_mordida(1.1)
	_fila.append(["reagir", 1.35])


func _enfileirar_mordida(mastigar: float) -> void:
	for a in ["levar", "morder", "baixar"]:
		_fila.append([a, float(MORDIDA[a]) * lerpf(1.0, _ritmo, 0.6)])
	_fila.append(["mastigar", mastigar * _ritmo])


func _nota() -> float:
	return float(cliente.avaliacao.get("nota", 4.0))


func _falta() -> float:
	return float(Dados.cfg("tempo_comer_segundos", 14.0)) - cliente._comendo_t


## O que fazer depois de mastigar: quase sempre outra mordida, às vezes uma pausa de gente.
func _sortear_comendo() -> void:
	var falta := _falta()
	if falta < 1.9:
		if acao != "fim":
			_fila = [["fim", 9.0]]
		return
	var tem_bebida: bool = is_instance_valid(cliente.prato) and str(cliente.prato.lanche.get("bebida", "")) != ""
	var fracao := cliente._comendo_t / maxf(cliente._comendo_t + falta, 0.1)
	if tem_bebida and falta > 3.6 and acao != "gole" and (not _golou and fracao > 0.38 or _rng.randf() < 0.14):
		_fila = [["gole", 1.9]]
		return
	var r := _rng.randf()
	if acao == "mastigar" and falta > 4.5 and r < 0.42:
		if r < 0.18:
			_olhar = _rng.randf_range(24.0, 42.0) * _lado
			_lado = -_lado
			_fila = [["olhar_volta", _rng.randf_range(0.9, 1.7)]]
		elif r < 0.32:
			_fila = [["limpar", 1.15]]
		else:
			_fila = [["descansar", _rng.randf_range(0.6, 1.2)]]
	if falta > 3.4:
		_enfileirar_mordida(_rng.randf_range(0.9, 1.9))
	elif _fila.is_empty():
		_fila = [["mastigar", 0.6]]


func _comer() -> void:
	if _fim_da_acao():
		if _fila.is_empty():
			_sortear_comendo()
		var p: Array = _fila.pop_front() if not _fila.is_empty() else ["mastigar", 0.6]
		_nova(p[0], p[1])
	var prato := cliente.prato
	var alvo_prato := _mira(prato.ponto_comida() if is_instance_valid(prato) else _corpo.global_position)
	var a := _pose.alvo
	var bate := sin(_relogio * TAU * 1.9 / _ritmo)  # o queixo
	# postura de quem come: um pouco inclinado pro prato
	a["tronco_x"] = 7.0 * _jeito
	a["cab_x"] = 9.0
	a["cab_y"] = -alvo_prato.y * 50.0
	match acao:
		"olhar_prato":
			a["tronco_x"] = 11.0
			a["cab_x"] = 20.0
			_maos_juntas(alvo_prato.x + 14.0, alvo_prato.y, 0.10)
		"pegar":
			a["tronco_x"] = 13.0
			a["cab_x"] = 18.0
			_segurar_comida(alvo_prato, 0.0)
			if _t > _dur * 0.55:
				_pegar_comida()
		"levar":
			_pegar_comida()
			var k := _k()
			a["tronco_x"] = lerpf(8.0, 12.0, k)
			a["cab_x"] = lerpf(12.0, 6.0, k)
			a["cab_y"] *= 1.0 - k
			a["boca"] = smoothstep(0.45, 1.0, k)
			_segurar_comida(Vector2(lerpf(-14.0, 33.0, k), alvo_prato.y * (1.0 - k)), k)
		"morder":
			# a cabeça vem ao encontro: abaixa e avança, a boca fecha e ele puxa de volta
			var k := _t / _dur
			var ataque := smoothstep(0.0, 0.35, k) * (1.0 - smoothstep(0.62, 1.0, k))
			a["tronco_x"] = 12.0 + 9.0 * ataque
			a["cab_x"] = 6.0 + 14.0 * ataque
			a["cab_y"] = 0.0
			a["boca"] = 1.0 if k < 0.32 else 0.0
			_segurar_comida(Vector2(35.0 - 6.0 * smoothstep(0.6, 1.0, k), 0.0), 1.0)
			if k >= 0.38 and not _marca:
				_marca = true
				_pose.lado_bochecha = 1.0 if _rng.randf() < 0.5 else -1.0
				_morder_comida()
				mordeu.emit()
			a["bochecha"] = 1.0 if _marca else 0.0
		"baixar":
			var k := _k()
			a["cab_x"] = lerpf(10.0, 4.0, k)
			_segurar_comida(Vector2(lerpf(29.0, -16.0, k), alvo_prato.y * k), 1.0 - k)
			_mastigar(bate, 1.0)
		"mastigar":
			a["cab_x"] = 4.0 + 3.0 * sin(_relogio * 0.9)
			a["cab_y"] *= 0.4
			a["cab_z"] = 2.5 * bate * _pose.lado_bochecha
			_segurar_comida(Vector2(-18.0 + 2.0 * sin(_relogio * 1.3), alvo_prato.y), 0.0)
			_mastigar(bate, 1.0 - 0.8 * smoothstep(0.65, 1.0, _t / _dur))
		"reagir":
			_reagir(alvo_prato, bate)
		"olhar_volta":
			var k := sin(minf(_t / _dur, 1.0) * PI)
			a["cab_y"] = _olhar * smoothstep(0.0, 0.5, k)
			a["tronco_y"] = _olhar * 0.18 * k
			a["cab_x"] = -2.0
			a["tronco_x"] = 3.0
			_segurar_comida(Vector2(-22.0, alvo_prato.y), 0.0)
			_mastigar(bate, 0.5)
		"descansar":
			a["tronco_x"] = 1.0
			a["cab_x"] = 3.0 + 4.0 * sin(_t * 2.0)
			_segurar_comida(Vector2(-30.0, alvo_prato.y), 0.0)
		"limpar":
			_devolver_comida()
			# as costas da mão passam na boca, de um lado pro outro
			var k := sin(minf(_t / _dur, 1.0) * PI)
			a["cab_x"] = 6.0
			a["cab_z"] = 5.0 * sin(_t * 9.0) * k
			a["cab_y"] = 6.0 * sin(_t * 9.0) * k
			_uma("d", lerpf(-26.0, 36.0, smoothstep(0.0, 0.55, k)), 0.03 * sin(_t * 9.0), 0.0)
			_uma("e", -34.0, 0.02, 0.06)
		"gole":
			_dar_gole()
		"fim":
			_acabou()


## As mãos com a comida: `mira` = (graus, lado); `boca` de 0 a 1 = quanto está na boca.
func _segurar_comida(mira: Vector2, boca: float) -> void:
	if _uma_mao:
		_uma("d", mira.x + 3.0 * boca, mira.y * (1.0 - boca), lerpf(0.05, 0.012, boca))
		_uma("e", -34.0, 0.03, 0.05)
	else:
		_maos_juntas(mira.x - 9.0 * boca, mira.y, 0.058)


func _pegar_comida() -> void:
	if is_instance_valid(_comida) or not is_instance_valid(cliente.prato):
		return
	_comida = cliente.prato.copia_da_comida()
	if _comida == null:
		return
	var sk := _pose.get_skeleton()
	_comida.scale *= 1.0 / sk.global_transform.basis.get_scale().x
	_pose.segurar(_comida, "d" if _uma_mao else "2", cliente.prato.ponto_comida() - Vector3.UP * 0.05, -0.012 if _uma_mao else 0.004, 0.052 if _uma_mao else 0.022, 14.0 if _uma_mao else -8.0)
	cliente.prato.na_mao("comida", true)


func _devolver_comida() -> void:
	if not is_instance_valid(_comida):
		return
	var prato := cliente.prato
	if is_instance_valid(prato):
		_pose.devolver(_comida, prato.ponto_comida() - Vector3.UP * 0.05, _reaparecer.bind(prato, "comida"))
	else:
		_pose.largar(_comida)
	_comida = null


func _reaparecer(prato: Node, o_que: String) -> void:
	if is_instance_valid(prato) and not (o_que == "comida" and is_instance_valid(_comida)):
		(prato as PratoNaMesa).na_mao(o_que, false)


## Cada mordida leva um pedaço.
func _morder_comida() -> void:
	if not is_instance_valid(_comida) or not _pose._na_mao.has(_comida):
		return
	var h: Dictionary = _pose._na_mao[_comida]
	h["base"] = (h["base"] as Basis) * Basis.from_scale(Vector3.ONE * 0.86)
	if is_instance_valid(cliente.prato):
		cliente.prato.mordido()


func _mastigar(bate: float, forca: float) -> void:
	_pose.alvo["mastiga"] = (0.5 + 0.5 * bate) * forca
	_pose.alvo["bochecha"] = (0.72 + 0.28 * bate) * forca


## Logo depois da primeira mordida, conforme a nota do lanche: aprova, estranha ou reprova.
func _reagir(alvo_prato: Vector2, bate: float) -> void:
	_reagiu = true
	var a := _pose.alvo
	var k := minf(_t / _dur, 1.0)
	var onda := sin(k * PI)
	var nota := _nota()
	if nota >= 4.0:
		# "hmmm!": sobe o corpo, balança a cabeça que sim e levanta a mão
		a["tronco_x"] = 7.0 - 11.0 * onda
		a["cab_x"] = -5.0 + 13.0 * absf(sin(_t * 7.5)) * onda
		a["cab_z"] = 7.0 * _lado * onda
		_segurar_comida(Vector2(-20.0, alvo_prato.y), 0.0)
		if not _uma_mao:
			_devolver_comida()
		_uma("d" if _lado > 0.0 and not _uma_mao else "e", lerpf(-22.0, 34.0, smoothstep(0.0, 0.5, onda)), 0.0, 0.17)
		_mastigar(bate, 0.8)
	elif nota >= 2.5:
		# "ué...": para de mastigar, tomba a cabeça e olha o lanche de perto
		a["tronco_x"] = 6.0
		a["cab_x"] = 17.0 * onda
		a["cab_z"] = 15.0 * _lado * smoothstep(0.1, 0.6, onda)
		_segurar_comida(Vector2(lerpf(-16.0, 2.0, onda), 0.0), 0.0)
		_mastigar(bate, 1.0 if k < 0.2 or k > 0.75 else 0.0)
	else:
		# "eca": recua, faz que não e afasta o lanche
		a["tronco_x"] = 7.0 - 16.0 * onda
		a["cab_x"] = -4.0
		a["cab_y"] = 24.0 * sin(_t * 11.0) * onda
		_segurar_comida(Vector2(-30.0, alvo_prato.y), 0.0)
		a["bochecha"] = 0.6 * (1.0 - k)
		if not _zangado:
			_zangado = true
			Cara.zangar(_corpo, true)
	if k >= 0.97 and _zangado and cliente.pagamento.get("paga", false):
		_zangado = false
		Cara.zangar(_corpo, Cara.esta_zangado(cliente._corpo))


func _dar_gole() -> void:
	_devolver_comida()
	var a := _pose.alvo
	var prato := cliente.prato
	if not is_instance_valid(prato):
		return
	var onde := _mira(prato.ponto_bebida())
	var mao := "e" if onde.y >= 0.0 else "d"  # a mão do lado do copo
	var outra := "d" if mao == "e" else "e"
	var k := _t / _dur
	var sobe := smoothstep(0.24, 0.44, k) * (1.0 - smoothstep(0.74, 0.94, k))
	if k > 0.20 and k < 0.80 and not is_instance_valid(_copo):
		_copo = prato.copia_da_bebida()
		if _copo != null:
			_copo.scale *= 1.0 / _pose.get_skeleton().global_transform.basis.get_scale().x
			_pose.segurar(_copo, mao, prato.ponto_bebida() - Vector3.UP * 0.08, 0.006, 0.0)
			prato.na_mao("bebida", true)
	elif k >= 0.88 and is_instance_valid(_copo):
		_pose.devolver(_copo, prato.ponto_bebida() - Vector3.UP * 0.08, _reaparecer.bind(prato, "bebida"))
		_copo = null
	if is_instance_valid(_copo) and _pose._na_mao.has(_copo):
		_pose._na_mao[_copo]["gira"] = -26.0 * smoothstep(0.6, 1.0, sobe)
	_uma(mao, lerpf(onde.x + 6.0, 24.0, sobe), onde.y * (1.0 - sobe), lerpf(0.05, 0.006, sobe))
	_uma(outra, -34.0, 0.0, 0.06)
	a["tronco_x"] = lerpf(10.0, 4.0, sobe)
	a["cab_x"] = lerpf(8.0, -5.0, sobe)
	a["cab_y"] = -onde.y * 60.0 * (1.0 - sobe)
	a["boca"] = 0.45 * smoothstep(0.75, 1.0, sobe)
	if k >= 0.46 and not _marca:
		_marca = true
		_golou = true
		bebeu.emit()
	if _marca and sobe > 0.6:
		a["mastiga"] = 0.35 * (0.5 + 0.5 * sin(_t * 16.0))  # engolindo


## Últimos segundos: satisfeito encosta e passa a mão na barriga; insatisfeito empurra o prato e suspira.
func _acabou() -> void:
	_devolver_comida()
	var a := _pose.alvo
	if _nota() >= 3.5:
		a["tronco_x"] = -8.0
		a["cab_x"] = -4.0 + 7.0 * absf(sin(_t * 4.0))
		a["cab_z"] = 5.0 * _lado
		_uma("d", -48.0, 0.02 * sin(_t * 7.0), 0.03)
		_uma("e", -52.0, 0.02 * sin(_t * 7.0), 0.05)
	else:
		a["tronco_x"] = 3.0 + 4.0 * sin(_t * 2.5)
		a["cab_x"] = 13.0
		a["cab_y"] = 14.0 * sin(_t * 6.0) * exp(-_t * 1.2)
		_maos_juntas(-20.0 + 10.0 * minf(_t * 2.0, 1.0), 0.0, 0.08)


## Braço esticado com o celular (Selfie), cabeça tombada pra caber na foto. A comida volta pro prato e depois ele continua.
func _fazer_selfie() -> void:
	if acao != "selfie":
		_devolver_comida()
		_fila.clear()
		_nova("selfie", 0.0)
	_dur = _t  # acabou a foto, acabou o gesto
	_uma("d", 34.0, -0.03, 0.06)
	_pose.alvo["cab_z"] = 9.0
	_pose.alvo["cab_x"] = -7.0
	_pose.alvo["tronco_x"] = -5.0


## Onde está a mão direita agora (Vector3.INF = corpo sem esqueleto).
func mao_direita() -> Vector3:
	return _pose.get_skeleton().to_global(_pose.maos["d"]) if _pose != null and _pose.get_skeleton() != null else Vector3.INF


# --- Esperar ----------------------------------------------------------------------

## Fração da paciência que sobra (1 = acabou de chegar, 0 ou menos = já passou da hora).
func _calma() -> float:
	return clampf(cliente.paciencia / maxf(cliente.paciencia_max, 0.01), 0.0, 1.0)


func _sortear_espera() -> void:
	var calma := _calma()
	var opcoes := {"respirar": 3.0, "olhar_volta": 2.4, "trocar_peso": 2.2, "cardapio": 1.2}
	if calma < 0.6:
		opcoes = {"respirar": 1.2, "olhar_volta": 2.2, "trocar_peso": 2.4, "relogio": 1.6, "tamborilar": 1.4 if cliente.sentado else 0.0}
	if calma < 0.3:
		opcoes = {"olhar_volta": 1.0, "bater_pe": 3.4, "relogio": 1.8, "bufar": 1.6, "cruzar": 1.8, "tamborilar": 2.4 if cliente.sentado else 0.0}
	opcoes.erase(acao)  # nunca o mesmo gesto duas vezes seguidas
	var total := 0.0
	for o in opcoes:
		total += opcoes[o]
	var r := _rng.randf() * total
	for o in opcoes:
		r -= opcoes[o]
		if r <= 0.0:
			_nova(o, {"respirar": _rng.randf_range(1.2, 3.0), "olhar_volta": _rng.randf_range(1.6, 2.8), "trocar_peso": _rng.randf_range(2.4, 4.5),
				"cardapio": _rng.randf_range(1.5, 2.6), "relogio": 1.8, "tamborilar": _rng.randf_range(1.6, 2.6), "bater_pe": _rng.randf_range(2.2, 3.8),
				"bufar": 1.5, "cruzar": _rng.randf_range(2.6, 4.2)}[o])
			_olhar = _rng.randf_range(22.0, 46.0) * _lado
			_lado = -_lado
			return


func _esperar() -> void:
	if _fim_da_acao():
		_sortear_espera()
	var a := _pose.alvo
	var k := clampf(_t / maxf(_dur, 0.01), 0.0, 1.0)
	var onda := smoothstep(0.0, 0.25, k) * (1.0 - smoothstep(0.75, 1.0, k))
	a["tronco_x"] = 0.9 * sin(_relogio * 1.9)  # respira
	a["cab_x"] = 1.2 * sin(_relogio * 1.9 + 0.7)
	var mesa := _sobe_minimo() if cliente.sentado else -40.0  # ângulo do braço com a mão pousada
	if cliente.sentado:
		_maos_juntas(mesa, 0.0, 0.075)  # mãos na mesa
		a["cab_x"] += 2.0
	match acao:
		"olhar_volta":
			# olha pra um lado e depois confere o outro
			var y := _olhar if k < 0.55 else -_olhar * 0.6
			a["cab_y"] = y * _jeito * (1.0 if k < 0.9 else 0.0)
			a["tronco_y"] = a["cab_y"] * 0.22
			a["cab_x"] -= 3.0
		"trocar_peso":
			a["desloca"] = 0.014 * signf(_olhar) * onda
			a["tronco_z"] = -4.5 * signf(_olhar) * onda
			a["cab_z"] = 5.5 * signf(_olhar) * onda
		"cardapio":
			a["cab_x"] = -13.0 * onda
			a["cab_y"] = 12.0 * sin(k * TAU) * onda
		"relogio":
			# ergue o pulso esquerdo e abaixa o rosto pra ver a hora
			if cliente.sentado:
				_uma("d", mesa, -0.03 * onda, 0.075 + 0.03 * onda)  # a outra abre espaço
			_uma("e", lerpf(mesa, maxf(1.0, mesa + 13.0), onda), -0.03 * onda, 0.0, maxf(onda, 1.0 if cliente.sentado else 0.0))
			a["cab_x"] = 17.0 * onda
			a["cab_y"] = -5.0 * onda
			a["tronco_x"] += 3.0 * onda
		"tamborilar":
			_uma("d", mesa + 7.0 * maxf(0.0, sin(_t * 17.0)) * onda, 0.0, 0.085)
			a["cab_z"] = 7.0 * signf(_olhar) * onda
		"bater_pe":
			a["pe"] = 17.0 * maxf(0.0, sin(_t * TAU * 2.3)) * onda
			a["tronco_z"] = 2.5 * signf(_olhar) * onda
			a["cab_y"] = _olhar * 0.5 * onda
			a["cab_x"] += 1.6 * sin(_t * TAU * 2.3) * onda
			if not cliente.sentado:
				_cruzar(onda)
		"cruzar":
			if not cliente.sentado:
				_cruzar(onda)
			a["cab_y"] = 13.0 * sin(_t * 4.2) * onda * (1.0 - k)
			a["tronco_x"] -= 3.0 * onda
		"bufar":
			# enche o peito e solta
			var sopro := smoothstep(0.0, 0.4, k) * (1.0 - smoothstep(0.45, 0.6, k))
			a["tronco_x"] = -7.0 * sopro + 8.0 * smoothstep(0.5, 0.7, k) * (1.0 - smoothstep(0.85, 1.0, k))
			a["cab_x"] = -10.0 * sopro + 12.0 * smoothstep(0.5, 0.7, k) * (1.0 - smoothstep(0.85, 1.0, k))
			a["bochecha"] = 0.8 * sopro
	# passou da hora: o corpo sentado também fica de cara feia
	if cliente.sentado:
		var bravo := Cara.esta_zangado(cliente._corpo)
		if bravo != _zangado:
			_zangado = bravo
			Cara.zangar(_corpo, bravo)


func _cruzar(peso: float) -> void:
	_uma("d", -10.0, 0.0, -0.045, peso)
	_uma("e", -20.0, 0.0, -0.035, peso)
