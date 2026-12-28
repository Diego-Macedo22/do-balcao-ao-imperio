extends Node
## Modo Obra de ponta a ponta, com os gestos de verdade (dedo desce, arrasta, solta): paredes, cômodos, junções, portas,
## desfazer, salvar e carregar, e as doze aulas. Uso: godot --headless res://tests/teste_obra.tscn [-- _nome_do_teste]

var _total := 0
var _falhas := 0
var loja: Loja
var m: ModoObra
var so_gestos := false  # quem só quer os gestos prontos daqui (teste_obra_sorte)


func _ready() -> void:
	if so_gestos:
		return
	Jogo.caminho_save = "user://teste_obra_%d.json" % OS.get_process_id()
	var testes: Array[Callable] = [_grade, _comodos, _perto_de_parede, _juncoes, _ninguem_atravessa, _quinas, _invalidos, _gestos_de_parede, _portas_por, _portas_mover,
		_portas_trocar, _portas_tirar, _portas_todas, _porta_abre, _porta_na_mao, _parede_escolhida, _tinta_e_porta, _desfazer, _refazer_resto, _sem_porta, _pinca, _loja_aberta, _salvar, _save_antigo, _loja_cresce,
		_andar_de_cima, _aulas_todas, _aulas_erro, _aulas_contexto, _aulas_save, _toque_e_pc,
		_tocar_no_que_se_ve, _dedo_do_lado, _pegar_direto, _enquadra, _mao_na_tela, _aula_limpa, _tinta_no_topo, _mouse_e_toque, _bolinhas, _verga]
	var so := Array(OS.get_cmdline_user_args()).filter(func(a): return str(a).begins_with("_"))
	for t in testes:
		if so.is_empty() or str(t.get_method()) in so:
			print(t.get_method())
			await t.call()
			_soltar()
			await get_tree().process_frame
	print("\n%d/%d testes passaram" % [_total - _falhas, _total])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(ok: bool, nome: String) -> void:
	_total += 1
	if ok:
		print("  ok  ", nome)
	else:
		_falhas += 1
		printerr("  FALHOU  ", nome)


func _soltar() -> void:
	if is_instance_valid(loja):
		if loja.modo_obra != null:
			loja.modo_obra.fechar()
		loja.free()
	loja = null
	m = null
	Jogo.controles_toque = -1


func abrir(aulas := false, limpa := true) -> void:
	Jogo.demo = false
	Jogo.novo_jogo("mina")
	Jogo.dinheiro = 99999.0
	Jogo.nivel = 20  # todas as portas do catálogo
	Jogo.tutorial_feito = true
	Jogo.obra = {"feitas": [], "liberados": ["comodo"]}
	if not aulas:
		Jogo.aulas_obra = {"_desligadas": true}
	await montar()
	if limpa:  # salão vazio: o teste é da parede, não dos móveis
		for o in loja.pecas.duplicate():
			if Dados.peca(o.id_peca).get("movel", false) and o.position.z > 0.0 and not Paredes.eh(o):
				Paredes.tirar(loja, o)


func montar() -> void:
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.1).timeout
	loja.abrir_obra()
	m = loja.modo_obra
	await get_tree().process_frame


func v(x: float, z: float) -> Vector3:
	return Vector3(x, m.altura() if m != null else 0.0, z)


func paredes() -> Array:
	return loja.pecas.filter(func(o): return Paredes.eh(o) and Paredes.casca_da(o) == "")  # sem a porta e as janelas das paredes originais


func portas() -> Array:
	return loja.pecas.filter(func(o): return Paredes.eh(o) and Paredes.eh_porta(o.id_peca) and Paredes.casca_da(o) == "")


## Fotografia das paredes: [id, x, z, giro, comprimento], pra comparar antes e depois.
func retrato() -> Array:
	var r := paredes().map(func(o): return "%s %.2f %.2f %d %.2f" % [o.id_peca, o.position.x, o.position.z, posmod(roundi(rad_to_deg(o.rotation.y)), 360 if o.id_peca != "parede" else 180), o.tamanho.x])  # porta tem lado; parede, não
	r.sort()
	return r


## Todo metro entre `a` e `b` (na mesma linha) tem parede ou porta, sem falta e sem dobra?
func cheia(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.1)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n)
		var em_x := absf(b.x - a.x) > absf(b.z - a.z)
		var quantas := 0
		for t in Paredes.trechos(loja, a.y):
			var l: float = p.z if em_x else p.x
			var c: float = p.x if em_x else p.z
			if t["em_x"] == em_x and absf(float(t["linha"]) - l) < 0.05 and c > t["a"] and c < t["b"]:
				quantas += 1
		if quantas != 1:
			return false
	return true


func fechado(r: Rect2) -> bool:
	return cheia(v(r.position.x, r.position.y), v(r.end.x, r.position.y)) and cheia(v(r.position.x, r.end.y), v(r.end.x, r.end.y)) \
		and cheia(v(r.position.x, r.position.y), v(r.position.x, r.end.y)) and cheia(v(r.end.x, r.position.y), v(r.end.x, r.end.y))


func tela(p: Vector3) -> Vector2:
	return m.cam.unproject_position(p)


func arrastar(a: Vector3, b: Vector3) -> void:
	var pa := tela(a)
	var pb := tela(b)
	m._comecar(pa)
	for i in 6:
		m._mover(pa.lerp(pb, (i + 1) / 6.0), (pb - pa) / 6.0)
	m._terminar(pb)


func tocar(p: Vector3) -> void:
	await get_tree().physics_frame  # o raio só enxerga o que já entrou na física
	await get_tree().physics_frame
	m._comecar(tela(p))
	m._terminar(tela(p))


# --- Paredes ----------------------------------------------------------------------------------

func _grade() -> void:
	await abrir()
	var ts := m._linha(v(-2, 3), v(1, 3))
	checar(ts.size() == 3 and absf(ts[-1]["b"] - ts[0]["a"] - 3.0) < 0.01, "3 m viram três trechos")
	checar(ts.all(func(t): return is_equal_approx(t["comp"], 1.0) and t["estado"] == "nova"), "de 1 m, todos novos")
	ts = m._linha(v(-3.5, 3.3), v(-0.4, 2.8))
	checar(ts.all(func(t): return is_equal_approx(t["linha"], ts[0]["linha"])), "arraste torto sai reto")
	checar(m._linha(v(1, 3), v(1.1, 3.1)).is_empty(), "arraste curto demais não vira parede")
	checar(m._linha(v(-30, 3), v(30, 3)).all(func(t): return absf(t["pos"].x) <= loja.retangulo_lote().size.x / 2.0), "passou da loja: para na parede de fora")


func _comodos() -> void:
	for caso in [["quadrado 2x2", 2, 2], ["quadrado 3x3", 3, 3], ["quadrado 4x4", 4, 4], ["retângulo 4x2", 4, 2], ["retângulo 2x4", 2, 4], ["retângulo 5x3", 5, 3], ["corredor 5x1", 5, 1]]:
		await abrir()
		var a := v(-3.5, 1.0)
		var b := v(-3.5 + caso[1], 1.0 + caso[2])
		var antes := paredes().size()
		checar(m._construir(m._perimetro(a, b), true), "%s: construiu" % caso[0])
		checar(fechado(Rect2(a.x, a.z, caso[1], caso[2])), "%s: fechado, sem vão nem parede dobrada" % caso[0])
		checar(paredes().size() - antes == 2 * (int(caso[1]) + int(caso[2])), "%s: %d m de parede" % [caso[0], 2 * (int(caso[1]) + int(caso[2]))])
		_soltar()
	# os quatro jeitos de arrastar dão o mesmo cômodo
	var iguais := []
	for d in [[v(-3.5, 1), v(-0.5, 4)], [v(-0.5, 4), v(-3.5, 1)], [v(-0.5, 1), v(-3.5, 4)], [v(-3.5, 4), v(-0.5, 1)]]:
		await abrir()
		m._construir(m._perimetro(d[0], d[1]), true)
		iguais.append(retrato())
		_soltar()
	checar(iguais.all(func(r): return r == iguais[0]), "tanto faz por qual canto começa")


