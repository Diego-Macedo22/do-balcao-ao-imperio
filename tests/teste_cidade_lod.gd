extends Node
## Perfis, detalhe adaptativo (com tempos inventados), níveis de detalhe, lugar das coisas, passagem nas calçadas
## e a visita à Bigode Lanches. Sai com 0 se tudo passou, 1 se não.
## godot --headless res://tests/teste_cidade_lod.tscn

const ANDARILHOS := 120

var _certos := 0
var _total := 0


func _ready() -> void:
	Dados.config["cidade"] = {"ligada": true, "perto": 420.0}
	Dados.config["tutorial"] = false
	Jogo.caminho_save = "user://save_teste_cidade_lod.json"
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	Jogo.dia = 6
	Jogo.rival = {"aberto": 4, "vitorias": 0, "jogada": "promocao"}
	Jogo.evento_dia = {"mostrado": true}
	var loja := Loja.new()
	add_child(loja)
	await _quadros(4)
	_adaptativo()
	_perfis(loja.cidade)
	_niveis(loja.cidade)
	await _calcadas(loja.cidade)
	await _rival(loja)
	print("%d/%d testes do detalhe da cidade" % [_certos, _total])
	get_tree().quit(0 if _certos == _total else 1)


func checar(ok: bool, texto: String) -> void:
	_total += 1
	_certos += int(ok)
	print(("  ok      " if ok else "  FALHOU  ") + texto)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Uma máquina que leva `ms(fator)` por quadro, por `s` segundos. Devolve quantas vezes o fator mudou.
func _roda(d: DetalheAdaptativo, s: float, ms: Callable) -> int:
	var mudou := 0
	var t := 0.0
	while t < s:
		var dt := maxf(float(ms.call(d.fator) if ms.get_argument_count() == 1 else ms.call(d.fator, d.resolucao)) / 1000.0, d.alvo)  # o limite de FPS segura quem é rápido
		t += dt
		mudou += int(d.medir(dt))
	return mudou


func _adaptativo() -> void:
	var d := DetalheAdaptativo.new()
	d.comecar(0.45, 1.25, 60.0)
	_roda(d, 120.0, func(_f: float) -> float: return 8.0)
	checar(is_equal_approx(d.fator, 1.25), "máquina folgada: o detalhe estica até o limite (%.2f)" % d.fator)
	d.comecar(0.45, 1.25, 60.0)
	_roda(d, 90.0, func(f: float, r: float) -> float: return 10.0 + 30.0 * f * r)
	checar(is_equal_approx(d.fator, 0.45) and is_equal_approx(d.resolucao, 0.8), "máquina fraca: a resolução e o detalhe caem até o limite (%.2f, %.2f)" % [d.fator, d.resolucao])
	d.comecar(0.45, 1.25, 60.0, 0.6)
	_roda(d, 90.0, func(_f: float, r: float) -> float: return 30.0 * r * r)
	checar(d.resolucao <= 0.8 and d.fator >= 1.0, "gargalo de pixel: só a resolução cai (%.2f), a cidade fica inteira" % d.resolucao)
	d.comecar(0.45, 1.25, 60.0, 0.6)
	_roda(d, 60.0, func(f: float, _r: float) -> float: return 26.0 * f)
	checar(is_equal_approx(d.resolucao, 1.0) and d.fator < 0.8, "gargalo de objeto: a nitidez volta e a cidade encolhe (%.2f, %.2f)" % [d.fator, d.resolucao])
	d.comecar(0.45, 1.25, 60.0, 0.6)
	_roda(d, 90.0, func(_f: float) -> float: return 33.4)
	checar(d.preso > 0.0 and is_equal_approx(d.fator, 1.0) and is_equal_approx(d.resolucao, 1.0), "aparelho preso em 30 quadros: devolve a imagem inteira (%.2f, %.2f)" % [d.fator, d.resolucao])
	d.comecar(0.45, 1.25, 60.0)
	_roda(d, 60.0, func(f: float) -> float: return 24.0 * f)
	var assentou := d.fator
	var depois := _roda(d, 60.0, func(f: float) -> float: return 24.0 * f)
	checar(assentou < 0.85 and assentou > 0.6 and depois <= 4, "no limite ela assenta em %.2f sem ficar indo e voltando (%d trocas em 60 s)" % [assentou, depois])
	d.comecar(0.45, 1.25, 60.0)
	for i in 600:
		d.medir(0.4 if i % 20 == 0 else 1.0 / 60.0)
	checar(d.fator >= 1.0, "engasgo de carregamento não derruba o detalhe")
	d.comecar(0.45, 1.25, 60.0)
	for i in 5:
		_roda(d, 2.0, func(_f: float) -> float: return 45.0)
		d.esquecer()
	checar(is_equal_approx(d.fator, 1.0), "janela interrompida (tela aberta, pausa) não conta")


