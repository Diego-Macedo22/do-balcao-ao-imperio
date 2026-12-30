class_name BancadaMontagem
extends ObjetoLoja
## Onde o lanche é montado. A carne vem da chapa na mão; os outros ingredientes ficam nos potinhos
## da bancada (estoque da estação). Mão vazia abre a tela de montagem. A montagem fica guardada aqui.
## Pão e tomate chegam inteiros na tábua e só entram no lanche depois da faquinha: o pão vira
## base (vai pra pilha) e topo (fica de lado até embrulhar); o tomate vira fatia. A batata também
## chega inteira: cortada, vira palitos que ficam ao lado da tábua até alguém levar pra fritadeira.

const TEMPO_CORTE := 1.15  # dá pra ver a faca trabalhando
# faquinha da Marin: cabo na origem (pivô), lâmina pro +x local, fio embaixo (y -0.03)
const FACA_DEITADA := Vector3(PI / 2.0, PI, 0.0)  # de lado, lâmina pra esquerda
const FACA_EM_PE := Vector3(0.0, PI, 0.0)  # fio pra baixo, lâmina pra esquerda (por cima da tábua)
const BALANCO := 0.42  # quanto a ponta sobe entre uma batida e outra (rad)
const ALTURA_TABUA_NOVA := 0.05
# lugares no tampo (x, z) relativos ao centro da tábua da Marin (x -0.25)
const TABUA_X := -0.25
const LUGAR_PILHA := Vector2(-0.05, -0.04)
const LUGAR_CORTE := Vector2(0.2, 0.12)
const LUGAR_TOPO := Vector2(0.22, -0.2)
const LUGAR_FACA := Vector2(0.05, 0.31)  # descansando na beirada da frente, à vista
const LUGAR_FRITAS := Vector2(0.47, -0.22)  # atrás das cubas (a porção é alta, não tapa nada)
const LUGAR_PALITOS := Vector2(0.72, -0.22)  # ao lado das fritas
const LUGAR_BEBIDA := Vector2(0.62, 0.2)  # na frente, à direita das cubas
const LUGAR_EXTRA := Vector2(0.78, 0.2)  # salgado/doce/sorvete: ao lado da bebida
const CANTO_CUBAS := Vector2(0.08, -0.02)
const LUGAR_BISNAGAS := Vector2(-0.33, -0.27)  # molhos em fila, no canto de trás, atrás da tábua
const PASSO_BISNAGA := 0.07  # canto de trás-esquerdo das cubas: na frente, à direita da tábua

var montagem: Array = []  # ingredientes de baixo pra cima
var pontos_carne: Array = []  # ponto de cada carne posta na montagem
var na_tabua := ""  # ingrediente inteiro esperando a faquinha
var fritas := ""  # ponto da porção de fritas que vai junto ("" = sem fritas)
var bebida := ""  # sabor da bebida que vai junto ("" = sem bebida)
var _bebida_visual: Node3D
var extra := ""  # salgado, doce ou sorvete que vai junto ("" = sem extra)
var _extra_visual: Node3D
var cortando := false
var palitos := false  # batata cortada esperando ir pra fritadeira
var _pilha_visual: Node3D
var _tabua_visual: Node3D
var _topo_visual: Node3D
var _fritas_visual: Node3D
var _palitos_visual: Node3D
var _faca: Node3D
var estacao: EstacaoIngredientes
var _molhos: Node3D
var _bisnagas: Dictionary = {}  # molho -> Node3D
var _altura_tabua := 0.03  # do tampo até a superfície da tábua
var _geracao := 0  # descartar no meio do corte cancela o corte
var _camadas_mostradas := 0  # pra só a camada nova cair na pilha
# Minigame de mira (Mira): desvio de cada camada (Vector2 em x/z, metros) e a nota de cada momento mirado
var desvios: Array = []
var miras: Array = []
var riscos: Dictionary = {}  # molho riscado à mão no cachorro-quente (RiscoMolho): molho -> traços
var proximo_desvio := Vector2.INF  # a tela de cima põe aqui antes de soltar; INF = sem mira
var ultima_mira := ""
# Pratos novos (Pratos): salsicha e asinhas fritas esperam aqui até irem pro pão/balde (ing -> [pontos])
var espera: Dictionary = {}
var _espera_visual: Node3D
const LUGAR_ESPERA := Vector2(-0.16, 0.16)  # na tábua, na frente do lanche (longe das cubas e dos potinhos)

