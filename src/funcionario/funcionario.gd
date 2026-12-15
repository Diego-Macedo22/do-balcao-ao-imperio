class_name Funcionario
extends StaticBody3D
## Cozinheiro(a) contratado(a): anota o pedido e cozinha de verdade, andando pela cozinha:
## põe a carne na chapa e o frango/linguiça na frigideira do fogão, vira, tira no ponto, frita o
## peixe, corta a batata na bancada e frita se o pedido tiver fritas, monta na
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
const TEMPO_MONTAR_PRATO := 3.0  # segundos montando um prato de cozinha na estação de preparo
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
var _segurando := ""  # "carne"/"fritas" queimadas indo pro lixo
var _montar := -1.0  # segundos de montagem na bancada (>= 0: montando)
var _cortar := -1.0  # segundos cortando a batata na bancada (>= 0: cortando)
var _palitos := false  # batata cortada, indo pra fritadeira
var _pronto := false  # lanche montado, indo pra janela
var _prato := ""  # prato de cozinha já pego na estação (pedido de prato)
var _prato_montar := -1.0  # montando o prato na estação de preparo (segundos que faltam)
var _prato_no_fogo := false  # o prato dele está no forno/fogo da estação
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
	var corpo := Visuais.modelo("personagem", Jogo.modelo_funcionario(str(dados["funcao"]), str(dados.get("sexo", ""))), "", Vector3(0.6, 1.6, 0.6),
		{"forma": "capsula", "cor": Color("#FFF1D6")})
	var cozinheiro := str(dados["funcao"]) == "cozinheiro"
	if cozinheiro:
		_pintar_maos(corpo)
	add_child(corpo)
	_corpo = corpo
	if cozinheiro:
		_ajustar_roupa(corpo)
	_vestir_bone(corpo)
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


## O corpo-base (cliente_normal_3) usa luvas azuis; no cozinheiro, as mãos ficam da cor da pele. A textura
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


## Roupa do cozinheiro da Marin (chapéu, avental, bolso, lenço) em posição e tamanho fixos, conferidos
## em print: o modelo veio com a roupa em medidas de outra base (o chapéu ficava na altura do rosto).
const ROUPA := {
	"avental": [Vector3(0, 0.33, 0.24), Vector3(1.2, 1.1, 1)],
	"bolso_avental": [Vector3(0, 0.24, 0.27), Vector3(1.2, 1.2, 1)],
	"lenco": [Vector3(0, 0.6, 0.2), Vector3.ONE],
	"chapeu_base": [Vector3(0, 1.23, 0), Vector3.ONE],
	"chapeu_topo": [Vector3(0, 1.37, 0), Vector3(0.24, 0.17, 0.24)],
}


## Põe a roupa no lugar e prende o chapéu no osso da cabeça, pra acompanhar a animação.
func _ajustar_roupa(corpo: Node3D) -> void:
	for nome in ROUPA:
		var no := corpo.find_child(nome, true, false) as Node3D
		if no != null:
			no.position = ROUPA[nome][0]
			no.scale = ROUPA[nome][1]
	_prender_na_cabeca(corpo, ["chapeu_base", "chapeu_topo"])


## Peças soltas do modelo (chapéu, boné) presas no osso da cabeça, pra acompanhar a animação.
func _prender_na_cabeca(corpo: Node3D, nomes: Array) -> void:
	var esqueleto: Skeleton3D = null
	for sk in corpo.find_children("*", "Skeleton3D", true, false):
		esqueleto = sk
	if esqueleto == null or esqueleto.find_bone("head") < 0:
		return
	var preso := BoneAttachment3D.new()
	preso.bone_name = "head"
	esqueleto.add_child(preso)
	for nome in nomes:
		var no := corpo.find_child(nome, true, false) as Node3D
		if no != null:
			no.reparent(preso, true)


## Cores do boné (atendente, zelador, entregador): cada funcionário sorteia uma e a aba pra frente ou pra trás.
const CORES_BONE: Array[Color] = [
	Color(0.85, 0.15, 0.12), Color(0.12, 0.35, 0.85), Color(0.15, 0.65, 0.30), Color(0.98, 0.75, 0.10),
	Color(0.55, 0.25, 0.80), Color(0.95, 0.45, 0.10), Color(0.10, 0.70, 0.75), Color(0.92, 0.40, 0.65),
]


