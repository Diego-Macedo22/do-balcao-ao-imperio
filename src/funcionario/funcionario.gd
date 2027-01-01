class_name Funcionario
extends StaticBody3D
## Cozinheiro(a) contratado(a): pega os pedidos já anotados (por você ou pelo atendente) e cozinha de verdade, andando pela cozinha.
## Anotar não é com ele: só com você longe e ninguém no salão, e aí ele vai até o balcão. Na cozinha:
## põe a carne na chapa e o frango/linguiça na frigideira do fogão, vira, tira no ponto, frita o
## peixe, corta a batata na bancada e frita se o pedido tiver fritas, monta na
## bancada e deixa o lanche na janela de entrega. Quem leva pro cliente é o jogador: o cliente só
## paga quando recebe. Distraído (chance_erro do trait), demora pra virar/tirar e pode queimar:
## aí joga no lixo e começa outra. Leva pro caixa o dinheiro esquecido no balcão.

var loja: Node = null
var dados: Dictionary = {}  # {nome, trait, funcao, salario}
var trait_dados: Dictionary = {}
var funcao_dados: Dictionary = {}
var _sem_sono := 60.0  # segundos até poder cochilar de novo
var estado := "livre"  # livre, anotando, preparando, sem_estoque, dormindo
const VELOCIDADE := 2.0  # m/s (dividida pelo tempo_mult do trait)
## Som de cada passo que ele faz na Estação do Chef e nas Cozinhas do Mundo.
const SOM_PASSO := {"mexer": "colher_mexe", "panela": "ingrediente_agua", "concha": "concha_serve", "saltear": "wok_salto", "cozer": "escorre_massa",
	"fritar": "wok_chia", "grelha": "wok_chia", "crocante": "wok_chia", "abafar": "tampa_panela", "fatiar": "cortar", "dobrar": "dobra_massa",
	"pregas": "dobra_massa", "moldar": "molda_massa", "empanar": "empana", "enrolar": "esteira", "espalhar": "espalha_arroz", "ralar": "rala_queijo",
	"macarico": "macarico", "polvilhar": "sal_polvilha", "sal": "sal_polvilha", "regar": "bisnaga_aperta"}
const TEMPO_CORTAR := 1.5  # segundos pra cortar a batata em palitos
var cliente: Cliente = null
var _tempo := 0.0
var _rotulo: Label3D
var _rng := RandomNumberGenerator.new()
# preparo do pedido atual
var _faltam: Dictionary = {}  # ing -> quantas ainda precisam ir pro fogo (carne, frango, linguiça)
var _carnes: Array = []  # entradas da chapa/fogão que são dele (deste pedido)
var _peixe_quer := 0  # peixes que o pedido ainda precisa (fritam nos cestos dele)
var _pontos: Array = []  # ponto de cada peça já tirada do fogo
var _quer_fritas := false
var _fritas := ""  # ponto das fritas já tiradas
var _faltou := ""  # ingrediente que acabou no meio do preparo (avisa uma vez)
var _segurando := ""  # "carne"/"fritas" queimadas indo pro lixo
var _montar := -1.0  # segundos de montagem na bancada (>= 0: montando)
var _cortar := -1.0  # segundos cortando a batata na bancada (>= 0: cortando)
var _palitos := false  # batata cortada, indo pra fritadeira
var _pronto := false  # lanche montado, indo pra janela
var _chef: EstacaoChef = null  # prato do chef: a estação onde ele está fazendo
var _prato: Dictionary = {}  # prato do chef ou pizza pronta, indo pra janela
var _pizza: Pizzaiolo = null  # fazendo uma pizza (bancada de massa e forno a lenha)
var _rota: Array[Vector3] = []
var _parado_no_elevador := false  # com rota, mas esperando a cabine ou dentro dela: não mexe as pernas
var em_curso := false  # fora da loja: em treinamento ou fora do turno
var postos: Dictionary = {}  # tipo (chapa, fogao, fritadeira, bancada) -> a peça que ele está usando (PostosTrabalho)
var aguarda := ""  # tipo de peça que ele precisa e está cheio de gente
var _saindo := false  # acabou o turno: andando até a porta
var _extra := 0.0  # segundos além do turno, terminando o que começou
var _ao_chegar: Callable
var _base := Vector3.ZERO  # o ponto da peça onde ele vai mexer (ele pode parar um passo pro lado)
var _espera := 0.0  # distraído
# o que sobrou de pedidos abandonados (cliente foi embora): continua dele, entra no próximo pedido
# ou vai pro lixo quando ficar pronto/queimar. Sem isso, carne largada lotava a chapa e ele travava.
var _sobras: Array = []


func preparar(p_loja: Node, p_dados: Dictionary) -> void:
	loja = p_loja
	dados = p_dados
	Carreira.garantir(dados)
	trait_dados = Carreira.traits_juntos(dados)
	funcao_dados = Dados.funcionarios["funcoes"].get(str(dados["funcao"]), {})
	_rng.randomize()
	collision_layer = 1 | 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.35
	capsula.height = 1.7
	forma.shape = capsula
	forma.position.y = 0.85
	add_child(forma)
	var corpo := montar_corpo(dados)
	add_child(corpo)
	_corpo = corpo
	Perspectiva.marcar(corpo, Perspectiva.GENTE)
	if corpo.name == "Placeholder":
		var chapeu := Visuais.placeholder(Vector3(0.4, 0.25, 0.4), {"cor": Color("#D64541")})
		chapeu.position.y = 1.6
		add_child(chapeu)
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.pixel_size = 0.004
	_rotulo.font_size = 36
	_rotulo.outline_size = 12
	_rotulo.position.y = 1.8
	_rotulo.visibility_range_end = 11.0  # mais longe que isso não se lê, e é um desenho a menos
	add_child(_rotulo)
	Dados.idioma_mudou.connect(func():  # nome e função na língua nova; o que ele está fazendo (depois do \n) fica
		var resto := _rotulo.text.split("\n", true, 1)
		_rotulo.text = _titulo() + ("\n" + resto[1] if resto.size() > 1 else ""))


	Eventos.funcionario_saiu.connect(_saiu_alguem)


var _corpo: Node3D


## O boneco vestido (boné da cor dele, farda do cargo). Também serve pro retrato da carta.
static func montar_corpo(d: Dictionary) -> Node3D:
	var da_casa := Negocio.atual().modelo_da_equipe(str(d["funcao"]), str(d.get("sexo", "")))
	if da_casa != "":  # uniforme próprio, já vestido no modelo
		return Visuais.modelo("personagem", da_casa, "", Vector3(0.6, 1.6, 0.6))
	var corpo := Visuais.modelo("personagem", Jogo.modelo_funcionario(str(d["funcao"]), str(d.get("sexo", ""))), "", Vector3(0.6, 1.6, 0.6),
		{"forma": "capsula", "cor": Color("#FFF1D6")})
	match str(d["funcao"]):
		"garcom": _tirar_quepe(corpo)
		"gerente": Avental.vestir_gerente(corpo)
		_:
			_vestir_bone(corpo, hash(str(d.get("id", d.get("nome", "")))))
			if Jogo.CORPO_DE.has(str(d["funcao"])):
				Avental.vestir_cargo(corpo, str(d["funcao"]))
	if Jogo.ramo == "salao":  # no salão o que se mostra é o cabelo
		Acessorios.por_chapeu(corpo, "")
	elif str(d["funcao"]) == "cozinheiro":
		Acessorios.por_chapeu(corpo, "chef")  # o mesmo do vestiário, no lugar dos dois cilindros que vinham no modelo
	if str(d["funcao"]) in ["cozinheiro", "garcom"]:
		_colorir_pescoco(corpo, hash(str(d.get("id", d.get("nome", "")))))
	Avental.costurar(corpo)
	return corpo


## Lenço do cozinheiro e gravata do garçom numa cor de cada um: dois do mesmo cargo não ficam iguais.
static func _colorir_pescoco(corpo: Node3D, sorte: int) -> void:
	for n in ["lenco", "gravata_esq", "gravata_dir"]:
		var mi := corpo.find_child(n, true, false) as MeshInstance3D
		if mi != null:
			mi.material_override = Visuais.material(CORES_BONE[absi(sorte) % CORES_BONE.size()])


