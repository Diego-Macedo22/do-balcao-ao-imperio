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
var pagamento: Dictionary = {}
var reservado := false  # funcionário já pegou este cliente

var _rota: Array[Vector3] = []
const TAM_LETRA := 0.004  # metros por ponto do texto em cima da cabeça

var _balao: Label3D
var _anel: AnelCoracoes  # paciência em corações
var coracoes := 5
var fixo: Dictionary = {}  # cliente fixo da Marin (ClientesFixos); vazio = cliente comum
var conversa: Dictionary = {}  # tem um assunto com o dono antes de pedir ({} = não). Marca, não estado (Bairro)
var promessa: Dictionary = {}  # item da agenda que o trouxe hoje (veio pagar, trouxe presente, foi indicado)
var ganhou_cafe := false  # já tomou o cafezinho da casa nesta visita
var _sem_sentar := 0.0
var _espera_dono := 0.0  # segundos esperando o dono vir conversar
var _ja_acalmou := false  # já ouviu o "já tá saindo!" hoje
var critico := false  # o crítico gastronômico do dia (DiaEspecial): avalia rigoroso e mexe na reputação
var _voz_tocada := false
var _voz := "medio"  # resmungo da Marin: grave, medio ou agudo (sorteado pelo modelo)
var _tom := 1.0
var _passou_porta := false
var _som_comer_t := 2.0
var _bebeu := false
var _fala_temporaria := ""
var _tempo_fala := 0.0
var _passo := 0.0
var _corpo: Node3D
var _modelo_id := ""
var _corpo_sentado: Node3D = null  # modelo sentado da Marin (pose de mesa, animação "comendo")
var _animado := false  # o modelo tem esqueleto/animações (senão balança o placeholder)
var _andando := false
var _tempo_travado := 0.0
var velocidade_atual := Vector3.ZERO  # pros outros clientes saberem pra onde este está indo

## Mesa: {obj (cadeira/booth), k, mesa, pos (lugar global), altura} reservado pela loja ({} = em pé).
var assento: Dictionary = {}
var turma: Turma = null  # veio em grupo
var sentado := false
var crianca := false
var _abaixo := 0.0  # quanto o cliente é mais baixo que um adulto (balão e cartões descem junto)
var prato: PratoNaMesa = null
var _comendo_t := 0.0
var _altura_corpo := 0.0  # sentado com animação: o corpo sobe até o banco
const DE_PE_ATRAS := 0.42  # sem animação de sentar: fica em pé atrás da cadeira

const RAIO_PESSOAL := 0.38  # metade da distância mínima entre dois clientes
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
	_modelo_id = _sortear_modelo(rng)
	_voz = ["grave", "medio", "agudo"][absi(hash(_modelo_id)) % 3]
	_tom = rng.randf_range(0.92, 1.1)
	_corpo = Visuais.modelo("personagem", _modelo_id, "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": cor})
	_animado = Visuais.animar(_corpo, "parado")
	add_child(_corpo)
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
	l.pixel_size = TAM_LETRA
	l.font_size = tamanho_fonte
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
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, destino))


## Os móveis mudaram: refaz o caminho até o mesmo destino.
func recalcular_rota() -> void:
	if _rota.is_empty():
		return
	var destino: Vector3 = _rota[-1]
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, destino))


func chegou() -> bool:
	return _rota.is_empty()


func _process(delta: float) -> void:
	_andar(delta)
	if tem_conversa() and estado == "balcao" and chegou():
		_espera_dono += delta
		if _espera_dono > float(Bairro.regra("espera_dono", 22.0)) and loja.equipe_atende():
			loja.resolver_sem_dono(self)
	_atualizar_paciencia(delta)
	_atualizar_textos(delta)
	if not _passou_porta and loja != null and global_position.distance_to(loja.porta_entrada) < 0.9:
		_passou_porta = true
		Visuais.tocar_em("sino_entrada", loja.porta_entrada + Vector3.UP * 2.2, -6.0)
	if estado == "comendo" and sentado:
		_comendo_t += delta
		_sons_comendo(delta)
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
		alvo = loja.nav.ponto_livre_perto(alvo)  # o lugar é dentro da cadeira: chega na célula livre do lado
	if not _rota.is_empty() and _rota[-1].is_equal_approx(_no_chao(alvo)):
		return
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, alvo))
	if _rota.is_empty():
		_rota.append(_no_chao(alvo))


static func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


