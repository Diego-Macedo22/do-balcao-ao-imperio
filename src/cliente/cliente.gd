class_name Cliente
extends StaticBody3D
## Cliente com IA por estados: entrando -> fila -> balcao -> esperando -> (comendo) -> saindo.
## Com mesa livre, espera o pedido sentado, come na mesa e deixa a louça suja e o dinheiro lá.
## A loja decide para onde cada um vai (filas); o cliente só anda, perde paciência e reage.

const CORES := ["#D64541", "#4C956C", "#2E7CD6", "#FF7A29", "#6C4BD8", "#146B7A", "#FFC93C", "#7B5EA7"]

var loja: Node = null
var numero := 0
var tipo := "normal"
var dados_tipo: Dictionary = {}
var pedido: Pedido
var estado := "entrando"
var paciencia := 60.0  # segundos que ainda faltam com nota de espera cheia; negativo = perdendo pontos
var paciencia_max := 60.0
var queda := 60.0  # segundos, depois da paciência, até a nota de espera chegar a zero
var avaliacao: Dictionary = {}
var levou_jogador := false  # foi o jogador que entregou na mão dele
var pagamento: Dictionary = {}
var reservado := false  # funcionário já pegou este cliente
var guiche := -1  # em qual ponto do balcão faz o pedido (Loja.guiches); -1 = ainda atrás, na fila

var _rota: Array[Vector3] = []
var aproximacao: Array[Vector3] = []  # a calçada até a frente da loja (FreguesesDaRua); a paciência só corre depois dela
var _balao: Label3D
var _anel: AnelCoracoes  # paciência em corações
var coracoes := 5
var fixo: Dictionary = {}  # cliente fixo da Marin (ClientesFixos); vazio = cliente comum
var turma: Turma = null  # veio em grupo
var pressa := 1.0  # anda mais rápido (turma seguindo você)
var critico := false  # o crítico gastronômico do dia (DiaEspecial): avalia rigoroso e mexe na reputação
var _voz_tocada := false
var _voz := "medio"  # resmungo da Marin: grave, medio ou agudo (sorteado pelo modelo)
var _tom := 1.0
var _passou_porta := false
var _bebeu := false
var _fala_temporaria := ""
var _tempo_fala := 0.0
var _passo := 0.0
var _corpo: Node3D
var _modelo_id := ""
var _visual: Dictionary = {}  # chapéu e óculos de quem veio em grupo (RoupaGrupo)
var _corpo_sentado: Node3D = null  # modelo sentado da Marin (pose de mesa, animação "comendo")
var _animador: AnimadorCliente  # gestos: comer, reagir, esperar
var _animado := false  # o modelo tem esqueleto/animações (senão balança o placeholder)
var _andando := false
var _tempo_travado := 0.0
var _embalo := 0.5
var velocidade_atual := Vector3.ZERO  # pros outros clientes saberem pra onde este está indo

## Mesa: {obj (cadeira/booth), k, mesa, pos (lugar global), altura} reservado pela loja ({} = em pé).
var assento: Dictionary = {}
var sentado := false
var _indo_sentar := false  # o caminho dele termina na cadeira reservada
var _sem_avancar := 0.0  # segundos andando sem sair do lugar
var _de_onde := Vector3.INF
var crianca := false
var _abaixo := 0.0  # quanto o cliente é mais baixo que um adulto (balão e cartões descem junto)
var prato: PratoNaMesa = null
var _comendo_t := 0.0
var _altura_corpo := 0.0  # sentado com animação: o corpo sobe até o banco
const DE_PE_ATRAS := 0.42  # sem animação de sentar: fica em pé atrás da cadeira

const RAIO_PESSOAL := 0.38  # metade da distância mínima entre dois clientes
const SEM_AVANCAR := 4.0
const GIRO := 7.0  # quão rápido vira (maior = mais rápido); suave, sem estalo


func preparar(p_loja: Node, p_numero: int, p_tipo: String, p_pedido: Pedido, rng: RandomNumberGenerator) -> void:
	loja = p_loja
	numero = p_numero
	tipo = p_tipo
	dados_tipo = Dados.clientes["tipos"][tipo]
	pedido = p_pedido
	pedido.numero = numero
	paciencia_max = float(dados_tipo.get("paciencia", 60))
	paciencia = paciencia_max
	coracoes = int(dados_tipo.get("coracoes", 5))
	if not fixo.is_empty():
		# fixo: os corações dele (3 = impaciente). Cada coração vale o mesmo tempo de um cliente comum.
		coracoes = int(fixo.get("coracoes", 5))
		paciencia_max *= float(coracoes) / 5.0
		paciencia = paciencia_max
	queda = float(dados_tipo.get("queda", paciencia_max))
	collision_layer = 1 | 2  # 1: o jogador esbarra (não atravessa); 2: dá pra mirar e interagir
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	var cor := Color(str(CORES[rng.randi() % CORES.size()]))
	_modelo_id = Negocio.atual().modelo_do_fregues(_sortear_modelo(rng), fixo)
	_voz = ["grave", "medio", "agudo"][absi(hash(_modelo_id)) % 3]
	_tom = rng.randf_range(0.92, 1.1)
	_corpo = Visuais.modelo("personagem", _modelo_id, "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": cor})
	if fixo.has("familia"):
		Escola.tingir(_corpo, fixo["familia"])
	_visual = (turma as GrupoMesa).visual(turma.membros.size()) if turma is GrupoMesa else Fantasia.sortear(rng)
	RoupaGrupo.vestir(_corpo, _visual)
	_animado = Visuais.animar(_corpo, "parado")
	add_child(_corpo)
	_animador = AnimadorCliente.new()
	_animador.preparar(self)
	_animador.mordeu.connect(_som_mordida)
	_animador.bebeu.connect(_ao_beber)
	add_child(_animador)
	var cabeca := Visuais.placeholder(Vector3(0.36, 0.3, 0.3), {"cor": Color("#E8B796")})
	cabeca.position.y = 1.45
	if _corpo.name == "Placeholder":
		add_child(cabeca)
	else:
		cabeca.free()
	# Criança (os modelos baixinhos da Marin): balão e corações descem junto com a cabeça, e a voz fica fininha.
	var abaixo := _quanto_mais_baixo(_corpo) * 0.9
	_abaixo = abaixo
	crianca = abaixo > 0.4
	if crianca:
		_voz = "agudo"
		_tom += 0.12
	_balao = _criar_label(2.22 - abaixo, 34)
	_balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM  # fala comprida cresce pra cima, longe dos corações
	_anel = AnelCoracoes.new()
	_anel.position.y = 1.9 - abaixo
	add_child(_anel)
	Perspectiva.marcar(_corpo, Perspectiva.GENTE)


