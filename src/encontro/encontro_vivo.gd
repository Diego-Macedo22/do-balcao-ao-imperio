class_name EncontroVivo
extends Node3D
## O encontro acontecendo na loja: as marcas no chão viram mesas, a turma chega e senta, as partidas correm, o placar anda e o dono é
## chamado pra resolver o que aparece. Nada aqui é sorteado numa tela: quem ganha é quem fez os pontos na mesa.

const LANCE := 2.4  # segundos entre uma jogada e outra
const PRA_GANHAR := 3
const ESPERA := 26.0  # o que um momento espera pelo dono
const NO_PALCO := 5.5
const RODADAS_TROCA := 3
const ENFEITE := {"cartas": "viseira", "pc": "fone", "console": "fone", "colecionadores": "boina"}  # um em cada três vem a caráter
const LANCHE := 6.0  # o que cada um paga pelo lanche servido certo

var loja: Loja
var m: Dictionary = {}
var fase := "montar"  # montar, pronto, chegando, jogando, podio, fim
var mesas: Array[MesaEncontro] = []
var gente: Array = []  # Participante
var vivos: Array = []  # ainda na chave
var rodada: Array = []  # partidas desta rodada: {a, b, mesa, placar, venceu}
var historico: Array = []  # as rodadas que já foram
var animo := 60.0
var acertos := 0
var momentos := 0
var caixa := 0.0  # o que entrou menos o que saiu hoje
var notas := {}  # cosplay: apelido -> [sua, público]
var campeao: Participante = null
var placar: Node3D
var resultado: Dictionary = {}
var _textos: Array = []
var _painel: PlacarVivo
var _rng := RandomNumberGenerator.new()
var _proximo := 9.0
var _t := 0.0
var _nav: Navegacao
var _vez := 0  # cosplay: quem desfila
var _provador: Array = []  # cosplay: quem ainda não apareceu na calçada (vestir custa: um de cada vez)


static func atual(p_loja: Node) -> EncontroVivo:
	return p_loja.get_node_or_null("EncontroVivo") as EncontroVivo if p_loja != null else null


## Põe as marcas no chão: daqui em diante é com o dono. Devolve null se já tem um.
static func abrir(p_loja: Node) -> EncontroVivo:
	if atual(p_loja) != null or Encontro.marcado().is_empty():
		return atual(p_loja)
	var v := EncontroVivo.new()
	v.name = "EncontroVivo"
	v.loja = p_loja
	v.m = Encontro.marcado()
	p_loja.add_child(v)
	return v


func _ready() -> void:
	_rng.seed = hash("%s|%d" % [m["tipo"], int(m["dia"])])
	caixa = -Encontro.custo(m)
	var tam := MesaEncontro.PALCO + Vector3(0.6, 0, 0.9) if m["tipo"] == "cosplay" else MesaEncontro.AREA
	for l: Array in achar_lugares(loja, Encontro.mesas(m), tam):
		var mesa := MesaEncontro.criar(self, m["tipo"], l[0], l[1])
		add_child(mesa)
		mesas.append(mesa)
	TrajeEncontro.ligar()
	TrajeEncontro.zerar()
	_bloquear()
	_montar_placar()
	_painel = PlacarVivo.new()
	_painel.vivo = self
	loja.ui.add_child(_painel)


func _exit_tree() -> void:
	if is_instance_valid(_painel):
		_painel.queue_free()


# --- Onde cabe ------------------------------------------------------------------------------------