## Demitido ou transferido: larga o que está fazendo e sai da loja.
func _saiu_alguem(d: Dictionary) -> void:
	if str(d.get("id", "")) != str(dados.get("id", "")):
		return
	_parar_tudo()
	loja.funcionarios_nos.erase(self)
	set_process(false)  # senão, no último quadro, pega de volta o pedido que acabou de soltar
	queue_free()


## Para na hora, sem deixar cliente nem estação presos. O que estava no fogo passa a ser do jogador.
func _parar_tudo() -> void:
	if _cliente_valido(["esperando"]) and str(cliente.pedido.responsavel) == "funcionario":
		cliente.pedido.responsavel = "atendente"  # o pedido volta pro quadro: outro cozinheiro ou o jogador faz
		if not loja.tickets.has(cliente.pedido):
			loja.tickets.append(cliente.pedido)
		Eventos.pedidos_mudaram.emit()
	if not _lanche_mao.is_empty() and _cliente_valido(["esperando"]):
		loja.deixar_lanche_pronto(_lanche_mao)
	_lanche_mao = {}
	_soltar_caixa()
	_rota.clear()
	_ao_chegar = Callable()
	_largar()


## Em curso ou fora do turno ele não aparece na loja: some até voltar. true = está fora (ou indo embora agora).
func _ver_treino() -> bool:
	var fora := Carreira.fora(dados)
	if fora and not em_curso and not Carreira.em_treino(dados) and _sair_do_turno():
		return _saindo  # ainda terminando o que começou (false) ou andando até a porta (true)
	if fora != em_curso:  # mudou agora
		em_curso = fora
		if fora:
			_parar_tudo()
			_soltar_fogo()
		elif Jogo.fase == "aberta":
			_chegar_da_rua()
		visible = not fora
		collision_layer = 0 if fora else 1 | 2
	if not fora:
		_extra = 0.0
		_saindo = false
	return fora


## Acabou o turno com a loja aberta: termina o que está fazendo e sai pela porta. false = já pode sumir.
func _sair_do_turno() -> bool:
	if not (Jogo.fase == "aberta" or Jogo.fase == "fechando") or Jogo.fracao_dia < 0.1 or loja.porta == null:
		return false  # nem começou o dia: quem é da tarde só chega depois
	var delta := get_process_delta_time()
	_extra += delta
	if not _saindo:
		if estado != "livre" and _extra < Operacao.cfg("hora_extra_max", 25.0):
			return true
		_saindo = true
		_parar_tudo()
		_ir(_no_chao(loja.porta_entrada), Callable(), true)
	if _rota.is_empty() or _extra > Operacao.cfg("hora_extra_max", 25.0) * 2.0:
		_saindo = false
		return false
	_rotulo.text = _titulo()
	_andar(delta)
	Visuais.animar(_corpo, "andando" if _com_passo() else "parado")
	return true


## Começou o turno: entra pela porta e vai pro lugar dele.
func _chegar_da_rua() -> void:
	global_position = _no_chao(loja.porta_entrada)
	var meu := meu_posto()
	_ir(ponto_de_uso(meu) if meu != null else _ponto_chapa(), Callable())


## Cores do boné (atendente, zelador, entregador): cada funcionário sorteia uma e a aba pra frente ou pra trás.
const CORES_BONE: Array[Color] = [
	Color(0.85, 0.15, 0.12), Color(0.12, 0.35, 0.85), Color(0.15, 0.65, 0.30), Color(0.98, 0.75, 0.10),
	Color(0.55, 0.25, 0.80), Color(0.95, 0.45, 0.10), Color(0.10, 0.70, 0.75), Color(0.92, 0.40, 0.65),
]


## O garçom usa a mesma base do Cabo Nunes (policial): o quepe azul vira um boné vermelho de lanchonete
## (só a cabeça troca de textura; a farda azul do corpo vira a camisa do uniforme).
const TEXTURA_BONE_GARCOM := "res://assets/personagens/funcionario_garcom_bone_colormap.png"


static func _tirar_quepe(corpo: Node3D) -> void:
	var cabeca := corpo.find_child("head-mesh", true, false) as MeshInstance3D
	if cabeca == null or cabeca.mesh == null or not ResourceLoader.exists(TEXTURA_BONE_GARCOM):
		return
	for i in cabeca.mesh.get_surface_count():
		var mat := cabeca.get_active_material(i) as StandardMaterial3D
		if mat == null:
			continue
		var novo := mat.duplicate() as StandardMaterial3D
		novo.albedo_texture = load(TEXTURA_BONE_GARCOM)
		cabeca.set_surface_override_material(i, novo)


## `sorte` vem do id: a cor do boné é sempre a mesma, na loja e no retrato.
static func _vestir_bone(corpo: Node3D, sorte: int) -> void:
	var bone := corpo.find_child("bone", true, false) as MeshInstance3D
	if bone == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = CORES_BONE[absi(sorte) % CORES_BONE.size()]
	mat.roughness = 0.8
	mat.vertex_color_use_as_albedo = true  # costura, aba e fecho são tons da mesma cor
	mat.vertex_color_is_srgb = true
	bone.mesh = BoneEquipe.malha()
	bone.material_override = mat
	if (absi(sorte) >> 5) % 2 == 0:
		# aba pra trás: o boné volta pra posição antiga aprovada (o de frente fica mais pra frente)
		bone.rotate_y(PI)
		bone.position.y += 0.01
		bone.position.z -= 0.09


func nome() -> String:
	return str(dados.get("nome", "?"))


# --- Colegas do mesmo cargo ---------------------------------------------------------------------

const PASSO_LADO := 0.75  # m entre dois que usam a mesma peça

## Qual ele é entre os colegas do mesmo cargo em serviço (0 = o primeiro): cada um tem o seu lugar no posto.
func vez() -> int:
	var n := 0
	for f in loja.funcionarios_nos:
		if f == self:
			break
		if is_instance_valid(f) and str(f.dados.get("funcao", "")) == str(dados.get("funcao", "")) and not Carreira.fora(f.dados):
			n += 1
	return n


## O posto dele: o primeiro do cargo fica em `p`; os outros, do lado, onde tem chão livre.
func posto_ao_lado(p: Vector3, lado: Vector3) -> Vector3:
	var n := vez()
	if n == 0:
		return p
	var bons := _ao_lado(p, lado)
	return bons[mini(n, bons.size()) - 1] if not bons.is_empty() else p


## Pontos livres da grade dos dois lados de `p`, do mais perto pro mais longe.
func _ao_lado(p: Vector3, lado: Vector3) -> Array[Vector3]:
	var bons: Array[Vector3] = []
	if loja.nav == null:
		return bons
	lado.y = 0.0
	lado = lado.normalized() * PASSO_LADO
	var grade: Navegacao = loja.nav_de(p)
	for k in [1, -1, 2, -2, 3, -3]:
		var q: Vector3 = p + lado * k
		if grade.livre(q) and grade.visivel(q, q - lado * 0.6 * signi(k)):
			bons.append(q)
	return bons


## Tem um colega parado em `p`, ou indo parar lá?
func _tem_colega_em(p: Vector3) -> bool:
	for f in loja.funcionarios_nos:
		if f == self or not is_instance_valid(f) or f.em_curso:
			continue
		var dele: Vector3 = f.global_position if f._rota.is_empty() else f._rota[-1]
		if absf(dele.y - p.y) < 1.0 and Vector2(dele.x - p.x, dele.z - p.z).length() < PASSO_LADO - 0.2:
			return true
	return false


## Onde parar pra usar o que está em `p`: ali mesmo ou, com um colega no lugar, um passo pro lado.
func _lugar_livre_em(p: Vector3) -> Vector3:
	if not _tem_colega_em(p):
		return p
	var peca := _estacao_perto(p)
	var lado := peca.global_basis.x if peca != null else (p - global_position).cross(Vector3.UP)
	if Vector2(lado.x, lado.z).length() < 0.01:
		lado = Vector3.RIGHT
	for q in _ao_lado(p, lado):
		if not _tem_colega_em(q):
			return q
	return p