## Quanto o modelo é mais baixo que um adulto (0 pra adulto). Medido uma vez por modelo.
static var _alturas := {}
const ALTURA_ADULTO := 2.06


func _quanto_mais_baixo(corpo: Node3D) -> float:
	if corpo.name == "Placeholder":
		return 0.0
	if not _alturas.has(_modelo_id):
		_alturas[_modelo_id] = Vitrine.caixa_de(corpo).end.y
	return maxf(ALTURA_ADULTO - float(_alturas[_modelo_id]), 0.0) * corpo.scale.y


func _criar_label(altura: float, tamanho_fonte: int) -> Label3D:
	var l := Label3D.new()
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.004
	l.font_size = Tema.tamanho(tamanho_fonte)
	l.outline_size = 12
	l.width = 520
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position.y = altura
	l.no_depth_test = false
	add_child(l)
	return l


# --- Movimento ----------------------------------------------------------------

func ir_para(destino: Vector3) -> void:
	if not _rota.is_empty() and _rota[-1].is_equal_approx(destino):
		return  # já está indo pra lá
	_indo_sentar = false
	_rota.clear()
	_rota.append_array(aproximacao)
	_rota.append_array(loja.caminho(global_position if aproximacao.is_empty() else aproximacao[-1], destino))


## Vem vindo pela rua: por enquanto só anda até a frente da loja.
func seguir_aproximacao() -> void:
	_rota.assign(aproximacao)


## A loja já se despediu dele: vai andando até a esquina e some.
func ir_embora(pontos: Array[Vector3]) -> void:
	estado = "embora"
	collision_layer = 0
	_rota.assign(pontos)


## Os móveis mudaram: refaz o caminho até o mesmo destino.
func recalcular_rota() -> void:
	if _rota.is_empty():
		return
	if estado == "embora" or not aproximacao.is_empty():
		return  # ainda está na rua: nada mudou no caminho dele
	var destino: Vector3 = _rota[-1]
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, destino))


func chegou() -> bool:
	return _rota.is_empty()


## O jogador entrou e ele já estava aqui dentro: aparece no lugar pra onde ia, e já esperou um pouco.
func ja_estava(rng: RandomNumberGenerator) -> void:
	_passou_porta = true
	aproximacao.clear()
	if not assento.is_empty() and estado == "esperando" and not sentado:
		global_position = _no_chao(assento["pos"])
		_sentar()
	elif not _rota.is_empty():
		global_position = _rota[-1]
		_rota.clear()
	paciencia = paciencia_max * rng.randf_range(0.65, 0.95)


var _devendo := 0.0


func _process(delta: float) -> void:
	_andar(delta)
	_devendo += delta
	if (Engine.get_process_frames() + numero) % 3 == 0:  # paciência e balão: vinte vezes por segundo sobra
		_atualizar_paciencia(_devendo)
		_atualizar_textos(_devendo)
		_devendo = 0.0
	if not _passou_porta and loja != null and global_position.distance_to(loja.porta_entrada) < 0.9:
		_passou_porta = true
		Visuais.tocar_em("sino_entrada", loja.porta_entrada + Vector3.UP * 2.2, -1.0)
	if estado == "saindo" and _passou_porta and not has_meta("saiu") and loja != null \
			and global_position.distance_to(loja.porta_entrada) < 0.9:
		set_meta("saiu", true)
		Visuais.tocar_em("cliente_saindo", loja.porta_entrada + Vector3.UP * 2.0, -4.0)
	if estado == "comendo" and sentado:
		_comendo_t += delta
		if _bebeu and _comendo_t > float(Dados.cfg("tempo_comer_segundos", 14.0)) - 0.6 and not has_meta("canudo"):
			set_meta("canudo", true)
			Visuais.tocar_em("canudo_final", global_position + Vector3.UP, -4.0, _tom)  # o restinho do copo
		var tempo := float(Dados.cfg("tempo_comer_segundos", 14.0))
		if is_instance_valid(prato):
			prato.comer(_comendo_t / tempo)
		if _comendo_t >= tempo:
			loja.terminou_de_comer(self)


# --- Mesa -----------------------------------------------------------------------

## Vai pro lugar reservado. O lugar fica dentro da cadeira (bloqueada na grade): anda até perto e senta.
func ir_sentar() -> void:
	if assento.is_empty() or sentado:
		return
	var alvo: Vector3 = assento["pos"]
	if loja.nav != null:
		# o lugar é dentro da cadeira: chega no chão livre mais perto dela. Em outro andar, quem liga é a escada
		alvo = loja.nav_de(alvo).ponto_alcancavel_perto(global_position, alvo) if loja.andar_de(alvo.y) == loja.andar_de(global_position.y) else loja.ponto_livre_perto(alvo)
		alvo.y = loja.chao_em(assento["pos"])
	_indo_sentar = true
	if not _rota.is_empty() and _rota[-1].is_equal_approx(_no_chao(alvo)):
		return
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, alvo))
	if _rota.is_empty():
		_rota.append(_no_chao(alvo))


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, loja.chao_em(p), p.z)


func _perto_do_lugar() -> bool:
	if assento.is_empty() or sentado:
		return false
	var p: Vector3 = assento["pos"]
	if absf(p.y - global_position.y) > 0.6:
		return false  # ainda não chegou no andar
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d < 0.6 or (_rota.is_empty() and _indo_sentar)  # andou até onde dava: a cadeira espremida puxa ele de qualquer jeito


