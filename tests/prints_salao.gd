extends Node
## Fotos do salão: xvfb-run -a godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_salao.tscn -- <pasta> <planta|estacoes|minis|gente> [serviços...]

var pasta := ""
var loja: LojaVarejo
var robo: RoboOficina
var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	RenderingServer.render_loop_enabled = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	Dados.config["tutorial"] = false
	Laboratorio.save = "user://prints_salao_lab.json"
	Laboratorio.comecar("salao")
	if a[1] == "planta":
		Jogo.layout["pecas"] = (Dados.layout_inicial("salao")["plantas"][int(a[2]) if a.size() > 2 else 0] as Array).duplicate(true)
		Jogo.layout["ampliacao"] = int(a[2]) if a.size() > 2 else 0
	loja = Negocio.nova_loja() as LojaVarejo
	add_child(loja)
	robo = RoboOficina.new()
	add_child(robo)
	cam = Camera3D.new()
	add_child(cam)
	await robo.q(20)
	await call(a[1], a.slice(2))
	get_tree().quit()


func olhar(de: Vector3, para: Vector3, fov := 60.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(de, para)
	cam.make_current()


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true  # sem desenhar entre uma foto e outra: rode com --fixed-fps 60
	await robo.q(5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


## A loja pronta, com as prateleiras cheias, de dois cantos, cada expositor de perto e a fachada.
func planta(_x: Array) -> void:
	CmdGerais.encher(loja)
	await robo.q(10)
	var r := loja.retangulo_lote()
	var c := r.get_center()
	for k in 2:
		var de: Vector3 = [Vector3(r.position.x + 0.7, 2.6, r.end.y - 0.5), Vector3(r.end.x - 0.8, 2.2, -0.6)][k]
		olhar(de, Vector3(c.x, 0.5, 1.5) if k == 0 else Vector3(r.position.x, 0.6, 3.0), 72.0)
		await foto("loja%d" % k)
	for p: Node3D in loja.pecas:  # os expositores de perto
		if p is Expositor:
			olhar(p.to_global(Vector3(0.5, 1.5, 2.0)), p.global_position + Vector3(0, 0.8, 0), 50.0)
			await foto("expo_%s" % p.get("id_peca"))
	olhar(Vector3(c.x, 2.4, r.end.y + 9.0), Vector3(c.x, 1.8, r.end.y))
	await foto("frente")


## Cada estação e cada móvel novo num fundo liso.
func estacoes(so: Array) -> void:
	loja.process_mode = Node.PROCESS_MODE_DISABLED
	for f in DirAccess.get_files_at("res://assets/modelos/loja/salao"):
		var id := f.get_basename()
		if not f.ends_with(".glb") or (not so.is_empty() and not so.has(id)):
			continue
		var o := loja.colocar_peca({"id": id, "pos": [40, 0, 0], "giro": 0})
		if o == null:
			print("sem peça ", id)
			continue
		var t: Array = Dados.peca(id)["tamanho"]
		var m := maxf(float(t[0]), float(t[1]))
		olhar(Vector3(40 + 0.55 * m, float(t[1]) * 0.6 + 0.65 * m, 1.35 * m + 0.6), Vector3(40, float(t[1]) * 0.45, 0), 50.0)
		await foto("est_" + id)
		o.get_parent().remove_child(o)
		o.free()


## O meio de cada passo de cada serviço, com o robô já trabalhando nele.
func minis(so: Array) -> void:
	loja.process_mode = Node.PROCESS_MODE_DISABLED
	var b := loja.colocar_peca({"id": "cadeira_corte" if so.is_empty() else Servicos.estacao_de(so[0]), "pos": [40, 0, 0], "giro": 0}) as BancadaServico
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	for id: String in Servicos.do_ramo().keys():
		if not so.is_empty() and not so.has(id):
			continue
		var t := Servicos.criar(id, 0.3)
		for i in t["passos"].size():
			var u: Dictionary = t.duplicate(true)
			u["passos"] = [t["passos"][i]]
			robo.tela = b.abrir(null, u)
			robo.tela.process_mode = Node.PROCESS_MODE_ALWAYS
			await robo.espera(0.8)
			await foto("mini_%s_%d_a" % [id, i])
			robo.limite = 200.0
			robo.jogar()
			var quando := 0
			while robo.vivo() and robo.tela.palco.mini.progresso() < 0.55 and quando < 400:
				quando += 1
				await robo.q()
			await foto("mini_%s_%d_b" % [id, i])
			while robo.vivo() and quando < 1500:
				quando += 1
				await robo.q()
			await robo.espera(0.25)
			await foto("mini_%s_%d_c" % [id, i])
			loja.fechar_tela()
			await robo.q(5)


## Um freguês sentado em cada estação; os da cor saem com o cabelo novo (foto "cabelo").
func gente(so: Array) -> void:
	Jogo.funcionarios.clear()
	loja.abrir_loja()
	loja._proximo_cliente = 9999.0
	await robo.q(5)
	for e: String in Dados.construcao["pecas"].keys().filter(func(p): return Dados.peca(p).get("estacao", false) and (Dados.peca(p).get("ramos", []) as Array).has("salao") and p != Higiene.ESTACAO):
		if not so.is_empty() and not so.has(e):
			continue
		for c in loja.clientes.duplicate():
			loja.clientes.erase(c)
			c.free()
		for p in loja.pecas.duplicate():
			if is_instance_valid(p) and p is BancadaServico:
				loja.pecas.erase(p)
				p.get_parent().remove_child(p)
				p.free()
		Jogo.layout["pecas"] = (Jogo.layout["pecas"] as Array).filter(func(x): return not Dados.peca(x["id"]).get("estacao", false))
		var d := {"id": e, "pos": [-3.2, 0, -1.2], "giro": 0}
		(Jogo.layout["pecas"] as Array).append(d)
		var b := loja.colocar_peca(d) as BancadaServico
		await robo.q(3)
		CmdOficina.chamar(loja, str(Servicos.da_estacao(e)[0]))
		var c := loja.clientes[-1] as ClienteServico
		c.paciencia = 9999.0
		c.paciencia_max = 9999.0
		for k in 1500:
			await robo.q()
			if c.sentado:
				break
		await robo.espera(0.5)
		var o := b.global_position
		olhar(o + Vector3(1.5, 1.7, 2.1), o + Vector3(0, 0.7, 0.3), 50.0)
		await foto("gente_" + e)
		olhar(o + Vector3(-2.3, 1.2, 0.6), o + Vector3(0, 0.7, 0.3), 50.0)
		await foto("gente_%s_lado" % e)
		if e == "cadeira_corte":  # o mesmo freguês, com cada penteado
			olhar(o + Vector3(1.5, 1.5, -0.9) if c._corpo_sentado == null else o + Vector3(1.1, 1.5, 1.9), o + Vector3(0, 0.95, 0.5), 42.0)
			await foto("gente_cabelo_antes")
			for x: String in ["chanel|liso", "juba|cachos", "black|crespo", "coque|liso", "duas_trancas|liso"]:
				Penteado.vestir(c._corpo_sentado if c._corpo_sentado != null else c._corpo, x)
				await foto("gente_cabelo_" + x.replace("|", "_"))


## A agenda de hoje na tela da estação.
func agenda(_x: Array) -> void:
	AgendaSalao.marcar(AgendaSalao.hoje()[0])
	loja.bancadas()[0].abrir(null)
	await robo.q(20)
	await foto("agenda")