## Tempo de tudo que ele faz: a mania (trait) vezes a carreira (nível, felicidade, ágil).
## A liderança do gerente puxa todo mundo, e tem quem só rende na correria.
func _mult_tempo() -> float:
	var m := float(trait_dados.get("tempo_mult", 1.0)) * Carreira.mult_tempo(dados)
	if str(dados.get("funcao", "")) != "gerente":
		m *= Carreira.mult_lideranca(Jogo.funcionarios)
	var cheia: bool = loja != null and loja.esperando.size() + loja.fila_pedido.size() >= int(Carreira.cfg().get("pressao_clientes", 4))
	return m * float(trait_dados.get("tempo_pressao" if cheia else "tempo_calmo", 1.0))


## Tempo do ofício: o ritmo dele vezes a habilidade daquela tarefa.
func _mult_oficio(habilidade: String) -> float:
	return _mult_tempo() * Carreira.mult_oficio(dados, habilidade)


func _erra(peso := 1.0) -> bool:
	return _rng.randf() < Carreira.chance_erro(dados, float(trait_dados.get("chance_erro", 0.0))) * peso


func _chance_dormir() -> float:
	return float(trait_dados.get("chance_dormir", 0.0)) * Carreira.mult_sono(dados)


## Nome com o nível em cima da cabeça.
func _titulo() -> String:
	return "%s ★%d" % [nome(), Carreira.nivel(dados)]


func _process(delta: float) -> void:
	if _ver_treino():
		return
	_tempo -= delta
	var andando := not _rota.is_empty()
	if andando:
		_andar(delta)
	if _repondo != "":
		_rotulo.text = _titulo() + "\n📦"
		Visuais.animar(_corpo, "andando" if _com_passo() else "parado")
		if _rota.is_empty() and not _ao_chegar.is_valid():
			_soltar_caixa()
		return
	var anim := "andando" if _com_passo() else ("pegando" if estado in ["preparando", "anotando"] and _parado_fazendo() else "parado")
	Visuais.animar(_corpo, anim)
	match estado:
		"livre":
			_rotulo.text = _titulo()
			if Jogo.fase == "aberta" or Jogo.fase == "fechando":
				_sem_sono -= delta
				if _sem_sono <= 0.0 and _rng.randf() < _chance_dormir() * delta:
					estado = "dormindo"
					_tempo = 8.0
					_sem_sono = 120.0  # depois de um cochilo, fica um bom tempo acordado
					Eventos.avisar(Dados.t("aviso_funcionario_dormiu", {"nome": nome()}), "ruim")
					return
				if _levar_da_janela():
					return
				# pedido que o atendente anotou e ninguém está fazendo: pega direto; sem nenhum, o delivery
				var anotado := _proximo_pedido()
				var carro: Cliente = loja.drive.pra_cozinheiro(sabe_fazer) if loja.drive != null else null
				if carro != null and anotado != null and float(carro.get_meta("anotado_em", 0.0)) <= float(anotado.get_meta("anotado_em", 0.0)):
					anotado = carro  # o carro do drive-thru entra na ordem de chegada, junto com o salão
				if anotado == null:
					anotado = loja.pra_cozinhar_de_fora(sabe_fazer)
				if anotado != null:
					_pegar_pedido(anotado)
					_tentar_cozinhar()
					return
				# quem anota é você ou o atendente. Com você longe e ninguém no salão, ele vai até o balcão
				var c: Cliente = loja.cliente_aguardando_anotacao(Vector3.INF, true) if _cobre_o_balcao() else null
				if c != null:
					cliente = c
					cliente.reservado = true
					estado = "indo_anotar"
					var de: Vector3 = (global_position - c.global_position) * Vector3(1, 0, 1)
					_ir(loja.ponto_livre_perto(c.global_position + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.9), func():
						estado = "anotando"
						_tempo = float(funcao_dados.get("tempo_anotar", 1.5)) * _mult_tempo())
				elif not andando:
					_cuidar_sobras()
		"indo_anotar":
			_rotulo.text = _titulo() + "\n✎"
			if not _cliente_valido(["balcao"]) or (not andando and not _ao_chegar.is_valid()):
				_largar()
		"anotando":
			_rotulo.text = _titulo() + "\n✎"
			if not _cliente_valido(["balcao"]):
				_largar()
			elif _tempo <= 0.0:
				if not sabe_fazer(cliente.pedido):
					loja.anotar_pedido(cliente, "atendente")
					_largar()
					return
				Eventos.avisar(Dados.t("gr_colega_anotou", {"quem": nome(), "n": cliente.numero}), "info")
				loja.anotar_pedido(cliente, "funcionario")
				_tentar_cozinhar()
		"entregando":
			_rotulo.text = _titulo() + ("\n#%d" % cliente.numero if is_instance_valid(cliente) else "")
			if not _cliente_valido(["esperando"]) or (not andando and not _ao_chegar.is_valid()):
				_lanche_mao = {}
				_largar()
		"sem_estoque":
			_rotulo.text = _titulo() + "\n!"
			if not _cliente_valido(["esperando"]):
				_largar()
			elif _tempo <= 0.0 and not _buscar_caixa(_falta_no_prato(cliente.pedido)):
				_trocar_de_pedido()
				_tentar_cozinhar()
		"preparando":
			_rotulo.text = _titulo() + ("\n!" if _faltou != "" else "\n♪" if Carreira.traits(dados).has("cantor") else "\n#%d" % cliente.numero if is_instance_valid(cliente) else "")
			if not _cliente_valido(["esperando"]):
				_desistir_do_pedido()
			elif not andando:
				_preparar(delta)
		"dormindo":
			_rotulo.text = _titulo() + "\nZzz"
			if _tempo <= 0.0:
				acordar()


## O que está faltando pra ele seguir ("" = nada). O HUD mostra na linha do pedido.
func faltando() -> String:
	return _faltou if _faltou != "" else (_falta_no_prato(cliente.pedido) if estado == "sem_estoque" and is_instance_valid(cliente) else "")


func _cobre_o_balcao() -> bool:
	return loja.voce_longe() and not ["atendente", "garcom", "gerente"].any(func(f): return loja.tem_funcao(f))


## Está tocando algum pedido agora? (Loja._fim_do_expediente) Esperando ingrediente ou parado não conta.
func ocupado() -> bool:
	return _repondo != "" or (estado == "preparando" and _faltou == "") \
		or estado in ["anotando", "indo_anotar", "entregando", "buscando", "servindo", "pegando_extra", "levando", "buscando_caixa", "levando_caixa", "repondo"]


# --- Com você longe, o cozinheiro se vira ----------------------------------------------------------------

var _repondo := ""  # ingrediente que ele foi buscar na geladeira
var _caixa_na_mao := false
var _lanche_mao: Dictionary = {}  # prato que ele mesmo está levando


## Acabou na bancada e tem caixa guardada: sem gerente e sem você por perto, ele mesmo busca. true = foi.
func _buscar_caixa(ing: String) -> bool:
	if ing == "" or not loja.voce_longe() or loja.tem_funcao("gerente") or int(Jogo.estoque_reserva.get(ing, 0)) <= 0 \
			or loja.funcionarios_nos.any(func(f): return is_instance_valid(f) and f != self and f._repondo == ing):
		return false
	var g: ObjetoLoja = null
	for o in loja.pecas:
		if is_instance_valid(o) and o is Geladeira and not o.is_queued_for_deletion():
			g = o
			break
	if g == null or loja.onde_abastece() == null:
		return false
	_repondo = ing
	_ir(_ponto_de(g), func():
		_caixa_na_mao = Jogo.tirar_caixa_da_reserva(ing)
		if _caixa_na_mao:
			_ir(_ponto_de(loja.onde_abastece()), func():
				Jogo.repor_estacao(ing)
				_caixa_na_mao = false
				_repondo = ""
				Visuais.tocar("repor", -4.0)))
	return true