func _olhar_mesa() -> float:
	var m = assento.get("mesa")
	if m == null or not is_instance_valid(m):
		return rotation.y
	var d: Vector3 = (m as Node3D).global_position - global_position
	return atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.01 else rotation.y


func _sentar() -> void:
	sentado = true
	_indo_sentar = false
	Visuais.tocar_em("cadeira_arrastando", global_position, -4.0)
	_rota.clear()
	_andando = false
	var p := _no_chao(assento["pos"])
	rotation.y = _olhar_mesa()
	if _mostrar_sentado(true):
		_altura_corpo = 0.0
	elif Visuais.animar(_corpo, "sentado"):
		_altura_corpo = float(assento.get("altura", 0.45)) - float(Dados.cfg("quadril_sentado", 0.32))
	else:
		# modelo sem animação de sentar: come em pé, atrás da cadeira
		var fora: Vector3 = Vector3(sin(rotation.y), 0, cos(rotation.y))
		p += fora * DE_PE_ATRAS
		_altura_corpo = 0.0
		Visuais.animar(_corpo, "parado")
	create_tween().tween_property(self, "global_position", p, 0.3)


## Troca o corpo pelo modelo sentado da Marin, apoiado em cima do assento. false = esse cliente não tem.
func _mostrar_sentado(sim: bool) -> bool:
	if not sim:
		if _corpo_sentado != null:
			_corpo_sentado.visible = false
		_corpo.visible = true
		return false
	if _corpo_sentado == null:
		if _modelo_id == "" or not ResourceLoader.exists(Visuais.caminho("personagem_sentado", _modelo_id)):
			return false
		_corpo_sentado = Visuais.modelo("personagem_sentado", _modelo_id, "", Vector3(0.6, 1.0, 0.6))
		_corpo_sentado.name = "Sentado"
		if fixo.has("familia"):
			Escola.tingir(_corpo_sentado, fixo["familia"])
		RoupaGrupo.vestir(_corpo_sentado, _visual)
		add_child(_corpo_sentado)
		Perspectiva.marcar(_corpo_sentado, Perspectiva.GENTE)
	_corpo_sentado.position = posicao_sentado(_corpo_sentado, _modelo_id, float(assento.get("altura", 0.45)),
		float(assento.get("fundo", 0.2)))
	Perspectiva.ancorar(_corpo_sentado, Vector3(0, float(assento.get("altura", 0.45)), 0))
	_corpo_sentado.visible = true
	_corpo.visible = false
	_anim_sentado(estado == "comendo")
	return true


## Onde o modelo sentado fica (no espaço do cliente) pra apoiar o bumbum em cima do assento
## e as costas encostarem no encosto, sem atravessar. `fundo`: do lugar até o encosto.
static func posicao_sentado(m: Node3D, chave: String, altura_assento: float, fundo: float) -> Vector3:
	var med := PoseSentado.medir(m, chave)
	var folga := float(Dados.cfg("folga_encosto", 0.05))  # espessura do encosto
	var pra_frente := clampf(float(med["costas"]) - (fundo - folga), 0.0, 0.25)
	return Vector3(0, altura_assento - float(med["base"]) + 0.01, -pra_frente)


## A "comendo" da Marin fica no quadro 0 (é a pose de quem está sentado); quem mexe o corpo é o AnimadorCliente.
func _anim_sentado(comendo: bool) -> void:
	if _corpo_sentado == null:
		return
	Visuais.animar(_corpo_sentado, "comendo")
	var aps := _corpo_sentado.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return
	var ap := aps[0] as AnimationPlayer
	if comendo:
		ap.play()
		ap.seek(0.0, true)
		ap.speed_scale = 0.0
	else:
		ap.seek(0.0, true)
		ap.pause()


func _levantar() -> void:
	sentado = false
	Visuais.tocar_em("cadeira_arrastando", global_position, -5.0, 1.1)
	_mostrar_sentado(false)
	_altura_corpo = 0.0
	_corpo.position.y = 0.0


## O pedido chegou na mesa: o prato vai pro tampo, na frente dele. false = não coube (vai embora).
func comecar_a_comer(lanche: Dictionary) -> bool:
	prato = loja.servir_na_mesa(self, lanche)
	if prato == null:
		return false
	estado = "comendo"
	_comendo_t = 0.0
	Visuais.tocar_em("pedido_entregue", global_position + Vector3.UP * 0.8, -1.0)
	_anim_sentado(true)
	reservado = false
	return true