## Até `n` lugares livres de `tam`, sem fechar o caminho da porta até o caixa: [[posição, giro], ...]. Loja cheia de móvel: a calçada.
static func achar_lugares(p_loja: Loja, n: int, tam: Vector3) -> Array:
	var r: Array = []
	var arena: BancadaServico = null
	for o in p_loja.pecas:
		if is_instance_valid(o) and o is BancadaServico and (o as BancadaServico).estacao() == Encontro.ESTACAO:
			arena = o
	var perto: Vector3 = arena.ponto_banqueta(0) if arena != null else p_loja.porta_entrada
	var teste := p_loja.montar_nav()
	for dentro in [true, false]:
		var area := p_loja.retangulo_lote().grow(-0.3)
		if not dentro:
			var rua: Dictionary = p_loja.layout.get("rua", {"x": [-10, 10], "z": [7.2, 13]})
			area = Rect2(rua["x"][0], rua["z"][0], rua["x"][1] - rua["x"][0], 3.2)
		var cand: Array = []
		for giro in [0.0, PI / 2.0]:
			var t := Vector2(tam.x, tam.z) if giro == 0.0 else Vector2(tam.z, tam.x)
			var x := area.position.x + t.x / 2.0
			while x <= area.end.x - t.x / 2.0 + 0.01:
				var z := area.position.y + t.y / 2.0
				while z <= area.end.y - t.y / 2.0 + 0.01:
					cand.append([Vector3(x, 0, z), giro, t])
					z += 0.5
				x += 0.5
		cand.sort_custom(func(a, b): return (a[0] as Vector3).distance_squared_to(perto) < (b[0] as Vector3).distance_squared_to(perto))
		for c: Array in cand:
			if r.size() >= n:
				return r
			if not _cabe(teste, c[0], c[2]) or (c[0] as Vector3).distance_to(p_loja.porta_entrada) < 1.9:
				continue
			var junto := false
			for o: Array in r:
				junto = junto or (absf(o[0].x - c[0].x) < (o[2].x + c[2].x) / 2.0 + 0.5 and absf(o[0].z - c[0].z) < (o[2].y + c[2].y) / 2.0 + 0.5)
			if junto:
				continue
			var nav := p_loja.montar_nav()
			for o: Array in r + [c]:
				nav.bloquear(o[0], Vector3(o[2].x, 1, o[2].y), 0.0, 0.0)
			if dentro and not nav.ligado(nav.ponto_livre_perto(p_loja.porta_entrada), nav.ponto_livre_perto(p_loja.caixa_frente)):
				continue
			r.append([Vector3(c[0].x, p_loja.chao_em(c[0]), c[0].z), c[1], c[2]])
	return r


static func _cabe(nav: Navegacao, c: Vector3, t: Vector2) -> bool:
	var x := -t.x / 2.0
	while x <= t.x / 2.0 + 0.01:
		var z := -t.y / 2.0
		while z <= t.y / 2.0 + 0.01:
			if not nav.livre(c + Vector3(clampf(x, -t.x / 2.0 + 0.05, t.x / 2.0 - 0.05), 0, clampf(z, -t.y / 2.0 + 0.05, t.y / 2.0 - 0.05))):
				return false
			z += 0.4
		x += 0.4
	return true


## As mesas entram na grade de andar (e voltam, se a obra refez a grade).
func _bloquear() -> void:
	if loja.nav == _nav or loja.nav == null:
		return
	_nav = loja.nav
	for x in mesas:
		_nav.bloquear(x.position, x.area() if x.eh_palco() else Vector3(MesaEncontro.TAMANHO.x, 1, 1.9), x.rotation.y, 0.0)
	for c in loja.clientes:
		if is_instance_valid(c):
			c.recalcular_rota()


# --- Antes ----------------------------------------------------------------------------------------

func montou(_mesa: MesaEncontro) -> void:
	if mesas.all(func(x): return x.montada) and fase == "montar":
		fase = "pronto"
		Eventos.avisar(Dados.t("en_pronto"), "bom")


func faltam_mesas() -> int:
	return mesas.filter(func(x): return not x.montada).size()


## "" = já pode abrir os portões; senão, a chave do motivo.
func falta() -> String:
	if fase == "montar":
		return "en_falta_mesa"
	if Jogo.fase != "aberta":
		return "en_falta_abrir" if Jogo.fase != "fechando" else "en_falta_tarde"
	return "en_falta_tarde" if loja.fracao_do_dia() > Encontro.ABRE_ATE else ""