func _perto_de_parede() -> void:
	await abrir()
	# encostado num que já existe: aproveita a parede do meio, não mexe nela
	m._construir(m._perimetro(v(-3.5, 1), v(-0.5, 4)), true)
	var antes := retrato()
	var ts := m._perimetro(v(-0.5, 1), v(2.5, 4))
	checar(ts.filter(func(t): return t["estado"] == "tem").size() == 3, "o lado que já tem parede é aproveitado")
	checar(m._construir(ts, true), "cômodo ao lado de outro")
	checar(fechado(Rect2(-0.5, 1, 3, 3)) and fechado(Rect2(-3.5, 1, 3, 3)), "os dois fechados: nenhum vão")
	checar(antes.all(func(r): return r in retrato()), "nenhuma parede antiga foi mexida")
	# menor, encostado no meio de um lado
	antes = retrato()
	checar(m._construir(m._perimetro(v(-2.5, 4), v(-1.5, 6)), true), "cômodo menor no meio de um lado")
	checar(cheia(v(-3.5, 4), v(-0.5, 4)) and cheia(v(-2.5, 4), v(-2.5, 6)) and cheia(v(-2.5, 6), v(-1.5, 6)), "encaixou sem abrir a parede de cima")
	checar(antes.all(func(r): return r in retrato()), "e sem mexer nela")
	_soltar()
	# a parede da cozinha fica fora da grade de 1 m: o cômodo vai até ela
	await abrir()
	for o in loja.pecas.duplicate():  # sem balcão no caminho
		if o.position.z > -1.0 and not Paredes.eh(o) and not o.id_peca in Loja.CASCA and o != loja.porta:
			Paredes.tirar(loja, o)
	antes = retrato()
	var z := loja.z_cozinha()
	checar(absf(z - roundf(z)) > 0.05, "a parede da cozinha está fora da grade (%.2f)" % z)
	checar(m._construir(m._perimetro(v(0.5, -2.0), v(2.5, 1)), true), "cômodo encostado na cozinha")
	checar(cheia(v(0.5, z), v(0.5, 1)) and cheia(v(2.5, z), v(2.5, 1)), "as laterais chegam até a parede da cozinha")
	checar(antes.all(func(r): return r in retrato()), "a parede da cozinha ficou inteira")
	_soltar()
	# canto da loja
	await abrir()
	var r := loja.retangulo_lote()
	checar(m._construir(m._perimetro(v(r.position.x - 0.3, 4), v(r.position.x + 3, r.end.y + 0.3)), true), "cômodo no canto da loja")
	checar(cheia(v(r.position.x, 4), v(r.position.x + 3, 4)) and cheia(v(r.position.x + 3, 4), v(r.position.x + 3, r.end.y)), "só as duas paredes que faltam, inteiras")


func _juncoes() -> void:
	for caso in [["L", v(-0.5, 1), v(2.5, 1)], ["L pelo outro lado", v(2.5, 1), v(-0.5, 1)], ["T", v(-0.5, 3), v(2.5, 3)], ["T chegando", v(2.5, 3), v(-0.5, 3)], ["cruz", v(-2.5, 3), v(2.5, 3)], ["continuação", v(-0.5, 4), v(-0.5, 5)]]:
		await abrir()
		m._construir(m._linha(v(-0.5, 1), v(-0.5, 4)), false)
		var antes := retrato()
		checar(m._construir(m._linha(caso[1], caso[2]), false), "%s: construiu (%s)" % [caso[0], m._info.text])
		checar(cheia(caso[1], caso[2]) and cheia(v(-0.5, 1), v(-0.5, 4)), "%s: as duas inteiras" % caso[0])
		checar(antes.all(func(q): return q in retrato()), "%s: a primeira não mudou" % caso[0])
		_soltar()
	await abrir()
	m._construir(m._linha(v(-2.5, 3), v(1.5, 3)), false)
	var n := paredes().size()
	checar(not m._construir(m._linha(v(-2.5, 3), v(1.5, 3)), false) and paredes().size() == n, "por cima da mesma: não dobra")
	checar(m._construir(m._linha(v(-3.5, 3), v(2.5, 3)), false) and cheia(v(-3.5, 3), v(2.5, 3)), "mais comprida por cima: só completa as pontas")


## O que a gente vê também vale pra quem anda: ninguém atravessa parede, e pela porta se passa.
func _ninguem_atravessa() -> void:
	for dz in [0.0, 1.0]:
		for dx in [0.0, 1.0]:
			await abrir()
			var r := Rect2(-3.5 + dx, 1 + dz, 3, 3)
			m._construir(m._perimetro(v(r.position.x, r.position.y), v(r.end.x, r.end.y)), true)
			loja.reconstruir_navegacao()
			var dentro := v(r.get_center().x, r.get_center().y)
			var fora := v(3.5, 5.5)
			var antes := loja.nav.ligado(dentro, fora)
			m.comecar_porta("porta_madeira", v(r.get_center().x, r.end.y))
			m.confirmar()
			checar(not antes and loja.nav.ligado(dentro, fora), "cômodo em (%.1f, %.1f): fechado prende, com porta passa" % [r.position.x, r.position.y])
			_soltar()


## O desenho das quinas: numa ponta em L uma parede cobre o canto e a outra para nela; no T, a que chega para na face.
func _quinas() -> void:
	await abrir()
	m._construir(m._perimetro(v(-3.5, 1), v(-0.5, 4)), true)
	var caixas := []
	for o in paredes():
		if o.position.z > 0.0:
			var em_x := absf(sin(o.rotation.y)) < 0.5
			var c: Vector3 = o.global_position + o.global_basis.x * o.visual.position.x
			var meio: float = o.tamanho.x * o.visual.scale.x / 2.0
			caixas.append(Rect2(c.x - meio, c.z - 0.075, meio * 2.0, 0.15) if em_x else Rect2(c.x - 0.075, c.z - meio, 0.15, meio * 2.0))
	var dobra := 0.0
	for i in caixas.size():
		for k in range(i + 1, caixas.size()):
			dobra += caixas[i].intersection(caixas[k]).get_area()
	checar(dobra < 0.001, "nenhuma parede desenhada por dentro da outra (%.4f m²)" % dobra)
	var soma := 0.0
	for c in caixas:
		soma += c.get_area()
	checar(absf(soma - (3.15 * 3.15 - 2.85 * 2.85)) < 0.01, "as quatro quinas cobertas: o anel inteiro (%.3f m²)" % soma)


func _invalidos() -> void:
	await abrir(false, false)
	var mesa: ObjetoLoja = loja.pecas.filter(func(o): return o.id_peca == "mesa")[0]
	var n := paredes().size()
	var din := Jogo.dinheiro
	m.escolher("comodo")
	arrastar(v(mesa.position.x, mesa.position.z - 1.0), v(mesa.position.x - 3.0, mesa.position.z + 1.0))
	checar(m.plano.motivo == "motivo_ocupado" and m.plano.culpado != null, "por cima de uma mesa: não dá, e sabe quem atrapalha")
	checar(m.estado == "erro" and loja.construcao.nome_peca(m.plano.culpado.id_peca) in m._info.text, "a faixa diz o quê: %s" % m._info.text)
	checar(m._bt_confirmar.disabled, "Confirmar apagado")
	m.confirmar()
	checar(paredes().size() == n and Jogo.dinheiro == din, "não constrói pela metade nem cobra")
	m.cancelar()
	checar(not m.plano.existe() and m.estado == "cancelado", "cancelou")
	Jogo.dinheiro = 100.0
	arrastar(v(-3.5, 1), v(-0.5, 4))
	checar(m.plano.motivo == "obra_sem_dinheiro", "sem dinheiro: avisa antes")
	m.confirmar()
	checar(paredes().size() == n, "e não constrói")


func _gestos_de_parede() -> void:
	await abrir()
	var n := paredes().size()
	var din := Jogo.dinheiro
	m.escolher("comodo")
	arrastar(v(-3.4, 1.1), v(-0.6, 3.9))
	checar(m.plano.pronto and m.plano.motivo == "" and paredes().size() == n, "soltou: fica o plano, nada construído ainda")
	checar(m.plano.medidas().is_equal_approx(Vector2(3, 3)) and is_equal_approx(m.plano.custo, 720.0), "3 x 3 m, R$ 720")
	checar(m._acoes_sel.visible and not m._bt_confirmar.disabled and m.estado == "cabe", "Confirmar e Cancelar na tela")
	arrastar(m.plano.ate, m.plano.ate + Vector3(1.0, 0, 1.0))
	checar(m.plano.medidas().is_equal_approx(Vector2(4, 4)), "puxou a bolinha: 4 x 4 m")
	checar(m.plano.de.is_equal_approx(v(-3.5, 1)), "o canto oposto ficou parado")
	# dois dedos no meio não apagam nem mudam o plano
	m._toques = {0: Vector2(300, 300)}
	m._comecar(Vector2(300, 300))
	m._mover(Vector2(330, 300), Vector2(30, 0))
	m._toques[1] = Vector2(500, 300)
	m._comecar_pinca()
	m._toques[1] = Vector2(520, 300)
	m._pincar()
	m._toques = {}
	checar(m.plano.pronto and m.plano.medidas().is_equal_approx(Vector2(4, 4)), "pinça no meio: o plano continua")
	m.confirmar()
	checar(fechado(Rect2(-3.5, 1, 4, 4)) and is_equal_approx(din - Jogo.dinheiro, 960.0), "confirmou: construiu e cobrou R$ 960")
	checar(not m.plano.existe() and m.estado == "feito", "e avisou que ficou pronto")
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	arrastar(v(1.5, 1), v(3.5, 3))
	m._unhandled_input(e)
	checar(loja.modo_obra != null and not m.plano.existe(), "Esc cancela o plano primeiro")


