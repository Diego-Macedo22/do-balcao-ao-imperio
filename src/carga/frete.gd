class_name FreteDaCasa
extends Node3D
## O pedido grande dos outros negócios, levado pelo próprio dono no caminhão da casa (o mesmo CaminhaoJogador dos Correios).
## - Restaurante: uma festa pede vários pratos pro mesmo endereço. A cozinha faz como qualquer delivery; prato pronto vai pro baú em vez
##   de ir pro entregador. Nota, preço e gorjeta são os do Pedido.
## - Loja de prateleira: alguém leva várias caixas do que está no estoque da casa.
## Um por dia, no máximo. Batida estraga, demora desconta, e sair sem tudo também vale: paga só o que chegou.
## O que já saiu do estoque fica na mercadoria da unidade: se o dia acaba antes da entrega, volta.

const VAGAS := [Vector3(-6.5, 0, 14.85), Vector3(5.6, 0, 14.85), Vector3(9.5, 0, 14.85), Vector3(-10.5, 0, 14.85)]
const CHANCE := 0.5
const NIVEL := 3
const TITULO := {"festa": "fre_festa", "caixas": "fre_caixas"}

var loja: Loja
var pedido := {}  # {tipo, endereco, entregas (festa) ou itens (caixas: [id, n, postos]), dano, relogio}; {} = nenhum hoje
var caminhao: CaminhaoJogador
var ultima := {}
var _dono: Node3D
var _espera := 9999.0
var _bau := false
var _caixas: MeshInstance3D
var _viu := -1
var _rng := RandomNumberGenerator.new()
var _seta: Apontador


func _ready() -> void:
	name = "Frete"
	_rng.randomize()
	_devolver_estoque()
	Eventos.mao_mudou.connect(_vestir)
	novo_dia()


func _exit_tree() -> void:
	if is_instance_valid(_seta):
		_seta.queue_free()


static func serve(p_loja: Loja) -> bool:
	return not (p_loja is LojaQuiosque) and not Jogo.ramo in ["correios", "salao"]


func novo_dia() -> void:
	if not pedido.is_empty():
		_encerrar(true)
	if is_instance_valid(caminhao):
		caminhao.estacionar()
		caminhao.queue_free()
		caminhao = null
	_espera = _rng.randf_range(35.0, 110.0) if Jogo.tutorial_feito and Jogo.nivel_aqui() >= NIVEL and _rng.randf() < CHANCE else 9999.0


func _process(delta: float) -> void:
	if pedido.is_empty():
		if Jogo.fase == "aberta" and not loja.tem_tela_aberta():
			_espera -= delta
			if _espera <= 0.0:
				_espera = 9999.0
				if loja.cidade != null:
					chamar()
		return
	pedido["relogio"] = float(pedido["relogio"]) + delta
	if _bau and caminhao.piloto != null:
		_bau = false
	if prontos() == 0 and str(pedido["tipo"]) == "festa" and pedido["entregas"].all(func(e): return e["estado"] != "cozinha"):
		_encerrar(true)  # a casa fechou a cozinha sem fazer nenhum prato
		return
	_mostrar_caixas()
	var mostra := is_instance_valid(_dono) and prontos() > 0 and not loja.tem_tela_aberta()
	_seta.alvo = _dono.global_position + Vector3(0, 1.6, 0) if mostra else null


# --- O pedido -------------------------------------------------------------------------------------