func comecar() -> void:
	if fase != "pronto" or falta() != "":
		return
	fase = "chegando"
	_t = 0.0
	var n := Encontro.participantes(m)
	var nomes: Array = AgendaSalao.NOMES.duplicate()
	for k in n:
		var p := Participante.new()
		loja._numero_cliente += 1
		p.name = "Participante%d" % k
		p.desfila = m["tipo"] == "cosplay"
		loja.add_child(p)
		p.preparar(loja, loja._numero_cliente, "normal", Pedido.new(), _rng)
		p.global_position = loja.nascer + Vector3(_rng.randf_range(-2.5, 2.5), 0, _rng.randf_range(-0.5, 0.5))
		p.pressa = 2.0
		p.habil = _rng.randf_range(0.3, 0.9)
		loja.clientes.append(p)
		if m["tipo"] == "cosplay":
			p.visible = false
			_provador.append(p)
		elif ENFEITE.has(m["tipo"]) and k % 3 == 0:
			p.vestir({"fantasia": ENFEITE[m["tipo"]], "cor": "#%s" % MesaEncontro.CORES[k % 2].to_html(false)})
		p.convidar(self, str(nomes.pop_at(_rng.randi() % nomes.size())), Fregues.sortear(_rng))
		gente.append(p)
	var entrou := float(m["inscricao"]) * n
	if entrou > 0.0:
		caixa += entrou
		loja.guardar_dinheiro(entrou, 0.0)
	# quem se interessou e não coube na chave vem ver (e comprar)
	for k in mini(Encontro.interessados(m) - n, 4):
		loja._novo_cliente()
	vivos = gente.duplicate()
	Visuais.tocar("torcida_curta", -4.0)
	loja.hud.vinheta("encontro", Encontro.nome(m["tipo"]), Dados.t("en_vinheta", {"n": n}), Color("#B8328C"))


func presentes() -> int:
	return gente.filter(func(p): return is_instance_valid(p) and p.vivo != null).size()


func chegou(p: Participante) -> void:
	_pra_plateia(p)


## Em pé, em volta do placar (ou do palco), olhando pra mesa que ainda joga.
func _pra_plateia(p: Participante) -> void:
	var k := gente.find(p)
	var alvo: Vector3 = mesas[k % mesas.size()].global_position
	var ang := TAU * k / maxf(gente.size(), 1.0) + 0.4
	var onde := Vector3(cos(ang), 0, sin(ang)) * 1.7
	if m["tipo"] == "cosplay":  # dos dois lados da passarela: a frente do palco fica livre pra quem julga
		var fila := k / 2
		onde = Vector3((1.5 + 0.25 * (fila % 2)) * (1 if k % 2 == 0 else -1), 0, 0.9 + 0.75 * fila).rotated(Vector3.UP, mesas[0].rotation.y)
	p.ficar_em(alvo + onde, alvo)


# --- Durante --------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_bloquear()
	if fase in ["montar", "pronto"] and m["tipo"] == "cosplay" and Encontro.sorteia_traje.is_valid():
		TrajeEncontro.preparar(_rng, str(m.get("tema", "")), Encontro.participantes(m), 3000)
	if fase in ["montar", "pronto", "fim"] or loja.tem_tela_aberta() and not loja._tela_aberta is TelaEncontro:
		return  # com o dono decidindo alguma coisa, a mesa espera
	_t += delta
	match fase:
		"chegando":
			if not _provador.is_empty():
				if _t > 0.25:
					_t = 0.0
					var p: Variant = _provador.pop_front()
					if is_instance_valid(p):
						p.vestir(Encontro.traje(_rng, p._modelo_id, str(m.get("tema", ""))))
						p.visible = true
				return
			if gente.all(func(p): return not is_instance_valid(p) or (p.estado == "encontro" and p.chegou())) or _t > 40.0:
				fase = "jogando"
				_rodada_nova()
		"jogando":
			if m["tipo"] == "cosplay":
				_desfile(delta)
			else:
				_partidas(delta)
		"podio":
			if campeao != null and is_instance_valid(campeao) and mesas[0].eh_palco() and not campeao.has_meta("no_alto") and (campeao.chegou() or _t > 6.0):
				campeao.set_meta("no_alto", true)
				campeao.create_tween().tween_property(campeao, "global_position", mesas[0].to_global(Vector3(0, 0.16, 0)), 0.5)
				_t = minf(_t, 2.0)
			if _t > 7.0:
				_acabar()