# --- Portas -----------------------------------------------------------------------------------

func com_comodo() -> void:
	await abrir()
	m._construir(m._perimetro(v(-3.5, 1), v(0.5, 4)), true)


func _portas_por() -> void:
	await com_comodo()
	var din := Jogo.dinheiro
	var antes := retrato()
	var pecas_antes: int = (loja.layout["pecas"] as Array).size()
	m.escolher("porta")
	checar(m._painel.visible and m._painel.find_child("Peca_porta_madeira", true, false) != null, "a prateleira de portas abre")
	m.escolher_porta("porta_madeira")
	checar(m._sel != null and m._sel_ok and m._sel.has_meta("provisoria"), "a porta aparece numa parede livre")
	checar(Jogo.dinheiro == din and retrato() == antes and (loja.layout["pecas"] as Array).size() == pecas_antes, "só prévia: nada pago, parede intacta, fora do save")
	arrastar(m._sel.global_position, v(-1.6, 4.3))
	checar(m._sel_ok and is_equal_approx(m._sel.position.z, 4.0) and is_equal_approx(m._sel.position.x, -1.5), "arrastou: gruda na parede de baixo")
	checar(m.plano.muda_parede(), "mostra o pedaço de parede que sai")
	arrastar(m._sel.global_position, v(-1.6, 9.5))
	checar(not m._sel_ok and m.estado == "erro", "longe de qualquer parede não dá: %s" % m._info.text)
	arrastar(m._sel.global_position, v(-1.6, 4.2))
	m.confirmar()
	checar(portas().filter(func(o): return o.position.z > 0.0).size() == 1 and is_equal_approx(din - Jogo.dinheiro, 150.0), "confirmou: instalada e paga")
	checar(fechado(Rect2(-3.5, 1, 4, 3)), "a parede em volta ficou inteira")
	checar(is_equal_approx(portas()[-1].position.x, -1.5) and paredes().any(func(o): return is_equal_approx(o.tamanho.x, 0.5)), "meio metro pro lado: sobras de 50 cm (%s)" % str(retrato()))
	din = Jogo.dinheiro
	antes = retrato()
	m.escolher("porta")
	m.escolher_porta("porta_dupla")
	m.cancelar()
	checar(retrato() == antes and Jogo.dinheiro == din and m._sel == null, "cancelar a compra: tudo como antes")


func _portas_mover() -> void:
	await com_comodo()
	var inteiro := retrato()
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	var p: ObjetoLoja = portas()[-1]
	var com_porta := retrato()
	m.escolher("mover")
	await tocar(p.global_position + Vector3(0, 0.9, 0))
	checar(m._sel == p, "tocou na porta: escolhida")
	arrastar(p.global_position + Vector3(0, 0.2, 0), v(0.6, 2.4))
	checar(m._sel_ok and is_equal_approx(p.position.x, 0.5) and absf(sin(p.rotation.y)) > 0.9, "arrastou pra outra parede: virou junto")
	checar(m.plano._troca.size() >= 1, "o lugar antigo aparece fechado na prévia")
	m.cancelar()
	checar(retrato() == com_porta, "cancelar: a porta volta e a parede não muda")
	await tocar(p.global_position + Vector3(0, 0.9, 0))
	arrastar(p.global_position + Vector3(0, 0.2, 0), v(0.6, 2.4))
	await tocar(v(-1.5, 2.5))
	checar(retrato() == com_porta, "tocar fora sem confirmar não abre vão nenhum")
	await tocar(p.global_position + Vector3(0, 0.9, 0))
	arrastar(p.global_position + Vector3(0, 0.2, 0), v(0.6, 2.4))
	m.confirmar()
	checar(is_equal_approx(p.position.x, 0.5) and fechado(Rect2(-3.5, 1, 4, 3)), "confirmou: mudou de parede e o cômodo segue fechado")
	checar(cheia(v(-3.5, 4), v(0.5, 4)), "o lugar antigo voltou a ser parede")
	# girar
	await tocar(p.global_position + Vector3(0, 0.9, 0))
	var g := p.rotation.y
	m._girar_selecao()
	m.confirmar()
	checar(absf(absf(angle_difference(p.rotation.y, g)) - PI) < 0.01 and fechado(Rect2(-3.5, 1, 4, 3)), "girar vira a porta de lado, no mesmo lugar")
	# tocar numa parede leva a porta até lá
	await tocar(p.global_position + Vector3(0, 0.9, 0))
	await tocar(v(-3.5, 2.5) + Vector3(0, 0.4, 0))
	checar(m._sel == p and is_equal_approx(p.position.x, -3.5), "com a porta escolhida, tocar numa parede leva ela pra lá")
	m.confirmar()
	m._apagar_parede(p)
	checar(retrato() == inteiro, "tirou a porta depois de tudo isso: as mesmas paredes do começo")


func _portas_trocar() -> void:
	await com_comodo()
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	m.escolher("mover")
	await tocar(portas()[-1].global_position + Vector3(0, 0.9, 0))
	checar(m._bt_trocar.visible and m._bt_girar.visible and m._bt_vender.visible, "porta escolhida: Modelo, Girar e Vender")
	var din := Jogo.dinheiro
	checar(m.trocar_porta("porta_vidro"), "trocou por uma de vidro")
	checar(portas()[-1].id_peca == "porta_vidro" and is_equal_approx(din - Jogo.dinheiro, 280.0 - 75.0), "paga a nova menos metade da antiga")
	checar(fechado(Rect2(-3.5, 1, 4, 3)) and m._sel == portas()[-1], "sem mexer na parede, e segue escolhida")
	checar(m.trocar_porta("porta_dupla") and fechado(Rect2(-3.5, 1, 4, 3)) and is_equal_approx(portas()[-1].tamanho.x, 2.0), "por uma de 2 m: a parede cede mais 1 m")
	checar(m.trocar_porta("porta_madeira") and fechado(Rect2(-3.5, 1, 4, 3)), "de volta pra de 1 m: a parede completa")
	m._soltar_selecao(false)
	m._construir(m._perimetro(v(2.5, 1), v(3.5, 3)), true)
	m.comecar_porta("porta_madeira", v(3, 3))
	m.confirmar()
	m._selecionar(portas()[-1], false)
	var antes := retrato()
	din = Jogo.dinheiro
	checar(not m.trocar_porta("porta_gala") and m.estado == "erro" and retrato() == antes and Jogo.dinheiro == din, "não cabe: diz por quê e nada muda (%s)" % m._info.text)


func _portas_tirar() -> void:
	await com_comodo()
	var inteiro := retrato()
	for id in ["porta_madeira", "porta_dupla"]:
		m.comecar_porta(id, v(-1.5, 4))
		m.confirmar()
		m._selecionar(portas()[-1], false)
		var din := Jogo.dinheiro
		m._vender_selecao()
		checar(retrato() == inteiro and Jogo.dinheiro > din, "%s vendida: a parede fecha igual era e volta metade" % id)
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	m.escolher("apagar")
	await tocar(portas()[-1].global_position + Vector3(0, 0.9, 0))
	checar(retrato() == inteiro, "Demolir na porta: também fecha")
	var alvo: ObjetoLoja = paredes().filter(func(o): return is_equal_approx(o.position.z, 4.0))[0]
	var onde := alvo.position
	await tocar(alvo.global_position + Vector3(0, 0.4, 0))
	checar(retrato().size() == inteiro.size() - 1 and not cheia(onde - Vector3(0.5, 0, 0), onde + Vector3(0.5, 0, 0)), "Demolir na parede: sai só aquele metro")


func _portas_todas() -> void:
	var modelos := ModoObra.modelos_de_porta()
	checar(modelos.size() >= 10, "%d modelos de porta" % modelos.size())
	var desenhos := {}
	for id in modelos:
		await com_comodo()
		m.comecar_porta(id, v(-1.5, 4))
		var ok := m._sel_ok
		m.confirmar()
		var p: ObjetoLoja = portas()[-1]
		var tri := 0
		for mi: MeshInstance3D in p.visual.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				tri += (arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX] != null else arr[Mesh.ARRAY_VERTEX].size()) / 3
		desenhos[tri] = true
		loja.nav = loja.montar_nav()
		var passa := loja.nav.ligado(v(-1.5, 2.5), v(-1.5, 5.5))
		checar(ok and p.id_peca == id and fechado(Rect2(-3.5, 1, 4, 3)) and passa and Jogo.movel_liberado(id), "%s: instala, a parede fecha em volta e dá pra passar" % id)
		_soltar()
	checar(desenhos.size() == modelos.size(), "nenhuma é outra pintada: cada uma tem o seu desenho")
	await abrir()
	Jogo.nivel = 1
	checar(modelos.any(func(id): return not Jogo.movel_liberado(id)) and modelos.any(func(id): return Jogo.movel_liberado(id)), "umas já vêm liberadas, outras são prêmio de nível")


