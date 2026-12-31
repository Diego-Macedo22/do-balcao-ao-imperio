class_name Seguranca
extends Node3D
## Quem cuida da loja: decide quando alguém mal-intencionado aparece, quem está olhando pra ele e o que as câmeras, o alarme, a antena
## e o vigia fazem. Nada é sorteio de "você perdeu R$": o ladrão entra, anda, pega uma coisa que existe (Saque) e sai a pé.
##
## Tentativas do dia = quanto a loja chama atenção (nível, ponto, valor à mostra) vezes o que a proteção deixa passar. Nada antes do
## dia_min, nunca durante a escola, e depois de um dia com furto vem folga. Números em data/seguranca.json.
## O Seu Bigode tem agenda própria (AgendaBigode), da rede toda: aqui ele só entra em cena, na loja em que o jogador está.
##
## Estado (Jogo.extra "seguranca"): por unidade {dia, plano, ultimo, gravacoes}; fichas dos ladrões {persona: {vezes, pego, escapou, ate}}.

const PASSO := 0.25

var loja: Loja
var gente: Array = []  # intrusos na loja agora
var estragos: Array = []  # o que o Seu Bigode deixou no lugar (EstragoBigode)
var _t := 0.0
var _gritou := false


static var _cfg := {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = Dados._ler("res://data/seguranca.json")
	return _cfg


static func montar(p_loja: Loja) -> Seguranca:
	var s := Seguranca.new()
	s.name = "Seguranca"
	s.loja = p_loja
	return s


static func estado() -> Dictionary:
	var e := Jogo.extra("seguranca")
	e.merge({"unidades": {}, "fichas": {}})
	return e


static func aqui() -> Dictionary:
	var u: Dictionary = estado()["unidades"]
	var id := Imperio.atual()
	if not u.has(id):
		u[id] = {"dia": 0, "plano": [], "ultimo": 0, "gravacoes": []}
	return u[id]


static func ficha(persona: String) -> Dictionary:
	var f: Dictionary = estado()["fichas"]
	if not f.has(persona):
		f[persona] = {"vezes": 0, "pego": 0, "escapou": 0, "ate": 0}
	return f[persona]


# --- Proteção -------------------------------------------------------------------------------------

## Peças de segurança desta loja que estão funcionando: [entrada do layout].
static func equipamentos(id := "", so_bons := true) -> Array:
	var lista: Dictionary = cfg()["equipamento"]
	return (Jogo.layout.get("pecas", []) as Array).filter(func(e):
		var i := str(e.get("id", ""))
		return lista.has(i) and (id == "" or i == id) and not (so_bons and bool(e.get("pifou", false))))


static func tem_equipamento(id: String) -> bool:
	return not equipamentos(id).is_empty()


static func vigias() -> Array:
	return Jogo.do_cargo("vigia").filter(func(f): return not Carreira.em_treino(f))


## 0 a 100. É o que aparece no computador.
static func protecao() -> float:
	var s := 0.0
	var lista: Dictionary = cfg()["equipamento"]
	for id: String in lista:
		s += float(lista[id]["protege"]) * mini(equipamentos(id).size(), int(lista[id]["max"]))
	var v: Dictionary = cfg()["vigia"]
	for f in vigias():
		s += float(v["protege"]) + float(v["por_ponto"]) * Carreira.atributo(f, "vigilancia")
	return clampf(s, 0.0, float(cfg()["protecao_max"]))


## Quantas tentativas se espera hoje (antes do sorteio).
func risco() -> float:
	var c := cfg()
	var valor := 0.0
	for a in Saque.alvos(loja):
		valor += float(a["valor"])
	var r := float(c["base"]) + float(c["por_nivel"]) * (Jogo.nivel_aqui() - int(c["nivel_min"])) \
		+ float(c["por_valor"]) * minf(valor / float(c["valor_cheio"]), 1.5) + float(c["por_atracao"]) * maxf(Imperio.atracao(Imperio.atual()) - 1.0, 0.0)
	return clampf(r, 0.05, 1.6) * maxf(1.0 - protecao() * float(c["corte_protecao"]), 0.2)


func _planejar() -> void:
	var u := aqui()
	u["dia"] = Jogo.dia
	u["plano"] = []
	_estragar()
	if Escola.ainda_aprendendo() or randf() >= Acesso.confusao:  # quem prefere sossego escolhe nas opções
		return
	_marcar_gente(u)


func _marcar_gente(u: Dictionary) -> void:
	var c := cfg()
	if Jogo.dia < int(c["dia_min"]) or Jogo.nivel < int(c["nivel_min"]) or Jogo.dia - int(u["ultimo"]) <= int(c["folga_dias"]):
		return
	var r := risco()
	for k in int(c["max_por_dia"]):
		if randf() < r:
			var quem := _quem_vem()
			if quem != "":
				(u["plano"] as Array).append({"tipo": "ladrao", "quem": quem, "hora": randf_range(0.18, 0.8)})
		r -= 1.0
	if Jogo.dia >= int(c["arruaceiro_dia_min"]) and randf() < float(c["arruaceiro_chance"]):
		(u["plano"] as Array).append({"tipo": "arruaceiro", "quem": "", "hora": randf_range(0.25, 0.75)})


## Um dos fichados que não está de castigo. Quem se deu bem volta mais; quem foi pego pensa duas vezes.
func _quem_vem() -> String:
	var urna: Array = []
	for p: String in cfg()["ladroes"]:
		var f := ficha(p)
		if int(f["ate"]) > Jogo.dia:
			continue
		for k in clampi(2 + int(f["escapou"]) - int(f["pego"]), 1, 5):
			urna.append(p)
	return "" if urna.is_empty() else urna.pick_random()


## Equipamento cansa: cada peça tem um dia marcado pra pifar (e avisa, com a luzinha apagada, até alguém consertar).
func _estragar() -> void:
	for e: Dictionary in equipamentos("", false):
		var c: Dictionary = cfg()["equipamento"][str(e["id"])]
		if not c.has("dura") or bool(e.get("pifou", false)):
			continue
		if not e.has("pifa_dia"):
			e["pifa_dia"] = Jogo.dia + randi_range(int(c["dura"][0]), int(c["dura"][1]))
		elif Jogo.dia >= int(e["pifa_dia"]):
			e["pifou"] = true
			_atualizar_pecas()


func _atualizar_pecas() -> void:
	for o in loja.pecas:
		if is_instance_valid(o) and o is PecaSeguranca:
			o.ver_estado()


# --- O dia ----------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = PASSO
	gente = gente.filter(func(g): return is_instance_valid(g) and not g.is_queued_for_deletion())
	if Jogo.fase == "aberta":
		var u := aqui()
		if int(u["dia"]) != Jogo.dia:
			_planejar()
		if gente.is_empty():
			_proximo_do_plano(u)
		if gente.is_empty():
			_cena_do_bigode()
	elif Jogo.fase == "fechando":
		for g in gente:  # fechou: quem ainda não aprontou desiste
			if g is Ladrao and g.saque.is_empty() and not g.estado in ["saindo", "fugindo"]:
				g._desistir()
			elif g is Arruaceiro and g.estado in ["entrando", "indo", "aprontando"]:
				g.sair(false)
			elif g is PontaBigode or g is Bigode:
				if not g.estado in ["saindo", "fugindo", "de_fininho"]:
					g.sair(false)
			elif g is GolpeBigode:
				g.desfazer()


## A próxima cena da agenda dele, se já é hora. Com ladrão na loja ele espera a vez.
func _cena_do_bigode() -> void:
	var c := AgendaBigode.na_hora(loja.fracao_do_dia(), loja.voce_longe())
	if c.is_empty():
		return
	AgendaBigode.feita(c)
	match str(c["tipo"]):
		"golpe": chamar_golpe(str(c["id"]))
		"trapaca": chamar_bigode(str(c["id"]))
		_: chamar_ponta(str(c["id"]))


func _proximo_do_plano(u: Dictionary) -> void:
	var agora: float = loja.fracao_do_dia()
	if Acesso.confusao <= 0.0:
		(u["plano"] as Array).clear()
	for p: Dictionary in (u["plano"] as Array).duplicate():
		if agora < float(p["hora"]):
			continue
		(u["plano"] as Array).erase(p)
		if agora > float(p["hora"]) + 0.15:
			continue  # a hora passou com o jogador em outra loja
		if str(p["tipo"]) == "ladrao":
			chamar_ladrao(str(p["quem"]))
		elif str(p["tipo"]) == "bigode":
			continue  # save antigo: agora quem marca é a AgendaBigode
		else:
			chamar_arruaceiro()
		return
	for g: Dictionary in (u["gravacoes"] as Array).duplicate():  # quem a câmera gravou volta sem graça pra devolver
		if Jogo.dia >= int(g["dia"]) and agora > 0.15:
			(u["gravacoes"] as Array).erase(g)
			gente.append(Arrependido.entrar(loja, g))
			return


func chamar_ladrao(persona := "") -> Ladrao:
	if not (cfg()["ladroes"] as Dictionary).has(persona):
		persona = str((cfg()["ladroes"] as Dictionary).keys().pick_random())
	var l := Ladrao.entrar(loja, persona)
	ficha(persona)["vezes"] = int(ficha(persona)["vezes"]) + 1
	aqui()["ultimo"] = Jogo.dia
	_gritou = false
	gente.append(l)
	return l


func chamar_arruaceiro(persona := "") -> Arruaceiro:
	var a := Arruaceiro.entrar(loja, persona)
	gente.append(a)
	return a


## `plano`: um de bigode.json (vazio = ele escolhe). `estrago`: o que ele deixa, no plano "aprontar".
func chamar_bigode(plano := "", disfarce := "", estrago := "") -> Bigode:
	var b := Bigode.entrar(loja, plano, disfarce, estrago)
	gente.append(b)
	return b


func chamar_ponta(id := "") -> PontaBigode:
	var b := PontaBigode.entrar(loja, id)
	gente.append(b)
	return b


func chamar_golpe(id := "") -> GolpeBigode:
	var g := GolpeBigode.comecar(loja, id)
	gente.append(g)
	return g


## Fim do dia, viagem pra outra loja: ninguém fica pra trás e o que estava na mão de alguém volta pro chão.
func limpar() -> void:
	for g in gente:
		if is_instance_valid(g) and g.has_method("desfazer"):
			g.desfazer()
	gente.clear()
	for e in estragos:
		if is_instance_valid(e):
			e.desfazer()
	estragos.clear()


# --- Quem está olhando ----------------------------------------------------------------------------

func _ve(de: Vector3, frente: Vector3, ate: Vector3, longe: float, abre := 0.25) -> bool:
	var d := (ate - de) * Vector3(1, 0, 1)
	if d.length() > longe or absf(ate.y - de.y) > 1.8:
		return false
	if d.length() > 0.8 and frente.dot(d.normalized()) < abre:
		return false
	var q := PhysicsRayQueryParameters3D.create(de + Vector3(0, 1.2, 0), ate + Vector3(0, 1.1, 0), 1)
	q.exclude = [loja.jogador.get_rid()]
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.is_empty() or r["collider"] is Cliente or r["collider"] is Funcionario


func _jogador_ve(l: Node3D) -> bool:
	var j := loja.jogador
	return j.is_inside_tree() and _ve(j.global_position, Golpe.frente(j), l.global_position, 7.0, 0.35)


## Alguém que faria alguma coisa está de olho nele agora?
func olhando_pra(l: Node3D) -> bool:
	return _jogador_ve(l) or vigia_que_ve(l) != null


## 0 a 1: quanto ele se sente observado (o espelho e a câmera também incomodam).
func quanto_olham(l: Node3D) -> float:
	if _jogador_ve(l) or vigia_que_ve(l) != null:
		return 1.0
	var s := 0.25 if gravando(l.global_position) else 0.0
	return s + (0.15 if tem_equipamento("espelho_curvo") else 0.0)


func vigia_que_ve(l: Node3D) -> Vigia:
	for f in loja.funcionarios_nos:
		if f is Vigia and f.visible and f.enxerga(l):
			return f
	return null


func quem_perto(p: Vector3, raio: float) -> bool:
	return loja.jogador.global_position.distance_to(p) < raio or loja.funcionarios_nos.any(func(f): return is_instance_valid(f) and f.visible and f.global_position.distance_to(p) < raio * 0.7)


# --- Equipamento agindo ---------------------------------------------------------------------------

func _pecas(id: String) -> Array:
	return loja.pecas.filter(func(o): return is_instance_valid(o) and o is PecaSeguranca and o.id_peca == id and not o.pifada())


func gravando(p: Vector3) -> bool:
	return _pecas("camera_seguranca").any(func(c): return c.filma(p))


func piscar_cameras(p: Vector3) -> void:
	for c in _pecas("camera_seguranca"):
		if c.filma(p):
			c.disparar(3.0)
			Visuais.tocar_em("camera_troca", c.global_position, 0.0)


## A antena apita quando algo sai pela porta sem passar no caixa.
func passou_na_antena(l: Ladrao) -> bool:
	if l.saque.is_empty() or l.global_position.distance_to(loja.porta_entrada) > 0.9:
		return false
	return not _pecas("antena_porta").is_empty()


func tocar_alarme(onde: Vector3, _quem: Node) -> void:
	for o in _pecas("alarme_loja") + _pecas("antena_porta"):
		o.disparar(6.0)
	Visuais.tocar_em("alarme_loja", onde, 2.0)
	for c in loja.clientes:
		if is_instance_valid(c) and randf() < 0.4:
			c.falar(Dados.t("seg_cliente_alarme"), 2.0, "surpreso")


# --- O que aconteceu ------------------------------------------------------------------------------

## Pegou. Quem viu, grita: o vigia parte pra cima, um freguês atento aponta, e com alarme e câmera a sirene toca na hora.
func pegaram(l: Ladrao) -> void:
	if l.gravado and not _pecas("alarme_loja").is_empty():
		get_tree().create_timer(1.2).timeout.connect(func():
			if is_instance_valid(l) and not l.saque.is_empty():
				tocar_alarme(l.global_position, l)
				l.descobrir())
		return
	var perto := loja.clientes.filter(func(c): return is_instance_valid(c) and c.estado in ["esperando", "comendo", "fila", "balcao", "grupo"] and c.global_position.distance_to(l.global_position) < 4.5)
	if not perto.is_empty() and randf() < 0.55:
		var c: Cliente = perto.pick_random()
		get_tree().create_timer(0.9).timeout.connect(func():
			if is_instance_valid(c) and is_instance_valid(l) and not l.saque.is_empty():
				c.falar(Dados.t("seg_cliente_viu_%d" % (1 + randi() % 3), {"coisa": l.saque.get("nome", "")}), 4.0, "surpreso"))


func desistiu(l: Ladrao) -> void:
	Acontecimentos.registrar("furto_desistiu", {"persona": l.persona, "nome": l.nome()})


func espantado(l: Ladrao, como: String) -> void:
	Acontecimentos.registrar("furto_evitado", {"persona": l.persona, "nome": l.nome(), "como": como})
	Progressao.ganhar("vigiar")


func derrubou(l: Ladrao, quem: Node) -> void:
	Acontecimentos.registrar("ladrao_derrubado", {"persona": l.persona, "nome": l.nome(), "coisa": l.saque.get("nome", ""),
		"quem": "jogador" if quem is Jogador else "equipe"}, Acontecimentos.testemunhas(loja, l.global_position))
	Progressao.ganhar("vigiar", 1, "", 8.0 if quem is Jogador else 4.0)
	_aplaudir(l.global_position)


func recuperou(_l: Ladrao, _s: Dictionary) -> void:
	Jogo.contar("furtos_recuperados", 1)


func pegou_ladrao(l: Ladrao, quem: String) -> void:
	var f := ficha(l.persona)
	f["pego"] = int(f["pego"]) + 1
	f["ate"] = Jogo.dia + int(cfg()["ficha_dias"]) * (1 + int(f["pego"]) / 2)
	Acontecimentos.registrar("ladrao_pego", {"persona": l.persona, "nome": l.nome(), "quem": quem}, Acontecimentos.testemunhas(loja, l.global_position))
	Jogo.contar("ladroes_pegos", 1)
	Progressao.ganhar("pegar_ladrao")
	Visuais.tocar_em("comemoracao", l.global_position, -6.0)
	_aplaudir(l.global_position)


func _aplaudir(onde: Vector3) -> void:
	for c in loja.clientes:
		if is_instance_valid(c) and c.global_position.distance_to(onde) < 9.0 and randf() < 0.5:
			c.paciencia = minf(c.paciencia + c.paciencia_max * 0.12, c.paciencia_max)
			c.falar(Dados.t("seg_cliente_palmas_%d" % (1 + randi() % 3)), 2.6, "feliz")


## Virou a esquina com o que é seu.
func escapou_com(l: Ladrao, s: Dictionary) -> void:
	Saque.perder(s)
	var f := ficha(l.persona)
	f["escapou"] = int(f["escapou"]) + 1
	var fato := {"persona": l.persona, "nome": l.nome(), "coisa": s.get("nome", ""), "valor": float(s.get("valor", 0.0)), "gravado": l.gravado}
	Acontecimentos.registrar("roubo", fato)
	Jogo.contar("roubos", 1)
	if l.gravado:
		(aqui()["gravacoes"] as Array).append({"dia": Jogo.dia + 1, "persona": l.persona, "coisa": s.get("nome", ""),
			"valor": roundf(float(s.get("valor", 0.0)) * float(cfg()["recupera_gravado"]))})
	Eventos.avisar(Dados.t("seg_levou_gravado" if l.gravado else "seg_levou", {"coisa": s.get("nome", "")}), "ruim")


func saiu_sem_nada(_i: Intruso) -> void:
	pass


func comecou_bagunca(a: Arruaceiro) -> void:
	Acontecimentos.registrar("bagunca", {"persona": a.persona})


func acabou_bagunca(a: Arruaceiro, como: String) -> void:
	Acontecimentos.registrar("bagunca_fim", {"persona": a.persona, "como": como}, Acontecimentos.testemunhas(loja, a.global_position))
	if como == "cansou":
		Jogo.penalizar_reputacao(0.03)
	else:
		Progressao.ganhar("vigiar")
		_aplaudir(a.global_position)