func _andar(delta: float) -> void:
	var antes := global_position
	if _perto_do_lugar() and estado in ["esperando", "comendo", "grupo"]:
		_sentar()
		return
	if _rota.is_empty():
		_sem_avancar = 0.0
		_embalo = 0.5
		# menor nas vistas de cima, o quadril desceria pra dentro do assento
		_corpo.position.y = _altura_corpo + (float(Dados.cfg("quadril_sentado", 0.32)) * (1.0 - Perspectiva.GENTE) * Perspectiva.k if sentado else 0.0)
		if sentado:
			velocidade_atual = Vector3.ZERO
			return  # sentado: não vira pro balcão nem é empurrado
		if _andando:
			_andando = false
			Visuais.animar(_corpo, "parado")
		# parado na fila/balcão: vira de frente pro balcão, devagar
		rotation.y = lerp_angle(rotation.y, _angulo_parado(), minf(1.0, delta * GIRO * 0.6))
		_mover_com_cuidado(_separacao() * delta * 2.0)
		velocidade_atual = (global_position - antes) / maxf(delta, 0.0001)
		return
	# ninguém sai do lugar já na velocidade cheia. (Frear na chegada empurrava quem estava do lado da cadeira.)
	_embalo = minf(1.0, _embalo + delta * 4.0)
	var passo := float(dados_tipo.get("velocidade", 1.6)) * pressa * delta
	passo *= _embalo
	var elevador: Elevador = loja.elevador_da_rota(self, _rota)
	if elevador != null:  # chama, espera, entra e sai; a cabine é que leva
		var andou := elevador.conduzir(self, _rota, passo)
		velocidade_atual = (global_position - antes) / maxf(delta, 0.0001) if andou else Vector3.ZERO
		_tempo_travado = 0.0
		_sem_avancar = 0.0
		if andou != _andando:
			_andando = andou
			Visuais.animar(_corpo, "andando" if andou else "parado")
		return
	var alvo: Vector3 = _rota[0]
	var d := alvo - global_position
	d.y = 0.0
	var na_escada := absf(alvo.y - global_position.y) > 0.01  # a altura vem do caminho: só muda na rampa
	if d.length() <= passo:
		global_position = alvo
		_rota.pop_front()
		if not aproximacao.is_empty():
			aproximacao.pop_front()
			if aproximacao.is_empty():
				loja.chegou_da_rua(self)
		if _rota.is_empty() and estado == "saindo":
			loja.cliente_saiu(self)
			if loja.vida == null or not loja.vida.fregueses.saiu(self):
				queue_free()
		elif _rota.is_empty() and estado == "embora":
			queue_free()
		return
	var dir := d.normalized()
	if _preso(delta):
		global_position += dir * passo + Vector3.UP * (alvo.y - global_position.y) / d.length() * passo
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * GIRO))
		velocidade_atual = (global_position - antes) / maxf(delta, 0.0001)
		return
	var fator := _fator_fila(dir)
	# dois no mesmo ponto de passagem travam um no outro: quem já enxerga o ponto seguinte vai direto pra ele
	if fator < 0.5 and _rota.size() > 1 and not na_escada and d.length() < 0.8 and absf(_rota[1].y - alvo.y) < 0.01 \
			and loja.nav_de(global_position).visivel(global_position, _rota[1]):
		_rota.pop_front()
		return
	# esperou demais atrás de alguém parado (que não é fila de verdade)? contorna pelo lado
	_tempo_travado = _tempo_travado + delta if fator < 0.3 else 0.0
	if _tempo_travado > 1.2 and not na_escada:
		fator = 0.6
		dir = (dir + dir.cross(Vector3.UP) * 0.8).normalized()
	passo *= fator
	if na_escada:  # o vão é bloqueado na grade: segue reto pela rampa, sem empurra-empurra
		global_position += (dir + Vector3.UP * (alvo.y - global_position.y) / d.length()) * passo
	else:
		_mover_com_cuidado(dir * passo + _separacao() * delta * 3.0 + _dar_passagem(dir) * delta)
	velocidade_atual = (global_position - antes) / maxf(delta, 0.0001)
	# vira pra onde anda, suavemente
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * GIRO))
	if not _andando:
		_andando = true
		Visuais.animar(_corpo, "correndo" if tipo == "apressado" and estado == "saindo" else "andando")
	if not _animado:
		_passo += delta * 10.0
		_corpo.position.y = absf(sin(_passo)) * 0.05


## Anda, anda e não sai do lugar (móvel fechou a passagem, um trancou o outro num canto)? Depois de um tempo se espreme e
## passa: freguês preso não deixa a loja fechar.
func _preso(delta: float) -> bool:
	if global_position.distance_to(_de_onde) > 0.35:
		if _sem_avancar >= SEM_AVANCAR and global_position.distance_to(_de_onde) < 1.2:
			return true  # já está se espremendo: vai até o outro lado
		_de_onde = global_position
		_sem_avancar = 0.0
	var antes := _sem_avancar
	_sem_avancar += delta
	if antes < 1.0 and _sem_avancar >= 1.0 and _tempo_travado <= 0.0:
		recalcular_rota()  # empurrado pra trás de uma quina, o caminho antigo não serve mais: escolhe outro daqui
	return _sem_avancar >= SEM_AVANCAR


## Pra onde olha quando está parado.
func _angulo_parado() -> float:
	return loja.angulo_para_balcao()


## Empurrãozinho pra longe de quem está perto demais (outros clientes e o jogador).
func _separacao() -> Vector3:
	var empurra := Vector3.ZERO
	var outros: Array = loja.clientes.duplicate()
	if loja.jogador != null:
		outros.append(loja.jogador)
	for o in outros:
		if o == self or not is_instance_valid(o):
			continue
		var dv: Vector3 = global_position - (o as Node3D).global_position
		if absf(dv.y) > 1.2:
			continue  # em outro andar
		dv.y = 0.0
		var dist := dv.length()
		var minimo := RAIO_PESSOAL * 2.0
		if dist < minimo:
			if dist < 0.01:
				dv = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)  # no mesmo ponto: cada um pra um lado qualquer
				dist = 1.0
				empurra += dv
				continue
			empurra += dv / dist * (minimo - dist) / minimo
	return empurra


## Vem alguém de frente (quem sai cruza com quem chega)? Cada um abre pra sua direita antes de encostar.
func _dar_passagem(dir: Vector3) -> Vector3:
	var lado := dir.cross(Vector3.UP)
	var forca := 0.0
	for o in loja.clientes:
		if o == self or not is_instance_valid(o) or (o as Cliente).sentado:
			continue
		var rel: Vector3 = (o as Cliente).global_position - global_position
		if absf(rel.y) > 1.2:
			continue
		rel.y = 0.0
		var frente := rel.dot(dir)
		if frente < 0.0 or frente > 2.2 or absf(rel.dot(lado)) > RAIO_PESSOAL * 2.0:
			continue
		var v: Vector3 = (o as Cliente).velocidade_atual
		if v.length() > 0.2 and v.normalized().dot(dir) > -0.3:
			continue  # vai pro mesmo lado: é fila, não cruzamento
		if v.length() <= 0.2 and estado != "saindo":
			continue  # parado na frente de quem chega: é a fila
		forca = maxf(forca, 1.0 - frente / 3.0)
	return lado * forca * 1.6