## Largou a caixa no caminho (acabou o turno, mudou a loja): ela volta pra geladeira.
func _soltar_caixa() -> void:
	if _caixa_na_mao:
		Jogo.devolver_caixa_a_reserva(_repondo)
	_caixa_na_mao = false
	_repondo = ""


## Prato pronto na janela e ninguém no salão pra levar: com você longe, ele mesmo leva. true = foi.
func _levar_da_janela() -> bool:
	if loja.lanches_prontos.is_empty() or not loja.voce_longe() or ["garcom", "atendente", "gerente"].any(func(f): return loja.tem_funcao(f)):
		return false
	for l in loja.lanches_prontos:
		if not is_instance_valid(l) or (l.has_meta("garcom") and is_instance_valid(l.get_meta("garcom"))):
			continue
		var c := _quem_espera(int(l.lanche.get("numero", 0)))
		if c == null:
			continue
		l.set_meta("garcom", self)
		cliente = c
		estado = "entregando"
		_ir(l.global_position * Vector3(1, 0, 1) if loja.janela_entrega() == null else _ponto_de(loja.janela_entrega()), _pegou_da_janela.bind(l))
		return true
	return false


func _quem_espera(numero: int) -> Cliente:
	for c in loja.esperando:
		if is_instance_valid(c) and c.numero == numero and c.estado == "esperando":
			return c
	return loja.quem_recebe_de_fora(numero)


func _pegou_da_janela(l: LanchePronto) -> void:
	if not is_instance_valid(l) or not loja.lanches_prontos.has(l) or not _cliente_valido(["esperando"]):
		if is_instance_valid(l):
			l.remove_meta("garcom")
		_largar()
		return
	_lanche_mao = l.lanche.duplicate()
	loja.lanche_pronto_retirado(l)
	if cliente.pedido.bebida != "" and str(_lanche_mao.get("bebida", "")) == "" and is_instance_valid(loja.maquina_do_sabor(cliente.pedido.bebida)) \
			and Bebidas.gastar_da_equipe(cliente.pedido.bebida):
		_lanche_mao["bebida"] = cliente.pedido.bebida
	if cliente.pedido.extra != "" and str(_lanche_mao.get("extra", "")) == "" and is_instance_valid(loja.estacao_do_extra(cliente.pedido.extra)):
		_lanche_mao["extra"] = str(loja.estacao_do_extra(cliente.pedido.extra).tirar(cliente.pedido.extra).get("item", ""))
	var onde: Vector3 = cliente.assento["pos"] if not cliente.assento.is_empty() and not cliente.sentado else cliente.global_position
	var de := (global_position - onde) * Vector3(1, 0, 1)
	_ir(_no_chao(onde + (de.normalized() if de.length() > 0.01 else Vector3.BACK) * 0.8), func():
		var l2 := _lanche_mao
		_lanche_mao = {}
		if _cliente_valido(["esperando"]):
			cliente.receber_lanche(l2, float(l2.get("gorjeta_mult", 1.0)))
		_largar())


func _parado_fazendo() -> bool:
	return _montar >= 0.0 or estado == "anotando" or (_pizza != null and is_instance_valid(_pizza.bancada) and _pizza.bancada.cozinheiro == self)


func _cliente_valido(estados: Array) -> bool:
	return is_instance_valid(cliente) and estados.has(cliente.estado)


func _largar() -> void:
	if is_instance_valid(cliente):
		cliente.reservado = false
	cliente = null
	estado = "livre"
	_carnes.clear()
	_faltam.clear()
	_peixe_quer = 0
	_pontos.clear()
	_fritas = ""
	_quer_fritas = false
	_montar = -1.0
	_cortar = -1.0
	_palitos = false
	_pronto = false
	_faltou = ""
	postos.clear()
	aguarda = ""
	_soltar_estacao()
	# _segurando fica: o que está na mão (queimado) ainda vai pro lixo


## Saiu da loja (demitido, fim do jogo): o que era dele no fogo passa a ser do jogador.
func _exit_tree() -> void:
	if loja == null:
		return
	_soltar_estacao()
	_soltar_fogo()


func _soltar_fogo() -> void:
	for st in _fogos():
		for c in st.carnes:
			if c.get("dono") == self:
				c["dono"] = null
	for fr in _fritadeiras():
		for cesto in fr.cestos:
			if cesto["dono"] == self:
				cesto["dono"] = null
	_sobras.clear()


## Todas as chapas e fogões da loja: funcionam igual, com lugares e lados.
func _fogos() -> Array:
	return PostosTrabalho.de(loja, "chapa") + PostosTrabalho.de(loja, "fogao")


func _fritadeiras() -> Array:
	return PostosTrabalho.de(loja, "fritadeira")


## A chapa ou o fogão onde está essa carne (null: tiraram, ou o móvel foi vendido).
func _fogo_de(c: Dictionary) -> Chapa:
	for papel in ["chapa", "fogao"]:
		for o in PostosTrabalho.com_papel(loja, papel):
			if is_instance_valid(o) and o is Chapa and not o.is_queued_for_deletion() and (o as Chapa).carnes.has(c):
				return o
	return null


# --- O posto de cada um: qual peça ele usa quando há mais de uma -----------------------------------------

## A peça desse tipo que é dele agora (reserva a melhor); null se todas estão cheias de gente: espera a vez.
func _posto(tipo: String) -> ObjetoLoja:
	var tem: Variant = postos.get(tipo)
	if PostosTrabalho.serve(tem):
		# lotou de comida e ele não tem nada lá: procura outra
		if PostosTrabalho.lugares_livres(tem) > 0 or _tem_coisa_em(tem):
			return tem
	postos.erase(tipo)
	var nova := PostosTrabalho.escolher(loja, self, tipo)
	if nova == null:
		aguarda = tipo
		return null
	if aguarda == tipo:
		aguarda = ""
	postos[tipo] = nova
	return nova


func _tem_coisa_em(o: ObjetoLoja) -> bool:
	if o is Fritadeira:
		return (o as Fritadeira).cestos.any(func(c): return c["dono"] == self)
	return o is Chapa and (o as Chapa).carnes.any(func(c): return c.get("dono") == self)


## Larga os postos em que já não tem o que fazer: outro pode usar.
func _rever_postos() -> void:
	aguarda = ""
	for tipo: String in postos.keys():
		var o: Variant = postos[tipo]
		if not PostosTrabalho.serve(o):
			postos.erase(tipo)
		elif tipo in ["chapa", "fogao"] and not _tem_coisa_em(o) and not _faltam.keys().any(func(i): return int(_faltam[i]) > 0 and Proteina.onde(i) == tipo):
			postos.erase(tipo)
		elif tipo == "fritadeira" and not _tem_coisa_em(o) and _peixe_quer <= 0 and (not _quer_fritas or _fritas != ""):
			postos.erase(tipo)
		elif tipo == "bancada" and _pronto:
			postos.erase(tipo)


## O móvel em que o jogador fixou ele (Operacao.fixar_posto), se está na loja.
func meu_posto() -> ObjetoLoja:
	var marca := str(dados.get("posto", ""))
	if marca != "":
		for o in loja.pecas:
			if PostosTrabalho.serve(o) and str((o.get_meta("dados", {}) as Dictionary).get("marca", "")) == marca:
				return o
	return null


## Onde se fica pra usar a peça (na chapa, do lado que não atrapalha o jogador).
func ponto_de_uso(o: ObjetoLoja) -> Vector3:
	return _ponto_fogo(o)


func _ponto_fogo(st: ObjetoLoja) -> Vector3:
	return _no_chao(loja.ponto_da_peca(st, "ponto_uso_2")) if st is Chapa and not st is Fogao else _ponto_de(st)


## Pedido anotado que ninguém está fazendo: quem tem uma estação do chef como posto pega primeiro os pratos dela.
## Primeiro os que têm tudo na estação: um pedido sem ingrediente não segura a fila inteira.
func _proximo_pedido() -> Cliente:
	var com_tudo := _pedido_pra_mim(func(p: Pedido): return sabe_fazer(p) and _falta_no_prato(p) == "")
	return com_tudo if com_tudo != null else _pedido_pra_mim(sabe_fazer)