const QUEDA := 0.12  # de quanto mais alto a camada nova cai
const TEMPO_QUEDA := 0.22


func preparar() -> void:
	if visual.name == "Placeholder":
		_placeholder_bancada()
	# os potinhos coloridos do modelo saem: no lugar entram as cubas com os ingredientes de verdade
	for no in visual.find_children("*", "", true, false):
		if str(no.name).begins_with("potinho") or str(no.name).begins_with("ingrediente"):
			(no as Node3D).visible = false
	estacao = EstacaoIngredientes.new()
	estacao.name = "Cubas"
	add_child(estacao)
	estacao.position = Vector3(CANTO_CUBAS.x, tamanho.y + 0.022, CANTO_CUBAS.y)
	Perspectiva.marcar(estacao, 1.12)
	_molhos = Node3D.new()
	_molhos.name = "Bisnagas"
	add_child(_molhos)
	montar_cubas()
	_trocar_tabua()
	_faca = Node3D.new()
	_faca.name = "Faquinha"
	var f := Visuais.modelo("loja", "faquinha", Jogo.ramo, Vector3(0.45, 0.02, 0.04), {"cor": Color("#C9CED3")})
	_faca.add_child(f)
	add_child(_faca)
	_faca_descansando()
	_por_trilho()
	_atualizar_pilha()


## Cada batida da faca na tábua: o alimento dá um pulinho (squash), pra sentir o corte.
func _tuc() -> void:
	if _tabua_visual == null or not is_instance_valid(_tabua_visual):
		return
	var base := _tabua_visual.get_meta("escala", _tabua_visual.scale) as Vector3
	_tabua_visual.set_meta("escala", base)
	Visuais.tocar("faca_corte_unico", -3.0)
	var tw := _tabua_visual.create_tween()
	tw.tween_property(_tabua_visual, "scale", base * Vector3(1.08, 0.85, 1.08), 0.04)
	tw.tween_property(_tabua_visual, "scale", base, 0.08)


## Tábua nova da Marin (loja/lanchonete/tabua) no lugar da que vem no modelo da bancada.
func _trocar_tabua() -> void:
	if visual.name == "Placeholder" or not Visuais.existe("loja", "tabua", Jogo.ramo):
		return
	var velha := visual.find_child("tabua", true, false) as Node3D
	if velha == null:
		return
	velha.visible = false
	var nova := Visuais.modelo("loja", "tabua", Jogo.ramo, Vector3(0.55, 0.05, 0.38))
	nova.name = "TabuaNova"
	nova.position = Vector3(TABUA_X, tamanho.y, 0.0)
	add_child(nova)
	_altura_tabua = ALTURA_TABUA_NOVA


## Faca parada: deitada de lado na beirada da frente (a lâmina aparece), cabo pra direita.
func _faca_descansando() -> void:
	_faca.position = _no_tampo(LUGAR_FACA)
	_faca.position.y = tamanho.y + 0.022
	_faca.rotation = FACA_DEITADA


## Cubas com o pão e o que está liberado (Jogo.ingredientes_nas_cubas) e uma bisnaga por molho liberado.
func montar_cubas() -> void:
	var nas: Array = ["pao"] if Jogo.liberados.has("pao") else []
	nas.append_array(Jogo.ingredientes_nas_cubas())
	if nas != estacao.ingredientes:
		estacao.montar(nas)
	var molhos := Jogo.ingredientes_em_uso().filter(Jogo.eh_molho)
	if molhos == _bisnagas.keys():
		return
	for filho in _molhos.get_children():
		_molhos.remove_child(filho)
		filho.queue_free()
	_bisnagas.clear()
	for i in molhos.size():
		var ing: String = molhos[i]
		var cor := Color(str(Dados.produtos.get(ing, {}).get("cor_placeholder", "#999999")))
		var b := Node3D.new()
		var v := Visuais.modelo("produto", ing, Jogo.ramo, Vector3(0.05, 0.16, 0.05), {"forma": "cilindro", "cor": cor})
		var caixa := Vitrine.caixa_de(v)
		v.scale *= 0.16 / maxf(caixa.size.y, 0.001)
		v.position.y = -caixa.position.y * v.scale.y
		b.add_child(v)
		b.position = _no_tampo(LUGAR_BISNAGAS + Vector2(-PASSO_BISNAGA * i, 0)) - Vector3(0, 0.03, 0)
		b.set_meta("molho", ing)
		_molhos.add_child(b)
		_bisnagas[ing] = b
	_atualizar_bisnagas()