func _perfis(c: Cidade) -> void:
	var antes: String = Graficos.qualidade
	var alcance := []
	for q: String in Graficos.QUALIDADES:
		Graficos.definir(q, false)
		var miudo := 0.0
		for m in c._miudos:
			miudo = maxf(miudo, (m[0] as GeometryInstance3D).visibility_range_end)
		alcance.append([c._celulas[0].visibility_range_begin, c._pedacos[0].visibility_range_begin, miudo])
	var cresce := true
	for i in range(1, alcance.size()):
		for k in 3:
			cresce = cresce and alcance[i][k] > alcance[i - 1][k]
	checar(alcance.size() == 4 and cresce, "4 perfis, cada um vê mais longe que o anterior (inteiro, por célula, miudeza) %s" % [alcance])
	var nomes := {}
	for q: String in Graficos.QUALIDADES:
		nomes[Graficos.nome(q)] = true
	checar(nomes.size() == 4 and not Graficos.nome("maxima").begins_with("graficos_"), "com nome na tela %s" % [nomes.keys()])
	Graficos.definir("maxima", false)
	Graficos.detalhe.fator = Graficos.detalhe.minimo
	Graficos.detalhe_mudou.emit(Graficos.detalhe.fator)
	var pior: float = c._celulas[0].visibility_range_begin
	checar(pior >= alcance[0][0] and pior < alcance[3][0], "a máxima sem fôlego encolhe (%.0f m), mas nunca abaixo da baixa (%.0f m)" % [pior, alcance[0][0]])
	Graficos.definir(antes, false)


func _niveis(c: Cidade) -> void:
	var com := 0
	var total := 0
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cidade.DADOS))
	for tipo in dados["modelos"]:
		var m := Cidade._malha(str(dados["modelos"][tipo])) as ArrayMesh
		total += 1
		com += int(not Cidade._niveis_da_malha.get(tipo, {}).is_empty() and m.surface_get_array_len(0) == int(Cidade._niveis_da_malha[tipo]["vertices"]))
	checar(com == total, "%d de %d modelos com nível de detalhe automático" % [com, total])
	var fora := 0
	for g in c._inteiras:
		fora += int(g.has_meta("com_leve") and g.visibility_parent.is_empty())
	checar(fora == 0 and c._celulas.size() > 100, "toda célula inteira tem a leve por trás: não aparece buraco na troca")
	checar(c.mobiliario.quantos > 600 and c.get_node("Mobiliario").find_children("Miudeza*", "MeshInstance3D", false, false).size() < 200,
		"%d placas, floreiras, lixeiras e hidrantes em %d malhas" % [c.mobiliario.quantos, c.get_node("Mobiliario").find_children("Miudeza*", "MeshInstance3D", false, false).size()])