## Educação de fila: se tem alguém logo à frente, parado ou indo pro mesmo lado, espera.
## Se vem alguém de frente (sentido contrário), segue e a separação desvia os dois.
func _fator_fila(dir: Vector3) -> float:
	var fator := 1.0
	for o in loja.clientes:
		if o == self or not is_instance_valid(o):
			continue
		var rel: Vector3 = (o as Cliente).global_position - global_position
		if absf(rel.y) > 1.2:
			continue
		rel.y = 0.0
		var dist := rel.length()
		if dist > 0.9 or dist < 0.01:
			continue
		if rel.dot(dir) / dist < 0.75:
			continue  # não está na minha frente
		var v: Vector3 = (o as Cliente).velocidade_atual
		if v.length() > 0.2 and v.normalized().dot(dir) < -0.3:
			continue  # vem de frente: não trava
		fator = minf(fator, clampf((dist - 0.55) / 0.35, 0.0, 1.0))
	return fator


## Anda, mas sem entrar em parede/móvel (célula bloqueada da grade).
func _mover_com_cuidado(mov: Vector3) -> void:
	if mov.length_squared() < 0.0000001:
		return
	var novo := global_position + mov
	var grade: Navegacao = loja.nav_de(global_position) if loja.nav != null else null
	if grade == null or grade.livre(novo) or not grade.livre(global_position):
		global_position = novo
		return
	# tenta deslizar em um eixo só
	for parcial in [Vector3(mov.x, 0, 0), Vector3(0, 0, mov.z)]:
		if grade.livre(global_position + parcial):
			global_position += parcial
			return


func _atualizar_paciencia(delta: float) -> void:
	if estado in ["saindo", "entrando", "comendo", "embora"] or not aproximacao.is_empty():
		return
	var ritmo: float = 1.0 + 0.12 * int(loja.quantidade_sujeira())
	# atrás de outros clientes na fila a culpa não é do jogador: o tempo pesa bem menos
	if estado == "fila":
		ritmo *= float(Dados.clientes.get("ritmo_fila", 0.25))
	elif estado == "grupo":
		ritmo *= float((GrupoMesa.regra("ritmo", {}) as Dictionary).get((turma as GrupoMesa).fase, 1.0))
	ritmo *= float(fixo.get("ritmo_paciencia", 1.0))
	ritmo *= Conversas.passar_tempo(self, delta)
	if estado == "saindo":
		return  # veio só conversar e já deu a hora
	# varanda (missão da obra): na mesa do pátio, com toldo, o cliente espera mais tranquilo
	if not assento.is_empty() and assento.get("mesa") is Node3D and Obra.liberado("varanda") \
			and loja.has_method("no_patio") and loja.no_patio(Vector2(assento["mesa"].global_position.x, assento["mesa"].global_position.z)):
		ritmo *= float(Dados.construcao.get("obra", {}).get("varanda_ritmo", 0.8))
	# no tutorial, enquanto o jogador está dentro da bancada (ou lendo o livro), o cliente espera sem perder paciência
	if loja.get("tutorial") != null and is_instance_valid(loja.tutorial) and loja.has_method("montagem_aberta") \
			and (loja.montagem_aberta() or loja._tela_aberta is TelaReceitas):
		ritmo = 0.0
	paciencia = maxf(paciencia - delta * ritmo, -queda)
	_comentar_charme(delta)
	# não vai embora: passou da paciência, fica de cara feia e a nota de espera vai caindo
	if paciencia < 0.0 and not Cara.esta_zangado(_corpo):
		Cara.zangar(_corpo, true)
		if not fixo.is_empty():
			falar(ClientesFixos.fala(fixo, "demorou"), 3.0, "bravo")
		else:
			resmungar("bravo")


## 1 enquanto está dentro da paciência; depois cai até 0 em `queda` segundos.
var _charme_comentado := false


## Loja bonita (charme 3+ estrelas): de vez em quando o cliente elogia na entrada e ganha um tiquinho de paciência.
func _comentar_charme(_delta: float) -> void:
	if _charme_comentado or estado != "fila" or not loja.has_method("charme_estrelas"):
		return
	_charme_comentado = true
	var estrelas: float = loja.charme_estrelas()
	if estrelas < 3.0 or randf() > 0.15 + 0.1 * (estrelas - 3.0):
		return
	var falas: Array = Dados.clientes.get("falas_charme", [])
	if falas.is_empty():
		return
	falar(str(falas[randi() % falas.size()]), 2.5, "feliz")
	paciencia = minf(paciencia + 8.0, paciencia_max + 8.0)


func nota_espera() -> float:
	if paciencia >= 0.0:
		return 1.0
	return clampf(1.0 + paciencia / maxf(queda, 0.01), 0.0, 1.0)


func _atualizar_textos(delta: float) -> void:
	if _tempo_fala > 0.0:
		_tempo_fala -= delta
		_balao.text = _fala_temporaria
	else:
		match estado:
			"balcao":
				_balao.text = pedido.fala if pedido.responsavel == "" and chegou() else ""
				_balao.modulate = Color("#FFE58A") if Conversas.quer_voce(self) else Color.WHITE  # quer falar com você
				if fixo.is_empty() and not _voz_tocada and chegou() and pedido.responsavel == "":
					_voz_tocada = true
					resmungar()  # "hmm, um x-burger..."
			"esperando":
				_balao.modulate = Color.WHITE
				_balao.text = "#%d %s" % [numero, pedido.resumo()]
			"grupo":
				var g := turma as GrupoMesa
				_balao.modulate = Color("#FFE58A") if g.vip != "" else Color.WHITE
				_balao.text = "" if not g.eh_lider(self) or not g.fase in ["esperando", "pedir"] else (Dados.t("gr_fala_pedir") if g.fase == "pedir" \
					else Dados.t("gr_fala_vip" if g.vip != "" else "gr_fala_esperando", {"n": g.vivos().size()}))
			_:
				_balao.text = ""
	_anel.visible = aproximacao.is_empty() and not estado in ["saindo", "entrando", "comendo", "embora"] and (estado != "grupo" or turma.eh_lider(self))
	if _anel.visible:
		_anel.mostrar(coracoes, paciencia / maxf(paciencia_max, 0.01), paciencia < 0.0, nota_espera())


