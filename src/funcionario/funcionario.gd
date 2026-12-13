class_name Funcionario
extends StaticBody3D
## Cozinheiro(a) contratado(a): anota o pedido e cozinha de verdade, andando pela cozinha:
## põe a carne na chapa, vira, tira no ponto, corta a batata na bancada e frita se o pedido tiver
## fritas, monta na
## bancada e deixa o lanche na janela de entrega. Quem leva pro cliente é o jogador: o cliente só
## paga quando recebe. Distraído (chance_erro do trait), demora pra virar/tirar e pode queimar:
## aí joga no lixo e começa outra. Leva pro caixa o dinheiro esquecido no balcão.

var loja: Node = null
var dados: Dictionary = {}  # {nome, trait, funcao, salario}
var trait_dados: Dictionary = {}
var funcao_dados: Dictionary = {}
var estado := "livre"  # livre, anotando, preparando, sem_estoque, dormindo
const VELOCIDADE := 2.0  # m/s (dividida pelo tempo_mult do trait)
const TEMPO_CORTAR := 1.5  # segundos pra cortar a batata em palitos
var cliente: Cliente = null
var _tempo := 0.0
var _rotulo: Label3D
var _rng := RandomNumberGenerator.new()
# preparo do pedido atual
var _carnes_faltam := 0  # carnes que ainda precisam ir pra chapa
var _carnes: Array = []  # entradas da chapa que são dele (deste pedido)
var _pontos: Array = []  # ponto de cada carne já tirada
var _quer_fritas := false
var _fritas := ""  # ponto das fritas já tiradas
var _segurando := ""  # "carne"/"fritas" queimadas indo pro lixo
var _montar := -1.0  # segundos de montagem na bancada (>= 0: montando)
var _cortar := -1.0  # segundos cortando a batata na bancada (>= 0: cortando)
var _palitos := false  # batata cortada, indo pra fritadeira
var _pronto := false  # lanche montado, indo pra janela
var _rota: Array[Vector3] = []
var _ao_chegar: Callable
var _espera := 0.0  # distraído
# o que sobrou de pedidos abandonados (cliente foi embora): continua dele, entra no próximo pedido
# ou vai pro lixo quando ficar pronto/queimar. Sem isso, carne largada lotava a chapa e ele travava.
var _sobras: Array = []


func preparar(p_loja: Node, p_dados: Dictionary) -> void:
	loja = p_loja
	dados = p_dados
	trait_dados = Dados.funcionarios["traits"].get(str(dados["trait"]), {})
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
	var corpo := Visuais.modelo("personagem", "funcionario_" + str(dados["funcao"]), "", Vector3(0.6, 1.6, 0.6),
		{"forma": "capsula", "cor": Color("#FFF1D6")})
	corpo = _sem_capacete(corpo)
	add_child(corpo)
	_corpo = corpo
	_ajustar_roupa(corpo)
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
	add_child(_rotulo)


var _corpo: Node3D


## Roupa do cozinheiro da Marin (chapéu, avental, bolso, lenço) em posição e tamanho fixos, conferidos
## em print: o personagem-base é chibi (corpo curto, cabeça grande) e o modelo já veio com a roupa
## em várias medidas. O chapéu ainda é preso no osso da cabeça, pra acompanhar a animação.
const ROUPA := {
	"avental": [Vector3(0, 0.33, 0.24), Vector3(1.2, 1.1, 1)],
	"bolso_avental": [Vector3(0, 0.24, 0.27), Vector3(1.2, 1.2, 1)],
	"lenco": [Vector3(0, 0.6, 0.2), Vector3.ONE],
	"chapeu_base": [Vector3(0, 1.23, 0), Vector3.ONE],
	"chapeu_topo": [Vector3(0, 1.37, 0), Vector3(0.24, 0.17, 0.24)],
}


## O cozinheiro da Marin foi feito sobre o "character-worker", que tem capacete de obra na malha da
## cabeça. Enquanto for assim, a roupa de chef vai pro corpo de um cliente (cabelo, sem capacete).
const BASE_SEM_CAPACETE := "cliente_normal_3"