func _vestir_bone(corpo: Node3D) -> void:
	var bone := corpo.find_child("bone", true, false) as MeshInstance3D
	if bone == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = CORES_BONE[_rng.randi() % CORES_BONE.size()]
	mat.roughness = 0.8
	bone.material_override = mat
	if _rng.randf() < 0.5:
		# aba pra trás: o boné volta pra posição antiga aprovada (o de frente fica mais pra frente)
		bone.rotate_y(PI)
		bone.position.y += 0.01
		bone.position.z -= 0.09
	_prender_na_cabeca(corpo, ["bone"])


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
				# pedido que o atendente anotou e ninguém está fazendo: pega direto
				var anotado: Cliente = loja.pedido_sem_cozinheiro()
				if anotado != null and sabe_fazer(anotado.pedido):
					cliente = anotado
					cliente.pedido.responsavel = "funcionario"
					loja.tickets.erase(cliente.pedido)
					Eventos.pedidos_mudaram.emit()
					_rota.clear()
					_ao_chegar = Callable()
					_tentar_cozinhar()
					return
				# com atendente na equipe, quem anota é ele
				var c: Cliente = null if loja.tem_funcao("atendente") else loja.cliente_aguardando_anotacao()
				if c != null and sabe_fazer(c.pedido):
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
	_faltam.clear()
	_peixe_quer = 0
	_pontos.clear()
	_fritas = ""
	_quer_fritas = false
	_montar = -1.0
	_cortar = -1.0
	_palitos = false
	_pronto = false
	_soltar_prato_no_fogo()
	_prato = ""
	# _segurando fica: o que está na mão (queimado) ainda vai pro lixo


## Saiu da loja (demitido, fim do jogo): o que era dele no fogo passa a ser do jogador.
func _exit_tree() -> void:
	if loja == null:
		return
	for st in _fogos():
		for c in st.carnes:
			if c.get("dono") == self:
				c["dono"] = null
	if is_instance_valid(loja.fritadeira):
		for cesto in loja.fritadeira.cestos:
			if cesto["dono"] == self:
				cesto["dono"] = null
	_soltar_prato_no_fogo()


## Chapa e fogão (o que existe na loja): os dois funcionam igual, com lugares e lados.
func _fogos() -> Array:
	var lista: Array = []
	for st in [loja.chapa, loja.fogao]:
		if st != null and is_instance_valid(st):
			lista.append(st)
	return lista


## Onde vai cada coisa: carne na chapa, frango e linguiça no fogão, peixe e batata na fritadeira.
func _estacao(ing: String) -> ObjetoLoja:
	match Proteina.onde(ing):
		"chapa": return loja.chapa
		"fogao": return loja.fogao
		"fritadeira": return loja.fritadeira
	return null


func _ponto_fogo(st: ObjetoLoja) -> Vector3:
	return _ponto_chapa() if st == loja.chapa else _ponto_de(st)


## Vira ou tira uma peça dele (carne, frango, linguiça). Do pedido atual: no ponto vai pro lanche,
## queimada pro lixo (e ele põe outra). Sobra de pedido abandonado: tirada, vai pro lixo.
func _mexer_na_carne(c: Dictionary) -> void:
	var ing := str(c.get("ing", "carne"))
	var st := _estacao(ing) as Chapa
	if st == null or not st.carnes.has(c):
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
func _tirar_do_cesto(fr: Fritadeira, i: int) -> void:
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
func _peixes_faltam(fr: Fritadeira) -> int:
	if fr == null:
		return _peixe_quer
	var no_cesto := 0
	for cesto in fr.cestos:
		if cesto["fritando"] and cesto["dono"] == self and cesto["item"] == "peixe":
			no_cesto += 1
	return _peixe_quer - no_cesto


## Dá pra fazer esse pedido com o que a loja tem? (frango/linguiça pedem fogão; peixe, fritadeira)
func sabe_fazer(pedido: Pedido) -> bool:
	if pedido.eh_prato():
		return loja.estacao_do_extra(pedido.extra) != null
	for ing in pedido.esperado(Dados.ramo(Jogo.ramo)):
		if Proteina.eh(ing) and _estacao(ing) == null:
			return false
	return true


## Esquece sobras que não estão mais no fogo (o jogador mexeu, o dia acabou...).
func _conferir_sobras() -> void:
	_sobras = _sobras.filter(func(c):
		var st := _estacao(str(c.get("ing", "carne"))) as Chapa
		return st != null and st.carnes.has(c) and c.get("dono") == self)