## Altura da marca de "pode atender" (Atendimento): acima da fala, que cresce pra cima linha a linha.
func altura_da_marca() -> float:
	var linhas := ceili(_balao.text.length() / 27.0) if _balao != null else 0
	return 2.3 - _abaixo + linhas * 0.15


## Atender devolve paciência: cada coração = paciencia_max / coracoes segundos, sem passar do máximo.
## Se ela já tinha acabado, volta do zero (e a cara feia some).
func devolver_coracoes(n: float) -> void:
	if n <= 0.0 or estado == "saindo":
		return
	paciencia = minf(maxf(paciencia, 0.0) + paciencia_max / float(maxi(coracoes, 1)) * n, paciencia_max)
	if Cara.esta_zangado(_corpo):
		Cara.zangar(_corpo, false)


func falar(texto: String, segundos: float = 2.5, humor := "") -> void:
	_fala_temporaria = texto
	_tempo_fala = segundos
	resmungar(humor)


## A "voz" do cliente: resmungo da Marin (universal, sem palavras), no tom dele.
func resmungar(humor := "") -> void:
	var id := "resmungo_" + (humor if humor != "" else _voz)
	Visuais.tocar_em(id, global_position + Vector3.UP * 1.5, -2.0, _tom)


## Mordida e gole: o AnimadorCliente avisa no quadro certo (sinais `mordeu` e `bebeu`).
func _som_mordida() -> void:
	Visuais.tocar_em("mordida_crocante" if randf() < 0.35 else "comendo", global_position + Vector3.UP, -5.0, _tom)


func _ao_beber() -> void:
	_bebeu = true
	_som_gole()


func _som_gole() -> void:
	Visuais.tocar_em("bebendo", global_position + Vector3.UP, -4.0, _tom)


# --- Interação com o jogador ---------------------------------------------------

func acao(j: Jogador) -> String:
	if absf(j.global_position.y - global_position.y) > 1.6:
		return ""  # em outro andar
	match estado:
		"grupo":
			return loja.recepcao.acao(self)
		"balcao":
			if pedido.responsavel == "" and chegou() and not reservado:
				if turma != null and turma.eh_lider(self) and turma.membros.size() > 1:
					return Dados.t("cv_acao_turma", {"n": turma.membros.size()})
				if Conversas.acao(self) != "":
					return Conversas.acao(self)
				return Dados.t("acao_anotar_bloquinho" if j.segura("bloquinho") else "acao_anotar")
		"esperando":
			if j.segura("lanche") or not j.lanche_da_bandeja(numero, false).is_empty():
				return Dados.t("acao_por_na_mesa", {"n": numero}) if not assento.is_empty() else Dados.t("acao_entregar")
	return Bairro.acao_cliente(self, j)


func interagir(j: Jogador) -> void:
	if Bairro.tocou(self, j):
		return  # virou uma palavrinha: o pedido segue quando ela acaba
	match estado:
		"grupo":
			loja.recepcao.interagir(self, j)
		"balcao":
			if pedido.responsavel == "" and chegou() and not reservado:
				if j.segura("bloquinho"):
					j.usar_ferramenta()
					pedido.capricho = Jogo.efeito("gorjeta_anotar", 1.0)
					devolver_coracoes(float(Dados.clientes.get("coracoes_bloquinho", 1)))  # atendimento caprichado
				loja.anotar_pedido(self, "jogador")
		"esperando":
			if _conferir(j):
				return
			var da_bandeja := j.lanche_da_bandeja(numero, true)
			if j.segura("lanche") or not da_bandeja.is_empty():
				var lanche := j.esvaziar_mao() if da_bandeja.is_empty() else da_bandeja
				# lanche do cozinheiro leva o capricho dele na gorjeta
				levou_jogador = true
				receber_lanche(lanche, float(lanche.get("gorjeta_mult", 1.0)))


## Quem está aprendendo (ou pediu calma, Ritmo.confere) ganha uma chance: o lanche que não bate com o pedido não é entregue
## na primeira, e a mensagem diz o que falta. Entregando de novo, vai assim mesmo. true = segurou.
func _conferir(j: Jogador) -> bool:
	if fixo.has("familia") or not Ritmo.confere():
		return false
	var lanche: Dictionary = j.segurando if j.segura("lanche") else j.lanche_da_bandeja(numero, false)
	if lanche.is_empty() or lanche.has("conferido"):
		return false
	var erros := GuiaPedido.diagnostico(pedido, lanche)
	for m in Embalagens.avaliar(pedido, lanche)["motivos"]:
		if str(m) in ["sem_embalagem", "aberta", "menor"]:
			erros.append({"tipo": "etapa", "texto": Dados.t("emb_diag_" + str(m))})
	if erros.is_empty():
		return false
	lanche["conferido"] = true
	Escola.errou(str(erros[0]["tipo"]))
	var texto: String = erros[0]["texto"]
	for p in loja.tickets:  # é o lanche de outra pessoa?
		if p is Pedido and p != pedido and GuiaPedido.diagnostico(p, lanche).is_empty():
			texto = Dados.t("diag_outro_pedido", {"n": p.numero})
	Eventos.avisar(texto + " " + Dados.t("diag_entregar_mesmo"), "ruim")
	Visuais.tocar("erro_pedido", -6.0)
	return true


## Gorjeta pela decoração perto de onde ele comeu: a mesa dele ou, sem mesa, o balcão.
func _mult_decoracao_local() -> float:
	if loja == null or not loja.has_method("decoracao_mesa"):
		return 1.0
	var mesa = assento.get("mesa") if not assento.is_empty() else null
	return Charme.mult_gorjeta_local(loja.decoracao_mesa(mesa) if mesa != null else loja.decoracao_balcao())