func _porta_abre() -> void:
	for id in ["porta_madeira", "porta_correr"]:
		await com_comodo()
		m.comecar_porta(id, v(-1.5, 4))
		m.confirmar()
		var p := portas()[-1] as PortaParede
		m.fechar()
		m = null
		loja.jogador.global_position = v(3, 6)
		for i in 40:
			await get_tree().process_frame
		checar(p._abertura < 0.02, "%s: fechada quando não tem ninguém" % id)
		loja.jogador.global_position = p.to_global(Vector3(float(p._cfg.get("centro", 0.0)), 0, 0.9))
		for i in 60:
			await get_tree().process_frame
		checar(p._abertura > 0.9, "%s: abre pra quem chega" % id)
		_soltar()


## O outro jeito de construir: andando pela loja, com a peça na mão (a que veio na caixa do computador, ou uma da loja).
func _porta_na_mao() -> void:
	await com_comodo()
	m.fechar()
	m = null
	await get_tree().process_frame
	var inteiro := retrato()
	var j := loja.jogador
	var c := loja.construcao
	j.global_position = v(-1.5, 5.3)
	checar(c.pegar_novo("porta_vidro", j), "porta nova na mão")
	c.transform_alvo = c.pose_abertura(v(-1.5, 4.2), 0.0, 0.0)
	checar(c.colocar(j) and portas()[-1].id_peca == "porta_vidro" and fechado(Rect2(-3.5, 1, 4, 3)), "colocou: a parede abre pra ela, sem vão (%s)" % c.motivo)
	var p: ObjetoLoja = portas()[-1]
	checar(c.levantar(p, j), "levantou a porta da loja")
	c.transform_alvo = c.pose_abertura(v(-1.5, 9.5), 0.0, 0.0)
	checar(not c.colocar(j) and c.carregando(), "longe da parede não coloca (%s)" % Dados.t(c.motivo))
	c.transform_alvo = c.pose_abertura(v(0.0, 4.1), 0.0, 0.0)
	checar(c.colocar(j) and is_equal_approx(p.position.x, 0.0) and fechado(Rect2(-3.5, 1, 4, 3)), "mudou de lugar: o antigo fechou")
	checar(c.levantar(p, j) and c.vender(j, 140.0) and retrato() == inteiro, "vendeu: a parede volta inteira")


func _parede_escolhida() -> void:
	await com_comodo()
	var antes := retrato()
	var w: ObjetoLoja = paredes().filter(func(o): return is_equal_approx(o.position.z, 4.0) and is_equal_approx(o.position.x, -2.0))[0]
	m.escolher("mover")
	await tocar(w.global_position + Vector3(0, 0.4, 0))
	checar(m._sel == w, "dá pra escolher um pedaço de parede")
	arrastar(w.global_position, v(-2.0, 6.0))
	checar(m._sel_ok and Dados.t("obra_deixa_vao") == m._info.text, "avisa que vai deixar um vão")
	await tocar(v(2.5, 6.5))
	checar(retrato() == antes, "sem confirmar, volta: nada de vão sem querer")


func _tinta_e_porta() -> void:
	await com_comodo()
	var cores: Array = Dados.construcao["reforma"]["pinturas"].keys()
	for o in paredes():
		if is_equal_approx(o.position.z, 4.0):
			loja.pintar_lado(o, "frente", str(cores[1]))
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	var p: ObjetoLoja = portas()[-1]
	checar(Paredes.tintas(p).get("mais") == cores[1], "a porta pega a cor da parede")
	m._apagar_parede(p)
	checar(paredes().filter(func(o): return is_equal_approx(o.position.z, 4.0)).all(func(o): return Paredes.tintas(o).get("mais") == cores[1]), "e a parede que volta também")


# --- Desfazer, loja aberta e save --------------------------------------------------------------

func _desfazer() -> void:
	await abrir()
	var fotos := [retrato()]
	var dinheiro := [Jogo.dinheiro]
	var passos := [
		func(): m._construir(m._perimetro(v(-3.5, 1), v(0.5, 4)), true),
		func():
			m.comecar_porta("porta_madeira", v(-1.5, 4))
			m.confirmar(),
		func():
			m._selecionar(portas()[-1], false)
			m._arrastar_peca(v(0.5, 2.5))
			m.confirmar(),
		func():
			m._selecionar(portas()[-1], false)
			m.trocar_porta("porta_dupla")
			m._soltar_selecao(false),
		func(): m._apagar_parede(paredes().filter(func(o): return is_equal_approx(o.position.x, -3.5))[0]),
		func():
			m._selecionar(portas()[-1], false)
			m._vender_selecao()]
	for f in passos:
		f.call()
		fotos.append(retrato())
		dinheiro.append(Jogo.dinheiro)
	var contou := int(Jogo.contadores.get("paredes_feitas", 0))
	var ok := true
	for i in range(passos.size() - 1, -1, -1):
		m.desfazer()
		ok = ok and retrato() == fotos[i] and is_equal_approx(Jogo.dinheiro, dinheiro[i])
		if not ok:
			print("   parou no passo ", i, " ", Jogo.dinheiro, " era ", dinheiro[i])
			break
	checar(ok, "seis mudanças desfeitas uma a uma: paredes e dinheiro voltam certinho")
	checar(contou == 14 and int(Jogo.contadores.get("paredes_feitas", 0)) == 0, "a contagem da missão também volta")
	m.desfazer()
	checar(m.estado == "erro" and retrato() == fotos[0], "sem nada pra desfazer: só avisa")
	for i in range(1, fotos.size()):
		m.refazer()
		ok = ok and retrato() == fotos[i] and is_equal_approx(Jogo.dinheiro, dinheiro[i])
		if not ok:
			print("   parou ao refazer o passo ", i, " ", Jogo.dinheiro, " era ", dinheiro[i])
			break
	checar(ok and int(Jogo.contadores.get("paredes_feitas", 0)) == contou, "refeitas uma a uma: paredes, dinheiro e contagem iguais")
	m.refazer()
	checar(m.estado == "erro" and retrato() == fotos[-1], "sem nada pra refazer: só avisa")
	for i in passos.size():
		m.desfazer()
	checar(retrato() == fotos[0] and is_equal_approx(Jogo.dinheiro, dinheiro[0]), "e desfaz tudo outra vez")
	# sem dinheiro, com prévia na tela, e mudança nova
	Jogo.dinheiro = 10.0
	m.refazer()
	checar(m.estado == "erro" and retrato() == fotos[0] and Jogo.dinheiro == 10.0 and m.historico.tem_desfeito(), "refazer sem dinheiro: avisa, não muda nada e dá pra tentar depois")
	Jogo.dinheiro = dinheiro[0]
	m.escolher("parede")
	arrastar(v(1.5, 1), v(3.5, 1))
	m.refazer()
	checar(m.plano.existe() and not m.pode_refazer() and retrato() == fotos[0], "com um plano na tela, refazer espera")
	m.cancelar()
	checar(m.pode_refazer(), "cancelar a prévia não perde o refazer")
	arrastar(v(1.5, 1), v(3.5, 1))
	m.confirmar()
	checar(not m.pode_refazer(), "mudança nova: o que tinha pra refazer some")
	var e := InputEventKey.new()
	e.keycode = KEY_Z
	e.ctrl_pressed = true
	e.pressed = true
	var com_nova := retrato()
	m._unhandled_input(e)
	var sem_nova := retrato()
	e.shift_pressed = true
	m._unhandled_input(e)
	var de_novo := retrato()
	m.desfazer()
	e.shift_pressed = false
	e.keycode = KEY_Y
	m._unhandled_input(e)
	checar(sem_nova == fotos[0] and de_novo == com_nova and retrato() == com_nova, "Ctrl+Z, Ctrl+Shift+Z e Ctrl+Y")
	# móvel comprado, movido e vendido
	var n := loja.pecas.size()
	var din := Jogo.dinheiro
	m.comprar("planta_vaso")
	m.confirmar()
	m.desfazer()
	checar(loja.pecas.size() == n and is_equal_approx(Jogo.dinheiro, din), "compra desfeita devolve tudo")
	m.refazer()
	checar(loja.pecas.size() == n + 1 and Jogo.dinheiro < din, "refeita: o móvel volta e é pago de novo")
	checar(m._ui.find_child("Refazer", true, false) == m._bt_refazer, "o botão fica na tela, embaixo do Desfazer")


