class_name RegrasObra
extends RefCounted
## Obra com a loja aberta: a simulação não para, então quem decide se um móvel pode sair do lugar é o uso dele agora
## (cliente sentado ou indo sentar, comida no fogo, dinheiro no balcão...). Desocupou, volta a poder.
## Vale pros dois jeitos de mexer: modo Obra (visto de cima) e levantar o móvel andando pela loja (Construcao).

const PERTO_FUNCIONARIO := 1.0  # m: trabalhando nesse equipamento
const PERTO_FILA := 1.3  # m do lugar de pedir até a borda do balcão/caixa


static func loja_viva(loja: Loja) -> bool:
	return Jogo.fase == "aberta" or Jogo.fase == "fechando"


## Por que este móvel não pode ser mexido agora: chave do texto, "" = livre.
static func motivo_uso(loja: Loja, o: ObjetoLoja) -> String:
	if o == null or not is_instance_valid(o):
		return ""
	if o is Elevador and ((o as Elevador).em_uso() or (loja.clientes + loja.funcionarios_nos).any(func(q):
			return is_instance_valid(q) and q._rota.any(func(p): return (o as Elevador).no_poco(p)))):  # já vem vindo
		return "obra_uso_elevador"
	if (o is Escada or o is Elevador) and prende_gente(loja, o):
		return "obra_uso_escada"
	if not loja_viva(loja):
		return ""
	if o is JanelaDrive and loja.drive != null and not loja.drive.ocioso():
		return "obra_uso_cliente"
	for c in loja.clientes:
		if is_instance_valid(c) and not c.assento.is_empty() and (c.assento.get("obj") == o or c.assento.get("mesa") == o):
			return "obra_uso_cliente"
	for lista in [loja.pratos_na_mesa, loja.lanches_prontos, loja.dinheiros]:
		for p in lista:
			if is_instance_valid(p) and em_cima(p, o):
				return "obra_uso_em_cima"
	var papel := str(Dados.peca(o.id_peca).get("papel", ""))
	if (papel == "balcao" or o == loja.caixa) and _atendendo_em(loja, o):
		return "obra_uso_atendendo"
	if cozinhando(o):
		return "obra_uso_cozinhando"
	for f in loja.funcionarios_nos:
		if not is_instance_valid(f) or str(f.get("estado")) in ["livre", "dormindo"]:
			continue
		if str(Dados.peca(o.id_peca).get("grupo", "")) != "cozinha":
			continue
		var rota: Array = f.get("_rota") if f.get("_rota") is Array else []
		if distancia(o, f.global_position) < PERTO_FUNCIONARIO or (not rota.is_empty() and distancia(o, rota[-1]) < PERTO_FUNCIONARIO):
			return "obra_uso_funcionario"
	return ""


## Tirar esta escada (ou elevador) deixaria alguém preso? (gente nela, ou lá em cima e sem outra passagem pra descer)
static func prende_gente(loja: Loja, e: ObjetoLoja) -> bool:
	var chega := loja.andar_de(e.position.y) + 1
	var gente: Array = loja.clientes + loja.funcionarios_nos + [loja.jogador]
	for q in gente:
		if not is_instance_valid(q):
			continue
		var p: Vector3 = (q as Node3D).global_position
		var l := e.to_local(p)
		if absf(l.x) < e.tamanho.x / 2.0 and absf(l.z) < e.tamanho.z / 2.0 and l.y > 0.02 and l.y < e.tamanho.y - 0.02:
			return true
		# o andar mais alto em que está ou aonde ainda vai
		var andar := loja.andar_de(p.y)
		if not q is Jogador:
			if q is Cliente:
				andar = maxi(andar, int(q.assento.get("andar", 0)))
			for r: Vector3 in q._rota:
				andar = maxi(andar, loja.andar_de(r.y))
		if andar < chega or loja.andares_ligados(0, andar, e):
			continue
		if q is Jogador and loja.pecas.any(func(o): return is_instance_valid(o) and o != e and o is Elevador):
			continue  # quem joga se vira até com um móvel na porta do elevador
		return true
	return false


## Tem coisa sendo feita dentro/em cima do equipamento? (só lê o estado de cada um)
static func cozinhando(o: ObjetoLoja) -> bool:
	for campo in ["carnes", "pizzas", "montagem"]:
		var v = o.get(campo)
		if v is Array and not (v as Array).is_empty():
			return true
	for campo in ["pizza", "espera", "preparo"]:
		var v = o.get(campo)
		if v is Dictionary and not (v as Dictionary).is_empty():
			return true
	if o is Fritadeira:
		return (o as Fritadeira).cestos.any(func(c): return str(c.get("item", "")) != "" or c.get("fritando", false))
	if o.get("lavando") == true or o.get("cortando") == true or o.get("animando") == true:
		return true
	return false