func _sem_capacete(corpo: Node3D) -> Node3D:
	if corpo.find_child("character-worker", true, false) == null or not Visuais.existe("personagem", BASE_SEM_CAPACETE):
		return corpo
	var base := Visuais.modelo("personagem", BASE_SEM_CAPACETE, "", Vector3(0.6, 1.6, 0.6))
	for nome in ROUPA:
		var no := corpo.find_child(nome, true, false)
		if no != null:
			no.get_parent().remove_child(no)
			base.add_child(no)
	corpo.free()
	_pintar_maos(base)
	return base


## O corpo emprestado usa luvas azuis; no cozinheiro, as mãos ficam da cor da pele. A textura
## cozinheiro_sem_luva_colormap.png é a do cliente_normal_3 com a área das mãos pintada no tom do rosto
## (só pra ele: os clientes continuam com a deles).
const TEXTURA_SEM_LUVA := "res://assets/personagens/cozinheiro_sem_luva_colormap.png"


func _pintar_maos(base: Node3D) -> void:
	if not ResourceLoader.exists(TEXTURA_SEM_LUVA):
		return
	var tex: Texture2D = load(TEXTURA_SEM_LUVA)
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		var malha := (mi as MeshInstance3D).mesh
		if malha == null:
			continue
		for i in malha.get_surface_count():
			var mat := (mi as MeshInstance3D).get_active_material(i) as StandardMaterial3D
			if mat == null or mat.albedo_texture == null:
				continue
			var novo := mat.duplicate() as StandardMaterial3D
			novo.albedo_texture = tex
			(mi as MeshInstance3D).set_surface_override_material(i, novo)


func _ajustar_roupa(corpo: Node3D) -> void:
	for nome in ROUPA:
		var no := corpo.find_child(nome, true, false) as Node3D
		if no != null:
			no.position = ROUPA[nome][0]
			no.scale = ROUPA[nome][1]
	var esqueleto := corpo.find_child("*", true, false) as Node
	for sk in corpo.find_children("*", "Skeleton3D", true, false):
		esqueleto = sk
	if not (esqueleto is Skeleton3D) or (esqueleto as Skeleton3D).find_bone("head") < 0:
		return
	var preso := BoneAttachment3D.new()
	preso.bone_name = "head"
	esqueleto.add_child(preso)
	for nome in ["chapeu_base", "chapeu_topo"]:
		var no := corpo.find_child(nome, true, false) as Node3D
		if no != null:
			no.reparent(preso, true)


func nome() -> String:
	return str(dados.get("nome", "?"))


func _process(delta: float) -> void:
	_tempo -= delta
	var andando := not _rota.is_empty()
	if andando:
		_andar(delta)
	var anim := "andando" if andando else ("pegando" if estado in ["preparando", "anotando"] and _parado_fazendo() else "parado")
	Visuais.animar(_corpo, anim)
	match estado:
		"livre":
			_rotulo.text = nome()
			if Jogo.fase == "aberta" or Jogo.fase == "fechando":
				if _rng.randf() < float(trait_dados.get("chance_dormir", 0.0)) * delta:
					estado = "dormindo"
					_tempo = 15.0
					Eventos.avisar(Dados.t("aviso_funcionario_dormiu", {"nome": nome()}), "ruim")
					return
				var c: Cliente = loja.cliente_aguardando_anotacao()
				if c != null:
					cliente = c
					cliente.reservado = true
					estado = "anotando"
					_tempo = float(funcao_dados.get("tempo_anotar", 1.5))
					_rota.clear()
					_ao_chegar = Callable()
				elif not andando:
					_cuidar_sobras()
		"anotando":
			_rotulo.text = nome() + "\n✎"
			if not _cliente_valido(["balcao"]):
				_largar()
			elif _tempo <= 0.0:
				loja.anotar_pedido(cliente, "funcionario")
				_tentar_cozinhar()
		"sem_estoque":
			_rotulo.text = nome() + "\n!"
			if not _cliente_valido(["esperando"]):
				_largar()
			elif _tempo <= 0.0:
				_tentar_cozinhar()
		"preparando":
			_rotulo.text = nome() + ("\n♪" if str(dados["trait"]) == "cantor" else "\n#%d" % cliente.numero if is_instance_valid(cliente) else "")
			if not _cliente_valido(["esperando"]):
				_desistir_do_pedido()
			elif not andando:
				_preparar(delta)
		"dormindo":
			_rotulo.text = nome() + "\nZzz"
			if _tempo <= 0.0:
				acordar()


func _parado_fazendo() -> bool:
	return _montar >= 0.0 or estado == "anotando"