## Sem pedido: cuida das sobras (vira, tira o que ficou pronto/queimou e joga fora). true se foi fazer algo.
func _cuidar_sobras() -> bool:
	if _segurando != "":
		_ir(_ponto_de(loja.lixeira), func():
			loja.lixeira.jogar_fora()
			_segurando = "")
		return true
	_conferir_sobras()
	for st in _fogos():
		var c: Dictionary = st.mais_urgente(self)
		if not c.is_empty():
			_ir(_ponto_fogo(st), _mexer_na_carne.bind(c))
			return true
	var fr: Fritadeira = loja.fritadeira
	if fr != null:
		var i := fr.mais_urgente(self)
		if i >= 0:
			_ir(_ponto_de(fr), func(): _tirar_do_cesto(fr, fr.mais_urgente(self)))
			return true
	return false


## Estado do preparo em uma linha (pra testes e depuração).
func diagnostico() -> String:
	return "[%s cliente=%s faltam=%s carnes=%d peixe_quer=%d pontos=%s fritas=%s/%s palitos=%s cortar=%.1f montar=%.1f pronto=%s rota=%d espera=%.1f pos=%s]" % [
		estado, cliente.estado if is_instance_valid(cliente) else "-", _faltam, _carnes.size(), _peixe_quer, _pontos,
		_quer_fritas, _fritas, _palitos, _cortar, _montar, _pronto, _rota.size(), _espera, global_position] \
		+ " chapa: " + str(loja.chapa.carnes.map(func(c): return "%s lados=%s baixo=%d virando=%s meu=%s" % [
			loja.chapa.ponto(c), c["lados"], int(c["baixo"]), c["virando"], c.get("dono") == self]))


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
	var precisa := cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	if cliente.pedido.fritas:
		precisa.append("batata")
	var conta := Pedido.contar(precisa)
	var fr: Fritadeira = loja.fritadeira
	# aproveita as sobras: o que é dele e já está no fogo ou nos cestos
	_conferir_sobras()
	var falta := conta.duplicate()
	var aproveita: Array = []
	for ing in conta:
		if Proteina.eh(ing) and ing != "peixe":
			var mesmas := _sobras.filter(func(c): return str(c.get("ing", "carne")) == ing)
			# as que não queimaram primeiro
			var st := _estacao(ing) as Chapa
			mesmas.sort_custom(func(a, b): return st.ponto(a) != "queimado" and st.ponto(b) == "queimado")
			var n := mini(int(conta[ing]), mesmas.size())
			for k in n:
				aproveita.append(mesmas[k])
			falta[ing] = int(conta[ing]) - n
	if conta.has("peixe") and fr != null:
		var antes := _peixe_quer
		_peixe_quer = int(conta["peixe"])
		falta["peixe"] = maxi(0, _peixes_faltam(fr))
		_peixe_quer = antes
	if conta.has("batata") and fr != null and fr.cesto_de(self, "batata") >= 0:
		falta.erase("batata")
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
			Jogo.usar_da_estacao(ing, int(conta[ing]))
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
	_quer_fritas = cliente.pedido.fritas and fr != null
	_fritas = ""
	_montar = -1.0
	_cortar = -1.0
	_palitos = false
	_pronto = false
	_soltar_prato_no_fogo()
	_prato = ""


