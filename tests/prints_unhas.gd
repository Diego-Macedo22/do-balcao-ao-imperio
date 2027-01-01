extends "res://tests/caso.gd"
## Fotos da manicure: um serviço com o mouse de verdade, uma foto por passo na primeira unha (as outras já aparecem prontas).
## xvfb-run -a -s "-screen 0 1600x900x24" godot --fixed-fps 60 --resolution 1280x720 --rendering-method gl_compatibility \
##   res://tests/prints_unhas.tscn -- <pasta> _fotos <servico>[:semente[:feitos[:unha]]] ...

var robo: RoboOficina
var pasta := ""
var _casos: Array = []


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args())
	pasta = a.pop_front()
	a.erase("_fotos")
	_casos = a
	super()


func provas() -> Array:
	return [_fotos]


## Sem placa de vídeo cada quadro custa caro: só desenha na hora da foto.
func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	RenderingServer.render_loop_enabled = false


func _fotos() -> void:
	for caso: String in _casos:
		var x := caso.split(":")
		var l := await nova_loja("salao", 25) as LojaVarejo
		robo = RoboOficina.new()
		l.add_child(robo)
		Servicos.estado()["feitos"] = {"manicure": int(x[2]) if x.size() > 2 else 0}
		var t := Servicos.criar(x[0], 0.0)
		t["unhas"] = PedidoUnhas.avulso(x[0], int(x[1]) if x.size() > 1 else 1)
		l.process_mode = Node.PROCESS_MODE_DISABLED
		if x.size() > 4:  # com os equipamentos comprados
			for id in ["carrinho_lixadeira", "coletor_coluna"]:
				var o := ObjetoLoja.new()
				o.id_peca = id
				l.add_child(o)
				l.pecas.append(o)
		var b := l.bancada_servico("corte_cabelo")
		b.process_mode = Node.PROCESS_MODE_ALWAYS
		robo.process_mode = Node.PROCESS_MODE_ALWAYS
		var tela := b.abrir(null, t)
		tela.process_mode = Node.PROCESS_MODE_ALWAYS
		robo.tela = tela
		var p := tela.unhas
		var r := RoboUnhas.new(robo, p)
		if x.size() > 4 and x[4] == "tip":
			p.opcoes["tecnica"] = 1
		await robo.q(6)  # as fotos do pedido se desenham
		RenderingServer.render_loop_enabled = false
		await robo.q(40)
		await foto(x[0] + "_0")
		var vistos := {}
		r.no_meio = func(passo: String):
			if not vistos.has(passo):
				vistos[passo] = true
				await foto("%s_%d_%s" % [x[0], vistos.size(), passo])
		var k := int(x[3]) if x.size() > 3 else 1
		if k > 0:
			p.ir_para(k)
			await robo.q(50)
		while r.vivo():
			var f := PedidoUnhas.falta_da_unha(p.unhas[k], p.pedido["alvo"][k], p.pedido)
			if f.is_empty() and p.atual >= 0:
				break
			f = r.falta()
			if f.is_empty():
				break
			if p.atual < 0 and int(f["unha"]) >= 0:  # acabou a pele: vai pra unha das fotos
				p.ir_para(k)
				await robo.q(50)
				continue
			await r.passo()
			await robo.q(16)
			if r.passos[-1] in ["enfeite", "pele_solta"]:
				await r.no_meio.call(r.passos[-1])
		await robo.q(20)
		await foto(x[0] + "_8_pronta")
		for i in p.unhas.size():
			if i != k:
				var u: UnhaViva = p.pedido["alvo"][i].copiar()
				for q in ["borda", "larg", "cuticula", "peles", "tinta", "mapa", "ponta", "enfeite"]:
					p.unhas[i].set(q, u.get(q))
				p.unhas[i].tudo_sujo()
				p._mexeu(i)
		p._mao_dele.atualizar()
		for m in p.manchas:
			m["q"] = 0.0
		p._mao_dele.pintar_manchas()
		p._contar()
		await r.atender()
		await robo.q(10)
		await r.clicar(p._bt_pronto)
		await robo.q(75)
		await foto(x[0] + "_9_fim")
		await robo.espera(2.0)
		RenderingServer.render_loop_enabled = true
		await robo.espera(0.1)
		await foto(x[0] + "_9_resultado")
		RenderingServer.render_loop_enabled = true
		l.fechar_tela()
		l.queue_free()
		await get_tree().process_frame