## A cápsula do jogador vai por trechos de calçada sorteados, passando pelo mobiliário e pelas árvores: tem que
## chegar, desviando como quem joga (escorrega; travou, dá um passo pro lado).
func _calcadas(c: Cidade) -> void:
	seed(20261225)
	var espaco := c.get_world_3d().direct_space_state
	var andam := []
	var postos := MobiliarioCidade.lugares().duplicate()
	postos.shuffle()
	for q: Dictionary in postos:
		if andam.size() >= ANDARILHOS:
			break
		var xf := c.global_transform * MobiliarioCidade.lugar(q)
		if Cidade.no_lote(xf.origin):
			continue
		var de := xf * Vector3(-5.0, 0, -0.75)  # a calçada passa por trás dele: 10 m, de um lado ao outro
		var ate := xf * Vector3(5.0, 0, -0.75)
		var na_calcada := true
		for k in 11:
			var p := de.lerp(ate, k / 10.0)
			var hit := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.4, p + Vector3.DOWN, 1))
			na_calcada = na_calcada and not hit.is_empty() and absf(hit["position"].y - xf.origin.y) < 0.1
		if not na_calcada:
			continue  # esquina ou beco: a reta sai da calçada
		var b := CharacterBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
		b.add_child(cs)
		add_child(b)
		b.global_position = de + Vector3.UP * 0.05
		andam.append([b, ate, q, de])
	for quadro in 60 * 6:
		await get_tree().physics_frame
		for a: Array in andam:
			var b: CharacterBody3D = a[0]
			var falta: Vector3 = a[1] - b.global_position
			falta.y = 0.0
			var v := falta.limit_length(1.0) * 4.0 if falta.length() > 0.2 else Vector3.ZERO
			if b.is_on_wall() and v != Vector3.ZERO:
				var lado := b.get_wall_normal().cross(Vector3.UP)
				v += lado * (3.0 if (quadro / 60) % 2 == 0 else -3.0)
			b.velocity = Vector3(v.x, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 / 60.0, v.z)
			b.move_and_slide()
	var travou := []
	for a: Array in andam:
		var falta: Vector3 = a[1] - (a[0] as Node3D).global_position
		if Vector2(falta.x, falta.z).length() > 0.7:
			travou.append("%s em %s (falta %.1f)" % [a[2]["tipo"], (a[0] as Node3D).global_position.snappedf(0.1), Vector2(falta.x, falta.z).length()])
		(a[0] as Node).queue_free()
	checar(andam.size() >= 80 and travou.is_empty(), "%d trechos de calçada: a cápsula passa por todos %s" % [andam.size(), travou.slice(0, 8)])
	# a moto (0,7 m de largura) vai pela rua: nada sólido a menos de 1,7 m de altura no asfalto na frente de cada peça
	var livre := 0
	var testados := 0
	var forma := BoxShape3D.new()
	forma.size = Vector3(8.0, 1.0, 0.8)
	for q: Dictionary in postos.slice(0, 300):
		var xf := c.global_transform * MobiliarioCidade.lugar(q)
		var pq := PhysicsShapeQueryParameters3D.new()
		pq.shape = forma
		pq.transform = xf * Transform3D(Basis(), Vector3(0, 0.8, 2.4))
		pq.collision_mask = 1
		testados += 1
		livre += int(espaco.intersect_shape(pq, 1).is_empty())
	checar(livre >= testados * 0.99, "a moto passa rente ao meio-fio em %d de %d trechos" % [livre, testados])


