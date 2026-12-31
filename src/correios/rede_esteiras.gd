class_name RedeEsteiras
extends Node3D
## Os pacotes que andam nas esteiras da agência. Cada um tem um número (quantos metros já andou no trecho): não tem física, e trecho
## em que ninguém se mexe sai da conta. A ligação das peças é do MapaEsteiras; o que existe de verdade é o que está no Correio
## (`onde` = "esteira", com a posição salva), então fechar o jogo no meio não perde nada.
##
## Desenho: um corpo só pra todas as esteiras, uma borracha só (o material corre com a textura) e uma MultiMesh por tipo de caixa.

const GAP := 0.5  # m entre dois pacotes seguidos
const BEIRA := 0.22  # m: onde espera quem vai entrar num cruzamento ocupado, e onde para quem chega numa ponta solta
const TIQUE := 0.35
const LONGE_BRACO := 4.5  # m que a esteira antiga (sem ligação) alcança
const VERDE := Color("#7FD08A")
const AMBAR := Color("#F2B33D")
const VERMELHO := Color("#E2574C")


class Item extends RefCounted:
	var id := 0
	var p: Dictionary
	var t: MapaEsteiras.Trecho
	var s := 0.0
	var giro := 0.0
	var de := Vector3.INF  # de onde pulou pra esteira
	var voo := 1.0
	var via := -1  # num desvio ou na triagem: a boca escolhida (ordem do trecho), -1 = ainda não
	var suja := true  # a posição salva está velha
	var parou := 0.0  # s parado sem poder seguir
	var desenho: Array = []  # [[chave da MultiMesh, índice], ...]
	var some := false  # a tela da triagem está com ele na mão: aqui ele não aparece


var loja: LojaCorreios
var mapa := MapaEsteiras.new()
var itens := {}  # id -> Item
var movidos := 0  # quantos pacotes andaram no último quadro (medição)
var entregues := 0  # quantos já saíram pela ponta desde que a loja abriu
var _ativos := {}  # Trecho -> true
var _voando: Array = []
var pressa := 1.0  # a triagem apressa a linha conforme a sequência
var _estacoes: Array = []  # índice das peças em que alguém (ou o leitor) escolhe a saída
var _rng := RandomNumberGenerator.new()
var _dono := {}  # índice da peça de cruzamento -> Item que tem a vez
var _fontes := {}  # Trecho da entrada -> [balcões e mesas encostados]
var _destinos := {}  # Trecho da saída -> gaiola, estante ou mesa na frente
var _tique := 0.0
var _na_obra := false
var _assina := []
var _vel := 0.75
var _refez_desenho := false
var _corpo: MeshInstance3D
var _borracha: MeshInstance3D
var _grupos := {}  # chave -> MultiMeshInstance3D
var _luzes: MultiMeshInstance3D
var _setas: MultiMeshInstance3D
var _bocas_obra: MultiMeshInstance3D

static var _mat_borracha: StandardMaterial3D
static var _malhas := {}


func _ready() -> void:
	name = "RedeEsteiras"
	_vel = Correio.num("esteira_vel", 0.75)
	_corpo = MeshInstance3D.new()
	add_child(_corpo)
	_borracha = MeshInstance3D.new()
	_borracha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_borracha)
	_luzes = _multi("luzes", _malha_luz(), true)
	_setas = _multi("setas", _malha_seta(), true)
	_bocas_obra = _multi("bocas", _malha_boca(), true)
	refazer()


# --- A rede ---------------------------------------------------------------------------------------

func pecas() -> Array:
	return loja.pecas.filter(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and o.is_inside_tree() and MapaEsteiras.eh(o.id_peca))


## Alguma peça entrou, saiu, girou ou andou: religa tudo. Os pacotes ficam na peça em que estavam (vão junto com ela); se ela foi
## embora, passam pra esteira mais perto ou descem pro chão ao lado.
func refazer() -> void:
	var onde := {}  # id -> [peça, trecho, s no sentido do desenho]
	for it: Item in itens.values():
		var o = mapa.pecas[it.t.peca]["ref"]
		if is_instance_valid(o) and not o.is_queued_for_deletion():
			onde[it.id] = [o, it.t.ordem, it.t.comp - it.s if it.t.ao_contrario else it.s]
		_salvar_lugar(it)
	var lista := []
	for o: ObjetoLoja in pecas():
		lista.append({"id": o.id_peca, "xf": o.global_transform if o.visible else Transform3D(o.global_basis, o.global_position + Vector3(0, -50, 0)), "ref": o})
	mapa = MapaEsteiras.montar(lista)
	_assina = _assinatura()
	_ativos.clear()
	_voando.clear()
	_dono.clear()
	var antigos := itens
	itens = {}
	var de_quem := {}
	for i in mapa.pecas.size():
		de_quem[mapa.pecas[i]["ref"]] = i
	for it: Item in antigos.values():
		if not onde.has(it.id) or not de_quem.has(onde[it.id][0]):
			continue
		var t: MapaEsteiras.Trecho = mapa.da_peca[de_quem[onde[it.id][0]]][onde[it.id][1]]
		it.t = t
		it.s = clampf(t.comp - onde[it.id][2] if t.ao_contrario else onde[it.id][2], 0.0, t.comp)
		it.voo = 1.0
		it.suja = true
		itens[it.id] = it
		t.fila.append(it)
	for t in mapa.trechos:
		t.fila.sort_custom(func(a, b): return a.s > b.s)
		if not t.fila.is_empty():
			_ativos[t] = true
	_estacoes = range(mapa.pecas.size()).filter(func(i): return mapa.da_peca[i][0].tipo in ["triagem", "auto"])
	_achar_vizinhos()
	_conferir()
	_desenhar_pecas()
	_desenhar_luzes()
	_refez_desenho = true


## A ligação de agora sem uma das peças (a que está sendo arrastada procura onde encaixar nas outras).
func mapa_sem(fora: ObjetoLoja) -> MapaEsteiras:
	return MapaEsteiras.montar(pecas().filter(func(o): return o != fora and o.visible).map(func(o): return {"id": o.id_peca, "xf": o.global_transform, "ref": o}))