## Um pedido grande agora (o Mod Menu e os testes chamam direto). false = não tem o que vender.
func chamar() -> bool:
	if not pedido.is_empty() or (is_instance_valid(caminhao) and caminhao.piloto != null):
		return false
	var lista: Array = loja.delivery.enderecos().filter(func(e): return (e["pos"] as Vector3).length() > 60.0)
	lista.sort_custom(func(a, b): return (a["pos"] as Vector3).length() < (b["pos"] as Vector3).length())
	lista = lista.slice(0, 10)
	if lista.is_empty():
		return false
	var novo := {"endereco": lista[_rng.randi() % lista.size()], "dano": 0.0, "relogio": 0.0, "postos": 0}
	if Negocio.atual().eh_varejo():
		novo.merge({"tipo": "caixas", "itens": _escolher_itens()})
		if (novo["itens"] as Array).is_empty():
			return false
	else:
		novo.merge({"tipo": "festa", "entregas": []})
		for i in 3 + int(Jogo.nivel_aqui() >= 8):
			var e := loja.delivery.novo_pedido(novo["endereco"])
			if e.is_empty():
				break
			e["festa"] = true
			e["cozinha"] = float(e["cozinha"]) * 3.0
			(novo["entregas"] as Array).append(e)
		if (novo["entregas"] as Array).is_empty():
			return false
	pedido = novo
	if not _chegar_caminhao():
		for e: Dictionary in pedido.get("entregas", []):
			loja.delivery.cancelar(e)
		pedido = {}
		_espera = 12.0
		return false
	Eventos.avisar(Dados.t(TITULO[pedido["tipo"]] + "_aviso", {"n": total(), "e": pedido["endereco"]["nome"]}), "bom")
	Visuais.tocar("buzina", -8.0)
	return true


## Até dois produtos que a casa tem de sobra na reserva.
func _escolher_itens() -> Array:
	var tem := Mercadoria.produtos().filter(func(id): return Mercadoria.na_reserva(id) >= 3)
	tem.sort_custom(func(a, b): return Mercadoria.na_reserva(a) > Mercadoria.na_reserva(b))
	var r := []
	for id: String in tem.slice(0, 2):
		r.append([id, mini(3 + _rng.randi() % 2, Mercadoria.na_reserva(id)), 0])
	return r


func total() -> int:
	if str(pedido["tipo"]) == "festa":
		return (pedido["entregas"] as Array).size()
	var n := 0
	for x: Array in pedido["itens"]:
		n += int(x[1])
	return n


func prontos() -> int:
	return int(pedido.get("postos", 0))


## Com a carga no baú a loja espera ele entregar antes de fechar o dia (até um limite, pra nunca travar).
func na_estrada() -> bool:
	return not pedido.is_empty() and prontos() > 0 and float(pedido["relogio"]) < 900.0


func _chegar_caminhao() -> bool:
	if is_instance_valid(caminhao):
		caminhao.collision_layer = 0
		caminhao.queue_free()
	var cor: Color = Negocio.atual().cor() if Negocio.atual().has_method("cor") else Color("#E4572E")
	caminhao = CaminhaoJogador.criar(loja, "caminhao_loja", cor, cor.darkened(0.3))
	loja.add_child(caminhao)
	var q := PhysicsShapeQueryParameters3D.new()
	# Tenta uma saída livre em frente à cabine. Em rua cheia, espera a vaga sem atravessar o trânsito.
	var caixa := caminhao._forma_rodando.duplicate() as BoxShape3D
	q.shape = caixa
	q.collision_mask = 1
	q.exclude = [caminhao.get_rid()]
	var giro := Basis(Vector3.UP, -PI / 2.0)
	var onde := Vector3.INF
	for folga: float in [5.0, 0.0]:
		caixa.size.z = caminhao._forma_rodando.size.z + folga
		for v: Vector3 in VAGAS:
			q.transform = Transform3D(giro, v + Vector3(folga / 2.0, loja.altura_rua() + caminhao._forma.position.y, 0))
			if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				onde = v
				break
		if onde.is_finite():
			break
	if not onde.is_finite():
		caminhao.queue_free()
		caminhao = null
		return false
	caminhao.global_transform = Transform3D(giro, onde + Vector3(0, loja.altura_rua(), 0))
	caminhao.assentar()
	caminhao.ocupacao = func(): return prontos() * (2.0 if pedido.get("tipo") == "festa" else 12.0) / 240.0
	caminhao.acao_bau = _acao_bau
	caminhao.usar_bau = _usar_bau
	caminhao.pode_dirigir = func(): return "" if prontos() > 0 or pedido.is_empty() else Dados.t("fre_vazio")
	caminhao.tranco.connect(_sacudiu)
	_caixas = MeshInstance3D.new()
	caminhao.corpo.add_child(_caixas)
	_viu = -1
	if not is_instance_valid(_seta):
		_seta = Apontador.new()
		loja.ui.add_child(_seta)
		loja.ui.move_child(_seta, 0)
	_dono = EntregaLocal.dono(self, pedido["endereco"]["pos"], int(hash(pedido["endereco"]["id"])) % 90 + 1, _acao_dono, func(_j): _entregar())
	if loja.guia != null:
		var m := MapaCidade.para_o_mapa(pedido["endereco"]["pos"], loja)
		pedido["ref"] = "ponto:%.1f,%.1f" % [m.x, m.y]
	return true