func _perto_do_lugar() -> bool:
	if assento.is_empty() or sentado:
		return false
	var p: Vector3 = assento["pos"]
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return d < 0.6 or (_rota.is_empty() and d < 1.4)


func _olhar_mesa() -> float:
	var m = assento.get("mesa")
	if m == null or not is_instance_valid(m):
		return rotation.y
	var d: Vector3 = (m as Node3D).global_position - global_position
	return atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.01 else rotation.y


func _sentar() -> void:
	sentado = true
	Visuais.tocar_em("cadeira_arrastando", global_position, -8.0)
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
		add_child(_corpo_sentado)
	_corpo_sentado.position = posicao_sentado(_corpo_sentado, _modelo_id, float(assento.get("altura", 0.45)),
		float(assento.get("fundo", 0.2)))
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


## Esperando o prato: pose parada; com o prato na mesa: "comendo" em loop.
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
	else:
		ap.seek(0.0, true)
		ap.pause()


func _levantar() -> void:
	sentado = false
	Visuais.tocar_em("cadeira_arrastando", global_position, -10.0, 1.1)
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
	Visuais.tocar_em("prato_colocado", global_position + Vector3.UP * 0.8, -4.0)
	_anim_sentado(true)
	reservado = false
	return true


func _andar(delta: float) -> void:
	var antes := global_position
	if _perto_do_lugar() and estado in ["esperando", "comendo"]:
		_sentar()
		return
	# rede de segurança: parou longe da cadeira (loja apertada)? em 8 s senta mesmo assim, senão o dia não fecha
	_sem_sentar = _sem_sentar + delta if not assento.is_empty() and not sentado and _rota.is_empty() and estado in ["esperando", "comendo"] else 0.0
	if _sem_sentar > 8.0:
		_sentar()
		return
	if _rota.is_empty():
		_corpo.position.y = _altura_corpo
		if sentado:
			velocidade_atual = Vector3.ZERO
			return  # sentado: não vira pro balcão nem é empurrado
		if _andando:
			_andando = false
			Visuais.animar(_corpo, "parado")
		# parado na fila/balcão: vira de frente pro balcão, devagar
		rotation.y = lerp_angle(rotation.y, loja.angulo_para_balcao(), minf(1.0, delta * GIRO * 0.6))
		_mover_com_cuidado(_separacao() * delta * 2.0)
		velocidade_atual = (global_position - antes) / maxf(delta, 0.0001)
		return
	var alvo: Vector3 = _rota[0]
	var d := alvo - global_position
	d.y = 0.0
	var passo := float(dados_tipo.get("velocidade", 1.6)) * delta
	if d.length() <= passo:
		global_position = Vector3(alvo.x, global_position.y, alvo.z)
		_rota.pop_front()
		if _rota.is_empty() and estado == "saindo":
			loja.cliente_saiu(self)
			queue_free()
		return
	var dir := d.normalized()
	var fator := _fator_fila(dir)
	# esperou demais atrás de alguém parado (que não é fila de verdade)? contorna pelo lado
	_tempo_travado = _tempo_travado + delta if fator < 0.3 else 0.0
	if _tempo_travado > 1.2:
		fator = 0.6
		dir = (dir + dir.cross(Vector3.UP) * 0.8).normalized()
	passo *= fator
	_mover_com_cuidado(dir * passo + _separacao() * delta * 3.0)
	velocidade_atual = (global_position - antes) / maxf(delta, 0.0001)
	_conferir_preso(delta)
	# vira pra onde anda, suavemente
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * GIRO))
	if not _andando:
		_andando = true
		Visuais.animar(_corpo, "correndo" if tipo == "apressado" and estado == "saindo" else "andando")
	if not _animado:
		_passo += delta * 10.0
		_corpo.position.y = absf(sin(_passo)) * 0.05


var _preso := 0.0  # segundos sem avançar no caminho
var _marco := Vector3.INF  # onde estava na última conferida


## Um esbarrão tira o cliente da linha do caminho e ele pode ficar empurrando a quina da porta pra sempre.
## Sem avançar por 2 s, refaz o caminho dali; em 8 s passa por cima da quina (o dia não pode ficar preso).
func _conferir_preso(delta: float) -> void:
	if _rota.is_empty() or global_position.distance_to(_marco) > 0.3:
		_marco = global_position
		_preso = 0.0
		return
	var antes := _preso
	_preso += delta
	if _preso > 8.0:
		global_position = Vector3(_rota[0].x, global_position.y, _rota[0].z)
	elif floori(_preso / 2.0) > floori(antes / 2.0):
		recalcular_rota()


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
		dv.y = 0.0
		var dist := dv.length()
		var minimo := RAIO_PESSOAL * 2.0
		if dist < minimo:
			if dist < 0.01:
				dv = Vector3(randf() - 0.5, 0, randf() - 0.5)
				dist = 0.01
			empurra += dv / dist * (minimo - dist) / minimo
	return empurra