func _assinatura() -> Array:
	var r := []
	for o: ObjetoLoja in pecas():
		r.append([o, o.global_transform, o.visible])
	return r


## Quem está encostado em cada entrada (de onde ela puxa) e na frente de cada saída (onde ela despeja).
func _achar_vizinhos() -> void:
	_fontes.clear()
	_destinos.clear()
	for t in mapa.trechos:
		if t.tipo == "entrada":
			var perto := []
			for o: ObjetoLoja in loja.com_papel("balcao") + loja.com_papel("embalar"):
				for q in [Vector3(-0.5, 0, 0), Vector3(-0.3, 0, 0.25), Vector3(-0.3, 0, -0.25), Vector3(0.3, 0, 0.25), Vector3(0.3, 0, -0.25)]:
					if RegrasObra.distancia(o, t.xf * q) < 0.3:
						perto.append(o)
						break
			_fontes[t] = perto
		elif t.tipo == "saida":
			var melhor: ObjetoLoja = null
			var d := 0.34
			for o: ObjetoLoja in loja.com_papel("gaiola") + loja.com_papel("retirada") + loja.com_papel("embalar") + loja.com_papel("conferir"):
				var x := RegrasObra.distancia(o, t.xf * Vector3(0.45, 0, 0))
				if x < d:
					d = x
					melhor = o
			_destinos[t] = melhor


func destino_da(t: MapaEsteiras.Trecho) -> ObjetoLoja:
	var o = _destinos.get(t)
	return o if o != null and is_instance_valid(o) and not o.is_queued_for_deletion() else null


## Esteira antiga, de antes de elas se ligarem: sozinha, pega do balcão e deixa na mesa com os próprios braços.
func _tem_bracos(t: MapaEsteiras.Trecho) -> bool:
	var o: ObjetoLoja = mapa.pecas[t.peca]["ref"]
	return t.tipo == "reta" and t.prox.is_empty() and t.antes.is_empty() and is_instance_valid(o) and bool((o.get_meta("dados", {}) as Dictionary).get("bracos", false))


func _congelada(t: MapaEsteiras.Trecho) -> bool:
	var o = mapa.pecas[t.peca]["ref"]
	return not is_instance_valid(o) or o.has_meta("em_obra") or not o.visible


# --- Pôr e tirar ----------------------------------------------------------------------------------

## Dá pra pôr um pacote em `s`? (tem de sobrar o espaço de um na frente e atrás)
func cabe(t: MapaEsteiras.Trecho, s: float) -> bool:
	if _congelada(t):
		return false
	for it: Item in t.fila:
		if absf(it.s - s) < GAP * 0.94:
			return false
	for o in t.antes:
		if not o.fila.is_empty() and (o.comp - o.fila[0].s) + s < GAP * 0.8:
			return false
	for o in t.prox:
		if not o.fila.is_empty() and (t.comp - s) + o.fila[-1].s < GAP * 0.8:
			return false
	return true


## Põe o pacote na esteira. `de`: de onde ele pula (a mão, o balcão).
func por(p: Dictionary, t: MapaEsteiras.Trecho, s: float, de := Vector3.INF) -> void:
	soltar(int(p["id"]))
	p.erase("reservado")
	p.erase("com")
	Correio.por(p, "esteira", "", t.lugar(s).origin)
	var it := Item.new()
	it.id = int(p["id"])
	it.p = p
	it.t = t
	it.s = s
	it.giro = t.lugar(s).basis.get_euler().y
	if de.is_finite():
		it.de = de
		it.voo = 0.0
		_voando.append(it)
	var i := 0
	while i < t.fila.size() and t.fila[i].s > s:
		i += 1
	t.fila.insert(i, it)
	itens[it.id] = it
	_acordar(t)
	_refez_desenho = true


## Tira da esteira (alguém pegou). O pacote continua no Correio: quem chamou diz onde ele está agora.
func soltar(id: int) -> void:
	var it: Item = itens.get(id)
	if it == null:
		return
	itens.erase(id)
	it.t.fila.erase(it)
	_voando.erase(it)
	for k in _dono.keys():
		if _dono[k] == it:
			_dono.erase(k)
	_acordar(it.t)
	_refez_desenho = true


## Põe no lugar livre mais perto de `alvo` (na loja). false = não tem espaço ali.
func por_perto(p: Dictionary, alvo: Vector3, de := Vector3.INF, ate_onde := 0.55, so_peca := -1) -> bool:
	var melhor: Array = []
	for t in mapa.trechos:
		if (so_peca >= 0 and t.peca != so_peca) or _congelada(t) or _escondido(t):
			continue
		var q := t.mais_perto(alvo)
		if q[1] > ate_onde:
			continue
		for desvio in [0.0, 0.25, -0.25, 0.5, -0.5]:
			var s := clampf(q[0] + desvio, 0.0, t.comp)
			var nota: float = q[1] + absf(desvio)
			if (melhor.is_empty() or nota < melhor[2]) and cabe(t, s):
				melhor = [t, s, nota]
	if melhor.is_empty():
		return false
	por(p, melhor[0], melhor[1], de)
	return true


## Embaixo do piso não se põe nem se pega nada.
func _escondido(t: MapaEsteiras.Trecho) -> bool:
	return t.tipo == "passagem"


## O pacote que o jogador quer: em primeira pessoa, o mais perto da mira; de cima, o mais perto dele. {} = nenhum.
func mirado(j: Jogador, o: ObjetoLoja) -> Dictionary:
	var alvo := ponto_mirado(j, o)
	var melhor: Item = null
	var d := 0.5 if not j.de_cima() else 1.3
	for it: Item in itens.values():
		var q := _onde(it)
		if q.y < 0.3 or it.voo < 1.0 or it.p.get("reservado", false):
			continue
		var x := Vector2(q.x - alvo.x, q.z - alvo.z).length()
		if x < d:
			d = x
			melhor = it
	return melhor.p if melhor != null else {}