func receber_lanche(lanche: Dictionary, gorjeta_mult_extra: float) -> void:
	var ramo_dados := Dados.ramo(Jogo.ramo)
	avaliacao = pedido.avaliar(lanche, ramo_dados, tipo == "exigente")
	var espera := nota_espera()
	avaliacao["espera"] = espera
	var nota_lanche := float(avaliacao["nota"])
	if paciencia < 0.0:  # passou da hora: conta pro ritmo de amanhã (Ritmo.fechar_dia)
		Jogo.registro["esperaram_demais"] = int(Jogo.registro.get("esperaram_demais", 0)) + 1
	nota_lanche = Ritmo.suavizar(nota_lanche)  # quem começou agora perde menos por erro
	if fixo.has("familia"):
		nota_lanche = maxf(nota_lanche, 4.0)  # família gosta de tudo o que você faz
		avaliacao["nota"] = nota_lanche
	avaliacao["nota_sentida"] = nota_lanche
	if nota_lanche < 3.0:
		Visuais.tocar("erro_pedido")  # lanche errado
	var bonus_combo := float(ramo_dados.get("acompanhamentos", {}).get("combo", {}).get("gorjeta", 1.0)) \
		if bool(avaliacao.get("combo", false)) else 1.0
	var vip := turma is GrupoMesa and (turma as GrupoMesa).vip != ""
	bonus_combo *= DiaEspecial.mult_gorjeta(pedido.receita, loja.fracao_do_dia() if loja != null and loja.has_method("fracao_do_dia") else 0.0)
	pagamento = Pedido.calcular_pagamento(pedido.preco(lanche, ramo_dados) * (float(GrupoMesa.regra_vip("preco", 1.0)) if vip else 1.0), nota_lanche,
		espera, (float(GrupoMesa.regra_vip("gorjeta", 1.0)) if vip else 1.0) * float(dados_tipo.get("gorjeta_mult", 1.0)) * gorjeta_mult_extra * Embalagens.mult_gorjeta(pedido, lanche) * Jogo.efeito("gorjeta_mult", 1.0) * bonus_combo * pedido.capricho \
			* (Charme.mult_gorjeta(loja.charme_estrelas()) if loja != null and loja.has_method("charme_estrelas") else 1.0) \
			* _mult_decoracao_local())
	var caro := Bairro.caro() if not fixo.has("familia") else 0.0
	if caro > 0.0:  # acima do que a reputação sustenta: gorjeta menor
		pagamento["gorjeta"] = snappedf(float(pagamento["gorjeta"]) * maxf(1.0 - caro * float(Conversas.regra("preco", {}).get("gorjeta", 2.0)), 0.0), 0.5)
	if bool(avaliacao.get("combo", false)) and pagamento["paga"]:
		Eventos.avisar(Dados.t("aviso_combo"), "bom")
	var nota := Pedido.nota_final(nota_lanche, espera) if pagamento["paga"] else nota_lanche
	if caro > 0.0:
		nota = maxf(nota - caro * float(Conversas.regra("preco", {}).get("nota", 4.0)), 0.5)
	elif nota >= 4.5:
		pagamento["gorjeta"] = snappedf(float(pagamento["gorjeta"]) * float(Lousa.carta().get("gorjeta_boa", 1.0)), 0.5)
	if loja is Loja:  # como é ficar aqui: um tiquinho pra cima ou pra baixo
		nota = clampf(nota + Ambiente.bonus(loja), 0.5, 5.0)
	avaliacao["nota_final"] = nota
	var do_jogador := bool(lanche.get("do_jogador", false))
	Jogo.registrar_atendimento(nota, do_jogador or levou_jogador or pedido.responsavel == "jogador")
	if do_jogador:
		Progressao.prato_entregue(Ritmo.complexidade(pedido), nota)
	if nota >= 3.0:
		Progressao.serviu(pedido.receita, do_jogador)
	var brinde: float = loja.serviu_da_turma(self, nota) if turma != null and bool(pagamento["paga"]) else 0.0
	pagamento["gorjeta"] = float(pagamento["gorjeta"]) + brinde
	_registrar_etapas(lanche, nota)
	if caro > 0.0:
		Jogo.registro["clientes"][-1]["caro"] = true
	if critico:
		Eventos.avisar(DiaEspecial.critico_avaliou(nota), "bom" if nota >= 4.0 else "ruim")
	var chave := "falas_feliz" if nota >= 4.0 else ("falas_ok" if pagamento["paga"] else "falas_bravo")
	var humor := "feliz" if nota >= 4.0 else ("bravo" if not pagamento["paga"] else "")
	if nota_lanche < 3.0 and pagamento["paga"]:
		humor = "surpreso"  # "ué, não foi isso que eu pedi"
	if fixo.is_empty():
		falar(_sortear(chave), 2.5, humor)
	else:
		falar(ClientesFixos.fala(fixo, "recebeu" if nota >= 3.0 else "demorou"), 3.0, humor)
		if not fixo.has("familia"):
			Jogo.registrar_fixo(str(fixo.get("id", "")), nota)
	if caro > 0.0 and bool(pagamento["paga"]) and randf() < 0.6:
		falar(Conversas.fala("caro"), 3.5, "surpreso")
	if turma != null and turma.completa() and turma.notas.size() > 1:
		falar(Conversas.fala("turma_brinde" if brinde > 0.0 else "turma_separado"), 4.0, "feliz" if brinde > 0.0 else "")
	var pacote: Array = avaliacao.get("pacote", {}).get("motivos", [])
	if not pacote.is_empty():  # diz o que estranhou no pacote (ou no tamanho)
		falar(Dados.t("emb_recl_" + str(pacote[0])), 3.0, "surpreso")
	Embalagens.recebeu(pedido, lanche, str(fixo.get("nome", "")))
	if pedido.viagem and bool(pagamento["paga"]):
		_levar_pacote(lanche)
	Cara.zangar(_corpo, not pagamento["paga"])
	if nota >= 4.0:
		Efeitos.coracoes(loja, global_position + Vector3.UP * 2.1)
	_andando = false
	if sentado and _corpo_sentado != null and _corpo_sentado.visible:
		pass  # já está no modelo sentado: segue a pose
	elif sentado:
		Visuais.animar(_corpo, "sentado")  # recebe sentado, sem levantar
	else:
		Visuais.animar(_corpo, "feliz" if nota >= 4.0 else ("parado" if pagamento["paga"] else "bravo"), "parado")
	if not Bairro.na_hora_de_pagar(self, lanche):  # pediu pra pendurar: a conta fecha quando você responder
		loja.lanche_entregue(self, bool(pagamento["paga"]), lanche)