## Educação de fila: se tem alguém logo à frente, parado ou indo pro mesmo lado, espera.
## Se vem alguém de frente (sentido contrário), segue e a separação desvia os dois.
func _fator_fila(dir: Vector3) -> float:
	var fator := 1.0
	for o in loja.clientes:
		if o == self or not is_instance_valid(o):
			continue
		var rel: Vector3 = (o as Cliente).global_position - global_position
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
	if loja.nav == null or loja.nav.livre(novo) or not loja.nav.livre(global_position):
		global_position = novo
		return
	# tenta deslizar em um eixo só
	for parcial in [Vector3(mov.x, 0, 0), Vector3(0, 0, mov.z)]:
		if loja.nav.livre(global_position + parcial):
			global_position += parcial
			return


## Quer falar com o dono antes de pedir (causo, fiado, "o de sempre").
func tem_conversa() -> bool:
	return not conversa.is_empty()


## Esperando com o prato que não vai sair (faltou coisa, a loja fechou, passou da hora): dá pra conversar.
func quer_satisfacao() -> bool:
	if estado == "esperando" and loja != null and loja.has_method("equipe_travada") and loja.equipe_travada(self):
		return true  # o cozinheiro pegou o pedido e ficou sem ingrediente
	return estado == "esperando" and not reservado and loja != null and loja.has_method("consegue_fazer") \
		and (paciencia < 0.0 or Jogo.fase == "fechando" or not loja.consegue_fazer(pedido))


func _atualizar_paciencia(delta: float) -> void:
	if estado == "saindo" or estado == "entrando" or estado == "comendo":
		return
	var ritmo: float = 1.0 + 0.12 * int(loja.quantidade_sujeira())
	# atrás de outros clientes na fila a culpa não é do jogador: o tempo pesa bem menos
	if estado == "fila":
		ritmo *= float(Dados.clientes.get("ritmo_fila", 0.25))
	ritmo *= float(fixo.get("ritmo_paciencia", 1.0))
	# varanda (missão da obra): na mesa do pátio, com toldo, o cliente espera mais tranquilo
	if not assento.is_empty() and is_instance_valid(assento.get("mesa")) and Obra.liberado("varanda") \
			and loja.has_method("no_patio") and loja.no_patio((assento["mesa"] as Node3D).global_position):
		ritmo *= float(Dados.construcao.get("obra", {}).get("varanda_ritmo", 0.8))
	# no tutorial, enquanto o jogador está dentro da bancada (ou lendo o livro), o cliente espera sem perder paciência
	if loja.get("tutorial") != null and is_instance_valid(loja.tutorial) and loja.has_method("montagem_aberta") \
			and (loja.montagem_aberta() or loja._tela_aberta is TelaReceitas):
		ritmo = 0.0
	if tem_conversa():
		ritmo *= 0.3  # foi ele quem quis papo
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


func calar() -> void:
	_balao.text = ""


func _de_cima() -> bool:
	return loja != null and loja.jogador != null and loja.jogador.visto_de_cima()


func _atualizar_textos(delta: float) -> void:
	if _tempo_fala > 0.0:
		_tempo_fala -= delta
		_balao.text = _fala_temporaria
	else:
		match estado:
			"balcao":
				_balao.text = (str(conversa["chamado"]) if tem_conversa() else pedido.fala + _tique()) \
					if pedido.responsavel == "" and chegou() else ""
				if fixo.is_empty() and not _voz_tocada and chegou() and pedido.responsavel == "":
					_voz_tocada = true
					resmungar()  # "hmm, um x-burger..."
			"esperando":
				# de cima, os pedidos já estão na lista da direita: aqui só o número, grande
				_balao.text = "#%d" % numero if _de_cima() else "#%d %s" % [numero, pedido.resumo()]
			_:
				_balao.text = ""
	# de cima a câmera fica longe: a letra cresce junto, pra continuar legível no celular
	_balao.no_depth_test = _de_cima()  # de cima, a parede da frente cortava a fala
	_balao.pixel_size = TAM_LETRA * (clampf(loja.vista.distancia / 6.5, 1.0, 2.4) if _de_cima() else 1.0)
	_anel.visible = not (estado == "saindo" or estado == "entrando" or estado == "comendo")
	if _anel.visible:
		_anel.mostrar(coracoes, paciencia / maxf(paciencia_max, 0.01), paciencia < 0.0, nota_espera())