func _cliente_valido(estados: Array) -> bool:
	return is_instance_valid(cliente) and estados.has(cliente.estado)


func _largar() -> void:
	if is_instance_valid(cliente):
		cliente.reservado = false
	cliente = null
	estado = "livre"
	_carnes.clear()
	_pontos.clear()
	_fritas = ""
	_quer_fritas = false
	_montar = -1.0
	_cortar = -1.0
	_palitos = false
	_pronto = false
	# _segurando fica: o que está na mão (queimado) ainda vai pro lixo


## Saiu da loja (demitido, fim do jogo): o que era dele na chapa/fritadeira passa a ser do jogador.
func _exit_tree() -> void:
	if loja == null:
		return
	if is_instance_valid(loja.chapa):
		for c in loja.chapa.carnes:
			if c.get("dono") == self:
				c["dono"] = null
	if is_instance_valid(loja.fritadeira) and loja.fritadeira.dono == self:
		loja.fritadeira.dono = null


## Vira ou tira uma carne dele. Carne do pedido atual: no ponto vai pro lanche, queimada pro lixo
## (e ele põe outra). Sobra de pedido abandonado: tirada, vai pro lixo.
func _mexer_na_carne(c: Dictionary) -> void:
	var ch: Chapa = loja.chapa
	if not ch.carnes.has(c):
		return
	if ch.precisa_virar(c):
		ch.virar(c)
		return
	if ch.ponto(c) == "cru":
		return
	var p := str(ch.tirar(c)["ponto"])
	if _sobras.has(c):
		_sobras.erase(c)
		_segurando = "carne"
		return
	_carnes.erase(c)
	if p == "queimado":
		_carnes_faltam += 1
		_segurando = "carne"
		Eventos.avisar(Dados.t("aviso_funcionario_queimou", {"nome": nome()}), "ruim")
	else:
		_pontos.append(p)


func _tirar_fritas_sobrando(fr: Fritadeira) -> void:
	if fr.dono == self and fr.ponto() != "cru":
		fr.tirar()
		_segurando = "fritas"


## Esquece sobras que não estão mais na chapa (o jogador mexeu, o dia acabou...).
func _conferir_sobras() -> void:
	var ch: Chapa = loja.chapa
	_sobras = _sobras.filter(func(c): return ch != null and ch.carnes.has(c) and c.get("dono") == self)


## Sem pedido: cuida das sobras (vira, tira o que ficou pronto/queimou e joga fora). true se foi fazer algo.
func _cuidar_sobras() -> bool:
	if _segurando != "":
		_ir(_ponto_de(loja.lixeira), func():
			loja.lixeira.jogar_fora()
			_segurando = "")
		return true
	var ch: Chapa = loja.chapa
	if ch != null:
		_conferir_sobras()
		var c := ch.mais_urgente(self)
		if not c.is_empty():
			_ir(_ponto_chapa(), _mexer_na_carne.bind(c))
			return true
	var fr: Fritadeira = loja.fritadeira
	if fr != null and fr.dono == self and fr.ponto() != "cru":
		_ir(_ponto_de(fr), _tirar_fritas_sobrando.bind(fr))
		return true
	return false


## Estado do preparo em uma linha (pra testes e depuração).
func diagnostico() -> String:
	return "[%s cliente=%s carnes_faltam=%d carnes=%d pontos=%s fritas=%s/%s palitos=%s cortar=%.1f montar=%.1f pronto=%s rota=%d espera=%.1f pos=%s]" % [
		estado, cliente.estado if is_instance_valid(cliente) else "-", _carnes_faltam, _carnes.size(), _pontos,
		_quer_fritas, _fritas, _palitos, _cortar, _montar, _pronto, _rota.size(), _espera, global_position] \
		+ " chapa: " + str(loja.chapa.carnes.map(func(c): return "%s lados=%s baixo=%d virando=%s meu=%s" % [
			loja.chapa.ponto(c), c["lados"], int(c["baixo"]), c["virando"], c.get("dono") == self]))


## O cliente foi embora no meio: o que está na chapa continua dele (sobras pro próximo pedido);
## as fritas no cesto também (ele tira quando ficarem prontas). O que estava na mão queimado vai pro lixo.
func _desistir_do_pedido() -> void:
	_sobras.append_array(_carnes)
	_carnes.clear()
	_rota.clear()
	_largar()