## Refazer das outras ferramentas, pelos mesmos caminhos do dedo: tinta, piso e móvel vendido.
func _refazer_resto() -> void:
	await com_comodo()
	var cores: Array = Dados.construcao["reforma"]["pinturas"].keys()
	var pisos: Array = Dados.construcao["reforma"]["pisos"].keys()
	var foto := func(): return [str(HistoricoObra.foto(loja)["copias"]), str(HistoricoObra.foto(loja)["pisos"]), Jogo.dinheiro]
	var ida_e_volta := func(nome: String, faz: Callable):
		var antes: Array = foto.call()
		faz.call()
		var depois: Array = foto.call()
		m.desfazer()
		var voltou: bool = foto.call() == antes
		m.refazer()
		var refeito: bool = foto.call() == depois
		m.desfazer()
		m.refazer()
		checar(antes != depois and voltou and refeito and foto.call() == depois, "%s: desfaz, refaz, desfaz e refaz" % nome)
	m.escolher("tinta")
	m.tinta = str(cores[2])
	m.lado_todo = false
	var parede: ObjetoLoja = paredes().filter(func(o): return is_equal_approx(o.position.z, 4.0))[0]
	await get_tree().physics_frame
	await get_tree().physics_frame
	var lugar := parede.position
	var na_parede := tela(parede.global_position + Vector3(0, 0.5, 0.08))
	ida_e_volta.call("tinta numa parede", func(): m._pintar_no(na_parede))
	var agora: Array = paredes().filter(func(o): return o.position.is_equal_approx(lugar))
	checar(agora.size() == 1 and str(cores[2]) in Paredes.tintas(agora[0]).values(), "a parede da loja está com a cor refeita, uma só")
	m.tinta = str(cores[3])
	m.lado_todo = true
	await get_tree().physics_frame
	ida_e_volta.call("tinta na fileira toda", func(): m._pintar_no(na_parede))
	m.escolher("piso")
	m.piso = str(pisos[1])
	ida_e_volta.call("piso", func(): m._assentar_piso(m._ret_piso(v(-3, 1.5), v(-1, 3))))
	m.escolher("mover")
	m.comprar("planta_vaso")
	m.confirmar()
	var vaso: ObjetoLoja = loja.pecas.filter(func(o): return o.id_peca == "planta_vaso")[-1]
	var onde := vaso.position
	var n := loja.pecas.size()
	ida_e_volta.call("móvel vendido", func():
		m._selecionar(vaso, false)
		m._vender_selecao())
	checar(loja.pecas.size() == n - 1, "refeito: o móvel está vendido de novo")
	m.desfazer()
	checar(loja.pecas.size() == n and loja.pecas.any(func(o): return o.id_peca == "planta_vaso" and o.position.is_equal_approx(onde)), "desfeito: volta pro mesmo lugar")


## Save de uma versão antiga com o cômodo todo fechado: avisa na loja e mostra qual é na Obra.
func _sem_porta() -> void:
	var avisos: Array = []
	var ouvir := func(texto, _tipo): avisos.append(texto)
	Eventos.aviso.connect(ouvir)
	await abrir()
	checar(Comodos.fechados(loja).is_empty(), "loja de fábrica: nenhum cômodo fechado")
	m.fechar()
	checar(not Dados.t("aviso_comodo_fechado") in avisos, "e nenhum aviso")
	var baixas := func(): return loja.pecas.filter(func(o): return ModoObra._eh_parede(o) and o.visual != null and o.visual.scale.y < 0.7).size()
	loja.abrir_obra()
	m = loja.modo_obra
	await get_tree().process_frame
	var na_obra: int = baixas.call()
	m.fechar()
	if m.is_processing():  # o quadro que ainda passa por ela antes de sair da árvore
		m._process(1.0)
	checar(na_obra > 5 and baixas.call() == 0, "saiu da Obra: as %d paredes voltam à altura toda" % na_obra)
	loja.abrir_obra()
	m = loja.modo_obra
	m._construir(m._perimetro(v(-3.5, 1), v(0.5, 4)), true)
	var f := Comodos.fechados(loja)
	checar(f.size() == 1 and f[0]["andar"] == 0 and (f[0]["centro"] as Vector3).distance_to(v(-1.5, 2.5)) < 0.6, "cômodo sem porta: achou, no lugar certo")
	Jogo.salvar()
	_soltar()
	avisos.clear()
	Jogo.carregar()
	loja = Loja.new()
	add_child(loja)
	await get_tree().create_timer(2.8).timeout
	checar(avisos.count(Dados.t("aviso_comodo_fechado")) == 1, "abriu o save: a loja avisa, uma vez")
	loja.abrir_obra()
	m = loja.modo_obra
	checar(m._info.text == Dados.t("obra_comodo_fechado") and tela(v(-1.5, 2.5)).distance_to(m.area_livre().get_center()) < 60.0, "a Obra abre em cima dele e diz o que falta")
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	checar(Comodos.fechados(loja).is_empty(), "com a porta, não é mais fechado")
	avisos.clear()
	m.fechar()
	checar(avisos.is_empty(), "e sai da Obra sem aviso")
	loja.abrir_obra()
	m = loja.modo_obra
	m._construir(m._perimetro(v(1.5, 1), v(2.5, 2)), true)
	checar(Comodos.fechados(loja).is_empty(), "vão de 1 m entre paredes (coluna) não conta")
	Eventos.aviso.disconnect(ouvir)


## Os dois dedos com os eventos de verdade: o chão embaixo de cada dedo tem que ficar embaixo dele.
func _pinca() -> void:
	await abrir()
	for caso in [["abrir os dedos", Vector2(560, 360), Vector2(720, 360), Vector2(440, 330), Vector2(840, 390)],
			["fechar os dedos", Vector2(480, 320), Vector2(800, 400), Vector2(550, 338), Vector2(730, 383)],
			["torcer no sentido do relógio", Vector2(500, 360), Vector2(780, 360), Vector2(560, 260), Vector2(720, 470)],
			["torcer ao contrário", Vector2(500, 360), Vector2(780, 360), Vector2(560, 470), Vector2(720, 260)],
			["arrastar com os dois", Vector2(500, 360), Vector2(780, 360), Vector2(620, 430), Vector2(900, 430)]]:
		for vista in [m.INCLINADA, m.DE_CIMA]:
			m.inclinacao = deg_to_rad(vista)
			m.giro = 0.5
			m.distancia = 16.0
			m.alvo = v(0, 2)
			m._atualizar_camera()
			for i in 2:
				toque(i, caso[1 + i], true)
			var d0: float = m.distancia
			var g0: float = m.giro
			var chao := [Vector3.ZERO, Vector3.ZERO]
			for k in 21:  # vinte quadros, um dedo por evento
				for i in 2:
					puxa(i, (caso[1 + i] as Vector2).lerp(caso[3 + i], k / 20.0))
				m._pincar()
				if k == 6:  # a torcida já passou da folga
					chao = [m._chao(m._toques[0]), m._chao(m._toques[1])]
			var a: Vector3 = m._chao(caso[3])
			var b: Vector3 = m._chao(caso[4])
			var fugiu: float = ((a + b - chao[0] - chao[1]) / 2.0).length() if (caso[0] as String).ends_with("os dedos") else maxf((a - chao[0]).length(), (b - chao[1]).length())
			checar(fugiu < 0.02, "%s (vista de %d graus): o chão não foge dos dedos (%.3f m)" % [caso[0], vista, fugiu])
			match caso[0]:
				"abrir os dedos": checar(m.distancia < d0 * 0.55 and is_equal_approx(m.giro, g0), "abrir aproxima, sem girar")
				"fechar os dedos": checar(m.distancia > d0 * 1.6 and is_equal_approx(m.giro, g0), "fechar afasta, sem girar")
				"arrastar com os dois": checar(absf(m.distancia - d0) < 1.5 and is_equal_approx(m.giro, g0), "arrastar só arrasta")
				_: checar(absf(m.giro - g0) > 0.4, "torcer gira a vista")
			for i in 2:
				toque(i, caso[3 + i], false)
	# um dedo: o chão também fica embaixo dele, e o primeiro dedo que sobra da pinça não dá pulo
	m.escolher("mover")
	toque(0, Vector2(300, 500), true)
	puxa(0, Vector2(330, 500))
	var ponto := m._chao(Vector2(330, 500))
	for k in 10:
		puxa(0, Vector2(330 + 20 * k, 500 - 12 * k))
	checar((m._chao(Vector2(510, 392)) - ponto).length() < 0.02, "arrastar com um dedo: o chão vem junto")
	toque(1, Vector2(800, 400), true)
	var antes := m.cam.global_transform
	m._pincar()
	toque(1, Vector2(800, 400), false)
	m._process(0.016)
	checar(m.cam.global_transform.is_equal_approx(antes), "encostar e tirar o segundo dedo não mexe na vista")
	toque(0, Vector2(510, 392), false)