## Decide o próximo passo do preparo e vai até a estação (a ação acontece ao chegar).
func _preparar(delta: float) -> void:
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
	# peças dele que sumiram do fogo (o jogador mexeu?): repõe
	for c in _carnes.duplicate():
		var ing := str(c.get("ing", "carne"))
		var st := _estacao(ing) as Chapa
		if st == null or not st.carnes.has(c):
			_carnes.erase(c)
			_faltam[ing] = int(_faltam.get(ing, 0)) + 1
	# chapa e fogão: tirar/virar o que precisa (distraído demora um pouco, uma vez por peça)
	for st in _fogos():
		var c: Dictionary = st.mais_urgente(self)
		if c.is_empty():
			continue
		if not c.get("distraiu", false):
			c["distraiu"] = true
			if _rng.randf() < float(trait_dados.get("chance_erro", 0.0)):
				_espera = _rng.randf_range(4.0, 9.0)
				return
		_ir(_ponto_fogo(st), _mexer_na_carne.bind(c))
		return
	# fritadeira: o que ficou pronto (ou queimou) nos cestos dele sai do óleo
	if fr != null and fr.mais_urgente(self) >= 0:
		_ir(_ponto_de(fr), func(): _tirar_do_cesto(fr, fr.mais_urgente(self)))
		return
	# põe no fogo o que falta (carne na chapa, frango e linguiça no fogão)
	for ing in _faltam:
		if int(_faltam[ing]) <= 0:
			continue
		var st := _estacao(ing) as Chapa
		if st == null or st.lugar_livre() < 0:
			continue
		if not Jogo.tem_na_estacao(ing):
			estado = "sem_estoque"
			_tempo = 1.0
			return
		_ir(_ponto_fogo(st), func():
			if int(_faltam.get(ing, 0)) > 0 and st.colocar_carne(self, ing):
				_carnes.append(st.carnes[-1])
				_faltam[ing] = int(_faltam[ing]) - 1)
		return
	# peixe empanado no cesto
	if fr != null and _peixes_faltam(fr) > 0 and fr.cesto_livre() >= 0:
		if not Jogo.tem_na_estacao("peixe"):
			estado = "sem_estoque"
			_tempo = 1.0
			return
		_ir(_ponto_de(fr), func():
			if _peixes_faltam(fr) > 0:
				fr.por_peixe(self))
		return
	# fritas: corta a batata na bancada (faquinha) e leva os palitos pro cesto
	if _quer_fritas and _fritas == "" and fr != null and fr.cesto_de(self, "batata") < 0:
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
		if fr.cesto_livre() >= 0:
			_ir(_ponto_de(fr), func():
				if _palitos and fr.por_batata(self, false):
					_palitos = false)
			return
	# prato de cozinha: pega pronto na estação dele (feijoada no balcão de panelas, pizza no forno)
	if cliente.pedido.eh_prato() and _prato == "":
		var est: VitrineExtras = loja.estacao_do_extra(cliente.pedido.extra)
		if est == null:
			_desistir_do_pedido()
			return
		if est is EstacaoPreparo:
			_preparar_prato(est as EstacaoPreparo, delta)
			return
		_ir(Funcionario._no_chao(est.ponto_uso()), func():
			if _prato == "" and is_instance_valid(est) and is_instance_valid(cliente):
				_prato = str(est.tirar(cliente.pedido.extra).get("item", "")))
		return
	# tudo pronto: monta na bancada e leva pra janela
	var faltam_fogo := _faltam.values().any(func(n): return int(n) > 0)
	var tudo := not faltam_fogo and _carnes.is_empty() and _peixe_quer <= 0 \
		and (not _quer_fritas or _fritas != "")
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


## Prato de cozinha: monta na estação de preparo (TEMPO_MONTAR_PRATO), põe no forno se a receita
## pede e espera ali do lado pra tirar no ponto. Forno cheio: espera um lugar.
func _preparar_prato(est: EstacaoPreparo, delta: float) -> void:
	var id := cliente.pedido.extra
	var lugar := Funcionario._no_chao(est.ponto_uso())
	if _prato_no_fogo:
		_ir(lugar, func():
			if not is_instance_valid(est) or not _prato_no_fogo:
				return
			var i := est.lugar_pronto(self)
			if i >= 0:
				_prato = str(est.tirar_lugar(i).get("item", ""))
				_prato_no_fogo = false)
		return
	if _prato_montar < 0.0:
		_ir(lugar, func():
			if _prato_montar < 0.0 and not _prato_no_fogo and _prato == "":
				_prato_montar = TEMPO_MONTAR_PRATO * float(trait_dados.get("tempo_mult", 1.0))
				Visuais.tocar("repor"))
		return
	_prato_montar = maxf(_prato_montar - delta, 0.0)
	if _prato_montar > 0.0:
		return
	if not EstacaoPreparo.precisa_fogo(id):
		_prato = str(est.tirar(id).get("item", ""))
		_prato_montar = -1.0
	elif est.colocar_auto(id, self):
		_prato_montar = -1.0
		_prato_no_fogo = true
	# forno cheio: fica com o prato montado esperando um lugar


## Largou o pedido (ou saiu da loja) com o prato no forno: passa a ser do jogador.
func _soltar_prato_no_fogo() -> void:
	_prato_montar = -1.0
	if not _prato_no_fogo:
		return
	_prato_no_fogo = false
	if loja == null:
		return
	for e in loja.estacoes_extras:
		if is_instance_valid(e) and e is EstacaoPreparo:
			(e as EstacaoPreparo).abandonar(self)


func _fazer_lanche() -> Dictionary:
	var ingredientes: Array = cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	if _rng.randf() < float(trait_dados.get("chance_erro", 0.0)) * 0.5 and ingredientes.size() > 2:
		ingredientes.remove_at(ingredientes.size() - 1)  # desastrado: esquece o último
	var lanche := {"tipo": "lanche", "ingredientes": ingredientes, "pontos_carne": _pontos.duplicate(),
		"fritas": _fritas, "numero": cliente.numero, "gorjeta_mult": float(trait_dados.get("gorjeta_mult", 1.0))}
	if _prato != "":
		lanche["extra"] = _prato
	return lanche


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
	for o in [loja.chapa, loja.fogao, loja.fritadeira, loja.bancada, loja.lixeira, loja.janela_entrega()]:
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
