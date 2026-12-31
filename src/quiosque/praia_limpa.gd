class_name PraiaLimpa
extends Node3D
## O lixo da areia: de onde vem (freguês que largou, vento, arruaceiro), quem se incomoda, a festa das cestas de longe e a
## praia limpa. Fora do quiosque nada vira mancha: é tudo LixoAreia, que se cata. O que sobra de noite amanhece aqui (parte
## a maré leva), porque fica guardado no layout da unidade (layout["areia"]).

const MAX := 14
const PESO := 0.5  # um lixo na areia incomoda metade de uma sujeira na cozinha
const MARE_DEIXA := 5  # quantos amanhecem, no máximo
const PRA_FESTA := 5  # catou isso desde a última festa e não sobrou nada: praia limpa!

var loja: LojaQuiosque
var lixos: Array = []  # LixoAreia
var coleta: ColetaPraia
var seguidas := 0  # cestas de longe sem errar
var _catados := 0
var _vento := 14.0
var _fala := 9.0


func montar(p_loja: LojaQuiosque) -> void:
	loja = p_loja
	name = "PraiaLimpa"
	loja.add_child(self)
	coleta = ColetaPraia.new()
	coleta.loja = loja
	coleta.position = ColetaPraia.LUGAR
	loja.add_child(coleta)


## {dia, lixos: [[qual, x, z], ...]}: mora no layout porque cada quiosque tem a sua areia.
func guardado() -> Dictionary:
	if not loja.layout.has("areia"):
		loja.layout["areia"] = {"dia": Jogo.dia, "lixos": []}
	return loja.layout["areia"]


# --- Aparece ----------------------------------------------------------------------------------------

## Larga um lixo na areia. O lugar é arrumado: nunca dentro da cozinha nem embaixo de móvel.
func soltar(onde: Vector3, qual := "", de := Vector3.INF) -> LixoAreia:
	if lixos.size() >= MAX:
		return null
	var p := lugar_livre(onde)
	if not p.is_finite():
		return null
	var l := LixoAreia.new()
	l.preparar(loja, qual)
	loja.add_child(l)
	l.global_position = p
	lixos.append(l)
	if de.is_finite():
		voar(l, de, p, 0.45, 0.35)
	_salvar()
	return l


## O ponto de areia livre mais perto de `onde`, sem cair em cima de outro lixo.
func lugar_livre(onde: Vector3) -> Vector3:
	var melhor := Vector3.INF
	var menor := INF
	for c: Vector3 in loja._area_sujeira:
		if LojaQuiosque.dentro(c):
			continue
		var d := Vector2(c.x - onde.x, c.z - onde.z).length()
		if d < menor and lixos.all(func(l): return not is_instance_valid(l) or Vector2(l.global_position.x - c.x, l.global_position.z - c.z).length() > 0.45):
			menor = d
			melhor = c
	if not melhor.is_finite():
		return melhor
	return melhor + Vector3(randf_range(-0.12, 0.12), 0.01, randf_range(-0.12, 0.12))


## Freguês terminou: uns levam até a lixeira (se couber), outros largam do lado da cadeira.
func do_fregues(c: Cliente) -> void:
	var qual := LixoAreia.do_pedido(c.pedido)
	var mao := c.global_position + Vector3(0, 0.9, 0)
	var cesto := lixeira_perto(c.global_position)
	if cesto != null and not c.crianca and randf() < 0.45:
		if not cesto.cheia():
			var v := ModelosPraia.peca(qual)
			v.scale = Vector3.ONE * LixoAreia.TAMANHO
			loja.add_child(v)
			voar(v, mao, cesto.ponto_de_encaixe({}), 0.75, 1.0, func(): if is_instance_valid(cesto) and not cesto.cheia(): cesto.guardar(1))
			return
		c.falar(Dados.t("praia_fala_lixeira_cheia"), 2.4, "surpreso")
		soltar(cesto.global_position + Vector3(randf_range(-0.6, 0.6), 0, 0.7), qual, mao)
		return
	soltar(c.global_position + Vector3(randf_range(-0.9, 0.9), 0, randf_range(0.4, 1.0)), qual, mao)