## Onde a mira cruza a altura da borracha (de cima: o próprio móvel mais perto do jogador).
func ponto_mirado(j: Jogador, o: ObjetoLoja) -> Vector3:
	if j.de_cima() or j.camera == null:
		var l := o.global_transform.affine_inverse() * j.global_position
		return o.to_global(Vector3(clampf(l.x, -o.tamanho.x / 2.0, o.tamanho.x / 2.0), 0, clampf(l.z, -o.tamanho.z / 2.0, o.tamanho.z / 2.0)))
	var c := j.camera.global_position
	var d := -j.camera.global_basis.z
	if d.y > -0.05:
		return o.global_position
	return c + d * ((MapaEsteiras.ALTO + 0.12 - c.y) / d.y)


func indice(o: ObjetoLoja) -> int:
	for i in mapa.pecas.size():
		if is_same(mapa.pecas[i]["ref"], o):
			return i
	return -1


func na_peca(o: ObjetoLoja) -> Array:
	var i := indice(o)
	return itens.values().filter(func(it): return it.t.peca == i) if i >= 0 else []


# --- Andar ----------------------------------------------------------------------------------------

func _acordar(t: MapaEsteiras.Trecho, volta := 0) -> void:
	_ativos[t] = true
	if volta < 3:
		for o in t.antes:
			_acordar(o, volta + 1)


func _process(delta: float) -> void:
	var obra: bool = loja.modo_obra != null and is_instance_valid(loja.modo_obra)
	obra = obra or loja.construcao.carregando()
	if obra != _na_obra:
		_na_obra = obra
		refazer()
	elif obra and _mudou_na_obra():
		refazer()
	movidos = 0
	if not _ativos.is_empty():
		var passo := _vel * pressa * minf(delta, 0.1)
		for t: MapaEsteiras.Trecho in _ativos.keys():
			if not _andar(t, passo):
				_ativos.erase(t)
		if movidos > 0:
			var m := material_borracha()
			m.uv1_offset.y = fmod(m.uv1_offset.y - passo / 0.5, 1.0)
	if not _voando.is_empty():
		for it: Item in _voando.duplicate():
			it.voo = minf(it.voo + delta / 0.32, 1.0)
			_por_desenho(it)
			if it.voo >= 1.0:
				_voando.erase(it)
				Visuais.tocar_em("caixa_batendo", _onde(it), -14.0, 1.35)
	_tique -= delta
	if _tique <= 0.0:
		_tique = TIQUE
		_conferir()
		_puxar()
		_despejar()
		_ler_carimbos()
		_desenhar_luzes()
	if _refez_desenho:
		_refez_desenho = false
		_desenhar_pacotes()


func _mudou_na_obra() -> bool:
	var a := _assinatura()
	if a.size() != _assina.size():
		return true
	for i in a.size():
		if not is_same(a[i][0], _assina[i][0]) or a[i][1] != _assina[i][1] or a[i][2] != _assina[i][2]:
			return true
	return false


## Um passo de todos deste trecho. false = ninguém se mexeu (o trecho dorme até alguém acordar).
func _andar(t: MapaEsteiras.Trecho, passo: float) -> bool:
	if t.fila.is_empty() or _congelada(t):
		return false
	var mexeu := false
	var limite := 0.0
	var i := 0
	while i < t.fila.size():
		var it: Item = t.fila[i]
		limite = _limite(t, it) if i == 0 else t.fila[i - 1].s - GAP
		var novo := minf(it.s + passo, limite)
		if novo > it.s + 0.0004:
			it.s = novo
			it.suja = true
			it.parou = 0.0
			mexeu = true
			movidos += 1
			if i == 0 and novo >= t.comp:
				var n := _proximo(t, it)
				if n != null:
					t.fila.pop_front()
					_entrar(it, n, novo - t.comp)
					_por_desenho(it)
					continue
			_por_desenho(it)
		i += 1
	if mexeu:
		for o in t.antes:
			_acordar(o, 1)
	return mexeu


func _entrar(it: Item, n: MapaEsteiras.Trecho, s: float) -> void:
	var velho := it.t
	it.t = n
	it.s = minf(s, n.comp)
	n.fila.append(it)
	_ativos[n] = true
	if velho.peca != n.peca:
		if _dono.get(velho.peca) == it:
			_dono.erase(velho.peca)
			for o: MapaEsteiras.Trecho in mapa.da_peca[velho.peca]:
				_acordar(o)
		it.via = -1


## Até onde o primeiro da fila pode ir.
func _limite(t: MapaEsteiras.Trecho, it: Item) -> float:
	var n := _proximo(t, it)
	if n == null:
		return t.comp if t.tipo == "saida" or t.boca_fim < 0 or _tem_bracos(t) else maxf(t.comp - BEIRA, t.comp * 0.5)
	if n.tipo == "juncao" and n.peca != t.peca:
		if _cruzamento_ocupado(n.peca, it):
			return t.comp - BEIRA
		if it.s >= t.comp - BEIRA - 0.05:
			_dono[n.peca] = it
	var longe := t.comp
	var k := n
	var volta := 0
	while k != null and volta < 6:
		if not k.fila.is_empty():
			return longe + k.fila[-1].s - GAP
		longe += k.comp
		if longe - t.comp >= GAP:
			break
		k = _proximo(k, it)
		volta += 1
	return INF


func _cruzamento_ocupado(peca: int, it: Item) -> bool:
	var d: Item = _dono.get(peca)
	if d != null and d != it:
		return true
	for t: MapaEsteiras.Trecho in mapa.da_peca[peca]:
		for o: Item in t.fila:
			if o != it:
				return true
	return false


## Pra onde ele vai depois deste trecho. null = ponta solta, ou ninguém decidiu ainda.
func _proximo(t: MapaEsteiras.Trecho, it: Item) -> MapaEsteiras.Trecho:
	if t.prox.is_empty():
		return null
	if t.boca_fim >= 0:
		return t.prox[0] if not _congelada(t.prox[0]) else null
	match t.tipo:
		"desvio":
			return mapa.da_peca[t.peca][via_do_desvio(mapa.pecas[t.peca]["ref"])]
		"auto", "triagem":
			return mapa.da_peca[t.peca][it.via] if it.via > 0 else null
	return t.prox[0]