func _rodada_nova() -> void:
	gente = gente.filter(func(p): return is_instance_valid(p))
	vivos = vivos.filter(func(p): return is_instance_valid(p))
	if not rodada.is_empty():
		historico.append(rodada)
	rodada = []
	if m["tipo"] == "cosplay":
		_vez = 0
		_chamar_pro_palco()
		return
	if Encontro.TIPOS[m["tipo"]]["chave"]:
		for par: Array in Encontro.pares(vivos):
			rodada.append({"a": par[0], "b": par[1] if par.size() > 1 else null, "mesa": null, "placar": [0, 0], "venceu": par[0] if par.size() == 1 else null})
	else:
		var fila := gente.duplicate()  # gira: em cada rodada, outro par
		var giro := historico.size()
		var resto: Array = fila.slice(1)
		for k in giro:
			resto.push_back(resto.pop_front())
		fila = [fila[0]] + resto
		for k in range(0, fila.size() - 1, 2):
			rodada.append({"a": fila[k], "b": fila[k + 1], "mesa": null, "placar": [0, 0], "venceu": null})
	_escrever_placar()
	_sentar_partidas()


func _sentar_partidas() -> void:
	for j: Dictionary in rodada:
		if j["venceu"] != null or j["mesa"] != null:
			continue
		for x in mesas:
			if x.dupla.is_empty():
				x.chamar(j["a"], j["b"])
				j["mesa"] = x
				break


func _partidas(delta: float) -> void:
	_proximo -= delta
	for j: Dictionary in rodada:
		var x: MesaEncontro = j["mesa"]
		if x == null or j["venceu"] != null:
			continue
		if not is_instance_valid(j["a"]) or not is_instance_valid(j["b"]):  # alguém foi embora: o outro passa
			_venceu(j, j["a"] if is_instance_valid(j["a"]) else j["b"])
			continue
		if not x.momento.is_empty():
			x.momento["t"] = float(x.momento["t"]) - delta
			if float(x.momento["t"]) <= 0.0:
				_sem_ninguem(x)
		if not x.prontos():
			x._lance -= delta * 0.2
			if x._lance < -3.0:  # travou no caminho: senta de qualquer jeito
				for k in 2:
					if not x.dupla[k].sentado:
						x.dupla[k].estado = "encontro"
						if x.dupla[k].assento.is_empty():
							x.dupla[k].sentar_na(x, k)
						x.dupla[k].global_position = x.lugar(k)
						x.dupla[k]._sentar()
			continue
		if x.parada():
			continue
		if _proximo <= 0.0 and x.momento.is_empty() and Encontro.TIPOS[m["tipo"]]["chave"]:
			_proximo = _rng.randf_range(9.0, 14.0)
			_pedir(x)
			continue
		x._lance -= delta
		if x._lance <= 0.0:
			x._lance = LANCE * _rng.randf_range(0.8, 1.2)
			_lance(j, x)
	if not rodada.is_empty() and rodada.all(func(j): return j["venceu"] != null) and mesas.all(func(x): return x.dupla.is_empty()):  # só depois que todo mundo levantou
		vivos = rodada.map(func(j): return j["venceu"])
		var acabou := vivos.size() <= 1 if Encontro.TIPOS[m["tipo"]]["chave"] else historico.size() + 1 >= RODADAS_TROCA
		if acabou:
			_podio(vivos[0] if Encontro.TIPOS[m["tipo"]]["chave"] else _quem_mais_trocou())
		else:
			_rodada_nova()


func _pedir(x: MesaEncontro) -> void:
	var quais: Array = Encontro.TIPOS[m["tipo"]]["momentos"]
	x.pedir(quais[(momentos + _rng.randi() % 2) % quais.size()], ESPERA)


func _lance(j: Dictionary, x: MesaEncontro) -> void:
	if not Encontro.TIPOS[m["tipo"]]["chave"]:  # troca: mostram as peças e chamam quem entende
		x.lance(0, false)
		x.pedir("trocar", ESPERA)
		return
	var a: Participante = j["a"]
	var b: Participante = j["b"]
	var lado := 0 if _rng.randf() < a.habil / (a.habil + b.habil) else 1
	var valeu := _rng.randf() < 0.62
	if valeu and x.pontos[0] == PRA_GANHAR - 1 and x.pontos[1] == PRA_GANHAR - 1:  # empatou no último ponto: o dono decide quem foi mais rápido
		x.pedir("desempatar", ESPERA)
		return
	_ponto(j, x, lado, valeu)