## Apressado e exigente têm jeito próprio de julgar: o balão avisa (antes só dava pra saber pela cara).
func _tique() -> String:
	return "\n(%s)" % Dados.t("tipo_" + tipo) if fixo.is_empty() and tipo != "normal" else ""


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
	Visuais.tocar_em(id, global_position + Vector3.UP * 1.5, -4.0, _tom)


## Mastigando na mesa: mordidas de vez em quando e, se pediu bebida, um gole e o canudinho no fim.
func _sons_comendo(delta: float) -> void:
	_som_comer_t -= delta
	var tempo := float(Dados.cfg("tempo_comer_segundos", 14.0))
	var pos := global_position + Vector3.UP * 1.0
	if pedido != null and pedido.bebida != "" and not _bebeu and _comendo_t > tempo * 0.55:
		_bebeu = true
		Visuais.tocar_em("bebendo", pos, -8.0, _tom)
		return
	if _som_comer_t <= 0.0:
		_som_comer_t = randf_range(2.8, 4.5)
		Visuais.tocar_em("mordida_crocante" if randf() < 0.35 else "comendo", pos, -10.0, _tom)
	if _bebeu and _comendo_t > tempo - 0.6 and _som_comer_t > 0.0 and not has_meta("canudo"):
		set_meta("canudo", true)
		Visuais.tocar_em("canudo_final", pos, -8.0, _tom)


# --- Interação com o jogador ---------------------------------------------------

## Café na mão: dá pra oferecer um, por conta da casa, a quem está na fila ou esperando (1 por visita).
func aceita_cafezinho(j: Jogador) -> bool:
	return j != null and j.segura("bebida") and str(j.segurando.get("sabor", "")) == "cafe" and not ganhou_cafe \
		and estado in ["balcao", "esperando"] and chegou()


func acao(j: Jogador) -> String:
	if aceita_cafezinho(j):
		return Dados.t("acao_cafezinho")
	match estado:
		"balcao":
			if pedido.responsavel == "" and chegou() and not reservado:
				if tem_conversa():
					return Dados.t("acao_conversar", {"nome": str(fixo.get("nome", Dados.t("bairro_cliente")))})
				if turma != null and turma.eh_lider(self):
					return Dados.t("acao_anotar_turma", {"n": turma.membros.size()})
				return Dados.t("acao_anotar_bloquinho" if j.segura("bloquinho") else "acao_anotar")
		"esperando":
			if j.segura("lanche") or not j.lanche_da_bandeja(numero, false).is_empty():
				return Dados.t("acao_por_na_mesa", {"n": numero}) if not assento.is_empty() else Dados.t("acao_entregar")
			if j.mao_vazia() and quer_satisfacao():
				return Dados.t("acao_satisfacao", {"n": numero})
	return ""


## Anotando com o bloquinho na mão: atendimento caprichado.
func caprichar(j: Jogador) -> void:
	if j != null and j.segura("bloquinho"):
		j.usar_ferramenta()
		pedido.capricho *= Jogo.efeito("gorjeta_anotar", 1.0)
		devolver_coracoes(float(Dados.clientes.get("coracoes_bloquinho", 1)))