static func _atendendo_em(loja: Loja, o: ObjetoLoja) -> bool:
	for c in loja.clientes:
		if is_instance_valid(c) and c.estado in ["balcao", "fila"] and distancia(o, c.global_position) < PERTO_FILA:
			return true
		# esperando em pé encostado no balcão
		if is_instance_valid(c) and c.estado == "esperando" and c.assento.is_empty() and distancia(o, c.global_position) < 0.6:
			return true
	return false


## Distância no chão da borda da peça até `p`.
static func distancia(o: ObjetoLoja, p: Vector3) -> float:
	var l := o.global_transform.affine_inverse() * p
	return Vector2(maxf(absf(l.x) - o.tamanho.x / 2.0, 0.0), maxf(absf(l.z) - o.tamanho.z / 2.0, 0.0)).length()


static func em_cima(no: Node3D, o: ObjetoLoja) -> bool:
	var l := o.global_transform.affine_inverse() * no.global_position
	return l.y > 0.1 and l.y < o.tamanho.y + 0.7 and absf(l.x) <= o.tamanho.x / 2.0 + 0.05 and absf(l.z) <= o.tamanho.z / 2.0 + 0.05


## Por que a peça não pode ficar em `xf` com a loja funcionando ("" = pode). Vale depois da validação de encaixe
## (Construcao.validar). `nova`: ainda não estava na loja.
static func motivo_lugar(loja: Loja, objeto: ObjetoLoja, id: String, tamanho: Vector3, xf: Transform3D, ver_caminho := true) -> String:
	if Construcao.nao_ocupa_chao(id) or not bool(Dados.peca(id).get("bloqueia", false)) or xf.origin.y > 0.5:
		return ""
	var viva := loja_viva(loja)
	if viva:
		# onde alguém está indo parar (fila, espera, cadeira): o lugar já é dele
		var giro := xf.basis.get_euler().y
		var meia := Vector2(tamanho.x, tamanho.z) / 2.0 + Vector2.ONE * 0.2
		for c in loja.clientes:
			if not is_instance_valid(c) or c._rota.is_empty() or not c.assento.is_empty():
				continue
			if Construcao._dentro(c._rota[-1], xf.origin, meia, giro):
				return "motivo_lugar_cliente"
	if ver_caminho and (viva or id == "suporte_vassoura") and fecha_caminho(loja, objeto, id, tamanho, xf):
		return "motivo_caminho"
	return ""


## Pôr a peça em `xf` fecharia uma passagem que hoje está aberta? (porta → balcão, porta → cozinha)
static func fecha_caminho(loja: Loja, objeto: ObjetoLoja, id: String, tamanho: Vector3, xf: Transform3D) -> bool:
	var fora: Array = [objeto] if objeto != null else []
	var com := loja.montar_nav(null, Transform3D(), fora)
	com.bloquear_peca(id, xf.origin, tamanho, xf.basis.get_euler().y)
	var hoje: Navegacao = loja.nav
	for par in passagens(loja):
		if hoje.ligado(par[0], par[1]) and not com.ligado(par[0], par[1]):
			return true
	return false


## O mesmo, pra um plano inteiro de paredes de uma vez (Paredes.linha/comodo).
static func fecha_com(loja: Loja, trechos: Array) -> bool:
	var com := loja.montar_nav()
	for t: Dictionary in trechos:
		if float(t["y"]) < 0.5:
			com.bloquear_parede(t["pos"], t["comp"], t["giro"])
	return passagens(loja).any(func(par): return loja.nav.ligado(par[0], par[1]) and not com.ligado(par[0], par[1]))


## As passagens que a loja aberta não pode perder.
static func passagens(loja: Loja) -> Array:
	var r := [[loja.porta_entrada + Vector3(0, 0, 0.6), loja.ponto_pedido]]
	var dentro := loja.ponto_pedido - loja.frente_balcao * 1.7
	r.append([loja.ponto_pedido + loja.frente_balcao * 1.0, dentro])
	if loja.chapa != null and is_instance_valid(loja.chapa):
		r.append([dentro, loja.ponto_da_peca(loja.chapa, "ponto_uso_2")])
	return r