func _ponto(j: Dictionary, x: MesaEncontro, lado: int, valeu: bool) -> void:
	if valeu:
		x.pontos[lado] += 1
		j["placar"] = x.pontos.duplicate()
		(x.dupla[lado] as Participante).pular()
		_escrever_placar()
	x.lance(lado, valeu)
	if x.pontos[lado] >= PRA_GANHAR:
		_venceu(j, x.dupla[lado])


func _venceu(j: Dictionary, quem: Participante) -> void:
	var x: MesaEncontro = j["mesa"]
	j["venceu"] = quem
	for p in [j["a"], j["b"]]:
		if p == null or not is_instance_valid(p):
			continue
		if p == quem:
			p.falar(Dados.t("en_fala_ganhou_%d" % (1 + _rng.randi() % 3)), 2.5, "feliz")
			p.pular(2)
		elif Encontro.TIPOS[m["tipo"]]["chave"]:
			p.falar(Dados.t("en_fala_perdeu_%d" % (1 + _rng.randi() % 3)), 2.5)
	if Encontro.TIPOS[m["tipo"]]["chave"]:
		Visuais.tocar_em("encaixe_perfeito", x.global_position, -6.0)
	get_tree().create_timer(1.6).timeout.connect(_levantar_da.bind(j, x))
	_escrever_placar()


func _levantar_da(j: Dictionary, x: MesaEncontro) -> void:
	if not is_instance_valid(x) or fase == "fim":
		return
	for p in [j["a"], j["b"]]:
		if p != null and is_instance_valid(p) and p.vivo != null and x.dupla.has(p):
			_pra_plateia(p)
	x.limpar()
	_sentar_partidas()


func _quem_mais_trocou() -> Participante:
	var ordem := gente.filter(func(p): return is_instance_valid(p))
	ordem.sort_custom(func(a, b): return a.trocas > b.trocas)
	return ordem[0] if not ordem.is_empty() else null


# --- O dono resolve -------------------------------------------------------------------------------

func atender(x: MesaEncontro) -> void:
	var t := TelaMomento.new()
	t.loja = loja
	t.vivo = self
	t.mesa = x
	loja.abrir_tela(t)


func _partida_da(x: MesaEncontro) -> Dictionary:
	for j: Dictionary in rodada:
		if j["mesa"] == x and j["venceu"] == null:
			return j
	return {}


## O que o dono decidiu. `quanto` de 0 a 1; `lado` só no desempate (quem ele disse que bateu primeiro).
func resolvido(x: MesaEncontro, quanto: float, lado := 0) -> void:
	var tipo := str(x.momento.get("tipo", ""))
	if tipo == "":
		return
	momentos += 1
	acertos += int(quanto >= 0.6)
	animo = clampf(animo + lerpf(-10.0, 9.0, quanto), 0.0, 100.0)
	x.momento = {}
	var j := _partida_da(x)
	match tipo:
		"servir":
			var v := LANCHE * roundi(quanto * 3.0)
			if v > 0.0:
				caixa += v
				loja.guardar_dinheiro(v, 0.0)
		"desempatar":
			if not j.is_empty():
				_ponto(j, x, lado, true)
		"trocar":
			if not j.is_empty():
				if quanto >= 0.6:
					j["a"].trocas += 1
					j["b"].trocas += 1
					x.lance(0, true)
				_venceu(j, j["a"])
		"nota":
			pass
	for p in x.dupla:
		if is_instance_valid(p):
			p.falar(Dados.t("en_fala_boa" if quanto >= 0.6 else "en_fala_ruim"), 2.2, "feliz" if quanto >= 0.6 else "bravo")
			if quanto >= 0.6:
				p.pular()
	Visuais.tocar("torcida_curta" if quanto >= 0.6 else "erro_pedido", -6.0)
	x._escrever()