## As caixas que já estão no baú, em fileiras, sempre assentadas.
func _mostrar_caixas() -> void:
	var n := prontos() - (int(pedido.get("no_carrinho", 0)))
	if n == _viu or not is_instance_valid(_caixas):
		return
	_viu = n
	var b: Array = Volume.carro("caminhao_loja")["bau"]
	_caixas.mesh = _pilha(n, Vector3(float(b[1]) - 0.28, float(b[2]), 0), 3)


func _pilha(n: int, canto: Vector3, lado: int) -> Mesh:
	if n <= 0:
		return null
	var temp := Node3D.new()
	var t := Vector3(0.42, 0.34, 0.42)
	for i in n:
		var p := canto + Vector3(-(i / (lado * 2)) * 0.46, t.y / 2.0 + (i / lado % 2) * t.y, (i % lado - (lado - 1) / 2.0) * 0.46)
		temp.add_child(Forma.caixa(t - Vector3(0.01, 0.004, 0.01), Correio.PAPELAO.darkened(0.04 * (i % 3)), p, 0.1))
		temp.add_child(Forma.caixa(Vector3(t.x, 0.004, 0.07), Color("#E9D9A8"), p + Vector3(0, t.y / 2.0, 0), 0.1))
	var m: Mesh = Visuais._mesclar(temp)["mesh"]
	temp.free()
	return m


# --- Na traseira ----------------------------------------------------------------------------------

func _longe() -> bool:
	return caminhao.global_position.distance_to(Vector3.ZERO) > 32.0


func _perto_do_dono() -> bool:
	return is_instance_valid(_dono) and caminhao.global_position.distance_to(_dono.global_position) < float(Volume.cfg()["entrega"]["alcance"])


func _acao_bau(j: Jogador) -> String:
	if pedido.is_empty():
		return ""
	if j.segura("frete"):
		return Dados.t("vol_acao_guardar")
	if str(pedido["tipo"]) == "festa" and not _longe():
		if j.segura("lanche") or j.segura("bandeja"):
			return Dados.t("fre_por_prato", {"n": prontos(), "t": total()}) if not _melhor(j).is_empty() else "!" + Dados.t("fre_nao_e_da_festa")
	if not j.mao_vazia():
		return ""
	if _falta_combinar():
		return Dados.t("fre_combinar")
	if not _bau:
		return Dados.t("vol_acao_abrir_bau")
	if _perto_do_dono() and prontos() > 0:
		return Dados.t("fre_descer", {"n": prontos()})
	if str(pedido["tipo"]) == "caixas" and not _longe() and not _falta().is_empty():
		return Dados.t("fre_por_caixa", {"o": Mercadoria.nome(str(_falta()[0])), "n": prontos(), "t": total()})
	return Dados.t("vol_acao_fechar_bau")