## A alavanca do desvio: 1 em frente, 2 à esquerda, 3 à direita (a ordem dos trechos).
static func via_do_desvio(o: ObjetoLoja) -> int:
	return clampi(int((o.get_meta("dados", {}) as Dictionary).get("via", 1)), 1, 3) if is_instance_valid(o) else 1


## As vias que levam a algum lugar.
func vias_ligadas(o: ObjetoLoja) -> Array:
	var i := indice(o)
	if i < 0:
		return []
	return [1, 2, 3].filter(func(v): return v < mapa.da_peca[i].size() and not mapa.da_peca[i][v].prox.is_empty())


func virar_desvio(o: ObjetoLoja) -> void:
	var v := vias_ligadas(o)
	if v.is_empty():
		v = [1, 2, 3]
	var agora := via_do_desvio(o)
	(o.get_meta("dados") as Dictionary)["via"] = v[(v.find(agora) + 1) % v.size()] if v.has(agora) else v[0]
	var i := indice(o)
	if i >= 0:
		_acordar(mapa.da_peca[i][0])
	_desenhar_luzes()


# --- Triagem --------------------------------------------------------------------------------------

## Onde se chega saindo pela boca `via` desta peça: destinos, "mesa" e "estante". Alavanca vale como está; outra triagem, por todas as saídas.
func alcance(o: ObjetoLoja, via: int) -> Array:
	var i := indice(o)
	if i < 0 or via >= mapa.da_peca[i].size():
		return []
	var r := []
	var visto := {}
	var fila: Array = [mapa.da_peca[i][via]]
	while not fila.is_empty():
		var t: MapaEsteiras.Trecho = fila.pop_back()
		if visto.has(t):
			continue
		visto[t] = true
		if t.tipo == "saida":
			var d := destino_da(t)
			var nome: String = "mesa" if d is MesaEmbalar else ("estante" if d is EstanteRetirada else (d.destino() if d is GaiolaDestino else ""))
			if nome != "" and not r.has(nome):
				r.append(nome)
		elif t.tipo == "desvio" and t.boca_fim < 0:
			fila.append(mapa.da_peca[t.peca][via_do_desvio(mapa.pecas[t.peca]["ref"])])
		else:
			fila.append_array(t.prox)
	return r


## O pacote parado no meio da triagem, esperando alguém dizer pra onde vai. null = nenhum.
func na_vez(o: ObjetoLoja) -> Item:
	var i := indice(o)
	if i < 0:
		return null
	var t: MapaEsteiras.Trecho = mapa.da_peca[i][0]
	return t.fila[0] if not t.fila.is_empty() and t.fila[0].via < 0 and t.fila[0].s >= t.comp - 0.02 and t.fila[0].voo >= 1.0 else null


## Quantos estão pra chegar nesta triagem (contando o da vez), andando pra trás pela linha.
func fila_da(o: ObjetoLoja) -> int:
	var i := indice(o)
	if i < 0:
		return 0
	var n := 0
	var visto := {}
	var fila: Array = [mapa.da_peca[i][0]]
	while not fila.is_empty():
		var t: MapaEsteiras.Trecho = fila.pop_back()
		if visto.has(t):
			continue
		visto[t] = true
		n += t.fila.size()
		if not (t.peca != mapa.da_peca[i][0].peca and t.tipo == "triagem"):
			fila.append_array(t.antes)
	return n


## Manda o da vez pela saída `via`. `de`: de onde ele foi solto (a tela da triagem). false = a saída está cheia ou não leva a nada.
func mandar(o: ObjetoLoja, it: Item, via: int, de := Vector3.INF) -> bool:
	var i := indice(o)
	if i < 0 or it.t.peca != i or via >= mapa.da_peca[i].size():
		return false
	var t: MapaEsteiras.Trecho = mapa.da_peca[i][via]
	if t.prox.is_empty() or not t.fila.is_empty() or _congelada(t.prox[0]) or not _cabe_na_boca(t.prox[0]):
		return false
	if de.is_finite():
		it.de = de
		it.voo = 0.0
		if not _voando.has(it):
			_voando.append(it)
	it.some = false
	var velho := it.t
	velho.fila.erase(it)
	_entrar(it, t, t.comp * 0.8)
	it.via = via
	it.suja = true
	_acordar(velho)
	_por_desenho(it, true)
	return true


func _cabe_na_boca(t: MapaEsteiras.Trecho) -> bool:
	return t.fila.is_empty() or t.fila[-1].s > GAP * 0.5


## Tira o da vez da linha: vai pra uma mesa de embalar com lugar, ou pro chão do lado.
func apartar(o: ObjetoLoja, it: Item) -> void:
	var p := it.p
	var de := _onde(it)
	soltar(it.id)
	var mesas: Array = loja.com_papel("embalar").filter(func(m): return m.vaga().is_finite())
	mesas.sort_custom(func(a, b): return a.global_position.distance_to(o.global_position) < b.global_position.distance_to(o.global_position))
	var ate: Vector3 = mesas[0].vaga() if not mesas.is_empty() and p["etapa"] == "recebido" else loja.ponto_livre_perto(o.to_global(Vector3(-0.8, 0, 0.8)) * Vector3(1, 0, 1))
	Correio.por(p, "mesa" if not mesas.is_empty() and p["etapa"] == "recebido" else "chao", "", ate)
	_voar(p, de, ate)


## As saídas que servem pra este pacote. Vazio = ele não devia estar na linha: bandeja de conferir.
func saidas_certas(o: ObjetoLoja, p: Dictionary) -> Array:
	return [] if Correio.nao_bate(p) else vias_ligadas(o).filter(func(v): return alcance(o, v).has(Correio.rumo(p)))