func _tentar_cozinhar() -> void:
	var precisa := cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	if cliente.pedido.fritas:
		precisa.append("batata")
	var conta := Pedido.contar(precisa)
	# aproveita as sobras: carnes dele que já estão na chapa e fritas que já estão no cesto
	_conferir_sobras()
	var n_carnes := int(conta.get("carne", 0))
	var aproveita := mini(n_carnes, _sobras.size())
	var fritas_no_cesto: bool = conta.has("batata") and loja.fritadeira != null and loja.fritadeira.dono == self
	var falta := conta.duplicate()
	falta["carne"] = n_carnes - aproveita
	if fritas_no_cesto:
		falta.erase("batata")
	for ing in falta:
		if int(falta[ing]) > 0 and not Jogo.tem_na_estacao(ing, int(falta[ing])):
			if estado != "sem_estoque":
				Eventos.avisar(Dados.t("aviso_funcionario_sem_estoque",
					{"nome": nome(), "ing": Dados.nome_ingrediente(ing).to_lower()}), "ruim")
			estado = "sem_estoque"
			_tempo = 1.0
			return
	# carne e batata saem do estoque quando vão pra chapa/fritadeira; o resto, agora
	for ing in conta:
		if ing != "carne" and ing != "batata":
			Jogo.usar_da_estacao(ing, int(conta[ing]))
	estado = "preparando"
	_carnes.clear()
	_pontos.clear()
	# as que não queimaram primeiro
	_sobras.sort_custom(func(a, b): return loja.chapa.ponto(a) != "queimado" and loja.chapa.ponto(b) == "queimado")
	for i in aproveita:
		_carnes.append(_sobras.pop_front())
	_carnes_faltam = n_carnes - aproveita
	_quer_fritas = cliente.pedido.fritas and loja.fritadeira != null
	_fritas = ""
	_montar = -1.0
	_cortar = -1.0
	_palitos = false
	_pronto = false


## Decide o próximo passo do preparo e vai até a estação (a ação acontece ao chegar).
func _preparar(delta: float) -> void:
	var ch: Chapa = loja.chapa
	var fr: Fritadeira = loja.fritadeira
	if _espera > 0.0:
		_espera -= delta
		return
	# algo queimado na mão: lixo
	if _segurando != "":
		_ir(_ponto_de(loja.lixeira), func():
			loja.lixeira.jogar_fora()
			_segurando = "")
		return
	# carnes dele que sumiram da chapa (o jogador mexeu?): repõe
	for c in _carnes.duplicate():
		if not ch.carnes.has(c):
			_carnes.erase(c)
			_carnes_faltam += 1
	# chapa: tirar/virar o que precisa (distraído demora um pouco, uma vez por carne)
	var c := ch.mais_urgente(self)
	if not c.is_empty():
		if not c.get("distraiu", false):
			c["distraiu"] = true
			if _rng.randf() < float(trait_dados.get("chance_erro", 0.0)):
				_espera = _rng.randf_range(4.0, 9.0)
				return
		_ir(_ponto_chapa(), _mexer_na_carne.bind(c))
		return
	# fritas de pedido abandonado, que este pedido não quer: tira e joga fora
	if not _quer_fritas and fr != null and fr.dono == self and fr.ponto() != "cru":
		_ir(_ponto_de(fr), _tirar_fritas_sobrando.bind(fr))
		return
	# fritas prontas (ou queimadas): tira
	if _quer_fritas and fr != null and fr.dono == self and fr.ponto() != "cru":
		_ir(_ponto_de(fr), func():
			if fr.dono != self or fr.ponto() == "cru":
				return
			var p := str(fr.tirar()["ponto"])
			if p == "queimado":
				_segurando = "fritas"
			else:
				_fritas = p)
		return
	# põe carne na chapa
	if _carnes_faltam > 0 and ch.lugar_livre() >= 0:
		if not Jogo.tem_na_estacao("carne"):
			estado = "sem_estoque"
			_tempo = 1.0
			return
		_ir(_ponto_chapa(), func():
			if _carnes_faltam > 0 and ch.colocar_carne(self):
				_carnes.append(ch.carnes[-1])
				_carnes_faltam -= 1)
		return
	# fritas: corta a batata na bancada (faquinha) e leva os palitos pro cesto
	if _quer_fritas and _fritas == "" and fr != null and fr.dono != self:
		if not _palitos:
			if _cortar < 0.0:
				if not Jogo.tem_na_estacao("batata"):
					estado = "sem_estoque"
					_tempo = 1.0
					return
				_ir(_ponto_de(loja.bancada), func():
					if _cortar < 0.0 and Jogo.usar_da_estacao("batata"):
						_cortar = TEMPO_CORTAR * float(trait_dados.get("tempo_mult", 1.0))
						Visuais.tocar("cortar"))
				return
			_cortar -= delta
			if _cortar <= 0.0:
				_cortar = -1.0
				_palitos = true
			return
		if not fr.fritando:
			_ir(_ponto_de(fr), func():
				if _palitos and fr.por_batata(self, false):
					_palitos = false)
			return
	# tudo pronto: monta na bancada e leva pra janela
	var tudo := _carnes_faltam == 0 and _carnes.is_empty() and (not _quer_fritas or _fritas != "")
	if not tudo:
		_ir(_ponto_chapa(), func(): pass)  # espera perto da chapa
		return
	if not _pronto:
		if _montar < 0.0:
			_ir(_ponto_de(loja.bancada), func():
				_montar = float(funcao_dados.get("tempo_montar", 3.0)) * float(trait_dados.get("tempo_mult", 1.0)))
			return
		_montar -= delta
		if _montar <= 0.0:
			_montar = -1.0
			_pronto = true
		return
	var janela: ObjetoLoja = loja.janela_entrega()
	var destino := _ponto_de(janela) if janela != null else _ponto_de(loja.bancada)
	_ir(destino, func():
		if _cliente_valido(["esperando"]):
			loja.deixar_lanche_pronto(_fazer_lanche())
			cliente.reservado = false
		_largar())