## O dono não apareceu: eles se viram, com cara feia.
func _sem_ninguem(x: MesaEncontro) -> void:
	_proximo = maxf(_proximo, 14.0)  # deixa a rodada seguir antes de pedir ajuda de novo
	var tipo := str(x.momento["tipo"])
	momentos += 1
	animo = clampf(animo - 8.0, 0.0, 100.0)
	x.momento = {}
	x._escrever()
	var j := _partida_da(x)
	for p in x.dupla:
		if is_instance_valid(p):
			p.falar(Dados.t("en_fala_cade"), 2.2, "bravo")
	if j.is_empty():
		return
	if tipo == "desempatar":
		_ponto(j, x, _rng.randi() % 2, true)
	elif tipo == "trocar":
		_venceu(j, j["a"])


# --- O desfile ------------------------------------------------------------------------------------

func _chamar_pro_palco() -> void:
	var x := mesas[0]
	while _vez < gente.size() and not is_instance_valid(gente[_vez]):
		_vez += 1
	if _vez >= gente.size():
		var melhor: Participante = null
		for p in gente:
			if is_instance_valid(p) and notas.has(p.apelido) and (melhor == null or _soma(p) > _soma(melhor)):
				melhor = p
		_podio(melhor)
		return
	var p: Participante = gente[_vez]
	x.dupla = [p]
	p._soltar_mesa()
	p._vira = x.to_global(Vector3(0, 0, 4))
	p._rota.append_array(loja.caminho(p.global_position, loja.ponto_livre_perto(x.to_global(Vector3(0, 0, MesaEncontro.PALCO.z / 2.0 + 0.4)))))
	_t = 0.0
	x._escrever()


func _soma(p: Participante) -> float:
	return float(notas[p.apelido][0]) + float(notas[p.apelido][1]) * 0.9


func _desfile(delta: float) -> void:
	var x := mesas[0]
	if x.dupla.is_empty() or not is_instance_valid(x.dupla[0]):
		_vez += 1
		_chamar_pro_palco()
		return
	var p: Participante = x.dupla[0]
	if not x.momento.is_empty():
		x.momento["t"] = float(x.momento["t"]) - delta
		if float(x.momento["t"]) <= 0.0:
			avaliou(p, 0)
		return
	if p.has_meta("desfilou"):
		if _t > 1.8:
			_desce(p, x)
		return
	if not p.has_meta("subiu"):
		if p.chegou() or _t > 14.0:
			p.set_meta("subiu", true)
			_t = 0.0
			p._rota.clear()
			p.create_tween().tween_property(p, "global_position", x.to_global(Vector3(0, 0.16, 0)), 0.5)
			p.falar(str(p.traje.get("nome", "")), 3.0, "feliz")
			Visuais.tocar("torcida_curta", -8.0)
		return
	if _t > 0.7 and not p.has_meta("girou"):
		p.set_meta("girou", true)
		p.rodopiar(1.6)
		if p.traje.get("pose", true):
			get_tree().create_timer(1.8).timeout.connect(func(): if is_instance_valid(p): p.pular(2))
		Efeitos.brilho(self, x.global_position + Vector3.UP * 1.4)
	if _t > 3.2:
		x.pedir("nota", ESPERA)


## Sua nota (0 = não deu) e a do público, que enxerga o traje do jeito dele.
func avaliou(p: Participante, sua: int) -> void:
	var justa := Encontro.nota_justa(p.traje, str(m.get("tema", "")))
	var publico := clampi(justa + [0, 0, 1, -1][_rng.randi() % 4], 1, 5)
	notas[p.apelido] = [sua if sua > 0 else justa, publico]
	p.set_meta("desfilou", true)
	_t = 0.0
	var x := mesas[0]
	if sua > 0:
		resolvido(x, clampf(1.0 - 0.45 * absi(sua - justa), 0.0, 1.0))
	else:
		_sem_ninguem(x)
	_escrever_placar()


func _desce(p: Participante, x: MesaEncontro) -> void:
	x.limpar()
	p.global_position = loja.ponto_livre_perto(x.to_global(Vector3(0, 0, MesaEncontro.PALCO.z / 2.0 + 0.4)))
	_pra_plateia(p)
	_vez += 1
	_chamar_pro_palco()


# --- O fim ----------------------------------------------------------------------------------------