func _pedido_pra_mim(serve: Callable) -> Cliente:
	var meu := meu_posto()
	if meu is BancadaPizza or meu is FornoPizza:
		var de_pizza: Cliente = loja.pedido_sem_cozinheiro(func(p: Pedido): return PizzaVisual.eh_receita(p.receita) and serve.call(p))
		if de_pizza != null:
			return de_pizza
	var est := meu as EstacaoChef
	if est != null:
		var dela: Cliente = loja.pedido_sem_cozinheiro(func(p: Pedido):
			return PratosChef.eh_receita(p.receita) and PratosChef.estacao_da_receita(p.receita) == est.id_peca and serve.call(p))
		if dela != null:
			return dela
	return loja.pedido_sem_cozinheiro(serve)


## Parado esperando ingrediente, com outro pedido que dá pra fazer agora: devolve este pra fila (o freguês continua
## esperando, e o jogador pode assumir) e pega o outro.
func _trocar_de_pedido() -> void:
	if _falta_no_prato(cliente.pedido) == "":
		return
	var outro := _pedido_pra_mim(func(p: Pedido): return sabe_fazer(p) and _falta_no_prato(p) == "")
	if outro == null:
		return
	cliente.pedido.responsavel = "atendente"
	loja.tickets.append(cliente.pedido)
	_largar()
	_pegar_pedido(outro)


func _pegar_pedido(c: Cliente) -> void:
	cliente = c
	cliente.pedido.responsavel = "funcionario"
	loja.tickets.erase(cliente.pedido)
	Eventos.pedidos_mudaram.emit()
	_rota.clear()
	_ao_chegar = Callable()


## A loja mudou de arrumação com ele andando pra um equipamento: decide de novo pra onde vai.
func rever_caminho() -> void:
	if estado == "preparando" and not _rota.is_empty():
		_rota.clear()
		_ao_chegar = Callable()


## Vira ou tira uma peça dele (carne, frango, linguiça). Do pedido atual: no ponto vai pro lanche,
## queimada pro lixo (e ele põe outra). Sobra de pedido abandonado: tirada, vai pro lixo.
func _mexer_na_carne(c: Dictionary) -> void:
	var ing := str(c.get("ing", "carne"))
	var st := _fogo_de(c)
	if st == null:
		return
	if st.precisa_virar(c):
		st.virar(c)
		return
	if st.ponto(c) == "cru":
		return
	var p := str(st.tirar(c)["ponto"])
	if _sobras.has(c):
		_sobras.erase(c)
		_segurando = "carne"
		return
	_carnes.erase(c)
	if p == "queimado":
		_faltam[ing] = int(_faltam.get(ing, 0)) + 1
		_segurando = "carne"
		Eventos.avisar(Dados.t("aviso_funcionario_queimou", {"nome": nome()}), "ruim")
	else:
		_pontos.append(p)


## Tira o que ficou pronto (ou queimou) num cesto dele. Batata: as fritas do pedido, ou lixo se o
## pedido não quer. Peixe: vai pro lanche se o pedido ainda precisa, senão lixo.
func _tirar_do_cesto(fr: Fritadeira) -> void:
	var i := fr.mais_urgente(self) if PostosTrabalho.serve(fr) else -1
	if i < 0 or i >= fr.cestos.size() or fr.cestos[i]["dono"] != self or fr.ponto(i) == "cru":
		return
	var item := str(fr.cestos[i]["item"])
	var p := str(fr.tirar(i)["ponto"])
	if item == "peixe":
		if p == "queimado" or _peixe_quer <= 0:
			_segurando = "carne"
			if p == "queimado" and _peixe_quer > 0:
				Eventos.avisar(Dados.t("aviso_funcionario_queimou", {"nome": nome()}), "ruim")
		else:
			_peixe_quer -= 1
			_pontos.append(p)
	else:
		if p == "queimado" or not _quer_fritas or _fritas != "":
			_segurando = "fritas"
		else:
			_fritas = p


## Peixes que ainda precisam entrar na fritadeira (os que já estão nos cestos dele contam).
func _peixes_faltam() -> int:
	var no_cesto := 0
	for fr in _fritadeiras():
		for cesto in fr.cestos:
			if cesto["fritando"] and cesto["dono"] == self and cesto["item"] == "peixe":
				no_cesto += 1
	return _peixe_quer - no_cesto


## Tem batata dele fritando em algum cesto?
func _batata_no_oleo() -> bool:
	return _fritadeiras().any(func(fr): return fr.cesto_de(self, "batata") >= 0)


## A fritadeira com alguma coisa dele pra tirar já (null = nenhuma).
func _fritadeira_urgente() -> Fritadeira:
	for fr: Fritadeira in _fritadeiras():
		if fr.mais_urgente(self) >= 0:
			return fr
	return null


## A carne dele que mais precisa de alguém, em qualquer chapa ou fogão: {c, st} ({} = nada pra fazer).
func _carne_urgente() -> Dictionary:
	var melhor := {}
	for st: Chapa in _fogos():
		var c := st.mais_urgente(self)
		if not c.is_empty() and (melhor.is_empty() or st.tempo_ate_queimar(c) < (melhor["st"] as Chapa).tempo_ate_queimar(melhor["c"])):
			melhor = {"c": c, "st": st}
	return melhor


## Dá pra fazer esse pedido com o que a loja tem? (frango/linguiça pedem fogão; peixe, fritadeira)
func sabe_fazer(pedido: Pedido) -> bool:
	if bool(Dados.ramo(Jogo.ramo).get("cardapio", {}).get(pedido.receita, {}).get("drink", false)) != (str(dados.get("funcao", "")) == "bartender"):
		return false  # drink é do bar, petisco é do fogo
	if PizzaVisual.eh_receita(pedido.receita):
		return Pizzaiolo.tem_onde(loja)
	if PratosChef.eh_receita(pedido.receita):
		var est := _estacao_livre(pedido.receita)
		return aprendeu(pedido.receita) and est != null and est.falta(pedido.receita) == ""
	# cachorro-quente, asinhas e pastel: a salsicha vai pro fogão; o resto ele faz na bancada (mais devagar)
	for ing in pedido.esperado(Dados.ramo(Jogo.ramo)):
		if Proteina.eh(ing) and PostosTrabalho.de(loja, Proteina.onde(ing)).is_empty():
			return false
	return true


# --- Pratos do chef e das Cozinhas do Mundo -----------------------------------------------------

## Ele aprende olhando você: com a 1ª estrela de maestria o prato já pode ficar com ele.
## Asinhas com molho dependem do balde que sai da fritadeira na mão do jogador: essas não.
static func aprendeu(receita: String) -> bool:
	return PratosChef.tipo_da_receita(receita) != "asinhas_molho" and Cardapio.estrelas(receita) >= 1


## A estação dessa receita, se ninguém estiver usando.
func _estacao_livre(receita: String) -> EstacaoChef:
	var est: EstacaoChef = loja.estacoes.get(PratosChef.estacao_da_receita(receita))
	if not is_instance_valid(est):
		return null
	if est.livre_pra(self):
		return est
	for o in loja.pecas:
		if o is EstacaoChef and o.id_peca == est.id_peca and (o as EstacaoChef).livre_pra(self):
			return o
	return null


func _soltar_estacao() -> void:
	if is_instance_valid(_chef) and _chef.cozinheiro == self:
		_chef.cozinheiro = null
		if not _chef.preparo.is_empty():
			_chef.descartar()
	_chef = null
	_prato = {}
	if _pizza != null:
		_pizza.soltar()
		_pizza = null


## Falta alguma coisa pra esse pedido? "" = tem tudo.
func _falta_no_prato(pedido: Pedido) -> String:
	var conta := Pedido.contar(pedido.esperado(Dados.ramo(Jogo.ramo)) + (["batata"] if pedido.fritas and not PratosChef.eh_receita(pedido.receita) and not PizzaVisual.eh_receita(pedido.receita) else []))
	for ing in conta:
		if not Jogo.tem_na_estacao(ing, 1 if ing == "asinha" else int(conta[ing])):  # uma unidade de asinha enche o balde
			return ing
	return ""