## Banhista que passou, ou o vento: aparece longe do balcão.
func trazer() -> LixoAreia:
	var livres: Array = loja._area_sujeira.filter(func(c): return c.z > 2.0)
	return soltar(livres.pick_random() if not livres.is_empty() else Vector3(0, 0, 5)) if not lixos.size() >= MAX else null


## A lixeira da areia mais perto; as cheias só se não houver outra.
func lixeira_perto(p: Vector3, com_lugar := false) -> LixeiraPraia:
	var melhor: LixeiraPraia = null
	var menor := INF
	for o in loja.pecas:
		if is_instance_valid(o) and o is LixeiraPraia and not o.is_queued_for_deletion() and not (com_lugar and (o as LixeiraPraia).cheia()):
			var d: float = o.global_position.distance_to(p) + (50.0 if (o as LixeiraPraia).cheia() else 0.0)
			if d < menor:
				menor = d
				melhor = o
	return melhor


## Móvel novo em cima do lixo: ele vai pro lado.
func arrumar() -> void:
	for l in lixos:
		if is_instance_valid(l) and (loja._tem_movel_em(l.position) or LojaQuiosque.dentro(l.position)):
			var p := lugar_livre(l.global_position)
			if p.is_finite():
				l.global_position = p
	_salvar()


# --- Some ---------------------------------------------------------------------------------------------

func catou(l: LixoAreia, quem: Node3D) -> void:
	lixos.erase(l)
	l.queue_free()
	_catados += 1
	Missoes.contar("limpeza")
	Progressao.contar("limpezas")
	_salvar()
	if lixos.is_empty() and _catados >= PRA_FESTA:
		_catados = 0
		_praia_limpa(quem)


func _praia_limpa(quem: Node3D) -> void:
	Tombo.letreiro(loja, quem.global_position + Vector3(0, 2.0, 0), Dados.t("praia_limpa"), Color("#7BE08A"))
	Efeitos.brilho(loja, quem.global_position + Vector3(0, 1.2, 0))
	Visuais.tocar("estrela_charme", -4.0)
	if quem is Jogador:
		Progressao.ganhar("praia_limpa")
	Jogo.contar("praias_limpas")
	Jogo.penalizar_reputacao(-0.02)
	for c in _perto(quem.global_position, 9.0, 2):
		c.falar(Dados.t("praia_fala_limpa_%d" % (1 + randi() % 3)), 2.6, "feliz")
		c.paciencia = minf(c.paciencia + c.paciencia_max * 0.08, c.paciencia_max)


func _perto(p: Vector3, raio: float, quantos: int) -> Array:
	var r: Array = loja.clientes.filter(func(c): return is_instance_valid(c) and c.estado in ["esperando", "comendo", "fila", "balcao"] and c.global_position.distance_to(p) < raio)
	r.shuffle()
	return r.slice(0, quantos)


# --- Cesta! ---------------------------------------------------------------------------------------------

func cesta(cesto: LixeiraPraia, j: Jogador) -> void:
	var m := ((j.global_position - cesto.global_position) * Vector3(1, 0, 1)).length()
	Jogo.contar("cestas_praia")
	if m < LixeiraPraia.DE_PERTO:
		return
	seguidas += 1
	var e := Jogo.extra("quiosque")
	var recorde: bool = m > float(e.get("cesta_recorde", 0.0)) + 0.1
	var alto := cesto.to_global(LixeiraPraia.BOCA) + Vector3(0, 0.7, 0)
	var tres := m >= LixeiraPraia.DE_LONGE
	var frase := Dados.t("praia_cesta_tres" if tres else "praia_cesta")
	if seguidas >= 2:
		frase += "  ×%d" % seguidas
	Tombo.letreiro(loja, alto, frase, Color("#FFD94A") if tres or seguidas >= 3 else Color("#FFF3DC"))
	Efeitos.rajada(loja, alto - Vector3(0, 0.6, 0), Color("#FF7A59"), 10 + 8 * mini(seguidas, 4), 0.06, 2.6)
	if tres or seguidas >= 3:
		Efeitos.rajada(loja, alto - Vector3(0, 0.5, 0), Color("#2BA6A0"), 16, 0.06, 3.0)
		Visuais.tocar_em("comemoracao", alto, -5.0, 1.0 + 0.03 * mini(seguidas, 8))
	Progressao.ganhar("cesta_longe" if tres else "cesta_praia")
	if recorde:
		e["cesta_recorde"] = snappedf(m, 0.1)
		Eventos.avisar(Dados.t("praia_recorde", {"m": Dados.decimal(m)}), "bom")
	if tres:
		Acontecimentos.registrar("arremesso_longo", {"item": "lixo_praia", "m": int(m)}, Acontecimentos.testemunhas(loja, cesto.global_position))
	for c in _perto(cesto.global_position, 7.0, 1 if not tres else 2):
		c.falar(Dados.t("praia_fala_cesta_%d" % (1 + randi() % 3)), 2.2, "feliz")
		Efeitos.pulinho(c.get("_corpo"), 0.18)