func _usar_bau(j: Jogador) -> void:
	if j.segura("frete"):
		j.esvaziar_mao()
		pedido["no_carrinho"] = 0
		return
	if j.segura("lanche") or j.segura("bandeja"):
		_por_prato(j)
		return
	if _falta_combinar():
		var t := TelaPedidoGrande.new()
		t.frete = self
		t.loja = loja
		loja.abrir_tela(t)
	elif not _bau:
		_abrir(true)
	elif _perto_do_dono() and prontos() > 0:
		pedido["no_carrinho"] = prontos()
		j.segurar({"tipo": "frete"})
		Visuais.tocar("pegar", 0.0, 0.7)
	elif str(pedido["tipo"]) == "caixas" and not _longe() and not _falta().is_empty():
		_por_caixa()
	else:
		_abrir(false)


func _falta_combinar() -> bool:
	return str(pedido.get("tipo", "")) == "caixas" and not pedido.has("fator")


## Quanto as caixas custariam na prateleira.
func valor_cheio() -> float:
	var v := 0.0
	for x: Array in pedido["itens"]:
		v += Mercadoria.preco(str(x[0])) * int(x[1])
	return v


func combinar(valor: float) -> void:
	pedido["fator"] = valor / maxf(valor_cheio(), 1.0)
	pedido["relogio"] = 0.0  # a pressa conta do aperto de mão em diante
	_abrir(true)


## Não chegaram num preço: ninguém prometeu nada, então não pesa na reputação.
func desistiu() -> void:
	pedido["tipo"] = "nada"
	_encerrar(true)


func _abrir(sim: bool) -> void:
	_bau = sim
	caminhao.corpo.abrir(1.0 if sim else 0.0)
	Visuais.tocar_em("caixa_batendo", caminhao.global_position, -6.0, 1.1 if sim else 0.8)


## O pedido da festa que este prato mais acerta: [entrega, avaliação, lanche].
func _melhor(j: Jogador) -> Array:
	var r := []
	for e: Dictionary in pedido["entregas"]:
		if e.has("no_bau") or e["estado"] != "cozinha":
			continue
		var l: Dictionary = j.segurando if j.segura("lanche") else j.lanche_da_bandeja(int(e["pedido"].numero), false)
		if l.is_empty():
			continue
		var av: Dictionary = (e["pedido"] as Pedido).avaliar(l, Dados.ramo(Jogo.ramo), false)
		if r.is_empty() or float(av["nota"]) > float(r[1]["nota"]):
			r = [e, av, l]
	return r


func _por_prato(j: Jogador) -> void:
	var m := _melhor(j)
	if m.is_empty():
		return
	var e: Dictionary = m[0]
	e["lanche"] = j.esvaziar_mao() if j.segura("lanche") else j.lanche_da_bandeja(int(e["pedido"].numero), true)
	e["avaliacao"] = m[1]
	e["no_bau"] = true
	e["carregado"] = pedido["relogio"]
	loja.delivery._tirar_da_cozinha(e, "rua")
	_pos_mais_um()


func _falta() -> Array:
	for x: Array in pedido.get("itens", []):
		if int(x[2]) < int(x[1]) and Mercadoria.na_reserva(str(x[0])) > 0:
			return x
	return []


func _por_caixa() -> void:
	var x := _falta()
	var id := str(x[0])
	for k: String in (Mercadoria.estado()["reserva"] as Dictionary).keys():
		if str(Mercadoria.abrir(k)[0]) == id and Mercadoria.tirar(k):
			x[2] = int(x[2]) + 1
			(Jogo.mercadoria.get_or_add("frete_em_transito", []) as Array).append(k)
			_pos_mais_um()
			return


func _pos_mais_um() -> void:
	pedido["postos"] = prontos() + 1
	_abrir(true)
	Visuais.tocar_em("caixa_batendo", caminhao.global_position, -4.0, 0.9)
	if prontos() == total() or prontos() == 1:
		Eventos.avisar(Dados.t("fre_tudo_pronto" if prontos() == total() else "fre_falta", {"n": total() - prontos()}), "bom")
	if prontos() == total() and loja.guia != null:
		loja.guia.definir(str(pedido["ref"]), false)