## O leitor automático: lê só o carimbo (não percebe endereço que não bate), vai sujando e, sujo, erra mais. Cheio de poeira, para.
func _ler_carimbos() -> void:
	for i: int in _estacoes:
		var t: MapaEsteiras.Trecho = mapa.da_peca[i][0]
		if t.tipo != "auto" or t.fila.is_empty():
			continue
		var o: ObjetoLoja = mapa.pecas[i]["ref"]
		var it := na_vez(o)
		if it == null or _congelada(t) or sujeira(o) >= 1.0:
			continue
		var ligadas := vias_ligadas(o)
		if ligadas.is_empty():
			continue
		var bom := ligadas.filter(func(v): return alcance(o, v).has(Correio.rumo(it.p)))
		var via: int = bom[0] if not bom.is_empty() else ligadas[0]  # ninguém pra onde mandar: segue em frente
		if ligadas.size() > 1 and _rng.randf() < erro_do_leitor(o):
			via = ligadas.filter(func(v): return v != via).pick_random()
		if not mandar(o, it, via):
			continue
		(o.get_meta("dados") as Dictionary)["sujeira"] = snappedf(minf(sujeira(o) + 1.0 / Correio.num("auto_aguenta", 45.0), 1.0), 0.001)
		Visuais.tocar_em("bip_caixa", o.global_position, -16.0, 1.4)
		if sujeira(o) >= 1.0:
			Eventos.avisar(Dados.t("cor_auto_parou"), "ruim")


static func sujeira(o: ObjetoLoja) -> float:
	return float((o.get_meta("dados", {}) as Dictionary).get("sujeira", 0.0))


static func erro_do_leitor(o: ObjetoLoja) -> float:
	var a: Array = Correio.cfg()["numeros"]["auto_erra"]
	return lerpf(float(a[0]), float(a[1]), clampf((sujeira(o) - 0.4) / 0.6, 0.0, 1.0))


# --- Entrar e sair da linha -----------------------------------------------------------------------

## O que mudou por fora: alguém pegou, o save abriu, a equipe largou na esteira.
func _conferir() -> void:
	for id in itens.keys():
		var it: Item = itens[id]
		var p := Correio.pacote(id)
		if p.is_empty() or p["onde"] != "esteira":
			soltar(id)
			continue
		it.p = p
		if it.suja:
			_salvar_lugar(it)
		if not _ativos.has(it.t):
			it.parou += TIQUE
	for p: Dictionary in Correio.em("esteira"):
		if itens.has(int(p["id"])):
			continue
		var onde := Correio.pos_de(p)
		if not _recolocar(p, onde):
			Correio.por(p, "chao", "", loja.ponto_livre_perto(onde * Vector3(1, 0, 1)) if loja.nav != null else onde * Vector3(1, 0, 1))


## Pacote sem trecho (save, peça vendida): volta pra esteira em que estava, mesmo que fique apertado; a fila se ajeita andando.
func _recolocar(p: Dictionary, onde: Vector3) -> bool:
	var melhor: Array = []
	for t in mapa.trechos:
		if _congelada(t):
			continue
		var q := t.mais_perto(onde)
		if q[1] < 0.3 and (melhor.is_empty() or q[1] < melhor[2]) and (cabe(t, q[0]) or not t.fila.any(func(i): return absf(i.s - q[0]) < 0.2)):
			melhor = [t, q[0], q[1]]
	if melhor.is_empty():
		return false
	por(p, melhor[0], melhor[1])
	return true


func _salvar_lugar(it: Item) -> void:
	it.suja = false
	if it.p.get("onde", "") == "esteira":
		var o := it.t.lugar(it.s).origin
		it.p["pos"] = [snappedf(o.x, 0.01), snappedf(o.y, 0.01), snappedf(o.z, 0.01)]


func _livre(p: Dictionary) -> bool:
	return not p.get("reservado", false) and not p.has("com")


func _puxar() -> void:
	for t: MapaEsteiras.Trecho in _fontes:
		if _congelada(t) or not cabe(t, 0.0) or not _tem_saida(t):
			continue
		for o in _fontes[t]:
			if not is_instance_valid(o):
				continue
			var p := _o_que_puxar(o)
			if not p.is_empty():
				var de := Correio.pos_de(p)
				por(p, t, 0.0, de)
				Visuais.tocar_em("pegar", de, -12.0)
				break
	for t in mapa.trechos:
		if t.fila.is_empty() and _tem_bracos(t) and _mesa_dos_bracos(t) != null:
			for p: Dictionary in Correio.em("balcao"):
				if p["etapa"] == "recebido" and _livre(p) and not Correio.gigante(p) and Correio.pos_de(p).distance_to(t.xf.origin) < LONGE_BRACO:
					por(p, t, 0.15, Correio.pos_de(p))
					break


## Entrada sem nada ligado na frente não puxa: o pacote só mudaria de lugar.
func _tem_saida(t: MapaEsteiras.Trecho) -> bool:
	return not t.prox.is_empty()


## Do balcão, o que acabou de ser recebido; da mesa, o que já está fechado e carimbado.
func _o_que_puxar(o: ObjetoLoja) -> Dictionary:
	var mesa := o is MesaEmbalar
	for p: Dictionary in Correio.em("mesa" if mesa else "balcao"):
		if p["etapa"] == ("pronto" if mesa else "recebido") and _livre(p) and not Correio.gigante(p) and Correio.pos_de(p).distance_to(o.global_position) < 1.45:
			return p
	return {}


## A mesa encostada nesta entrada, pra quem acabou de embalar pôr a caixa direto na linha. null = não tem ou está cheia.
func entrada_da_mesa(m: ObjetoLoja) -> MapaEsteiras.Trecho:
	for t: MapaEsteiras.Trecho in _fontes:
		if (_fontes[t] as Array).has(m) and _tem_saida(t) and cabe(t, 0.0):
			return t
	return null


## Quem chegou numa ponta sem saída, ou numa saída que não é pra ele: só anda se alguém levar na mão (a equipe pergunta).
func encalhados() -> Array:
	var r := []
	for t in mapa.trechos:
		if t.fila.is_empty() or t.fila[0].parou < 2.5 or _congelada(t):
			continue
		var preso: bool = t.boca_fim >= 0 and t.prox.is_empty() and not _tem_bracos(t)
		if t.tipo == "saida":
			preso = motivo_da_saida(t, t.fila[0].p) in ["cor_est_sem_destino", "cor_nao_pronto", "cor_e_da_estante", "cor_so_chegada", "cor_ja_pronto"]
		if preso:
			r.append(t.fila[0].p)
	return r