## Errou de longe: acaba a sequência.
func errou() -> void:
	seguidas = 0


# --- O tempo passando -------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if lixos.is_empty() or not Jogo.fase in ["aberta", "fechando"]:
		return
	_vento -= delta
	if _vento <= 0.0:
		_vento = randf_range(12.0, 22.0)
		_soprar()
	_fala -= delta
	if _fala <= 0.0:
		_fala = randf_range(10.0, 18.0)
		_incomodar()


## O vento rola o que é leve um tantinho pela areia.
func _soprar() -> void:
	var leves := lixos.filter(func(l): return is_instance_valid(l) and l.qual in LixoAreia.LEVES and not (loja.jogador.alvo == l))
	if leves.is_empty():
		return
	var l: LixoAreia = leves.pick_random()
	var p := lugar_livre(l.global_position + Vector3(randf_range(0.5, 1.1), 0, randf_range(-0.6, 0.6)))
	if not p.is_finite() or p.distance_to(l.global_position) > 1.8:
		return
	var dura := p.distance_to(l.global_position) / 0.9
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "global_position", p, dura).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l._visual, "rotation:y", l._visual.rotation.y + dura * 5.0, dura)


## Quem está com lixo do lado reclama e cansa de esperar mais cedo.
func _incomodar() -> void:
	for c: Cliente in _perto(Vector3(0, 0, 4), 12.0, 99):
		if lixos.any(func(l): return is_instance_valid(l) and l.global_position.distance_to(c.global_position) < 1.8):
			c.falar(Dados.t("praia_fala_lixo_%d" % (1 + randi() % 3)), 2.6, "surpreso")
			if c.estado != "comendo":
				c.paciencia -= c.paciencia_max * 0.04
			return


# --- Noite e save -------------------------------------------------------------------------------------------

## Quanto o lixo pesa na conta da sujeira (nota, fiscal, fechamento).
func peso() -> int:
	return ceili(lixos.size() * PESO)


func _salvar() -> void:
	guardado()["dia"] = Jogo.dia
	guardado()["lixos"] = lixos.filter(func(l): return is_instance_valid(l) and not l.is_queued_for_deletion()).map(func(l): return [l.qual, snappedf(l.position.x, 0.01), snappedf(l.position.z, 0.01)])


## Põe de volta o que o save lembra. Amanheceu: a maré levou uma parte do lixo, e o caminhão, os sacos.
func voltar() -> void:
	var mare := int(guardado().get("dia", Jogo.dia)) != Jogo.dia
	var tinha: Array = (guardado().get("lixos", []) as Array).duplicate(true)
	for l in lixos:
		if is_instance_valid(l):
			l.queue_free()
	lixos.clear()
	seguidas = 0
	_catados = 0
	if mare:
		coleta.esvaziar()
		tinha.shuffle()
		tinha = tinha.slice(0, mini(MARE_DEIXA, ceili(tinha.size() * 0.5)))
	for q: Array in tinha:
		if q.size() == 3:
			soltar(Vector3(float(q[1]), 0, float(q[2])), str(q[0]))
	_salvar()


## Uma coisa voando em arco de `de` até `ate` (não é física: chega sempre).
static func voar(no: Node3D, de: Vector3, ate: Vector3, dura: float, alto: float, depois := Callable()) -> void:
	no.global_position = de
	var tw := no.create_tween()
	tw.tween_method(func(x: float):
		no.global_position = de.lerp(ate, x) + Vector3(0, sin(x * PI) * alto, 0)
		no.rotation.x = (1.0 - x) * 5.0, 0.0, 1.0, dura)
	if depois.is_valid():
		tw.tween_callback(func():
			depois.call()
			no.queue_free())