func interagir(j: Jogador) -> void:
	if aceita_cafezinho(j):
		j.esvaziar_mao()
		ganhou_cafe = true
		devolver_coracoes(float(Bairro.regra("cafezinho_coracoes", 2)))
		falar(Bairro.cafezinho(self), 3.5, "feliz")
		Efeitos.coracoes(loja, global_position + Vector3.UP * 2.0)
		Visuais.tocar("pop_ui", -4.0)
		return
	match estado:
		"balcao":
			if pedido.responsavel == "" and chegou() and not reservado:
				if tem_conversa():
					loja.abrir_conversa(self)
					return
				caprichar(j)
				loja.anotar_pedido(self, "jogador")
		"esperando":
			var da_bandeja := j.lanche_da_bandeja(numero, true)
			if j.segura("lanche") or not da_bandeja.is_empty():
				var lanche := j.esvaziar_mao() if da_bandeja.is_empty() else da_bandeja
				# lanche do cozinheiro leva o capricho dele na gorjeta
				receber_lanche(lanche, float(lanche.get("gorjeta_mult", 1.0)))
			elif j.mao_vazia() and quer_satisfacao():
				loja.abrir_conversa(self, Bairro.conversa_satisfacao(self))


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
	if nota_lanche < 3.0:
		Visuais.tocar("erro_pedido")  # lanche errado
	var bonus_combo := float(ramo_dados.get("acompanhamentos", {}).get("combo", {}).get("gorjeta", 1.0)) \
		if bool(avaliacao.get("combo", false)) else 1.0
	bonus_combo *= DiaEspecial.mult_gorjeta(pedido.receita, loja.fracao_do_dia() if loja != null and loja.has_method("fracao_do_dia") else 0.0)
	var id_fixo := str(fixo.get("id", ""))
	if id_fixo != "":
		bonus_combo *= Bairro.mult_gorjeta(id_fixo)  # quem é de casa é mais generoso
	var caro := Bairro.caro()  # preço acima do que a fama sustenta: tira gorjeta e nota, e ele fala
	bonus_combo *= maxf(1.0 - float(Bairro.regra("preco", {}).get("gorjeta", 2.0)) * caro, 0.0)
	if Pedido.nota_final(nota_lanche, espera) >= 4.5:
		bonus_combo *= float(Lousa.carta().get("gorjeta_boa", 1.0))
	pagamento = Pedido.calcular_pagamento(pedido.preco(lanche, ramo_dados), nota_lanche,
		espera, float(dados_tipo.get("gorjeta_mult", 1.0)) * gorjeta_mult_extra * Jogo.efeito("gorjeta_mult", 1.0) * bonus_combo * pedido.capricho \
			* (Charme.mult_gorjeta(loja.charme_estrelas()) if loja != null and loja.has_method("charme_estrelas") else 1.0) \
			* _mult_decoracao_local())
	if bool(avaliacao.get("combo", false)) and pagamento["paga"]:
		Eventos.avisar(Dados.t("aviso_combo"), "bom")
	var nota := Pedido.nota_final(nota_lanche, espera) if pagamento["paga"] else nota_lanche
	if pedido.fiado != "casa":
		nota = maxf(nota - float(Bairro.regra("preco", {}).get("nota", 4.0)) * caro, 0.0)
	avaliacao["nota_final"] = nota
	if pagamento["paga"] and pedido.fiado != "":
		Bairro.fechar_conta(self)  # vai pro caderninho ou fica por conta da casa
	Jogo.registrar_atendimento(nota)
	var brinde := turma.recebeu(nota, loja.relogio, pedido.responsavel != "jogador") if turma != null else 0.0
	if brinde > 0.0:
		pagamento["gorjeta"] = float(pagamento.get("gorjeta", 0.0)) + brinde
		loja.brinde_da_turma(turma, brinde)
	_registrar_etapas(lanche, nota)
	if critico:
		Eventos.avisar(DiaEspecial.critico_avaliou(nota), "bom" if nota >= 4.0 else "ruim")
	var chave := "falas_feliz" if nota >= 4.0 else ("falas_ok" if pagamento["paga"] else "falas_bravo")
	var humor := "feliz" if nota >= 4.0 else ("bravo" if not pagamento["paga"] else "")
	if nota_lanche < 3.0 and pagamento["paga"]:
		humor = "surpreso"  # "ué, não foi isso que eu pedi"
	if fixo.is_empty():
		var promete := "" if critico else Bairro.talvez_lembrar(self, nota, Bairro.pistas(self, lanche, espera), Bairro.dado())
		if promete == "" and caro > 0.04 and Bairro.dado().randf() < 0.5:
			var falas_caro: Array = Dados.bairro.get("falas_caro", ["..."])
			promete = str(falas_caro[Bairro.dado().randi() % falas_caro.size()])
		if turma != null and turma.notas.size() == turma.membros.size():
			promete = Turma.fala_de("brinde" if brinde > 0.0 else "separado", Bairro.dado())
		falar(promete if promete != "" else _sortear(chave), 3.5 if promete != "" else 2.5, humor)
	else:
		var cade := Bairro.sentiu_falta_do_cafe(self)
		falar(cade if cade != "" else ClientesFixos.fala(fixo, "recebeu" if nota >= 3.0 else "demorou"), 3.0, humor)
		Jogo.registrar_fixo(id_fixo, nota)
		Bairro.atendeu(id_fixo, nota, pedido)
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
	loja.lanche_entregue(self, bool(pagamento["paga"]), lanche)