## Faz passo por passo na estação de verdade: quem passa vê o prato andando. Sai bem feito, não perfeito:
## a nota máxima (e a gorjeta dela) continua sendo de quem joga os minijogos.
func _preparar_chef(delta: float) -> void:
	if not _prato.is_empty():
		var janela: ObjetoLoja = loja.janela_entrega()
		_ir(_ponto_de(janela) if janela != null else _ponto_de(loja.onde_abastece()), func():
			if _cliente_valido(["esperando"]):
				Embalagens.equipe(loja, _prato, cliente.pedido)
				loja.deixar_lanche_pronto(_prato)
				Carreira.fez(dados, "prato_chef")
			_largar())
		return
	var receita: String = cliente.pedido.receita
	if not is_instance_valid(_chef):
		_chef = null
		_largar()
		return
	if _montar < 0.0:
		_ir(_ponto_de(_chef), func():
			if _chef.preparo.is_empty() and _chef.suja >= 1.0:  # tampo imundo: primeiro o pano
				_passar_pano(_chef, true)
				_montar = float(funcao_dados.get("tempo_passo_chef", 2.6)) * 1.6
				return
			if _chef.preparo.is_empty() and loja is LojaQuiosque:
				(loja as LojaQuiosque).copos.garantir(receita)
			if _chef.preparo.is_empty() and not _chef.comecar(receita):
				_soltar_estacao()
				estado = "sem_estoque"
				_tempo = 1.0
				return
			_montar = float(funcao_dados.get("tempo_passo_chef", 2.6)) * _mult_oficio("preparo") * float(loja.fluxo.get("mult", 1.0)))
		return
	_montar -= delta
	if _montar > 0.0:
		return
	_montar = -1.0
	if _chef.preparo.is_empty():
		return  # estava só limpando: agora começa o prato
	var passo := _chef.passo_atual()
	Visuais.tocar(str(SOM_PASSO.get(passo, "colherada_prato")), -10.0)
	Efeitos.rajada(_chef, _chef.to_global(EstacaoChef.BOCA + Vector3(0, 0.12, 0)), Color("#FFFFFF", 0.6), 10, 0.02, 0.4, 0.8, 0.5)
	var erra := _erra()
	if passo in ["fritar", "grelha"]:
		_chef.preparo["pontos"].append("ponto")
	elif passo == "crocante":
		for t in _chef.preparo["tiras"]:
			t["fora"] = "ponto"
			_chef.preparo["pontos"].append("ponto")
	if int(_chef.preparo["passo"]) == (_chef.preparo["passos"] as Array).size() - 1:  # fecha o prato: entra o que faltava
		var falta := Pedido.contar(cliente.pedido.esperado(Dados.ramo(Jogo.ramo)))
		for ing in _chef.montagem:
			falta[ing] = int(falta.get(ing, 0)) - 1
		for ing in falta:
			for k in maxi(0, int(falta[ing])):
				_chef.por(ing)
	_chef.passar("torto" if erra else ("perfeito" if _rng.randf() < 0.004 * Carreira.atributo(dados, "precisao") + 0.02 * (Carreira.nivel(dados) - 1) else "bom"))
	if _chef.pode_servir():
		_prato = _chef.servir()
		_prato["numero"] = cliente.numero
		_prato["gorjeta_mult"] = float(_prato.get("gorjeta_mult", 1.0)) * float(trait_dados.get("gorjeta_mult", 1.0)) * Carreira.mult_gorjeta(dados)
		_chef.cozinheiro = null


## Esquece sobras que não estão mais no fogo (o jogador mexeu, o dia acabou...).
func _conferir_sobras() -> void:
	_sobras = _sobras.filter(func(c): return _fogo_de(c) != null and c.get("dono") == self)


var _pano := false  # esfregando a própria bancada


func _passar_pano(est: EstacaoChef, na_hora := false) -> void:
	if not is_instance_valid(est) or _pano:
		return
	Visuais.tocar_em("esfregar", global_position, -8.0)
	if not na_hora:
		_pano = true
		await get_tree().create_timer(float(funcao_dados.get("tempo_passo_chef", 2.6)) * 1.6 * _mult_oficio("preparo")).timeout
		_pano = false
		if not is_instance_valid(est) or not est.livre_pra(self) or est.suja <= 0.0:
			return
	est.suja = 0.0
	Carreira.fez(dados, "esfregar")


## Bartender sem pedido lava os copos do bar, um por um, até chegar alguém.
func _lavar_copos() -> void:
	_pano = true
	while is_instance_valid(loja.pia) and loja.pia.copos > 0 and not loja.pia.lavando and estado == "livre":
		await loja.pia.lavar(true)
		Carreira.fez(dados, "esfregar")
	_pano = false


## Sem pedido: cuida das sobras (vira, tira o que ficou pronto/queimou e joga fora). true se foi fazer algo.
func _cuidar_sobras() -> bool:
	if _pano:
		return true
	for o in loja.pecas:  # quiosque: bancada pedindo pano e ninguém esperando prato dela
		if is_instance_valid(o) and o is EstacaoChef and o.suja >= EstacaoChef.PEDE_PANO and o.pede_pano() and o.livre_pra(self) and (o.id_peca == "bar_praia") == (str(dados.get("funcao", "")) == "bartender"):
			_ir(_ponto_de(o), _passar_pano.bind(o))
			return true
	if str(dados.get("funcao", "")) == "bartender" and is_instance_valid(loja.pia) and loja.pia.copos > 0 and not loja.pia.lavando:
		_ir(_ponto_de(loja.pia), _lavar_copos)
		return true
	if _segurando != "":
		_ir(_ponto_de(loja.lixeira), func():
			loja.lixeira.jogar_fora()
			_segurando = "")
		return true
	_conferir_sobras()
	var u := _carne_urgente()
	if not u.is_empty():
		_ir(_ponto_fogo(u["st"]), _mexer_na_carne.bind(u["c"]))
		return true
	var fr := _fritadeira_urgente()
	if fr != null:
		_ir(_ponto_de(fr), _tirar_do_cesto.bind(fr))
		return true
	var pz := Pizzaiolo.sobra_pronta(loja)
	if not pz.is_empty():
		_ir(_ponto_de(pz["forno"]), func():
			if PostosTrabalho.serve(pz["forno"]) and pz["forno"].pizzas.has(pz["entrada"]):
				pz["forno"].tirar(pz["entrada"])
				_segurando = "carne")
		return true
	return false


## Estado do preparo em uma linha (pra testes e depuração).
func diagnostico() -> String:
	return "[%s cliente=%s faltam=%s carnes=%d peixe_quer=%d pontos=%s fritas=%s/%s palitos=%s cortar=%.1f montar=%.1f pronto=%s rota=%d espera=%.1f pos=%s]" % [
		estado, cliente.estado if is_instance_valid(cliente) else "-", _faltam, _carnes.size(), _peixe_quer, _pontos,
		_quer_fritas, _fritas, _palitos, _cortar, _montar, _pronto, _rota.size(), _espera, global_position] \
		+ " postos: " + str(postos.keys()) + (" espera " + aguarda if aguarda != "" else "") \
		+ ("" if loja.chapa == null else " chapa: " + str(loja.chapa.carnes.map(func(c): return "%s lados=%s baixo=%d virando=%s meu=%s" % [
			loja.chapa.ponto(c), c["lados"], int(c["baixo"]), c["virando"], c.get("dono") == self])))


## O cliente foi embora no meio: o que está no fogo continua dele (sobras pro próximo pedido);
## o que está nos cestos também (ele tira quando ficar pronto). O que estava na mão queimado vai pro lixo.
func _desistir_do_pedido() -> void:
	_sobras.append_array(_carnes)
	_carnes.clear()
	_peixe_quer = 0
	_faltam.clear()
	_rota.clear()
	_largar()


