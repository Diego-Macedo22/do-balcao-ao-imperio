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


## A loja pronta, com as prateleiras cheias, de três cantos.
func planta(_x: Array) -> void:
	var r := loja.retangulo_lote()
	var c := r.get_center()
	for k in 3:
		var de: Vector3 = [Vector3(r.end.x - 0.6, 3.0, r.end.y - 0.4), Vector3(r.position.x + 0.7, 2.6, r.end.y - 0.5), Vector3(r.end.x - 0.8, 2.2, -0.6)][k]
		olhar(de, Vector3(c.x, 0.5, 1.5) if k < 2 else Vector3(r.position.x, 0.6, 3.0), 72.0)
		await foto("loja%d" % k)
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
	var b := loja.colocar_peca({"id": "cadeira_corte", "pos": [40, 0, 0], "giro": 0}) as BancadaServico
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