## Sai da loja com o pacote nas mãos (ou com a comida mesmo, se ninguém embalou).
func _levar_pacote(lanche: Dictionary) -> void:
	var v := LancheVisual.criar_do(lanche)
	v.name = "Pacote"
	v.basis = (Basis(Vector3.RIGHT, -0.32) * Basis(Vector3.UP, PI)).scaled(Vector3.ONE * 0.8)  # a tampa virada pra quem vê
	v.position = Vector3(0, 0.6, -0.42)
	set_meta("pacote", true)  # AnimadorCliente põe os braços embaixo
	add_child(v)
	Perspectiva.marcar(v, 1.2)


## Cartão de nota por etapa em cima da cabeça + linha no resumo do dia + conquistas.
func _registrar_etapas(lanche: Dictionary, nota: float) -> void:
	var et := Pedido.etapas(avaliacao)
	var gorjeta := float(pagamento.get("gorjeta", 0.0))
	var nome_cli := str(fixo.get("nome", "")) if not fixo.is_empty() else "#%d" % numero
	(Jogo.registro.get("clientes", []) as Array).append({"nome": nome_cli, "receita": pedido.receita,
		"nota": snappedf(nota, 0.1), "gorjeta": gorjeta, "etapas": et})
	if nota >= 4.75:
		Jogo.contar("perfeitos")
		if bool(lanche.get("do_jogador", false)):
			Progressao.ganhar("prato_perfeito")
	Jogo.contar("atendidos")
	Escola.praticou(pedido)
	Cardapio.serviu(pedido.receita, float(avaliacao.get("nota", nota)))
	RedeVaral.provou(self, nota)
	if str(lanche.get("prato", "")) == "pizza":
		Jogo.contar("pizzas")
	if not fixo.is_empty() and nota >= 4.0:
		Jogo.contar("fixos_felizes")
		Progressao.ganhar("cliente_fixo")
	if loja == null or not is_inside_tree():
		return
	var cartao := Label3D.new()
	cartao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cartao.no_depth_test = true
	cartao.pixel_size = 0.0022
	cartao.font_size = Tema.tamanho(30)
	cartao.outline_size = 10
	cartao.modulate = Color("#FFF8EE")
	cartao.outline_modulate = Color("#4A3428")
	cartao.text = Dados.t("nota_etapas", {"espera": Pedido.estrelas(et["espera"]), "ponto": Pedido.estrelas(et["ponto"]),
		"montagem": Pedido.estrelas(et["montagem"])}) + ("\n+ R$ " + Dados.reais(gorjeta) if gorjeta > 0.0 else "")
	cartao.position = Vector3.UP * (2.5 - _abaixo)
	add_child(cartao)
	var tw := cartao.create_tween()
	tw.tween_property(cartao, "position:y", cartao.position.y + 0.35, 3.2).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(cartao, "modulate:a", 0.0, 0.8).set_delay(2.4)
	tw.parallel().tween_property(cartao, "outline_modulate:a", 0.0, 0.8).set_delay(2.4)
	tw.tween_callback(cartao.queue_free)


func modelo_id() -> String:
	return _modelo_id


func valor_a_pagar() -> float:
	return float(pagamento.get("valor", 0.0)) + float(pagamento.get("gorjeta", 0.0))


func sair(chave_fala: String = "") -> void:
	if chave_fala != "":
		Cara.zangar(_corpo, true)
		falar(_sortear(chave_fala), 3.0)
		_andando = false
		Visuais.animar(_corpo, "bravo", "andando")
	estado = "saindo"
	aproximacao.clear()
	_indo_sentar = false
	if sentado:
		_levantar()
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, loja.nascer))


## Cliente "normal" sorteia entre as variações que a Marin fez (cliente_normal, _2, _3...).
func _sortear_modelo(rng: RandomNumberGenerator) -> String:
	if not fixo.is_empty():
		return str(fixo.get("modelo", "cliente_normal"))
	if turma is GrupoMesa:
		return str((turma as GrupoMesa).visual(turma.membros.size()).get("modelo", "cliente_normal"))
	if loja is Loja and (loja as Loja).vida != null:  # alguém que já ia passando na calçada
		var da_rua := (loja as Loja).vida.fregueses.modelo_de(self)
		if da_rua != "":
			return da_rua
	var opcoes := modelos_do_tipo(Negocio.atual().visual_do_cliente(tipo))
	var la_dentro: Array = (loja as Loja).clientes.map(func(x) -> String: return x.modelo_id() if is_instance_valid(x) and x is Cliente and x != self else "") if loja is Loja else []
	var outras := opcoes.filter(func(id: String) -> bool: return not id in la_dentro)  # dois iguais na loja parecem clones
	if not outras.is_empty():
		opcoes = outras
	return opcoes[rng.randi() % opcoes.size()]


static var _variacoes := {}


static func modelos_do_tipo(p_tipo: String) -> Array:
	if not _variacoes.has(p_tipo):
		var base := "cliente_" + p_tipo
		var opcoes := [base]
		for i in range(2, 100):
			var id := "%s_%d" % [base, i]
			if not ResourceLoader.exists(Visuais.caminho("personagem", id)):
				break
			opcoes.append(id)
		_variacoes[p_tipo] = opcoes
	return _variacoes[p_tipo]


func _sortear(chave: String) -> String:
	var falas: Array = Dados.clientes.get(chave, ["..."])
	return str(falas[randi() % falas.size()])