func toque(i: int, p: Vector2, desceu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = desceu
	m._unhandled_input(e)


func puxa(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	e.relative = p - (m._toques[i] as Vector2)
	m._unhandled_input(e)


func _loja_aberta() -> void:
	await abrir()
	Jogo.fase = "aberta"
	loja.reconstruir_navegacao()
	var r := loja.retangulo_lote()
	var n := paredes().size()
	m.escolher("parede")
	arrastar(v(r.position.x, 2), v(r.end.x, 2))
	checar(m.plano.motivo == "motivo_caminho", "com a loja aberta, a parede que fecha a passagem é recusada inteira (%s)" % m._info.text)
	m.confirmar()
	checar(paredes().size() == n, "e não sobra pedaço dela")
	arrastar(v(r.position.x, 2), v(r.position.x + 2, 2))
	checar(m.plano.motivo == "", "uma que deixa passar, pode (%s)" % m._info.text)
	m.confirmar()
	var com := retrato()
	m.desfazer()
	var sem := retrato()
	var din := Jogo.dinheiro
	var c := Cliente.new()  # parou bem onde a parede estava
	c.set_process(false)
	c.set_physics_process(false)
	loja.add_child(c)
	c.global_position = v(r.end.x - 1, 2)  # o segundo arraste puxou a ponta esquerda: a parede ficou na direita
	loja.clientes.append(c)
	m.refazer()
	checar(m.estado == "erro" and retrato() == sem and Jogo.dinheiro == din and m.pode_refazer(), "cliente no lugar: não refaz, não cobra e avisa (%s)" % m._info.text)
	c.global_position = v(0, 5)
	m.refazer()
	checar(com != sem and retrato() == com, "saiu da frente: refaz")
	loja.clientes.erase(c)
	c.free()
	Jogo.fase = "fechada"


func _salvar() -> void:
	await com_comodo()
	m.comecar_porta("porta_correr", v(-1.5, 4))
	m.confirmar()
	var antes := retrato()
	Jogo.aulas_obra = {"parede": true}
	Jogo.salvar()
	_soltar()
	Jogo.layout = {}
	Jogo.aulas_obra = {}
	checar(Jogo.carregar(), "carregou o save")
	await montar()
	checar(retrato() == antes, "as mesmas paredes e portas, no mesmo lugar")
	checar(fechado(Rect2(-3.5, 1, 4, 3)) and TutorialObra.feita("parede"), "cômodo fechado e aula feita continuam")


func _save_antigo() -> void:
	await abrir()
	var ps: Array = loja.layout["pecas"]
	ps.append({"id": "parede_porta", "pos": [1.5, 0, 3], "giro": 0.0})
	ps.append({"id": "porta_vaivem", "pos": [1.5, 0.3, 3], "giro": 0.0})
	Jogo.salvar()
	_soltar()
	Jogo.carregar()
	await montar()
	checar(not (loja.layout["pecas"] as Array).any(func(d): return d["id"] == "porta_vaivem"), "a folha solta do save antigo some")
	var p: ObjetoLoja = portas().filter(func(o): return is_equal_approx(o.position.z, 3.0))[0]
	checar(p is PortaParede and (p as PortaParede)._folhas.size() == 2, "e a porta dela vem inteira, com as folhas")


func _loja_cresce() -> void:
	await abrir()
	var r := loja.retangulo_lote()
	m._construir(m._linha(v(r.position.x, 3), v(r.position.x + 3, 3)), false)
	m.fechar()
	m = null
	Jogo.dinheiro = 999999.0
	Jogo.nivel = 20
	checar(loja.ampliar(), "ampliou a loja")
	var r2 := loja.retangulo_lote()
	checar(r2.position.x < r.position.x and cheia(Vector3(r2.position.x, 0, 3), Vector3(r.position.x + 3, 0, 3)), "a parede encostada na de fora cresceu junto: sem vão")


func _andar_de_cima() -> void:
	await abrir()
	Jogo.obra["liberados"] = ["comodo", "andar2"]
	loja._montar_teto()
	m.trocar_andar()
	checar(m.andar == 1, "2º andar")
	if m.andar == 1:
		checar(m._construir(m._perimetro(v(-3.5, 1), v(-0.5, 4)), true) and fechado(Rect2(-3.5, 1, 3, 3)), "cômodo fechado no 2º andar")
		m.comecar_porta("porta_madeira", v(-1.5, 4))
		m.confirmar()
		checar(portas()[-1].position.y > 2.5 and fechado(Rect2(-3.5, 1, 3, 3)), "e porta também")


# --- Aulas ------------------------------------------------------------------------------------

func esperar_passo() -> void:
	for i in 90:
		await get_tree().process_frame
		if m.tutorial._festa <= 0.0 and m.tutorial._descanso <= 0.0:
			break
	for i in 4:
		await get_tree().process_frame


## Faz o que a mão está mostrando: é a prova de que a demonstração ensina um gesto que funciona.
func imitar() -> void:
	var d: Dictionary = m.tutorial._demo()
	if d.is_empty():
		return
	var pts: Array = d["pontos"]
	if pts[0] is Control:
		if pts[0] == m._bt_giro:
			m._girar_vista(PI / 4.0)
		else:
			(pts[0] as Button).pressed.emit()
	elif pts[0] is Vector2:
		m._comecar(pts[0])
		m._mover(pts[1], pts[1] - pts[0])
		m._terminar(pts[1])
	elif pts.size() == 2:
		var alvo: Vector3 = pts[0]
		if m._sel != null:  # o arraste de uma peça começa no chão embaixo dela
			await get_tree().physics_frame
			await get_tree().physics_frame
		arrastar(alvo, pts[1])
	else:
		await tocar(pts[0])


func _aulas_todas() -> void:
	await abrir(true, false)
	await esperar_passo()
	checar(m.tutorial.aula == "vista" and m.tutorial._cartao.visible, "abriu a obra pela primeira vez: a primeira aula entra sozinha")
	var din := Jogo.dinheiro
	for a in TutorialObra.AULAS:
		var id: String = a["id"]
		if m.tutorial.aula != id:
			m.tutorial._encerrar()
			m.tutorial.rever(id)
			await esperar_passo()
		var voltas := 0
		while not TutorialObra.feita(id) and voltas < 14:
			voltas += 1
			var antes: String = m.tutorial.aula + m.tutorial.id_passo()
			await imitar()
			if voltas > 8:
				print("   ", id, " ", m.tutorial.id_passo(), " ", m.tutorial._demo(), " sel ", m._sel.global_position if m._sel != null else null, " ", m.estado, " ", m._info.text)
			await esperar_passo()
			if m.tutorial.aula + m.tutorial.id_passo() == antes and voltas > 10:
				break
		checar(TutorialObra.feita(id), "aula %s: feita imitando a mão, em %d gestos%s" % [id, voltas, "" if TutorialObra.feita(id) else " (parou em %s: %s)" % [m.tutorial.id_passo(), m._info.text]])
	checar(TutorialObra.AULAS.size() == 12, "doze aulas")
	checar(Jogo.dinheiro >= din - 1.0, "o material das aulas é grátis (gastou %.0f)" % (din - Jogo.dinheiro))
	m.tutorial._festa = 0.0
	m.tutorial._encerrar()
	m._soltar_selecao(false)
	m.escolher("mover")
	await esperar_passo()
	checar(m.tutorial.aula == "", "aula feita não volta sozinha (%s)" % m.tutorial.aula)


func _aulas_erro() -> void:
	await abrir(true)
	Jogo.aulas_obra = {"vista": true, "ferramentas": true}
	m.tutorial._encerrar()
	m.escolher("parede")
	await esperar_passo()
	checar(m.tutorial.aula == "parede" and m.tutorial.passo == 0, "escolheu Parede: aula da parede")
	m._comecar(tela(v(-2, 3)))
	m._terminar(tela(v(-2, 3)))
	checar(m.tutorial.passo == 0 and m.tutorial._ajuda.visible, "tocou sem arrastar: dica, sem avançar")
	m.tutorial._ajuda.visible = false
	m.tutorial._parado = TutorialObra.TRAVADO + 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	checar(m.tutorial._ajuda.visible, "parado muito tempo: aparece a ajuda")
	arrastar(v(-3.5, 3), v(-0.5, 3))
	await esperar_passo()
	checar(m.tutorial.passo == 1, "arrastou de verdade: avançou")
	m.cancelar()
	await esperar_passo()
	checar(m.tutorial.aula == "parede" and m.tutorial.passo == 0, "cancelou no meio: volta um passo, sem perder a aula")
	var n := paredes().size()
	arrastar(v(-3.5, 3), v(-0.5, 3))
	await esperar_passo()
	m.confirmar()
	checar(TutorialObra.feita("parede") and paredes().size() == n + 3, "construiu: aula concluída")
	checar(m.valor_de(paredes()[-1]) == 0.0, "parede de aula não rende dinheiro demolida")
	await esperar_passo()
	m.tutorial.pular()
	checar(m.tutorial.aula == "", "pular fecha a aula")


func _aulas_contexto() -> void:
	await abrir(true)
	Jogo.aulas_obra = {"vista": true, "ferramentas": true}
	m.tutorial._encerrar()
	m.escolher("parede")
	await esperar_passo()
	arrastar(v(-3.5, 3), v(-0.5, 3))
	await esperar_passo()
	m.escolher("tinta")
	await esperar_passo()
	checar(m.tutorial.aula == "parede" and not m.tutorial._cartao.visible, "trocou de ferramenta: a aula espera, sem prender o jogador")
	m.escolher("parede")
	await esperar_passo()
	checar(m.tutorial._cartao.visible, "voltou: a aula continua")
	m.tutorial.pular()
	m.escolher("comodo")
	await esperar_passo()
	checar(m.tutorial.aula == "quadrado", "cada aula aparece na primeira vez da sua ferramenta")
	arrastar(v(-3.5, 1), v(0.5, 3))
	checar(m.tutorial.passo == 0 and m.tutorial._ajuda.visible, "retângulo na aula do quadrado: explica e espera")
	m.cancelar()
	m.tutorial.abrir_lista()
	checar(m._painel.find_children("Aula_*", "Button", true, false).size() == 12, "a lista tem as doze")
	(m._painel.find_child("MostrarAulas", true, false) as CheckBox).button_pressed = false
	m._painel.visible = false
	m.escolher("apagar")
	await esperar_passo()
	checar(m.tutorial.aula == "", "desligou: nenhuma aparece sozinha")
	m.tutorial.rever("porta")
	await get_tree().process_frame
	await get_tree().process_frame
	checar(m.tutorial.aula == "porta" and m.tutorial._cartao.visible and m.tutorial._texto.text == Dados.t("aula_pegue_porta"), "pedida na lista: começa mostrando a ferramenta certa")


func _aulas_save() -> void:
	await abrir(true)
	Jogo.aulas_obra = {"vista": true, "parede": "pulada"}
	Jogo.salvar()
	Jogo.aulas_obra = {}
	Jogo.carregar()
	checar(Jogo.aulas_obra.get("vista") == true and Jogo.aulas_obra.get("parede") == "pulada", "feita e pulada vão pro save")
	Jogo.novo_jogo("mina")
	checar(Jogo.aulas_obra.is_empty(), "jogo novo começa do zero")


## Nada de tecla no celular, e tudo com os dois jeitos de jogar cabendo na tela.
func _toque_e_pc() -> void:
	var teclas := ["WASD", "Enter", "Esc ", "clique", "Clique", "tecla", "mouse", " R "]
	for toque in [1, 0]:
		await abrir(true)
		Jogo.controles_toque = toque
		var textos := []
		for a in TutorialObra.AULAS:
			for p in a["passos"]:
				for fim in ["", "_x"]:
					textos.append(ModoObra._dica("aula_%s_%s%s" % [a["id"], p, fim]))
		for f in ModoObra.FERRAMENTAS:
			textos.append(ModoObra._dica("obra_dica_" + f))
		for c in ["obra_dica_mover_sel", "obra_dica_sel_porta", "obra_cabe", "obra_porta_cabe", "obra_confirme"]:
			textos.append(ModoObra._dica(c))
		var com := textos.filter(func(t): return teclas.any(func(k): return k in t))
		checar(com.is_empty() if toque == 1 else com.size() > 3, "toque sem tecla nenhuma" + (": " + str(com) if toque == 1 and not com.is_empty() else "") if toque == 1 else "teclado e mouse com as teclas certas")
		checar(textos.all(func(t): return not t.begins_with("aula_") and not t.begins_with("obra_dica") and t.length() < 100), "todos os textos existem e são curtos")
		_soltar()
	# cores pra daltônicos: troca só a palavra inteira ("pared" não é "red")
	var era := Dados.idioma
	Acesso.definir("cores", true, false)
	Dados.definir_idioma("es", false)
	checar(Dados.t("aula_parede_t") == "Construir una pared" and Dados.t("aula_mover_arrastar").contains("azul"), "espanhol daltônico: pared continua pared, verde vira azul")
	Dados.definir_idioma(era, false)
	Acesso.definir("cores", false, false)


# --- O dedo e a câmera ------------------------------------------------------------------------

## Tocar em cima do que se vê escolhe o que se vê, em qualquer vista. (A parede aparece baixa e a colisão tem 3 m.)
func _tocar_no_que_se_ve() -> void:
	await com_comodo()
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for vista in [m.INCLINADA, m.DE_CIMA, 35.0]:
		for g in [0.0, 0.8, 2.4]:
			m.inclinacao = deg_to_rad(vista)
			m.giro = g
			m.ver_tudo(false)
			var erros := []
			for o in paredes():
				if o.position.z < 0.0:
					continue
				var p := tela(o.global_position + Vector3(0, 3.0 * m.BAIXA, 0))
				var q := m._peca_no(p)
				if q != o and not (q is PortaParede and not o is PortaParede):  # a folha em pé tampa mesmo o que está atrás
					erros.append(o.id_peca)
			checar(erros.is_empty(), "vista de %d graus, giro %.1f: o toque no topo da parede pega a parede (%d erros)" % [vista, g, erros.size()])


## Parede e porta são finas: o dedo que cai uns pixels do lado pega a mais perto; longe, não pega nada.
func _dedo_do_lado() -> void:
	await com_comodo()
	Jogo.controles_toque = 1
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var porta: ObjetoLoja = portas()[-1]
	m.inclinacao = deg_to_rad(m.DE_CIMA)
	m.ver_tudo(false)
	var p := tela(porta.global_position)
	m.escolher("porta")
	checar(m._peca_tocada(p + Vector2(0, 22), m._serve) == porta, "22 px do lado: é a porta")
	var longe := m._peca_tocada(p + Vector2(0, 60), m._serve)
	checar(longe == null or not m._serve(longe), "60 px do lado: não é")
	m.escolher("apagar")
	var n := paredes().size()
	await tocar(v(-1.5, 2.5))
	checar(paredes().size() == n, "demolir no meio do cômodo não derruba parede nenhuma")


## Apertou em cima e arrastou: vem junto, sem escolher antes. No celular, o móvel espera um instante (senão era só pra andar
## com a vista); a porta, na ferramenta dela, vem na hora.
func _pegar_direto() -> void:
	await abrir(false, false)
	var mesa: ObjetoLoja = loja.pecas.filter(func(o): return o.id_peca == "mesa")[0]
	await get_tree().physics_frame
	await get_tree().physics_frame
	var de := mesa.global_position
	var topo := de + Vector3(0, mesa.tamanho.y, 0)
	arrastar(topo, topo + Vector3(-1.5, 0, 0))  # mouse
	checar(m._sel == mesa and mesa.global_position.distance_to(de) > 1.0, "mouse: apertou na mesa e arrastou, ela veio")
	m.cancelar()
	checar(mesa.global_position.is_equal_approx(de), "cancelou: voltou")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var vista := m.alvo
	toque(0, tela(topo), true)
	puxa(0, tela(topo) + Vector2(-90, 0))
	toque(0, tela(topo), false)
	checar(m._sel == null and not m.alvo.is_equal_approx(vista), "dedo arrastando rápido em cima da mesa: anda com a vista")
	var p := tela(topo)
	toque(0, p, true)
	for i in 4:
		m._segurar_peca(0.1)
	checar(m._sel == mesa and m._arrastando_peca, "dedo parado em cima da mesa: ela vem na mão")
	puxa(0, p + Vector2(-90, 0))
	toque(0, p + Vector2(-90, 0), false)
	checar(m._sel == mesa and mesa.global_position.distance_to(de) > 0.5 and not m._arrastando_peca, "e anda com o dedo")
	m.cancelar()
	_soltar()
	await com_comodo()
	m.comecar_porta("porta_madeira", v(-1.5, 4))
	m.confirmar()
	var porta: ObjetoLoja = portas()[-1]
	m.escolher("porta")
	m._painel.visible = false
	await get_tree().physics_frame
	await get_tree().physics_frame
	p = tela(porta.global_position + Vector3(0, 1.0, 0))
	var pra := p + tela(v(-0.5, 4)) - tela(porta.global_position)
	toque(0, p, true)
	for k in 8:
		puxa(0, p.lerp(pra, (k + 1) / 8.0))
	toque(0, pra, false)
	checar(m._sel == porta and m._sel_ok and is_equal_approx(porta.position.x, -0.5), "porta na ferramenta Portas: apertou, arrastou, andou 1 m (%.2f)" % porta.position.x)
	m.confirmar()
	checar(fechado(Rect2(-3.5, 1, 4, 3)), "confirmou: parede inteira")
	var parede: ObjetoLoja = paredes().filter(func(o): return o.id_peca == "parede" and o.position.z > 0.0)[0]
	m.escolher("mover")
	checar(not m._da_pra_pegar(parede), "parede não sai arrastando sem querer")


## A loja inteira aparece fora da interface, em qualquer vista, e girar com o botão não a tira de lá.
func _enquadra() -> void:
	await abrir()
	var r := loja.retangulo_lote()
	var cantos := [v(r.position.x, r.position.y), v(r.end.x, r.position.y), v(r.position.x, r.end.y), v(r.end.x, r.end.y)]
	var dentro := func(folga: float) -> bool: return cantos.all(func(c): return m.area_livre().grow(folga).has_point(tela(c)))
	checar(dentro.call(2.0), "abriu: a loja inteira na parte livre da tela")
	for vista in [m.INCLINADA, m.DE_CIMA]:
		m.inclinacao = deg_to_rad(vista)
		for i in 8:
			m.giro = i * PI / 4.0
			m.alvo = v(r.end.x, r.end.y)
			m.distancia = 8.0
			m.ver_tudo()
			if not dentro.call(4.0):
				checar(false, "ver tudo, vista %d, giro %d" % [vista, i * 45])
	checar(true, "ver tudo: 2 vistas x 8 lados")
	m.giro = 0.0
	m.ver_tudo()
	var meio := m._chao(m.area_livre().get_center())
	for i in 8:
		m.rodar_vista(PI / 4.0)
		if tela(meio).distance_to(m.area_livre().get_center()) > 2.0:
			checar(false, "girou e o meio fugiu")
	checar(absf(m.giro - TAU) < 0.01, "oito toques no botão: volta inteira, com a loja no meio")


## Em cada aula, o lugar do gesto está à vista (com a câmera longe, perto ou do outro lado) e fora da interface.
func _mao_na_tela() -> void:
	await abrir(true, false)
	for a in TutorialObra.AULAS:
		if a["id"] == "vista" or a["id"] == "ferramentas":
			continue
		m.tutorial._encerrar()
		m.escolher(a["f"])
		m._painel.visible = false
		m.giro = 2.0
		m.alvo = v(12, 12)
		m.distancia = 25.0
		m._atualizar_camera()
		m.tutorial.rever(a["id"])
		await get_tree().process_frame
		await get_tree().process_frame
		var l := m.tutorial._demo()
		if l.is_empty() or not l["pontos"][0] is Vector3:
			continue
		var ruins: Array = (l["pontos"] as Array).filter(func(p): return not m.area_livre().has_point(tela(p)))
		checar(ruins.is_empty(), "aula %s: a mão aparece na tela%s" % [a["id"], "" if ruins.is_empty() else " " + str(ruins.map(tela))])


## Fim de uma aula de construir: "Tirar" deixa a loja como estava; "Deixar" fica.
func _aula_limpa() -> void:
	for deixa in [false, true]:
		await abrir(true)
		Jogo.aulas_obra = {"vista": true, "ferramentas": true}
		m.tutorial._encerrar()
		m.escolher("parede")
		await esperar_passo()
		var antes := retrato()
		var din := Jogo.dinheiro
		arrastar(v(-3.5, 3), v(-0.5, 3))
		await esperar_passo()
		m.confirmar()
		checar(m.tutorial._perguntando and m.tutorial._tirar.visible and not m.tutorial._pular.visible, "construiu na aula: pergunta se fica")
		m.tutorial.responder(deixa)
		checar((retrato() == antes) != deixa and Jogo.dinheiro == din, "%s, sem mexer no dinheiro" % ("deixou: ficou" if deixa else "tirou: a loja voltou"))
		checar(TutorialObra.feita("parede"), "e a aula conta como feita")
		_soltar()


## Tinta: tocar no topo ou na face pinta a parede tocada, do lado que se vê, e não a que está atrás.
func _tinta_no_topo() -> void:
	await com_comodo()
	var cor: String = Dados.construcao["reforma"]["pinturas"].keys()[1]
	m.escolher("tinta")
	m.tinta = cor
	var o: ObjetoLoja = paredes().filter(func(q): return is_equal_approx(q.position.z, 4.0))[0]
	await tocar(o.global_position + Vector3(0, 3.0 * m.BAIXA, 0))
	var pintadas := paredes().filter(func(q): return (q.get_meta("dados") as Dictionary).has("tinta_frente") or (q.get_meta("dados") as Dictionary).has("tinta_tras"))
	checar(pintadas.size() == 1 and is_equal_approx(pintadas[0].position.z, 4.0) and (pintadas[0].get_meta("dados") as Dictionary).has("tinta_frente"),
		"pintou só a parede tocada, do lado de cá (%s)" % str(pintadas.map(func(q): return q.get_meta("dados"))))


## Notebook com tela de toque: o mouse de verdade funciona, e o mouse imitado pelo dedo não conta duas vezes.
func _mouse_e_toque() -> void:
	await abrir()
	m.escolher("parede")
	for aparelho in [InputEvent.DEVICE_ID_EMULATION, 0]:
		var a := tela(v(-3.5, 3))
		var b := tela(v(-0.5, 3))
		var e := InputEventMouseButton.new()
		e.device = aparelho
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = a
		m._unhandled_input(e)
		var mv := InputEventMouseMotion.new()
		mv.device = aparelho
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		mv.position = b
		mv.relative = b - a
		m._unhandled_input(mv)
		e = e.duplicate()
		e.pressed = false
		e.position = b
		m._unhandled_input(e)
		checar(m.plano.existe() == (aparelho == 0), "mouse %s" % ("de verdade: desenha" if aparelho == 0 else "imitado pelo dedo: ignora"))


## Tocar na bolinha onde ela aparece pega a bolinha, de perto, de longe, de cima e de lado. E um tremido não apaga o plano.
func _bolinhas() -> void:
	await abrir()
	for vista in [35.0, m.INCLINADA, m.DE_CIMA]:
		for longe in [6.0, 10.0, 24.0]:
			m.cancelar()
			m.inclinacao = deg_to_rad(vista)
			m.giro = 0.6
			m.alvo = v(-1.0, 3.0)
			m.distancia = longe
			m._atualizar_camera()
			m.escolher("comodo")
			m.plano.definir("comodo", v(-2.5, 2), v(0.5, 4))
			m.plano.soltar()
			var certos := 0
			for i in 4:
				if m.plano.pegar_alca(m._alcas_na_tela()[i]) == m.plano._pontos()[i]:
					certos += 1
			var p: Vector2 = m._alcas_na_tela()[1]
			var pra := p + tela(m.plano.ate + Vector3(-1, 0, 0)) - tela(m.plano.ate) if m.plano._pontos()[1][0] == m.plano.ate else p
			checar(certos == 4 and pra != p, "vista %d, a %d m: as quatro bolinhas pegam" % [vista, longe])
			m._comecar(p)
			m._mover(pra, pra - p)
			m._terminar(pra)
			checar(m.plano.medidas().distance_to(Vector2(2, 2)) < 0.01 and m.plano.de.is_equal_approx(v(-2.5, 2)), "   e puxar 1 m muda 1 m (%s)" % m.plano.medidas())
	var era := m.plano.medidas()
	m.ver_tudo(false)
	arrastar(v(2.4, 5.9), v(2.8, 6.1))
	checar(m.plano.pronto and m.plano.medidas() == era and m.estado == "erro", "arraste curto demais: avisa e o plano continua lá")


## Na maquete, nada de parede atravessada no meio da porta; ao sair, o pedaço de cima volta.
func _verga() -> void:
	await com_comodo()
	m.comecar_porta("porta_dupla", v(-1.5, 4))
	m.confirmar()
	var porta := portas()[-1] as PortaParede
	loja.pintar_lado(porta, "frente", Dados.construcao["reforma"]["pinturas"].keys()[2])
	m._baixar_todas()
	var no_vao := func() -> bool:  # algum vértice da parede em cima do vão?
		var malha: Mesh = porta._parede.mesh
		for s in malha.get_surface_count():
			for q: Vector3 in malha.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if absf(q.x) < 0.8:
					return true
		return false
	checar(not no_vao.call(), "na obra, o vão da porta fica livre de cima a baixo (mesmo depois de pintar)")
	m.fechar()
	m = null
	checar(no_vao.call() and is_equal_approx(porta._parede.scale.y, 1.0), "saiu da obra: a parede em cima da porta voltou")