func _rival(loja: Loja) -> void:
	var r := loja.rival
	var j := loja.jogador
	checar(r != null and r.interior == null, "de longe, o interior do Bigode não existe")
	j.global_position = r.to_global(Vector3(0, 0.3, Rival.FRENTE + 3.0))
	await _quadros(30)
	checar(r.interior != null, "chegou perto, ele monta")
	var porta := r.find_children("*", "PontoToque", false, false)[0] as PontoToque
	checar(porta.acao(j) != "" and not porta.acao(j).begins_with("!"), "a porta chama: " + porta.acao(j))
	var de := j.global_position
	# anda até a porta: as mesas da calçada não barram
	var q := PhysicsRayQueryParameters3D.create(de + Vector3.UP * 0.8, r.to_global(Vector3(0, 0.8, Rival.FRENTE + 0.4)), 1)
	q.exclude = [j.get_rid()]
	checar(loja.get_world_3d().direct_space_state.intersect_ray(q).is_empty(), "e o caminho até ela está livre")
	await r.entrar(j)
	await _quadros(20)
	checar(r.visitante == j and j.global_position.distance_to(r.interior.global_position) < 6.0 and not loja.cidade.visible, "entrou: está no salão roxo, em pé (%s)" % [r.interior.to_local(j.global_position).snappedf(0.1)])
	checar(r.interior.falar() != r.interior.falar(), "o Seu Bigode fala, e muda de assunto")
	checar(DiaEspecial.pode_espiar(), "dá pra espiar uma vez")
	r.interior._espiar(j)
	var amanha := str(Jogo.rival.get("proxima", ""))
	checar(amanha in DiaEspecial.JOGADAS_RIVAL and not DiaEspecial.pode_espiar(), "e só uma por dia (amanhã: %s)" % amanha)
	await r.sair(j)
	await _quadros(5)
	checar(r.visitante == null and j.global_position.distance_to(de) < 0.6 and loja.cidade.visible, "saiu no mesmo lugar de onde entrou")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var normal := float(Dados.cfg("rival", {})["intervalo"]["promocao"])
	Jogo.dia += 1
	DiaEspecial.sortear(Jogo.dia, rng, [])
	checar(DiaEspecial.jogada_rival() == amanha, "no dia seguinte ele faz o que estava no quadro")
	Jogo.rival["jogada"] = "promocao"
	Jogo.evento_dia = {}
	checar(DiaEspecial.prevenido() and is_equal_approx(DiaEspecial._efeito_rival(normal, true), lerpf(1.0, normal, 0.5)), "prevenido, a promoção dele só tira metade do movimento")
	j.global_position = Vector3(0, 0.1, 10)
	await _quadros(20)
	checar(r.interior == null or r.global_position.distance_to(j.global_position) < Rival.SOLTA, "longe dali o interior é solto")
	Jogo.rival["jogada"] = "fechado"
	r.atualizar()
	checar(porta.acao(j).begins_with("!"), "no dia da reforma, a porta não abre")
	await _sociedade(r, j)


## Nível 14: a sociedade se propõe e se assina no trono dele.
func _sociedade(r: Rival, j: Jogador) -> void:
	Jogo.rival["jogada"] = "promocao"
	r.atualizar()
	Jogo.dinheiro = 50000.0
	j.global_position = r.to_global(Vector3(0, 0.3, Rival.FRENTE + 3.0))
	await _quadros(30)
	await r.entrar(j)
	var trono: PontoToque = null
	for p in r.interior.find_children("*", "PontoToque", true, false):
		if (p as PontoToque).texto == Callable(r.interior, "_texto_sociedade"):
			trono = p
	checar(trono != null and trono.acao(j) == "", "antes do nível 14 o trono não oferece nada")
	Jogo.nivel = Imperio.nivel_do_sistema("bigode")
	Jogo.xp = Jogo.xp_do_nivel(Jogo.nivel)
	checar(trono.acao(j) == Dados.t("acao_rival_propor"), "no 14, dá pra propor")
	trono.interagir(j)
	checar(not Projetos.socio_do_bigode() and Jogo.dinheiro == 50000.0, "o primeiro toque só conversa")
	trono.interagir(j)
	checar(Projetos.socio_do_bigode() and is_equal_approx(Banco.disponivel(), 50000.0 - Projetos.preco("bigode")), "o segundo assina e paga")
	checar(trono.acao(j) == "" and r._placa.text == Dados.t("rival_placa_socio"), "o trono sossega e a placa da rua muda")
	checar(r.interior._texto_espiar().begins_with("!"), "sócio não precisa espiar")
	trono.interagir(j)
	checar(is_equal_approx(Banco.disponivel(), 50000.0 - Projetos.preco("bigode")), "e não cobra duas vezes")
	await r.sair(j)