func _tentar_cozinhar() -> void:
	if PizzaVisual.eh_receita(cliente.pedido.receita):
		var acabou := _falta_no_prato(cliente.pedido)
		if acabou != "" or not Pizzaiolo.tem_onde(loja):
			if acabou != "" and estado != "sem_estoque":
				Eventos.avisar(Dados.t("aviso_funcionario_sem_estoque", {"nome": nome(), "ing": Dados.nome_ingrediente(acabou).to_lower()}), "ruim")
			estado = "sem_estoque"
			_tempo = 1.0
			return
		estado = "preparando"
		_pizza = Pizzaiolo.new(self)
		return
	if PratosChef.eh_receita(cliente.pedido.receita):
		var falta_ing := _falta_no_prato(cliente.pedido)
		var est := _estacao_livre(cliente.pedido.receita)
		if est == null or falta_ing != "":
			if falta_ing != "" and estado != "sem_estoque":
				Eventos.avisar(Dados.t("aviso_funcionario_sem_estoque", {"nome": nome(), "ing": Dados.nome_ingrediente(falta_ing).to_lower()}), "ruim")
			estado = "sem_estoque"
			_tempo = 1.0
			return
		_chef = est
		_chef.cozinheiro = self
		_montar = -1.0
		estado = "preparando"
		return
	var precisa := cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	if cliente.pedido.fritas:
		precisa.append("batata")
	var conta := Pedido.contar(precisa)
	var tem_oleo := not _fritadeiras().is_empty()
	# aproveita as sobras: o que é dele e já está no fogo ou nos cestos
	_conferir_sobras()
	var falta := conta.duplicate()
	var aproveita: Array = []
	for ing in conta:
		if Proteina.eh(ing) and ing != "peixe":
			var mesmas := _sobras.filter(func(c): return str(c.get("ing", "carne")) == ing)
			# as que não queimaram primeiro
			mesmas.sort_custom(func(a, b): return _fogo_de(a).ponto(a) != "queimado" and _fogo_de(b).ponto(b) == "queimado")
			var n := mini(int(conta[ing]), mesmas.size())
			for k in n:
				aproveita.append(mesmas[k])
			falta[ing] = int(conta[ing]) - n
	if conta.has("peixe") and tem_oleo:
		var antes := _peixe_quer
		_peixe_quer = int(conta["peixe"])
		falta["peixe"] = maxi(0, _peixes_faltam())
		_peixe_quer = antes
	if conta.has("batata") and _batata_no_oleo():
		falta.erase("batata")
	if falta.has("asinha"):
		falta["asinha"] = 1  # uma unidade do estoque já é a porção do balde, igual quando você faz
	for ing in falta:
		if int(falta[ing]) > 0 and not Jogo.tem_na_estacao(ing, int(falta[ing])):
			if estado != "sem_estoque":
				Eventos.avisar(Dados.t("aviso_funcionario_sem_estoque",
					{"nome": nome(), "ing": Dados.nome_ingrediente(ing).to_lower()}), "ruim")
			estado = "sem_estoque"
			_tempo = 1.0
			return
	# o que vai pro fogo sai do estoque quando entra no fogo; o resto, agora
	for ing in conta:
		if not Proteina.eh(ing) and ing != "batata":
			Jogo.usar_da_estacao(ing, 1 if ing == "asinha" else int(conta[ing]))
			if _rng.randf() < Carreira.chance_economia(dados):  # organizado: aproveita a ponta, rende mais um
				Jogo.estoque_estacao[ing] = int(Jogo.estoque_estacao.get(ing, 0)) + 1
				dados["economizou"] = int(dados.get("economizou", 0)) + 1
	estado = "preparando"
	_carnes.clear()
	_pontos.clear()
	_faltam.clear()
	for c in aproveita:
		_sobras.erase(c)
		_carnes.append(c)
	for ing in conta:
		if Proteina.eh(ing) and ing != "peixe":
			_faltam[ing] = int(falta.get(ing, 0))
	_peixe_quer = int(conta.get("peixe", 0))
	_quer_fritas = cliente.pedido.fritas and tem_oleo
	_fritas = ""
	_montar = -1.0
	_cortar = -1.0
	_palitos = false
	_pronto = false


## Acabou o ingrediente no meio do preparo (outro usou o último): espera chegar mais sem largar o que já fez.
func _esperar_ingrediente(ing: String) -> void:
	_espera = 1.0
	if _buscar_caixa(ing):
		return
	if _faltou == ing:
		return
	_faltou = ing
	Eventos.avisar(Dados.t("aviso_funcionario_sem_estoque", {"nome": nome(), "ing": Dados.nome_ingrediente(ing).to_lower()}), "ruim")


## Decide o próximo passo do preparo e vai até a estação (a ação acontece ao chegar).
func _preparar(delta: float) -> void:
	if _pizza != null:
		_pizza.passo(delta)
		return
	if _chef != null or not _prato.is_empty():
		_preparar_chef(delta)
		return
	if _espera > 0.0:
		_espera -= delta
		return
	_rever_postos()
	# algo queimado na mão: lixo
	if _segurando != "":
		_ir(_ponto_de(loja.lixeira), func():
			loja.lixeira.jogar_fora()
			_segurando = "")
		return
	# peças dele que sumiram do fogo (o jogador mexeu?): repõe
	for c in _carnes.duplicate():
		var ing := str(c.get("ing", "carne"))
		if _fogo_de(c) == null:
			_carnes.erase(c)
			_faltam[ing] = int(_faltam.get(ing, 0)) + 1
	# chapa e fogão: tirar/virar o que precisa (distraído demora um pouco, uma vez por peça)
	var urgente := _carne_urgente()
	if not urgente.is_empty():
		var c: Dictionary = urgente["c"]
		if not c.get("distraiu", false):
			c["distraiu"] = true
			if _erra():
				_espera = _rng.randf_range(4.0, 9.0)
				return
		_ir(_ponto_fogo(urgente["st"]), _mexer_na_carne.bind(c))
		return
	# fritadeira: o que ficou pronto (ou queimou) nos cestos dele sai do óleo
	var no_ponto := _fritadeira_urgente()
	if no_ponto != null:
		_ir(_ponto_de(no_ponto), _tirar_do_cesto.bind(no_ponto))
		return
	# põe no fogo o que falta (carne na chapa, frango e linguiça no fogão)
	for ing in _faltam:
		if int(_faltam[ing]) <= 0:
			continue
		var st := _posto(Proteina.onde(ing)) as Chapa
		if st == null or st.lugar_livre() < 0:
			continue
		if not Jogo.tem_na_estacao(ing):
			_esperar_ingrediente(ing)
			return
		_faltou = ""
		_ir(_ponto_fogo(st), _por_no_fogo.bind(str(ing)))
		return
	# peixe empanado no cesto
	if _peixes_faltam() > 0 and not _fritadeiras().is_empty():
		var fr := _posto("fritadeira") as Fritadeira
		if fr != null and fr.cesto_livre() >= 0:
			if not Jogo.tem_na_estacao("peixe"):
				_esperar_ingrediente("peixe")
				return
			_faltou = ""
			_ir(_ponto_de(fr), func():
				var minha: Variant = postos.get("fritadeira")
				if _peixes_faltam() > 0 and PostosTrabalho.serve(minha):
					(minha as Fritadeira).por_peixe(self))
			return
	# fritas: corta a batata na bancada (faquinha) e leva os palitos pro cesto
	if _quer_fritas and _fritas == "" and not _fritadeiras().is_empty() and not _batata_no_oleo():
		if not _palitos:
			if _cortar < 0.0:
				if not Jogo.tem_na_estacao("batata"):
					_esperar_ingrediente("batata")
					return
				_faltou = ""
				var tabua := _posto("bancada")
				if tabua == null:
					_esperar_a_vez()
					return
				_ir(_ponto_de(tabua), func():
					if _cortar < 0.0 and Jogo.usar_da_estacao("batata"):
						_cortar = TEMPO_CORTAR * _mult_oficio("preparo")
						Visuais.tocar("cortar"))
				return
			_cortar -= delta
			if _cortar <= 0.0:
				_cortar = -1.0
				_palitos = true
				postos.erase("bancada")
			return
		var fr := _posto("fritadeira") as Fritadeira
		if fr != null and fr.cesto_livre() >= 0:
			_ir(_ponto_de(fr), func():
				var minha: Variant = postos.get("fritadeira")
				if _palitos and PostosTrabalho.serve(minha) and (minha as Fritadeira).por_batata(self, false):
					_palitos = false)
			return
	# tudo pronto: monta na bancada e leva pra janela
	var faltam_fogo := _faltam.values().any(func(n): return int(n) > 0)
	var tudo := not faltam_fogo and _carnes.is_empty() and _peixe_quer <= 0 \
		and (not _quer_fritas or _fritas != "")
	if not tudo:
		_esperar_a_vez()
		return
	if not _pronto:
		if _montar < 0.0:
			var mesa := _posto("bancada")
			if mesa == null:
				_esperar_a_vez()
				return
			_ir(_ponto_de(mesa), func():
				_montar = float(funcao_dados.get("tempo_montar", 3.0)) * _mult_oficio("preparo") \
					* float(loja.fluxo.get("mult", 1.0)) \
					* (1.8 if _cliente_valido(["esperando"]) and Pratos.eh_novo(cliente.pedido.receita) else 1.0))  # cozinha bem montada: monta mais rápido
			return
		_montar -= delta
		if _montar <= 0.0:
			_montar = -1.0
			_pronto = true
			postos.erase("bancada")
		return
	var janela: ObjetoLoja = loja.janela_entrega()
	var destino := _ponto_de(janela) if janela != null else _ponto_de(loja.onde_abastece())
	_ir(destino, func():
		if _cliente_valido(["esperando"]):
			var feito := _fazer_lanche()
			Embalagens.equipe(loja, feito, cliente.pedido)
			loja.deixar_lanche_pronto(feito)
			Carreira.fez(dados, "lanche")
			cliente.reservado = false
		_largar())