## A entrada encostada neste balcão (ou mesa) vai levar este pacote sozinha? Então ninguém precisa carregar.
func vai_puxar(p: Dictionary) -> bool:
	if not str(p["onde"]) in ["balcao", "mesa"] or p["etapa"] != ("recebido" if p["onde"] == "balcao" else "pronto") or Correio.gigante(p):
		return false
	for t: MapaEsteiras.Trecho in _fontes:
		if not _tem_saida(t) or _congelada(t) or (t.fila.size() > 0 and t.fila[-1].parou > 6.0):  # linha entupida: melhor levar na mão
			continue
		for o in _fontes[t]:
			if is_instance_valid(o) and (o is MesaEmbalar) == (p["onde"] == "mesa") and Correio.pos_de(p).distance_to(o.global_position) < 1.45:
				return true
	return false


func _mesa_dos_bracos(t: MapaEsteiras.Trecho) -> MesaEmbalar:
	for m: MesaEmbalar in loja.com_papel("embalar"):
		if m.global_position.distance_to(t.xf.origin) < LONGE_BRACO and m.vaga().is_finite():
			return m
	return null


func _despejar() -> void:
	for t in mapa.trechos:
		if t.fila.is_empty() or t.fila[0].s < t.comp - 0.02 or t.fila[0].voo < 1.0 or _congelada(t):
			continue
		var it: Item = t.fila[0]
		if t.tipo == "saida":
			var o := destino_da(t)
			if o != null and motivo_da_saida(t, it.p) == "":
				_entregar(it, o)
		elif t.boca_fim >= 0 and t.prox.is_empty() and _tem_bracos(t):
			var m := _mesa_dos_bracos(t)
			if m != null and it.p["etapa"] == "recebido":
				_entregar(it, m)


## Por que este pacote não sai por esta ponta ("" = sai): chave do texto.
func motivo_da_saida(t: MapaEsteiras.Trecho, p: Dictionary) -> String:
	var o := destino_da(t)
	if o == null:
		return "cor_est_sem_destino"
	if o is GaiolaDestino:
		if p["etapa"] != "pronto":
			return "cor_nao_pronto" if p["etapa"] != "chegada" else "cor_e_da_estante"
		return "" if o.cabe() > 0 else "cor_gaiola_cheia"
	if o is EstanteRetirada:
		if p["etapa"] != "chegada":
			return "cor_so_chegada"
		return "" if o.livre() >= 0 else "cor_estante_cheia"
	if o is MesaEmbalar:
		if p["etapa"] != "recebido":
			return "cor_ja_pronto"
		return "" if o.vaga().is_finite() else "cor_est_mesa_cheia"
	return "cor_est_sem_destino"


func _entregar(it: Item, o: ObjetoLoja) -> void:
	var p := it.p
	var de := _onde(it)
	var ate := o.to_global(Vector3(0, 0.6, 0))
	soltar(it.id)
	if o is GaiolaDestino:
		Correio.por(p, "gaiola", o.destino())
	elif o is EstanteRetirada:
		var i: int = o.livre()
		ate = o.to_global(o._vao(i))
		Correio.por(p, "estante", "%d:%d" % [o._numero(), i])
	elif o is MesaEmbalar:
		ate = o.vaga()
		Correio.por(p, "mesa", "", ate)
	entregues += 1
	Correio.hoje("esteira", 1)
	_voar(p, de, ate)


## O pulo da ponta da esteira até onde ele vai ficar: só enfeite, a conta já está feita.
func _voar(p: Dictionary, de: Vector3, ate: Vector3) -> void:
	Visuais.tocar_em("caixa_batendo", ate, -13.0, 1.2)
	if Acesso.calma or DisplayServer.get_name() == "headless":
		return
	var v := Correio.visual(p)
	add_child(v)
	v.global_position = de
	var tw := v.create_tween()
	tw.tween_method(func(k: float): v.global_position = de.lerp(ate, k) + Vector3(0, sin(k * PI) * 0.22, 0), 0.0, 1.0, 0.28)
	tw.tween_callback(v.queue_free)


# --- Desenho --------------------------------------------------------------------------------------

func _onde(it: Item) -> Vector3:
	return it.t.lugar(it.s).origin


func _multi(nome: String, m: Mesh, cores: bool) -> MultiMeshInstance3D:
	var no := MultiMeshInstance3D.new()
	no.name = nome.capitalize().replace(" ", "")
	no.multimesh = MultiMesh.new()
	no.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	no.multimesh.use_colors = cores
	no.multimesh.mesh = m
	no.custom_aabb = AABB(Vector3(-14, -1, -14), Vector3(28, 5, 28))  # a loja toda: não refaz a conta a cada passo
	add_child(no)
	return no


## Cada tipo de coisa é uma MultiMesh; a etiqueta da caixa é outra, na cor do carimbo.
func _chaves(p: Dictionary) -> Array:
	if str(p.get("caixa", "")) == "" or Correio.sem_caixa(p):
		return [["coisa_" + str(p["cont"]), Color.WHITE]]
	var r := [[("corpo_" if Correio.especial(p) != "gelado" else "isopor_") + str(p["caixa"]), Color.WHITE], ["selo_" + str(p["caixa"]), Correio.cor_destino(p["selo"]) if str(p["selo"]) != "" else Color("#B9B2A6")]]
	if p.get("voltou", false):
		r.append(["faixa_" + str(p["caixa"]), Color("#D8433B")])
	return r