func _sacudiu(f: float, batida: bool) -> void:
	if prontos() <= int(pedido.get("no_carrinho", 0)) or pedido.get("feito", false):
		return
	var antes := float(pedido.get("dano", 0.0))
	pedido["dano"] = clampf(antes + 0.10 * f, 0.0, 1.0)
	if batida and prontos() > 0:
		Eventos.avisar(Dados.t("vol_estrago", {"p": roundi((1.0 - float(pedido["dano"])) * 100.0)}), "ruim")


func _vestir() -> void:
	var j := loja.jogador
	if j == null or not is_instance_valid(j) or pedido.is_empty():
		return
	if j.segura("frete"):
		var mi := MeshInstance3D.new()
		mi.mesh = _pilha(prontos(), Vector3(0.23 if prontos() > 4 else 0.0, 0, 0), 2)
		Carrinho.por(j, mi, Vector3(1.0, 0.7, 0.9), 12.0 * prontos())
	elif int(pedido.get("no_carrinho", 0)) > 0:  # largou: as caixas voltam pro baú
		pedido["no_carrinho"] = 0
		Carrinho.tirar(j)


# --- Entrega --------------------------------------------------------------------------------------

func _acao_dono() -> String:
	if loja.jogador.segura("frete"):
		return Dados.t("fre_entregar")
	return "!" + Dados.t("vol_dono_espera") if prontos() > 0 else ""


func _entregar() -> void:
	if not loja.jogador.segura("frete"):
		return
	var falta := 1.0 if prontos() < total() else 0.0
	var dano := float(pedido["dano"])
	var longe := (pedido["endereco"]["pos"] as Vector3).length()
	var folga := 260.0 if str(pedido["tipo"]) == "festa" else 150.0
	var espera := clampf(1.0 - (float(pedido["relogio"]) - folga - longe * 0.4) / 200.0, 0.0, 1.0)
	var nota := 0.0
	var valor := 0.0
	var gorjeta := 0.0
	if str(pedido["tipo"]) == "festa":
		for e: Dictionary in pedido["entregas"]:
			if not e.has("no_bau"):
				if e["estado"] == "cozinha":
					loja.delivery.cancelar(e)
				continue
			var p: Pedido = e["pedido"]
			var sabor := Delivery.frescor(float(pedido["relogio"]) - float(e["carregado"]))
			var do_prato := maxf(float(e["avaliacao"]["nota"]) * sabor * (1.0 - 0.8 * dano), 0.0)
			var pg := Pedido.calcular_pagamento(p.preco(e["lanche"], Dados.ramo(Jogo.ramo)), do_prato, espera, 1.3 * Embalagens.mult_gorjeta(p, e["lanche"]))
			var n := maxf(Pedido.nota_final(do_prato, espera) - falta, 0.5)
			nota += n / prontos()
			if bool(pg["paga"]):
				valor += float(pg["valor"])
				gorjeta += float(pg["gorjeta"])
			Progressao.prato_entregue(Ritmo.complexidade(p), n)
			if n >= 3.0:
				Progressao.serviu(p.receita, true)
			Jogo.registrar_atendimento(n, true)
			Jogo.contar("delivery")
			Cardapio.serviu(p.receita, float(e["avaliacao"]["nota"]))
			Embalagens.recebeu(p, e["lanche"], str(pedido["endereco"]["nome"]))
			e["estado"] = "feito"
	else:
		nota = clampf(4.8 - falta - dano * 4.2 - (1.0 - espera), 0.5, 5.0)
		for x: Array in pedido["itens"]:
			for i in int(x[2]):
				var v := snappedf(Mercadoria.preco(str(x[0])) * float(pedido.get("fator", 1.0)) * (1.0 - 0.6 * dano), 0.5)
				Mercadoria.registrar_venda(str(x[0]), v)
				valor += v
		gorjeta = snappedf((4.0 + longe * 0.03) * clampf((nota - 2.0) / 3.0, 0.0, 1.0), 0.5)
		Jogo.registrar_atendimento(nota, true)
	Jogo.receber(valor, "vendas")
	if gorjeta > 0.0:
		Jogo.receber(gorjeta, "gorjetas")
	Jogo.mercadoria.erase("frete_em_transito")
	Progressao.ganhar("entrega_volume", 1, "", 14.0 + 8.0 * nota)
	ultima = {"nota": snappedf(nota, 0.1), "valor": valor, "gorjeta": gorjeta, "inteira": dano < 0.06}
	pedido["feito"] = true
	loja.jogador.esvaziar_mao()
	Carrinho.tirar(loja.jogador)
	var monte := MeshInstance3D.new()
	monte.mesh = _pilha(prontos(), Vector3(0.23 if prontos() > 4 else 0.0, 0, 0), 2)
	_dono.add_child(monte)
	var d := (loja.jogador.global_position - _dono.global_position) * Vector3(1, 0, 1)
	monte.global_position = _dono.global_position + d.normalized() * 0.9
	var fala := MiniJogo.letreiro(Dados.t("fre_fala_%d" % (3 if nota >= 4.0 else (2 if nota >= 2.5 else 1))), 52)
	fala.pixel_size = 0.004
	fala.position.y = 2.2
	_dono.add_child(fala)
	Eventos.avisar(Dados.t("fre_recebeu", {"v": Dados.reais(valor), "g": Dados.reais(gorjeta), "e": "★".repeat(roundi(nota)) + "☆".repeat(5 - roundi(nota))}), "bom" if nota >= 3.0 else "ruim")
	Visuais.tocar("moedas", -4.0)
	if nota >= 4.0:
		Efeitos.coracoes(loja, _dono.global_position + Vector3.UP * 2.0)
	_encerrar(false)