## Põe uma peça na chapa ou no fogão que ele reservou (se ainda estiver lá).
func _por_no_fogo(ing: String) -> void:
	var st: Variant = postos.get(Proteina.onde(ing))
	if PostosTrabalho.serve(st) and int(_faltam.get(ing, 0)) > 0 and (st as Chapa).colocar_carne(self, ing):
		_carnes.append((st as Chapa).carnes[-1])
		_faltam[ing] = int(_faltam[ing]) - 1


## Nada pra fazer agora: espera perto da chapa (a dele, se tem uma reservada).
func _esperar_a_vez() -> void:
	var st: Variant = postos.get("chapa")
	_ir(_ponto_fogo(st) if PostosTrabalho.serve(st) else _ponto_chapa(), func(): pass)


func _fazer_lanche() -> Dictionary:
	var ingredientes: Array = cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	if _erra(0.5) and ingredientes.size() > 2:
		ingredientes.remove_at(ingredientes.size() - 1)  # desastrado: esquece o último
	var lanche := {"tipo": "lanche", "ingredientes": ingredientes, "pontos_carne": _pontos.duplicate(),
		"fritas": _fritas, "numero": cliente.numero, "gorjeta_mult": float(trait_dados.get("gorjeta_mult", 1.0)) * Carreira.mult_gorjeta(dados)}
	var prato := str(Dados.ramo(Jogo.ramo).get("cardapio", {}).get(cliente.pedido.receita, {}).get("prato", ""))
	if prato != "":
		lanche["prato"] = prato
	return lanche


# --- Andando pela cozinha -----------------------------------------------------------

func _ponto_chapa() -> Vector3:
	if loja.chapa != null:
		return _no_chao(loja.ponto_da_peca(loja.chapa, "ponto_uso_2"))
	var bar := str(dados.get("funcao", "")) == "bartender"
	for id: String in loja.estacoes:  # o bartender espera no bar; o cozinheiro, no fogo
		if (id == "bar_praia") == bar:
			return _ponto_de(loja.estacoes[id])
	return _ponto_de(loja.onde_abastece())


## Onde ficar pra usar a peça: o Empty ponto_uso dela, ou na frente.
func _ponto_de(obj: ObjetoLoja) -> Vector3:
	var pontos: Dictionary = Dados.peca(obj.id_peca).get("pontos", {})
	if pontos.has("ponto_uso") or obj.visual.find_child("ponto_uso", true, false) != null:
		return _no_chao(loja.ponto_da_peca(obj, "ponto_uso"))
	return _no_chao(obj.to_global(Vector3(0, 0, obj.tamanho.z / 2.0 + 0.45)))


## O chão do andar onde `p` está.
func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, loja.chao_em(p), p.z)


## Vai até `alvo` e faz `ao_chegar` lá (se já está lá, faz agora). Com um colega no lugar, para do lado dele;
## `exato`: é um lugar só dele (o posto).
func _ir(alvo: Vector3, ao_chegar: Callable, exato := false) -> void:
	_ao_chegar = ao_chegar
	_base = alvo
	if not loja.liga_andares(global_position, alvo):
		alvo.y = global_position.y  # sem passagem até lá: resolve do andar dele
	if not exato:
		alvo = _lugar_livre_em(alvo)
	if global_position.distance_to(alvo) < 0.15:
		_rota.clear()
		_chegou(_base)
		return
	_rota = loja.caminho(global_position, alvo)
	if _rota.is_empty() or _rota[-1].distance_to(alvo) > 0.05:
		_rota.append(alvo)


## Está mexendo as pernas agora?
func _com_passo() -> bool:
	return not _rota.is_empty() and not _parado_no_elevador


func _andar(delta: float) -> void:
	var vel := VELOCIDADE / _mult_tempo()
	var elevador: Elevador = loja.elevador_da_rota(self, _rota)
	_parado_no_elevador = elevador != null
	if elevador != null:
		_parado_no_elevador = not elevador.conduzir(self, _rota, vel * delta)
		return
	var alvo: Vector3 = _rota[0]
	var dif := alvo - global_position
	var passo := vel * delta
	if Vector2(dif.x, dif.z).length() > 0.01:
		var giro := atan2(-dif.x, -dif.z)
		rotation.y = lerp_angle(rotation.y, giro, minf(1.0, delta * 12.0))
	if dif.length() <= passo:
		global_position = alvo
		_rota.remove_at(0)
		if _rota.is_empty():
			_chegou(_base)
	else:
		global_position += dif.normalized() * passo


func _chegou(alvo: Vector3) -> void:
	# olha pra estação mais perto (a ação é sempre no que está à frente)
	var estacao := _estacao_perto(alvo)
	if estacao != null:
		var d := estacao.global_position - global_position
		rotation.y = atan2(-d.x, -d.z)
	var f := _ao_chegar
	_ao_chegar = Callable()
	if f.is_valid():
		f.call()


func _estacao_perto(p: Vector3) -> Node3D:
	var melhor: Node3D = null
	var menor := 1.6
	for o in postos.values() + _fogos() + _fritadeiras() + PostosTrabalho.de(loja, "bancada") + PostosTrabalho.de(loja, "bancada_pizza") + PostosTrabalho.de(loja, "forno_pizza") + [loja.lixeira, loja.janela_entrega()] + loja.estacoes.values():
		if is_instance_valid(o):
			var dd := Vector2(o.global_position.x - p.x, o.global_position.z - p.z).length()
			if dd < menor:
				menor = dd
				melhor = o
	return melhor


func acao(_j: Jogador) -> String:
	if estado == "dormindo":
		return Dados.t("acao_acordar", {"nome": nome()})
	return ""


func interagir(_j: Jogador) -> void:
	if estado == "dormindo":
		acordar()


## Levou uma coisada na cabeça: para um instante, reclama e volta ao trabalho (e, se estava cochilando, acorda).
func susto(forca: float) -> void:
	if estado == "dormindo":
		acordar()
	_espera = maxf(_espera, 0.6 + 0.4 * forca)
	Visuais.tocar_em("resmungo_surpreso", global_position + Vector3.UP * 1.4, -2.0)
	Cara.zangar(_corpo, true)
	get_tree().create_timer(2.5).timeout.connect(func():
		if is_instance_valid(_corpo):
			Cara.zangar(_corpo, false))


func acordar() -> void:
	estado = "livre"