func _desenhar_pacotes() -> void:
	var usa := {}
	for it: Item in itens.values():
		it.desenho = []
		for c in _chaves(it.p):
			if not usa.has(c[0]):
				usa[c[0]] = []
			it.desenho.append([c[0], usa[c[0]].size()])
			usa[c[0]].append([it, c[1]])
	for chave: String in _grupos:
		if not usa.has(chave):
			_grupos[chave].multimesh.visible_instance_count = 0
			_grupos[chave].visible = false
	for chave: String in usa:
		if not _grupos.has(chave):
			_grupos[chave] = _multi(chave, malha_do_grupo(chave), true)
		var mm: MultiMesh = _grupos[chave].multimesh
		var n: int = usa[chave].size()
		if mm.instance_count < n:
			mm.instance_count = n + 8
		mm.visible_instance_count = n
		_grupos[chave].visible = true
		for i in n:
			mm.set_instance_color(i, usa[chave][i][1])
	for it: Item in itens.values():
		_por_desenho(it, true)


func _por_desenho(it: Item, ja := false) -> void:
	if it.desenho.is_empty():
		_refez_desenho = true
		return
	var l := it.t.lugar(it.s)
	var g := l.basis.get_euler().y
	it.giro = g if ja else lerp_angle(it.giro, g, 0.25)  # na curva fechada a caixa vira aos poucos
	var p := l.origin
	if it.voo < 1.0 and it.de.is_finite():
		p = it.de.lerp(p, it.voo) + Vector3(0, sin(it.voo * PI) * 0.3, 0)
	var xf := Transform3D(Basis(Vector3.UP, it.giro + 0.05 * sin(it.id * 2.7)), p - global_position)
	if it.some:
		xf.basis = Basis.from_scale(Vector3.ONE * 0.0001)
	for d: Array in it.desenho:
		(_grupos[d[0]].multimesh as MultiMesh).set_instance_transform(d[1], xf)


## A tela da triagem pegou ou devolveu este pacote.
func redesenhar(it: Item) -> void:
	_por_desenho(it, true)


## "corpo_m", "selo_m", "faixa_m" ou "coisa_bule".
static func malha_do_grupo(chave: String) -> Mesh:
	if _malhas.has(chave):
		return _malhas[chave]
	var qual := chave.get_slice("_", 0)
	var tam := chave.get_slice("_", 1)
	var m: Mesh
	match qual:
		"coisa":
			m = JuntaMalhas.ja([[ModeloMercadoria.malha_tipo(chave, Color.WHITE, Color.WHITE), Transform3D.IDENTITY]])
		"faixa":
			var t: Vector3 = Correio.MEDIDAS[tam]
			var b := BoxMesh.new()
			b.size = Vector3(t.x * 0.62, 0.006, t.z * 0.16)
			var a := ArrayMesh.new()
			a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
			m = JuntaMalhas.ja([[a, Transform3D(Basis(Vector3.UP, 0.35), Vector3(0, t.y + 0.004, -t.z * 0.18))]])
			m.surface_set_material(0, _mat_cor())
		_:
			m = _partes_da_caixa(tam, qual == "selo", Correio.ISOPOR if qual == "isopor" else Correio.PAPELAO)
	_malhas[chave] = m
	return m


## A caixa fechada sem a etiqueta, ou só a etiqueta em branco (a cor vem da instância).
static func _partes_da_caixa(tam: String, so_selo: bool, cor := Correio.PAPELAO) -> Mesh:
	var base := Visuais.modelo("produto", "pacote_" + tam, "correios", Vector3.ONE * 0.2, {"cor": Correio.PAPELAO})
	var nova := ArrayMesh.new()
	for mi: MeshInstance3D in base.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var comp := Visuais.componente_do_material(mi.mesh.surface_get_material(s))
			if (comp == "detalhe") != so_selo:
				continue
			var a := mi.mesh.surface_get_arrays(s)
			a[Mesh.ARRAY_TEX_UV] = null
			var mat := mi.mesh.surface_get_material(s)
			if comp in ["pintura", "detalhe"]:
				var cores := PackedColorArray()
				cores.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
				cores.fill(Color.WHITE if so_selo else cor)
				a[Mesh.ARRAY_COLOR] = cores
				mat = _mat_cor()
			nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			nova.surface_set_material(nova.get_surface_count() - 1, mat)
	base.free()
	var junta := JuntaMalhas.ja([[nova, Transform3D.IDENTITY]]) if not so_selo else nova
	return junta


static func _mat_cor() -> StandardMaterial3D:
	return Visuais._material_paleta_unico()


static func _malha_luz() -> Mesh:
	var e := SphereMesh.new()
	e.radius = 0.034
	e.height = 0.068
	e.radial_segments = 10
	e.rings = 5
	e.material = _mat_aceso()
	return e


