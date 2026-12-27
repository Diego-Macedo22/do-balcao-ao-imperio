extends Node
## Caça-defeito: aperta tudo ao acaso. Uso: -- <ramo> <semente> <segundos> [dia]; semente ímpar joga por toque e com equipe,
## múltipla de 3 começa do dia 1 com as aulas. Rode com outro XDG_DATA_HOME pra não mexer na sua configuração.
var loja: Loja
var rng := RandomNumberGenerator.new()
var hist: Array = []
var NAO := ["quit", "Sair do jogo"]

func anota(s: String) -> void:
	hist.append(s); print("· ", s)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	rng.seed = int(a[1]); seed(int(a[1]))
	Jogo.caminho_save = "user://macaco_%s_%s.json" % [a[0], a[1]]
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Jogo.novo_jogo("mina", false, a[0])
	Jogo.controles_toque = 1 if int(a[1]) % 2 else 2
	if int(a[1]) % 3 != 0:
		Jogo.tutorial_feito = true
		Jogo.dia = int(a[3]) if a.size() > 3 else 6
		Jogo.dinheiro = 90000.0; Jogo.nivel = 12
		if int(a[1]) % 2:
			for f in ["cozinheiro", "atendente", "garcom", "zelador", "gerente", "entregador"]:
				Jogo.contratar(Jogo.gerar_candidato(rng, f))
	else:
		Dados.config["tutorial"] = true
	Jogo.iniciar_dia()
	loja = Negocio.nova_loja(); add_child(loja)
	for i in 10: await get_tree().process_frame
	var t0 := Time.get_ticks_msec(); var n := 0
	while Time.get_ticks_msec() - t0 < int(a[2]) * 1000:
		n += 1
		await _age()
		for i in rng.randi_range(1, 25): await get_tree().process_frame
		if not is_instance_valid(loja): print("LOJA SUMIU"); break
	print("FIM macaco ", a, " ações ", n, " dia ", Jogo.dia, " fase ", Jogo.fase, " atendidos ", Jogo.contadores.get("atendidos", 0))
	get_tree().quit()