## Cartão de nota por etapa em cima da cabeça + linha no resumo do dia + conquistas.
func _registrar_etapas(lanche: Dictionary, nota: float) -> void:
	var et := Pedido.etapas(avaliacao)
	var gorjeta := float(pagamento.get("gorjeta", 0.0))
	var nome_cli := str(fixo.get("nome", "")) if not fixo.is_empty() else "#%d" % numero
	(Jogo.registro.get("clientes", []) as Array).append({"nome": nome_cli, "receita": pedido.receita,
		"nota": snappedf(nota, 0.1), "gorjeta": gorjeta, "etapas": et, "caro": Bairro.caro() > 0.04 and pedido.fiado != "casa",
		"folga": snappedf(clampf(paciencia / maxf(paciencia_max, 0.01), 0.0, 1.0), 0.01)})  # quanto sobrou de paciência
	if nota >= 4.75:
		Jogo.contar("perfeitos")
	Jogo.contar("atendidos")
	if str(lanche.get("prato", "")) == "pizza":
		Jogo.contar("pizzas")
	if not fixo.is_empty() and nota >= 4.0:
		Jogo.contar("fixos_felizes")
	if loja == null or not is_inside_tree():
		return
	var cartao := Label3D.new()
	cartao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cartao.no_depth_test = true
	cartao.pixel_size = 0.0022 * (2.4 if _de_cima() else 1.0)
	cartao.font_size = 30
	cartao.outline_size = 10
	cartao.modulate = Color("#FFF8EE")
	cartao.outline_modulate = Color("#4A3428")
	cartao.text = Dados.t("nota_etapas", {"espera": Pedido.estrelas(et["espera"]), "ponto": Pedido.estrelas(et["ponto"]),
		"montagem": Pedido.estrelas(et["montagem"])}) + ("\n+ R$ %.2f" % gorjeta if gorjeta > 0.0 else "")
	cartao.position = Vector3.UP * (2.5 - _abaixo)
	add_child(cartao)
	var tw := cartao.create_tween()
	if _de_cima():  # de cima a fala e a nota caem no mesmo lugar: primeiro ele fala, depois mostra a nota
		cartao.visible = false
		tw.tween_interval(3.0)
		tw.tween_callback(cartao.show)
	tw.tween_property(cartao, "position:y", cartao.position.y + 0.35, 3.2).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(cartao, "modulate:a", 0.0, 0.8).set_delay(2.4)
	tw.parallel().tween_property(cartao, "outline_modulate:a", 0.0, 0.8).set_delay(2.4)
	tw.tween_callback(cartao.queue_free)


func valor_a_pagar() -> float:
	return float(pagamento.get("valor", 0.0)) + float(pagamento.get("gorjeta", 0.0))


func sair(chave_fala: String = "") -> void:
	if chave_fala != "":
		Cara.zangar(_corpo, true)
		falar(_sortear(chave_fala), 3.0)
		_andando = false
		Visuais.animar(_corpo, "bravo", "andando")
	estado = "saindo"
	if sentado:
		_levantar()
	_rota.clear()
	_rota.append_array(loja.caminho(global_position, loja.nascer))


## Cliente "normal" sorteia entre as variações que a Marin fez (cliente_normal, _2, _3...).
func _sortear_modelo(rng: RandomNumberGenerator) -> String:
	if not fixo.is_empty():
		return str(fixo.get("modelo", "cliente_normal"))
	# quem tem nome (fixos e fregueses de apelido) tem rosto só dele: ninguém sai igual ao Cabo Nunes.
	# Só existe um modelo de apressado e um de exigente, e são o Bruno e a Gabi: o comum usa os outros.
	var ocupados := Bairro.modelos_em_uso()
	var opcoes: Array[String] = []
	for id in modelos_comuns():
		if not ocupados.has(id):
			opcoes.append(id)
	return opcoes[rng.randi() % opcoes.size()] if not opcoes.is_empty() else "cliente_normal"


static var _comuns: Array[String] = []


## Todos os cliente_normal que existem (procura uma vez só).
static func modelos_comuns() -> Array[String]:
	if _comuns.is_empty():
		_comuns.append("cliente_normal")
		for i in range(2, 100):
			var id := "cliente_normal_%d" % i
			if not ResourceLoader.exists(Visuais.caminho("personagem", id)):
				break
			_comuns.append(id)
	return _comuns


func _sortear(chave: String) -> String:
	var falas: Array = Dados.clientes.get(chave, ["..."])
	return str(falas[randi() % falas.size()])