func _fazer_lanche() -> Dictionary:
	var ingredientes: Array = cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	if _rng.randf() < float(trait_dados.get("chance_erro", 0.0)) * 0.5 and ingredientes.size() > 2:
		ingredientes.remove_at(ingredientes.size() - 1)  # desastrado: esquece o último
	return {"tipo": "lanche", "ingredientes": ingredientes, "pontos_carne": _pontos.duplicate(),
		"fritas": _fritas, "numero": cliente.numero, "gorjeta_mult": float(trait_dados.get("gorjeta_mult", 1.0))}


# --- Andando pela cozinha -----------------------------------------------------------

func _ponto_chapa() -> Vector3:
	return _no_chao(loja.ponto_da_peca(loja.chapa, "ponto_uso_2"))


## Onde ficar pra usar a peça: o Empty ponto_uso dela, ou na frente.
func _ponto_de(obj: ObjetoLoja) -> Vector3:
	var pontos: Dictionary = Dados.peca(obj.id_peca).get("pontos", {})
	if pontos.has("ponto_uso") or obj.visual.find_child("ponto_uso", true, false) != null:
		return _no_chao(loja.ponto_da_peca(obj, "ponto_uso"))
	return _no_chao(obj.to_global(Vector3(0, 0, obj.tamanho.z / 2.0 + 0.45)))


static func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)


## Vai até `alvo` e faz `ao_chegar` lá (se já está lá, faz agora).
func _ir(alvo: Vector3, ao_chegar: Callable) -> void:
	_ao_chegar = ao_chegar
	if Vector2(alvo.x - global_position.x, alvo.z - global_position.z).length() < 0.15:
		_rota.clear()
		_chegou(alvo)
		return
	_rota = loja.caminho(global_position, alvo)
	if _rota.is_empty() or _rota[-1].distance_to(alvo) > 0.05:
		_rota.append(alvo)


func _andar(delta: float) -> void:
	var vel := VELOCIDADE / float(trait_dados.get("tempo_mult", 1.0))
	var alvo: Vector3 = _rota[0]
	alvo.y = global_position.y
	var dif := alvo - global_position
	var passo := vel * delta
	if dif.length() > 0.01:
		var giro := atan2(-dif.x, -dif.z)
		rotation.y = lerp_angle(rotation.y, giro, minf(1.0, delta * 12.0))
	if dif.length() <= passo:
		global_position = alvo
		_rota.remove_at(0)
		if _rota.is_empty():
			_chegou(alvo)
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
	for o in [loja.chapa, loja.fritadeira, loja.bancada, loja.lixeira, loja.janela_entrega()]:
		if o != null and is_instance_valid(o):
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


func acordar() -> void:
	estado = "livre"
