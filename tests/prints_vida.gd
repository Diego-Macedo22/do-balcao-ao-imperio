extends "res://tests/prints_mundo_vivo.gd"
## Fotos da cidade viva: trânsito, gente, bichos, praia, pátio e drive-thru.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 60 --rendering-method gl_compatibility res://tests/prints_vida.tscn -- pasta parte[,parte] [ramo]
## (os quadros entre uma foto e outra não são desenhados: precisa do --fixed-fps)


func v() -> VidaCidade:
	return l.vida


func viver(segundos: float) -> void:
	for k in int(segundos * 60.0):
		await get_tree().process_frame


func _no(q: Vector2, y := 0.2) -> Vector3:
	return MapaCidade.para_o_mundo(q, l, y)


## A frota inteira e o povo todo em fila, bem de perto.
func _elenco() -> void:
	await olhar(Vector3(-3, 0, 16), Vector3(-3, 0.5, 26))
	v().set_process(false)
	var m := v().multidao
	RenderingServer.render_loop_enabled = true
	var inv := v().transform.affine_inverse()
	m.comecar()
	var i := 0
	for id: String in MalhasVida.veiculos:
		m.por("carro_" + id, inv * Transform3D(Basis(Vector3.UP, 0.7), Vector3(-10.0 + i * 2.5, Cidade.ALTURA_RUA, 23.0)), Color(0.4, 0.3, float([0, 3, 4, 0, 6, 7, 5][i]), 0))
		m.por("carro_longe", inv * Transform3D(Basis(Vector3.UP, 0.7), Vector3(-14.0 + i * 3.5, Cidade.ALTURA_RUA, 28.0)), Color(0.4, 0.3, float(i), 8))
		i += 1
	i = 0
	for id: String in MalhasVida.gente:
		if i < 16:
			m.por(id, inv * Transform3D(Basis(Vector3.UP, PI * 0.1), Vector3(-9.0 + i * 0.75, Cidade.ALTURA_RUA, 20.4)), Color(1.2, 1.0 if i < 5 else 0.0, float([0, 0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 0, 1, 2][i]) + 0.98 * float(i > 4), 0))
			m.por("longe", inv * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-9.0 + i * 0.75, Cidade.ALTURA_RUA, 21.4)), Color(1.2, 1.0, 0, float(MalhasVida.linha[id])))
		i += 1
	for k in 6:
		m.por("cachorro", inv * Transform3D(Basis(Vector3.UP, 0.9), Vector3(-6.4 + k * 0.7, Cidade.ALTURA_RUA, 18.9)), Color(1.2, float(k == 0), float(k) + 0.98 * float(k > 0), float(k)))
		m.por("gato", inv * Transform3D(Basis(Vector3.UP, 0.9), Vector3(-2.0 + k * 0.6, Cidade.ALTURA_RUA, 18.9)), Color(1.2, float(k == 0), float([0, 1, 2, 3, 4, 0][k]) + 0.98 * float(k > 0), float(k)))
	m.fechar()
	await foto("elenco")
	v().set_process(true)


func _rua() -> void:
	await olhar(Vector3(9, 0, 11.5), Vector3(-30, 0.6, 21))
	await viver(9.0)
	l.hud.visible = false
	await foto("rua_1")
	print(v().contas())
	await viver(5.0)
	await foto("rua_2")
	await olhar(Vector3(-9, 0, 11.5), Vector3(36, 0.4, 19))
	await viver(4.0)
	await foto("rua_3")


func _rotatoria() -> void:
	await olhar(_no(Vector2(20, 214)), _no(Vector2(41, 240), 0.0))
	await viver(12.0)
	await foto("rotatoria_1")
	await viver(4.0)
	await foto("rotatoria_2")
	print(v().contas(), " buzinas ", v().transito.buzinas)


## De dia e de noite, na altura dos olhos, com gente por perto.
func _calcada() -> void:
	l.hud.visible = false
	await olhar(Vector3(11, 0, 12.4), Vector3(-20, 0.7, 11.4))
	await viver(6.0)
	await foto("calcada_1")
	await viver(5.0)
	await foto("calcada_2")
	await olhar(_no(Vector2(-52, 214)), _no(Vector2(-74, 232), 0.6))
	await viver(8.0)
	await foto("zebra_1")
	await viver(3.0)
	await foto("zebra_2")


func _noite() -> void:
	l.hud.visible = false
	l.tempo_dia = 0.985 * Ritmo.duracao_dia()
	await olhar(Vector3(11, 0, 12.4), Vector3(-20, 0.9, 17))
	await viver(6.0)
	await foto("noite_1")
	await viver(4.0)
	await foto("noite_2")


func _cena(tipos: Array, periodo_do_dia: float, nome: String, dist := 5.5, alto := 0.7) -> void:
	l.hud.visible = false
	l.tempo_dia = periodo_do_dia * Ritmo.duracao_dia()
	await quadros(3)
	for t: String in tipos:
		for a in v().praia.ancoras:
			if a["tipo"] == t and absf(a["p"].x) < 330.0:
				var de: Vector2 = a["p"] + Vector2(0.55, 0.85).normalized() * dist
				await olhar(_no(de, v().altura(de)), _no(a["p"], v().altura(a["p"]) + alto))
				v().praia.limpar()
				v().praia._montar(a, {"luau": "luau"}.get(nome, t))
				for k in 110:
					v()._tempo = 9.0  # ninguém troca a cena no meio da foto
					await get_tree().process_frame
				await foto("%s_%s" % [nome, t])
				break


func _praia1() -> void:
	await _cena(["guarda_sol", "familia", "roda"], 0.4, "praia")


func _praia2() -> void:
	await _cena(["quadra"], 0.4, "praia", 11.0)
	await _cena(["altinha", "cachorro"], 0.4, "praia", 7.0)


func _praia3() -> void:
	await _cena(["carrinho", "quiosque", "mar"], 0.4, "praia", 7.0)
	await _cena(["banco"], 0.4, "praia", 4.0)


func _praia4() -> void:
	await _cena(["roda"], 0.985, "luau", 5.0)
	await _cena(["casal"], 0.86, "tarde", 5.0)
	l.tempo_dia = 0.45 * Ritmo.duracao_dia()
	await olhar(_no(Vector2(60, -14)), _no(Vector2(20, -70), 0.0))
	v().recomecar()
	await viver(1.0)
	await foto("orla_dia")
	print(v().contas())


func _pet() -> void:
	l.hud.visible = false
	l.colocar_peca({"id": "bebedouro_pet", "pos": [3.0, 0, 5.6], "rot": 180})
	l.colocar_peca({"id": "casinha_pet", "pos": [1.6, 0, 5.4], "rot": 180})
	var b := v().bichos.novo("cachorro")
	b.pos = v().no_mapa(Vector3(3.1, 0, 4.75))
	b.y = 0.2
	b.estado = Bicho.PARADO
	b.t = 90.0
	b.giro = PI
	b.pose_alvo = Bicho.CHEIRA
	await olhar(Vector3(1.4, 0, 2.6), Vector3(2.4, 0.4, 5.5))
	await viver(2.0)
	await foto("pet")