static func _mat_aceso() -> StandardMaterial3D:
	if not _malhas.has("mat_aceso"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		_malhas["mat_aceso"] = m
	return _malhas["mat_aceso"]


## Seta chata, apontada pro +X.
static func _malha_seta() -> Mesh:
	var v := PackedVector3Array([Vector3(0.15, 0, 0), Vector3(0.02, 0, 0.11), Vector3(0.02, 0, -0.11), Vector3(0.03, 0, 0.045), Vector3(-0.14, 0, 0.045), Vector3(0.03, 0, -0.045),
		Vector3(-0.14, 0, 0.045), Vector3(-0.14, 0, -0.045), Vector3(0.03, 0, -0.045)])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	a[Mesh.ARRAY_NORMAL] = n
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := _mat_aceso().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.surface_set_material(0, mat)
	return m


static func _malha_boca() -> Mesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.09
	c.bottom_radius = 0.09
	c.height = 0.03
	c.radial_segments = 14
	c.rings = 1
	c.material = _mat_aceso()
	return c


func _encher(no: MultiMeshInstance3D, lista: Array) -> void:
	var mm := no.multimesh
	if mm.instance_count < lista.size():
		mm.instance_count = lista.size() + 6
	mm.visible_instance_count = lista.size()
	no.visible = not lista.is_empty()
	for i in lista.size():
		mm.set_instance_transform(i, lista[i][0])
		mm.set_instance_color(i, lista[i][1])


## A luzinha de cada ponta (verde anda, âmbar espera, vermelho travou) e a seta de cada desvio.
func _desenhar_luzes() -> void:
	var luzes := []
	var setas := []
	for i in mapa.pecas.size():
		var o = mapa.pecas[i]["ref"]
		if not is_instance_valid(o) or not o.visible:
			continue
		var t: MapaEsteiras.Trecho = mapa.da_peca[i][0]
		match t.tipo:
			"entrada":
				luzes.append([t.xf * Transform3D(Basis(), Vector3(-0.42, 0.86, 0)), AMBAR if t.prox.is_empty() else VERDE])
			"saida":
				var cor := VERDE if destino_da(t) != null else AMBAR
				if not t.fila.is_empty() and t.fila[0].s >= t.comp - 0.02 and motivo_da_saida(t, t.fila[0].p) != "":
					cor = VERMELHO
				luzes.append([t.xf * Transform3D(Basis(), Vector3(0.12, 0.83, 0.235)), cor])
			"triagem":  # uma luz em cada saída, na cor do primeiro destino que ela alcança
				for v in [1, 2, 3]:
					var a := alcance(o, v)
					var q: Vector3 = [Vector3.ZERO, Vector3(0.46, 0.72, 0.46), Vector3(0.46, 0.72, -0.46), Vector3(-0.46, 0.72, 0.46)][v]
					luzes.append([t.xf * Transform3D(Basis(), q), cor_do_rumo(a[0]) if not a.is_empty() else Color("#6B7075")])
					if not a.is_empty():
						setas.append([t.xf * Transform3D(Basis(Vector3.UP, [0.0, 0.0, PI / 2.0, -PI / 2.0][v]).scaled(Vector3.ONE * 0.9), Vector3(0, MapaEsteiras.ALTO + 0.03, 0) + [Vector3.ZERO, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][v] * 0.32), cor_do_rumo(a[0])])
				if na_vez(o) != null:
					luzes.append([t.xf * Transform3D(Basis().scaled(Vector3.ONE * 1.6), Vector3(-0.462, 1.14, 0.462)), AMBAR])
			"auto":
				var suj := sujeira(o)
				luzes.append([t.xf * Transform3D(Basis(), Vector3(0, 1.26, 0)), VERMELHO if suj >= 1.0 else (AMBAR if suj > 0.6 else VERDE)])
			"desvio":
				var v := via_do_desvio(o)
				var g: float = [0.0, 0.0, PI / 2.0, -PI / 2.0][v]
				setas.append([t.xf * Transform3D(Basis(Vector3.UP, g), Vector3(0, MapaEsteiras.ALTO + 0.012, 0)), VERDE if not mapa.da_peca[i][v].prox.is_empty() else AMBAR])
	_encher(_luzes, luzes)
	_encher(_setas, setas)
	var bocas := []
	if _na_obra:
		for b: Dictionary in mapa.bocas:
			if b["p"].y > -10.0:
				bocas.append([Transform3D(Basis(), b["p"] + Vector3(0, MapaEsteiras.ALTO + 0.05, 0)), VERMELHO if b["choque"] else (VERDE if b["liga"] >= 0 else AMBAR)])
	_encher(_bocas_obra, bocas)


static func cor_do_rumo(r: String) -> Color:
	return {"mesa": Color("#C99A63"), "estante": Color("#159A8C")}.get(r, Correio.cor_destino(r))


static func nome_do_rumo(r: String) -> String:
	return Dados.t("cor_triagem_" + r) if r in ["mesa", "estante"] else Correio.nome_destino(r)


## Fora da Obra, o corpo de todas numa malha só; na Obra cada peça volta a ser ela (dá pra escolher, pintar de verde e arrastar).
func _desenhar_pecas() -> void:
	var partes := []
	for x: Dictionary in mapa.pecas:
		var o: ObjetoLoja = x["ref"]
		if o.visual == null:
			continue
		o.visual.visible = _na_obra
		if _na_obra or not o.visible:
			continue
		var nos: Array = o.visual.find_children("*", "MeshInstance3D", true, false)
		if o.visual is MeshInstance3D:
			nos.append(o.visual)
		for mi: MeshInstance3D in nos:
			partes.append([MalhaLeve.inteira(mi), global_transform.affine_inverse() * mi.global_transform])
	_corpo.mesh = JuntaMalhas.ja(partes)
	_borracha.mesh = _malha_borracha()


## A borracha de todos os trechos, com o V da textura correndo no sentido do pacote.
func _malha_borracha() -> Mesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for t in mapa.trechos:
		if t.tipo in MapaEsteiras.DE_NO or t.xf.origin.y < -10.0:
			continue
		var voltas := maxf(roundf(t.comp / 0.25), 1.0) * 0.5  # número inteiro de meias voltas: a emenda com a peça seguinte não aparece
		var base := v.size()
		for i in t.pts.size():
			var a := t.pts[maxi(i - 1, 0)]
			var b := t.pts[mini(i + 1, t.pts.size() - 1)]
			var d := b - a
			d.y = 0.0
			d = d.normalized()
			var lado := Vector3(-d.z, 0, d.x) * 0.2
			var k := t.ate[i] / t.comp * voltas
			for s in [-1.0, 1.0]:
				v.append(t.xf * (t.pts[i] + lado * s))
				n.append(Vector3.UP)
				uv.append(Vector2(0.5 + s * 0.5, k))
			if i > 0:
				var q := base + i * 2
				idx.append_array([q - 2, q, q - 1, q - 1, q, q + 1])
	if v.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, material_borracha())
	return m


static func amostra() -> Mesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.1
	q.material = material_borracha()
	return q


## Borracha escura com setas claras: elas dizem pra que lado a linha corre.
static func material_borracha() -> StandardMaterial3D:
	if _mat_borracha != null:
		return _mat_borracha
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var c := Color("#3B444D")
			var dobra := absf(x - 31.5) * 0.7  # a ponta da seta fica no meio, pro lado que anda
			var f := fposmod(float(y) - 26.0 + dobra, 64.0)
			if f < 9.0 and absf(x - 31.5) < 21.0:
				c = Color("#6E7F8A")
			if x < 3 or x > 60:
				c = Color("#2C333A")
			if y % 16 == 0:
				c = c.darkened(0.12)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.roughness = 0.85
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_borracha = m
	return m