func _enter_tree() -> void:
	if not Eventos.desbloqueio.is_connected(_ao_desbloquear):
		Eventos.desbloqueio.connect(_ao_desbloquear)
	if not Eventos.estoque_mudou.is_connected(_atualizar_bisnagas):
		Eventos.estoque_mudou.connect(_atualizar_bisnagas)


func _ao_desbloquear(_tipo: String, _id: String) -> void:
	if estacao != null:
		montar_cubas()


func _exit_tree() -> void:
	if Eventos.desbloqueio.is_connected(_ao_desbloquear):
		Eventos.desbloqueio.disconnect(_ao_desbloquear)
	if Eventos.estoque_mudou.is_connected(_atualizar_bisnagas):
		Eventos.estoque_mudou.disconnect(_atualizar_bisnagas)


## Bisnaga vazia fica caída de lado: dá pra ver de longe que acabou.
func _atualizar_bisnagas() -> void:
	for ing in _bisnagas:
		var b: Node3D = _bisnagas[ing]
		b.rotation.z = 0.0 if Jogo.tem_na_estacao(ing) else PI / 2.0


## Placeholder até a Marin mandar a bancada: tábua de corte e potinhos dos ingredientes no tampo.
func _placeholder_bancada() -> void:
	var tabua := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(0.42, 0.03, 0.32)
	tabua.mesh = m
	tabua.material_override = Visuais.material(Color("#C89B62"))
	tabua.position = Vector3(0.2, tamanho.y + 0.015, 0.05)
	visual.add_child(tabua)