## Acabou: o dono vai embora e o caminhão fica à disposição até o dia seguinte. `no_meio`: o dia virou sem entregar.
func _encerrar(no_meio: bool) -> void:
	if no_meio and not pedido.get("feito", false):
		_devolver_estoque()
		for e: Dictionary in pedido.get("entregas", []):
			if e["estado"] == "cozinha":
				loja.delivery.cancelar(e)
			e["estado"] = "feito"
		if prontos() > 0 or str(pedido["tipo"]) == "festa":
			Jogo.registrar_perda()
			Eventos.avisar(Dados.t("fre_perdeu"), "ruim")
		if loja.jogador != null and is_instance_valid(loja.jogador) and loja.jogador.segura("frete"):
			loja.jogador.esvaziar_mao()
			Carrinho.tirar(loja.jogador)
	if loja.guia != null and str(loja.guia.estado()["destino"]) == str(pedido.get("ref", "-")):
		loja.guia.cancelar()
	pedido = {}
	if is_instance_valid(_dono):
		for c in _dono.get_children():
			if c is PontoToque or c.name == "Pino":
				c.queue_free()
		EntregaLocal.ir_embora(_dono, 6.0 if not no_meio else 0.1)
	_dono = null
	if is_instance_valid(_seta):
		_seta.alvo = null
	if no_meio and is_instance_valid(caminhao):
		caminhao.estacionar()
		caminhao.queue_free()
		caminhao = null


static func _devolver_estoque() -> void:
	var fora: Array = Jogo.mercadoria.get("frete_em_transito", [])
	Jogo.mercadoria.erase("frete_em_transito")
	for k in fora:
		Mercadoria.por(str(k))
	# Saves antigos não guardavam a filial. Nunca coloque produtos de outro ramo nesta reserva.
	var antigo := Jogo.extra("frete")
	var legado: Array = antigo.get("fora", [])
	if not legado.is_empty() and legado.all(func(k): return Mercadoria.abrir(str(k))[0] in Mercadoria.dados().get("produtos", {})):
		antigo.erase("fora")
		for k in legado:
			Mercadoria.por(str(k))