func _podio(quem: Participante) -> void:
	if quem == null:  # todo mundo foi embora no meio
		_acabar()
		return
	campeao = quem
	fase = "podio"
	_t = 0.0
	for x in mesas:
		x.limpar()
	var lado := placar.global_basis.z * (1.0 if loja.nav.livre(placar.global_position + placar.global_basis.z) else -1.0)
	var frente := placar.global_position + lado
	if mesas[0].eh_palco():  # no desfile, o pódio é o próprio palco
		lado = mesas[0].global_basis.z
		frente = mesas[0].to_global(Vector3(0, 0, MesaEncontro.PALCO.z / 2.0 + 0.4))
	for p in gente:
		if is_instance_valid(p):
			if p == quem:
				p.ficar_em(frente, frente + lado * 4.0)
			else:
				p._vira = frente
	var taca := Visuais.modelo("oficina", "enc_trofeu", "", Vector3(0.3, 0.4, 0.3))
	quem.add_child(taca)
	taca.position = Vector3(0, 2.25 - quem._abaixo, 0)
	taca.create_tween().set_loops(6).tween_property(taca, "rotation:y", TAU, 1.2).from(0.0)
	quem.falar(Dados.t("en_fala_campeao"), 5.0, "feliz")
	Visuais.tocar("comemoracao", -2.0)
	for k in 4:
		get_tree().create_timer(0.5 + k * 1.1).timeout.connect(func():
			if is_instance_valid(quem):
				Efeitos.rajada(self, to_local(quem.global_position) + Vector3.UP * 2.0, Efeitos.CONFETE[k], 22, 0.08, 3.0)
			for p in gente:
				if is_instance_valid(p):
					p.pular())
	_escrever_placar()


func _acabar() -> void:
	fase = "fim"
	resultado = {"tipo": m["tipo"], "n": maxi(gente.size(), 1), "animo": animo, "campeao": campeao.apelido if campeao != null and is_instance_valid(campeao) else "—", "lucro": caixa,
		"acertos": acertos, "momentos": momentos, "modelo": campeao._modelo_id if campeao != null and is_instance_valid(campeao) else "", "traje": campeao.traje if campeao != null and is_instance_valid(campeao) else {}}
	Encontro.encerrar(resultado)
	for p in gente:
		if is_instance_valid(p):
			p.paciencia = p.paciencia_max
			p.pressa = 1.0
			if animo >= 45.0 and loja.fracao_do_dia() < 0.95:
				p.liberar()
			else:
				p.vivo = null
				p.sair()
	var t := TelaEncontro.new()
	t.loja = loja
	t.resultado = resultado
	loja.abrir_tela(t)
	desmontar()


## As mesas voltam pro depósito e o chão fica livre de novo.
func desmontar() -> void:
	for x in mesas:
		Efeitos.poeira(loja, x.global_position)
	mesas.clear()
	name = "EncontroAcabou"
	queue_free()
	loja.reconstruir_navegacao.call_deferred()


## Fim do expediente (LojaVarejo): o que não começou é recolhido; quem já tinha campeão entrega o prêmio.
func fechar_dia() -> void:
	if fase == "podio":
		_acabar()
	elif fase != "fim":
		cancelar()


## Fechou a loja no meio, ou o dia virou: sem festa, mas ninguém fica preso.
func cancelar() -> void:
	for p in gente:
		if is_instance_valid(p):
			p.vivo = null
			p.sair()
	desmontar()


# --- O placar -------------------------------------------------------------------------------------

func _montar_placar() -> void:
	placar = Node3D.new()
	placar.add_child(Visuais.modelo("oficina", "enc_placar", "", Vector3(1.9, 2.1, 0.5)))
	var base: Vector3 = mesas[0].global_position if not mesas.is_empty() else loja.porta_entrada
	var nav := loja.nav
	var melhor := loja.ponto_livre_perto(base + Vector3(0, 0, -2.2))
	for k in 16:  # um canto com 2 m livres, de costas pra algum móvel
		var c := base + Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * 2.3
		if _cabe(nav, c, Vector2(1.7, 0.6)) and mesas.all(func(x): return x.global_position.distance_to(c) > 1.9):
			melhor = c
			break
	placar.position = Vector3(melhor.x, loja.chao_em(melhor), melhor.z)
	add_child(placar)
	nav.bloquear(placar.position, Vector3(1.6, 1, 0.4), 0.0, 0.0)
	for s in [1, -1]:  # escrito dos dois lados
		for k in 4:
			var l := Label3D.new()
			l.pixel_size = 0.0032
			l.font_size = 44 if k == 0 else 34
			l.outline_size = 10
			l.outline_modulate = Color("#16213A")
			l.modulate = Color("#FFD23F") if k == 0 else Color("#FFF8EE")
			l.double_sided = false
			l.rotation.y = 0.0 if s == 1 else PI
			l.position = Vector3((0.0 if k == 0 else (k - 2) * 0.56) * s, 1.87 if k == 0 else 1.66, 0.036 * s)
			l.vertical_alignment = VERTICAL_ALIGNMENT_TOP if k > 0 else VERTICAL_ALIGNMENT_CENTER
			placar.add_child(l)
			_textos.append([l, k])
	_escrever_placar()