func _age() -> void:
	var j := loja.jogador
	if get_tree().paused and rng.randf() < 0.1: get_tree().paused = false
	var bts := get_tree().root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion() and not b.text in [Dados.t("menu_sair"), Dados.t("pausa_menu"), Dados.t("pausa_sair")])
	var k := rng.randf()
	if loja.tem_tela_aberta() and rng.randf() < 0.12:
		anota("fecha tela")
		var e2 := InputEventAction.new(); e2.action = "pausa"; e2.pressed = true; Input.parse_input_event(e2); await get_tree().process_frame; var f2 := e2.duplicate(); f2.pressed = false; Input.parse_input_event(f2); return
	if Jogo.fase == "fechando" and rng.randf() < 0.05:
		anota("encerra o dia"); loja.clientes.map(func(c): c.paciencia = -99.0 if is_instance_valid(c) else 0.0); loja.encerrar_dia(); return
	if Jogo.fase == "fechada" and rng.randf() < 0.05 and not loja.tem_tela_aberta() and loja.modo_obra == null:
		anota("abre a loja"); loja.porta.interagir(j); return
	if rng.randf() < 0.01 and Jogo.fase in ["aberta", "fechando"] and j.moto == null:
		var foi: bool = j.global_position.x < 100.0
		anota("vai pra longe" if foi else "volta pra loja")
		j.global_position = Vector3(150, 0.5, 190) if foi else loja.porta_entrada + Vector3(0, 0.2, -1.5)
		return
	if rng.randf() < 0.004 and not get_tree().paused:
		anota("salva e recarrega"); Jogo.salvar(); loja.queue_free(); await get_tree().process_frame; await get_tree().process_frame
		anota("carregou %s" % Jogo.carregar()); loja = Negocio.nova_loja(); add_child(loja)
		for i in 5: await get_tree().process_frame
		return
	if rng.randf() < 0.05 and Jogo.ramo == "lanchonete":
		for c in loja.clientes.duplicate():
			if is_instance_valid(c) and c.pedido != null and c.estado in ["esperando", "balcao"]:
				if c.pedido.responsavel == "": c.interagir(j)
				if c.pedido.responsavel == "": continue
				anota("serve %s" % c.name)
				c.receber_lanche({"tipo": "lanche", "ingredientes": c.pedido.esperado(Dados.ramo(Jogo.ramo)), "pontos_carne": ["ponto"], "fritas": "ponto" if c.pedido.fritas else "", "bebida": c.pedido.bebida, "extra": c.pedido.extra, "numero": c.numero}, 1.0)
				return
	if loja.modo_obra != null and rng.randf() < 0.04:
		anota("sai da obra")
		if loja.modo_obra.has_method("sair"): loja.modo_obra.sair()
		return
	if k > 0.72 and k < 0.80 and loja.professor() != null and rng.randf() < 0.1:
		anota("pula aula"); loja.professor().pular_tutorial(); return
	if k < 0.34 and not bts.is_empty():
		var b: Button = bts[rng.randi() % bts.size()]
		anota("botão %s '%s' em %s" % [b.name, b.text.left(30), b.get_parent().get_parent().name])
		if b.toggle_mode: b.button_pressed = not b.button_pressed
		b.pressed.emit()
	elif k < 0.72 and not loja.tem_tela_aberta():
		var alvos: Array = loja.pecas.filter(func(o): return is_instance_valid(o)) + loja.clientes + loja.dinheiros + loja.pratos_na_mesa + loja.sujeiras + [loja.porta]
		alvos = alvos.filter(func(o): return is_instance_valid(o) and o is Node3D)
		if alvos.is_empty(): return
		var o: Node3D = alvos[rng.randi() % alvos.size()]
		j.global_position = o.global_position + Vector3(rng.randf_range(-1.2, 1.2), 0.1, rng.randf_range(-1.2, 1.2)); j.global_position.y = 0.1
		if o.has_method("interagir"):
			var antes := str(j.segurando.get("tipo", ""))
			o.call("interagir", j)
			anota("interagir %s %s (mão %s)" % [o.name, o.get("id_peca"), antes])
	elif k < 0.78 and not loja.tem_tela_aberta():
		anota("soltar"); j.soltar_item()
	elif k < 0.80 and not loja.tem_tela_aberta():
		anota("mover"); j.mover()
	elif k < 0.90:
		var p := Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720)); var q := Vector2(rng.randf_range(0, 1280), rng.randf_range(0, 720))
		anota("arrasto %s %s" % [p.round(), q.round()])
		_bt(p, true); await get_tree().process_frame
		for i in 5:
			var m := InputEventMouseMotion.new(); m.position = p.lerp(q, (i + 1) / 5.0); m.global_position = m.position; m.relative = (q - p) / 5.0; m.button_mask = MOUSE_BUTTON_MASK_LEFT
			get_viewport().push_input(m, true); await get_tree().process_frame
		_bt(q, false)
	elif k < 0.985:
		var acoes := InputMap.get_actions().filter(func(x): return not str(x).begins_with("ui_") and not str(x).begins_with("spatial"))
		var e := InputEventAction.new(); e.action = acoes[rng.randi() % acoes.size()]; e.pressed = true
		anota("ação %s" % e.action)
		Input.parse_input_event(e); await get_tree().process_frame
		var f := e.duplicate(); f.pressed = false; Input.parse_input_event(f)
	elif Jogo.fase == "aberta" and not loja.tem_tela_aberta():
		anota("pula pro fim do dia"); loja.tempo_dia = Ritmo.duracao_dia() * 0.98

func _bt(p: Vector2, sim: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = sim; e.position = p; e.global_position = p; e.button_mask = MOUSE_BUTTON_MASK_LEFT if sim else 0
	get_viewport().push_input(e, true)