func acao(j: Jogador) -> String:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing == "":
			return Dados.t("acao_estacao_cheia", {"ing": Dados.nome_ingrediente(str(j.segurando["ingrediente"]))})
		return Dados.t("acao_repor", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.segura("carne"):
		var ing := str(j.segurando.get("ingrediente", "carne"))
		if Pratos.DA_ESPERA.has(ing):
			return Dados.t("acao_salsicha_na_bancada")
		if str(j.segurando.get("ponto", "")) == "cru":
			return "!" + Dados.t("arr_cru_na_bancada")
		if str(j.segurando.get("ponto", "")) == "queimado":
			return Dados.t("acao_carne_queimada_lixo") if ing == "carne" \
				else Dados.t("acao_proteina_queimada_lixo", {"ing": Dados.nome_ingrediente(ing)})
		return Dados.t("acao_carne_no_lanche") if ing == "carne" \
			else Dados.t("acao_proteina_no_lanche", {"ing": Dados.nome_ingrediente(ing).to_lower()})
	if j.segura("asinhas"):
		return Dados.t("acao_asinhas_na_bancada")
	if j.segura("fritas"):
		if str(j.segurando.get("ponto", "")) == "queimado":
			return Dados.t("acao_fritas_queimadas_lixo")
		if fritas != "":
			return Dados.t("acao_ja_tem_fritas")
		return Dados.t("acao_fritas_no_lanche")
	if j.segura("bebida"):
		if bebida != "":
			return Dados.t("acao_ja_tem_bebida")
		return Dados.t("acao_bebida_no_lanche", {"bebida": MaquinaBebida.nome(str(j.segurando.get("sabor", ""))).to_lower()})
	if j.segura("extra"):
		if extra != "":
			return Dados.t("acao_ja_tem_extra")
		return Dados.t("acao_extra_no_lanche", {"item": Extras.nome(str(j.segurando.get("item", ""))).to_lower()})
	if j.mao_vazia():
		if palitos:
			return Dados.t("acao_pegar_palitos")
		return Dados.t("acao_montar_lanche")
	if j.bandeja_com_espaco() and not palitos:
		return Dados.t("acao_montar_lanche")
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if j.segura("caixa"):
		var ing := j.caixa_para()
		if ing != "":
			j.usar_caixa(ing)
			Jogo.repor_estacao(ing)
			Progressao.ganhar("repor_estacao")
			Visuais.tocar("repor")
	elif j.segura("carne") and Pratos.DA_ESPERA.has(str(j.segurando.get("ingrediente", ""))):
		var item := j.esvaziar_mao()  # salsicha: espera no potinho, você solta no pão lá de cima
		receber_espera(str(item["ingrediente"]), [str(item.get("ponto", "ponto"))])
		Visuais.tocar("repor")
	elif j.segura("asinhas"):
		var item := j.esvaziar_mao()
		var pontos: Array = []
		for i in int(item.get("n", Pratos.ASINHAS_NO_BALDE)):
			pontos.append(str(item.get("ponto", "ponto")))
		receber_espera("asinha", pontos)
		Visuais.tocar("repor")
	elif j.segura("carne"):
		if str(j.segurando.get("ponto", "")) == "queimado":
			Eventos.avisar(Dados.t("aviso_carne_queimada_lixo"), "ruim")
			return
		var item := j.esvaziar_mao()
		adicionar_carne(str(item.get("ponto", "ponto")), str(item.get("ingrediente", "carne")))
		if item.has("gema"):
			miras.append(str(item["gema"]))  # como o ovo saiu da casca
	elif j.segura("fritas"):
		if str(j.segurando.get("ponto", "")) == "queimado":
			Eventos.avisar(Dados.t("aviso_fritas_queimadas_lixo"), "ruim")
			return
		if fritas == "":
			por_fritas(str(j.esvaziar_mao().get("ponto", "ponto")))
	elif j.segura("bebida"):
		if bebida == "":
			por_bebida(str(j.esvaziar_mao().get("sabor", "")))
			Visuais.tocar("repor")
	elif j.segura("extra"):
		if extra == "":
			por_extra(str(j.esvaziar_mao().get("item", "")))
			Visuais.tocar("repor")
	elif j.mao_vazia():
		if palitos:
			j.segurar(pegar_palitos())
			return
		loja.abrir_montagem(self)
	elif j.bandeja_com_espaco() and not palitos:
		loja.abrir_montagem(self)  # o lanche embrulhado vai pra bandeja


# --- Montagem (tela, jogador e testes) ------------------------------------------------

## Carne, frango, linguiça ou peixe que veio do fogo (cada um com o seu ponto).
func adicionar_carne(ponto: String, ing := "carne") -> void:
	montagem.append(ing)
	desvios.append(_consumir_desvio())
	pontos_carne.append(ponto)
	_atualizar_pilha()


## O que a tela chama ao tocar num ingrediente: os que precisam de faca vão inteiros pra tábua.
func escolher(ing: String) -> bool:
	if Pratos.DA_ESPERA.has(ing):
		return _da_espera(ing)
	if cortando or na_tabua != "":
		return false
	if Pratos.eh_base(ing) and ing != "pao" and montagem.any(func(m): return Pratos.eh_base(str(m))):
		return false  # um prato por vez
	if not precisa_cortar(ing):
		return adicionar(ing)
	if ing == "pao" and montagem.has("pao"):
		return false
	# cortado de manhã (preparo): vai direto pro lanche, sem passar pela tábua
	if int(Jogo.precortado.get(ing, 0)) > 0 and not eh_de_fritar(ing) and not Pratos.eh_base(ing):
		Jogo.precortado[ing] = int(Jogo.precortado[ing]) - 1
		_empilhar(ing)
		_atualizar_pilha()
		return true
	if eh_de_fritar(ing) and palitos:
		return false
	if not Jogo.usar_da_estacao(ing):
		return false
	na_tabua = ing
	_atualizar_tabua()
	return true


## Salsicha/asinha da espera vai pro prato (o ponto dela conta na nota como o da carne).
func _da_espera(ing: String) -> bool:
	var lista: Array = espera.get(ing, [])
	if lista.is_empty():
		return false
	var ponto := str(lista.pop_front())
	montagem.append(ing)
	pontos_carne.append(ponto)
	desvios.append(_consumir_desvio())
	_atualizar_espera()
	_atualizar_pilha()
	return true


## Loja fechada e sem lanche começado: o que corta vira preparo do dia (porções na cuba).
func preparando() -> bool:
	return Jogo.fase == "fechada" and montagem.is_empty()


func precisa_cortar(ing: String) -> bool:
	return ing in Dados.ramo(Jogo.ramo).get("cortar", [])


func eh_de_fritar(ing: String) -> bool:
	return ing in Dados.ramo(Jogo.ramo).get("fritar", [])


## Tira os palitos de batata de perto da tábua (pra levar à fritadeira).
func pegar_palitos() -> Dictionary:
	if not palitos:
		return {}
	palitos = false
	_atualizar_palitos()
	return {"tipo": "batata_palito"}


## Passa a faquinha no que está na tábua; quando termina, o pedaço entra no lanche.
func cortar() -> void:
	if na_tabua == "" or cortando:
		return
	cortando = true
	var g := _geracao
	var ing := na_tabua
	Visuais.tocar("faca_cortando")
	var rapidez := Jogo.efeito("velocidade_corte", 1.0)  # faca de aço corta mais rápido
	var tw := _faca.create_tween().set_speed_scale(rapidez * 0.65).set_trans(Tween.TRANS_SINE)
	var alvo := _no_tampo(LUGAR_CORTE)
	var cabo := alvo + Vector3(0.2, 0.03, 0.0)  # o cabo fica à direita; a lâmina passa por cima do alimento
	if ing == "pao":
		# corte deitado, no meio do pão, serrando pra lá e pra cá
		var meio := cabo + Vector3(0, 0.035, 0)
		tw.set_parallel(true)
		tw.tween_property(_faca, "position", meio + Vector3(0.06, 0.04, 0), 0.12)
		tw.tween_property(_faca, "rotation", FACA_DEITADA, 0.12)
		tw.set_parallel(false)
		for i in 2:
			tw.tween_property(_faca, "position", meio + Vector3(-0.06, 0, 0), 0.11)
			tw.tween_property(_faca, "position", meio + Vector3(0.06, 0, 0), 0.11)
	else:
		# três batidas: a faca fica de pé e balança no cabo — a ponta sobe e desce, andando um pouco
		tw.set_parallel(true)
		tw.tween_property(_faca, "position", cabo + Vector3(0, 0.07, 0), 0.12)
		tw.tween_property(_faca, "rotation", FACA_EM_PE + Vector3(0, 0, BALANCO), 0.12)
		tw.set_parallel(false)
		for i in 3:
			var passo := Vector3(0, 0, -0.035 + 0.035 * i)
			tw.set_parallel(true)
			tw.tween_property(_faca, "position", cabo + passo, 0.07).set_ease(Tween.EASE_IN)
			tw.tween_property(_faca, "rotation", FACA_EM_PE, 0.07).set_ease(Tween.EASE_IN)
			tw.set_parallel(false)
			tw.tween_callback(_tuc)
			tw.set_parallel(true)
			tw.tween_property(_faca, "position", cabo + passo + Vector3(0, 0.05, 0), 0.075).set_ease(Tween.EASE_OUT)
			tw.tween_property(_faca, "rotation", FACA_EM_PE + Vector3(0, 0, BALANCO), 0.075).set_ease(Tween.EASE_OUT)
			tw.set_parallel(false)
	var descanso := _no_tampo(LUGAR_FACA)
	descanso.y = tamanho.y + 0.022
	tw.set_parallel(true)
	tw.tween_property(_faca, "position", descanso, 0.12)
	tw.tween_property(_faca, "rotation", FACA_DEITADA, 0.12)
	await get_tree().create_timer(TEMPO_CORTE / rapidez).timeout
	if g != _geracao or not is_inside_tree():
		return
	cortando = false
	na_tabua = ""
	if eh_de_fritar(ing):
		palitos = true
		_atualizar_palitos()
	elif preparando() and not Pratos.eh_base(ing):
		# preparo (PlateUp, Cook Serve Delicious): de manhã, um corte rende várias porções pro dia
		var extra := 0
		var lote := int(Dados.cfg("porcoes_por_preparo", 4))
		while extra < lote - 1 and Jogo.usar_da_estacao(ing):
			extra += 1
		Jogo.precortado[ing] = int(Jogo.precortado.get(ing, 0)) + 1 + extra
		Jogo.contar("precortes")
		Progressao.ganhar("precorte")
		Eventos.avisar(Dados.t("aviso_precortado", {"n": 1 + extra, "ing": Dados.nome_ingrediente(ing).to_lower()}), "bom")
	else:
		_empilhar(ing)
	_atualizar_tabua()
	_atualizar_pilha()


func por_fritas(ponto_fritas: String) -> void:
	fritas = ponto_fritas
	_atualizar_fritas()


func por_bebida(sabor: String) -> void:
	bebida = sabor
	if _bebida_visual != null:
		_bebida_visual.queue_free()
		_bebida_visual = null
	if bebida == "":
		return
	_bebida_visual = MaquinaBebida.copo(bebida)
	_bebida_visual.scale = Vector3.ONE * 0.75
	_bebida_visual.position = _no_tampo(LUGAR_BEBIDA)
	add_child(_bebida_visual)
	Perspectiva.marcar(_bebida_visual, 1.25)


func por_extra(id: String) -> void:
	extra = id
	if _extra_visual != null:
		_extra_visual.queue_free()
		_extra_visual = null
	if extra == "":
		return
	_extra_visual = Extras.visual(extra)
	_extra_visual.position = _no_tampo(LUGAR_EXTRA)
	add_child(_extra_visual)
	Perspectiva.marcar(_extra_visual, 1.25)


func adicionar(ing: String) -> bool:
	if Proteina.eh(ing) or not Jogo.usar_da_estacao(ing):
		return false
	_empilhar(ing)
	_atualizar_pilha()
	return true


## Põe o ingrediente na pilha. O pão é sempre a base: se a carne chegou antes, o pão entra por baixo dela.
func _empilhar(ing: String) -> void:
	var d := _consumir_desvio()
	if Pratos.eh_base(ing):
		montagem.insert(0, ing)
		desvios.insert(0, d)
	else:
		montagem.append(ing)
		desvios.append(d)


## Desvio da mira pendurado pela tela de cima (zero se soltou sem mirar); anota a nota do momento.
func _consumir_desvio() -> Vector2:
	var d := Vector2.ZERO
	ultima_mira = ""
	if proximo_desvio != Vector2.INF:
		d = Mira.limitar(proximo_desvio)
		ultima_mira = Mira.nota(d)
		miras.append(ultima_mira)
		if ultima_mira == "perfeito":
			Jogo.contar("mira_perfeita")
	proximo_desvio = Vector2.INF
	return d


## Prato que está sendo montado ("" = hambúrguer; "cachorro", "asinhas", "pastel").
func prato() -> String:
	return Pratos.prato(montagem)


## Quanto tem pra pegar no potinho: a espera (salsicha/asinhas fritas) ou o estoque da estação.
func estoque_pote(ing: String) -> int:
	if Pratos.DA_ESPERA.has(ing):
		return (espera.get(ing, []) as Array).size()
	return int(Jogo.estoque_estacao.get(ing, 0))


## Salsicha frita ou porção de asinhas chegando da cozinha: espera num potinho da bancada.
func receber_espera(ing: String, pontos: Array) -> void:
	if not espera.has(ing):
		espera[ing] = []
	(espera[ing] as Array).append_array(pontos)
	_atualizar_espera()


func _atualizar_espera() -> void:
	if _espera_visual != null:
		_espera_visual.queue_free()
		_espera_visual = null
	var total := 0
	for k in espera:
		total += (espera[k] as Array).size()
	if total == 0 or not is_inside_tree():
		return
	_espera_visual = Node3D.new()
	_espera_visual.name = "Espera"
	_espera_visual.position = _no_tampo(LUGAR_ESPERA)
	add_child(_espera_visual)
	Perspectiva.marcar(_espera_visual, 1.25)
	var x := 0.0
	for k in espera:
		var lista: Array = espera[k]
		if lista.is_empty():
			continue
		var grupo := Node3D.new()
		grupo.name = "Espera_" + str(k)
		grupo.position.x = x
		_espera_visual.add_child(grupo)
		if k == "asinha":
			grupo.add_child(Pratos.porcao_asinhas(lista.size(), str(lista[0])))
		else:
			for i in lista.size():
				var v := Pratos.modelo(str(k) + "_" + Pratos.ponto_do_modelo(str(lista[i])))
				v.position = Vector3(0, i * 0.026, 0)
				grupo.add_child(v)
		x += 0.13


## Nó do potinho de espera (a tela de cima usa como pote).
func no_espera(ing: String) -> Node3D:
	if _espera_visual == null:
		return null
	return _espera_visual.get_node_or_null("Espera_" + ing) as Node3D


## Momento de mira: ingrediente que cai direto no lanche (não molho), até `por_prato` por lanche.
func aceita_mira(ing: String) -> bool:
	if preparando() or ing in Dados.progressao.get("molhos", []) or Pratos.eh_base(ing):
		return false
	return miras.size() < Mira.por_prato()


## Molho no cachorro-quente com a salsicha já no pão: é riscado à mão (MiniBisnaga).
func quer_bisnaga(ing: String) -> bool:
	return prato() == "cachorro" and montagem.has("salsicha") and Pratos.MOLHO.has(ing) and not riscos.has(ing) \
		and not preparando() and Jogo.tem_na_estacao(ing)


func por_molho(ing: String, tracos: Array, nota: String) -> bool:
	if not Jogo.usar_da_estacao(ing):
		return false
	riscos[ing] = tracos
	miras.append(nota)
	if nota == "perfeito":
		Jogo.contar("mira_perfeita")
	montagem.append(ing)
	desvios.append(Vector2.ZERO)
	_camadas_mostradas = montagem.size()  # já está no lugar: não cai do alto
	_atualizar_pilha()
	return true


## Meio do topo do lanche (onde a marquinha aparece), no espaço da bancada.
func centro_mira() -> Vector3:
	var c := _no_tampo(LUGAR_PILHA)
	if _pilha_visual != null and _pilha_visual.get_child_count() > 0:
		var topo := Vitrine.caixa_de(_pilha_visual).end.y
		c.y += maxf(topo, 0.0)  # o meio é sempre o do pão: camada torta não arrasta a marquinha
	return c


func descartar() -> void:
	montagem.clear()
	desvios.clear()
	miras.clear()
	riscos.clear()
	proximo_desvio = Vector2.INF
	pontos_carne.clear()
	na_tabua = ""
	fritas = ""
	_atualizar_fritas()
	por_bebida("")
	por_extra("")
	_geracao += 1
	if cortando:
		cortando = false
		_faca_descansando()
	_atualizar_tabua()
	_atualizar_pilha()


func embrulhar() -> Dictionary:
	if prato() == "pastel":
		# pastel não embrulha: fecha (borda de garfo) e vai cru pra fritadeira
		var cru := {"tipo": "pastel_cru", "ingredientes": montagem.duplicate()}
		if not miras.is_empty():
			cru["mira"] = miras.duplicate()
		descartar()
		Visuais.tocar("embrulhar_som", -4.0)
		return cru
	var lanche := {"tipo": "lanche", "ingredientes": montagem.duplicate(), "pontos_carne": pontos_carne.duplicate(),
		"fritas": fritas, "bebida": bebida, "extra": extra}
	if not miras.is_empty():
		lanche["mira"] = miras.duplicate()
	if not riscos.is_empty():
		lanche["riscos"] = riscos.duplicate(true)
	_animar_fechando(montagem.duplicate())
	descartar()
	return lanche


## Fechar o lanche: um "fantasma" do lanche aberto fica na tábua, o pão de cima desce, a pilha
## se assenta (fica compacta) e dá uma apertadinha. Só enfeite: o lanche já foi pra mão.
func _animar_fechando(ings: Array) -> void:
	if ings.is_empty() or not is_inside_tree():
		return
	var aberto := LancheVisual.criar(ings, Jogo.ramo, false)
	var fechado := LancheVisual.criar(ings, Jogo.ramo, true)
	RiscoMolho.aplicar(aberto, ings, riscos)
	RiscoMolho.aplicar(fechado, ings, riscos)
	var base := _no_tampo(LUGAR_PILHA)
	aberto.position = base
	add_child(aberto)
	var tw := create_tween()
	if ings.has("pao") and fechado.get_child_count() > 0:
		var topo := fechado.get_child(fechado.get_child_count() - 1) as Node3D
		fechado.remove_child(topo)
		var alvo_topo := topo.position
		topo.position = alvo_topo + Vector3(0, QUEDA * 1.5, 0)
		aberto.add_child(topo)
		tw.tween_property(topo, "position", alvo_topo + Vector3(0, 0.02, 0), 0.16).set_ease(Tween.EASE_IN)
	# assenta: cada camada vai pra altura do lanche fechado
	tw.tween_callback(func():
		var n := mini(aberto.get_child_count(), fechado.get_child_count())
		for i in n:
			var alvo: Node3D = fechado.get_child(i)
			var t2 := aberto.create_tween()
			t2.tween_property(aberto.get_child(i), "position", alvo.position, 0.12).set_ease(Tween.EASE_OUT))
	tw.tween_property(aberto, "scale", Vector3(1.12, 0.84, 1.12), 0.08)
	tw.tween_property(aberto, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.25)
	tw.tween_callback(func():
		aberto.queue_free()
		fechado.free())


func _atualizar_pilha() -> void:
	if _pilha_visual != null:
		_pilha_visual.queue_free()
	_pilha_visual = LancheVisual.criar(montagem, Jogo.ramo)
	RiscoMolho.aplicar(_pilha_visual, montagem, riscos)
	_pilha_visual.position = _no_tampo(LUGAR_PILHA)
	add_child(_pilha_visual)
	Perspectiva.marcar(_pilha_visual, 1.25)
	for i in mini(desvios.size(), _pilha_visual.get_child_count()):
		if desvios[i] != Vector2.ZERO:
			Mira.entortar(_pilha_visual.get_child(i), desvios[i])
	# a camada nova cai do alto, uma por uma
	var n := _pilha_visual.get_child_count()
	if n > _camadas_mostradas and n > 0 and is_inside_tree():
		var nova := _pilha_visual.get_child(n - 1) as Node3D
		var alvo := nova.position
		nova.position = alvo + Vector3(0, QUEDA, 0)
		var tw := create_tween()
		tw.tween_property(nova, "position", alvo, TEMPO_QUEDA).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_camadas_mostradas = n
	# o topo do pão espera de lado, pra fechar quando embrulhar
	if _topo_visual != null:
		_topo_visual.queue_free()
		_topo_visual = null
	if montagem.has("pao"):
		_topo_visual = Visuais.modelo("produto", "pao_cima", Jogo.ramo, Vector3(0.3, 0.1, 0.3),
			{"forma": "cilindro", "cor": Color("#E3B26B")})
		_topo_visual.position = _no_tampo(LUGAR_TOPO)
		add_child(_topo_visual)
		Perspectiva.marcar(_topo_visual, 1.25)


func _atualizar_fritas() -> void:
	if _fritas_visual != null:
		_fritas_visual.queue_free()
		_fritas_visual = null
	if fritas == "":
		return
	_fritas_visual = Fritadeira.porcao_visual(fritas)
	_fritas_visual.position = _no_tampo(LUGAR_FRITAS)
	add_child(_fritas_visual)
	Perspectiva.marcar(_fritas_visual, 1.25)


func _atualizar_palitos() -> void:
	if _palitos_visual != null:
		_palitos_visual.queue_free()
		_palitos_visual = null
	if not palitos:
		return
	_palitos_visual = Visuais.modelo("produto", "punhado_palitos", Jogo.ramo, Vector3(0.15, 0.05, 0.1),
		{"cor": Fritadeira.COR_CRUA})
	_palitos_visual.position = _no_tampo(LUGAR_PALITOS)
	add_child(_palitos_visual)


func _atualizar_tabua() -> void:
	if _tabua_visual != null:
		_tabua_visual.queue_free()
		_tabua_visual = null
	if na_tabua == "":
		return
	_tabua_visual = Visuais.modelo_ingrediente(na_tabua, Vector3(0.26, 0.14, 0.26))
	# tamanho de verdade na tábua (os modelos são grandões, estilo Overcooked): a faca precisa aparecer
	var caixa := Vitrine.caixa_de(_tabua_visual)
	var lado := maxf(maxf(caixa.size.x, caixa.size.z), 0.001) * _tabua_visual.scale.x
	var quer := 0.22 if na_tabua == "pao" else 0.15
	if lado > quer:
		_tabua_visual.scale *= quer / lado
	_tabua_visual.position = _no_tampo(LUGAR_CORTE)
	add_child(_tabua_visual)


## Trilho com as comandinhas penduradas no fundo da bancada, por cima das cubas.
func _por_trilho() -> void:
	var t := TrilhoTickets.criar(loja, minf(tamanho.x - 0.1, 0.9))
	add_child(t)
	t.position = Vector3(0.12, tamanho.y + TrilhoTickets.ALTURA_BARRA, -tamanho.z / 2.0 + 0.06)


## Ponto no tampo a partir de um lugar relativo à tábua (no placeholder a tábua fica em x 0.2).
func _no_tampo(lugar: Vector2) -> Vector3:
	var tabua := 0.2 if visual.name == "Placeholder" else TABUA_X
	var em_cima := absf(lugar.x) <= 0.27 and absf(lugar.y) <= 0.18  # em cima da tábua ou do lado, no tampo
	return Vector3(tabua + lugar.x, tamanho.y + (_altura_tabua if em_cima else 0.03), lugar.y)