## As colunas do quadro: [título, coluna 1, 2, 3]. O PlacarVivo da tela usa as mesmas.
func colunas() -> Array:
	var r := [Encontro.nome(m["tipo"]), "", "", ""]
	if fase in ["montar", "pronto", "chegando"]:
		r[2] = Dados.t("en_quadro_espera", {"n": Encontro.participantes(m), "premio": Dados.t("en_premio_" + str(m["premio"]))})
		return r
	if m["tipo"] == "cosplay":
		r[0] = Dados.t("en_tema", {"tema": Dados.t("en_tema_" + str(m["tema"]))})
		var ordem := gente.filter(func(p): return is_instance_valid(p) and notas.has(p.apelido))
		ordem.sort_custom(func(a, b): return _soma(a) > _soma(b))
		r[2] = "\n".join(ordem.slice(0, 6).map(func(p): return "%s  %d + %d" % [p.apelido, notas[p.apelido][0], notas[p.apelido][1]]))
	elif Encontro.TIPOS[m["tipo"]]["chave"]:
		var todas := historico + [rodada]
		r[0] = Encontro.nome_da_rodada(vivos.size())
		for k in mini(todas.size(), 3):
			r[k + 1] = "\n\n".join((todas[k] as Array).map(_linha))
	else:
		var ordem := gente.filter(func(p): return is_instance_valid(p))
		ordem.sort_custom(func(a, b): return a.trocas > b.trocas)
		r[1] = Dados.t("en_rodada", {"n": historico.size() + 1, "de": RODADAS_TROCA})
		r[2] = "\n".join(ordem.slice(0, 6).map(func(p): return "%s  %d ⇄" % [p.apelido, p.trocas]))
	if campeao != null and is_instance_valid(campeao):
		r[0] = "🏆 " + campeao.apelido
	return r


func _linha(j: Dictionary) -> String:
	var a: String = j["a"].apelido if is_instance_valid(j["a"]) else "—"
	if j["b"] == null:
		return Dados.t("en_passou", {"nome": a})
	var b: String = j["b"].apelido if is_instance_valid(j["b"]) else "—"
	var v: Variant = j["venceu"]
	return "%s%s %d\n%s%s %d" % ["▸" if v != null and is_same(v, j["a"]) else "", a, j["placar"][0], "▸" if v != null and is_same(v, j["b"]) else "", b, j["placar"][1]]


func _escrever_placar() -> void:
	var c := colunas()
	for t: Array in _textos:
		var l := t[0] as Label3D
		l.text = str(c[t[1]]).replace("\n\n", "\n· · ·\n")  # a Label3D engole a linha vazia
		if t[1] > 0:  # a chave de oito é comprida: a letra encolhe pra caber no quadro
			l.font_size = clampi(int(205.0 / (l.text.count("\n") + 1)), 17, 34)


## O que o dono devia estar fazendo agora (linha do PlacarVivo).
func objetivo() -> String:
	match fase:
		"montar": return Dados.t("en_obj_montar", {"n": faltam_mesas()})
		"pronto": return Dados.t("en_obj_abrir") if falta() == "" else Dados.t(falta())
		"chegando": return Dados.t("en_obj_chegando")
		"podio": return Dados.t("en_obj_podio")
	for x in mesas:
		if not x.momento.is_empty():
			return "❗ %s (%d s)" % [Dados.t("en_mom_" + str(x.momento["tipo"])), ceili(float(x.momento["t"]))]
	return Dados.t("en_obj_olho")
