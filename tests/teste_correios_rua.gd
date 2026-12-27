extends "res://tests/caso.gd"
## Os Correios com a CIDADE LIGADA: a van sai e volta sem atravessar prédio, leva vassourada e volta pra vaga com a carga, os
## endereços das entregas têm chão e espaço em volta do dono, e a farda dos cargos aparece.
## godot --headless --fixed-fps 60 res://tests/teste_correios_rua.tscn [-- _nome_da_prova ...]

var loja: LojaCorreios


func provas() -> Array:
	return [_van, _voo, _enderecos, _farda]


func _abrir(rua := true) -> void:
	Dados.config["cidade"] = {"ligada": rua, "perto": 170.0}
	Jogo.novo_jogo("mina", false, "lanchonete", {"preparo": "pronta"})
	Jogo.dia = 12
	Jogo.tutorial_feito = true
	Jogo.dinheiro = 90000.0
	Jogo.nivel = 9
	Jogo.xp = Jogo.xp_do_nivel(9)
	Jogo.fase = "fechada"
	Jogo.iniciar_dia()
	var id: String = Imperio.terrenos().keys()[0]
	Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": "cor_bairro", "comecou": Jogo.dia, "pronto": Jogo.dia}}
	Imperio.inaugurar(id)
	Imperio.trocar(id)
	loja = Negocio.nova_loja()
	add_child(loja)
	await esperar(1.5)


func _pacote(selo := "serra") -> Dictionary:
	var p := Correio.receber(Correio.sortear(loja._rng, "meias", selo))
	Correio.embalar(p, "p", false, "bom", selo)
	return p


func _bate(forma: Shape3D, xf: Transform3D, fora: Array = [], mascara := 1) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.transform = xf
	q.collision_mask = mascara
	q.exclude = fora
	return loja.get_world_3d().direct_space_state.intersect_shape(q, 6).map(func(r): return "%s/%s" % [r["collider"].get_parent().name, r["collider"].name])


func _van() -> void:
	await _abrir()
	checar(is_instance_valid(loja.cidade), "a cidade está montada")
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(4.1, 1.1, 1.35)
	var ruins := {}
	var x := VanCorreio.VEM
	while x <= VanCorreio.VAI:
		for n in _bate(caixa, Transform3D(Basis(), Vector3(x, loja.altura_rua() + 1.0, VanCorreio.VAGA.z)), [loja.van.get_rid()]):
			ruins[n] = snappedf(x, 0.1)
		x += 0.5
	checar(ruins.is_empty(), "nada sólido no caminho da van %s" % ruins)
	var chao := loja.get_world_3d().direct_space_state
	var alturas := []
	for i in 14:
		var px := lerpf(VanCorreio.VEM, VanCorreio.VAI, i / 13.0)
		var r := chao.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(px, 3, VanCorreio.VAGA.z), Vector3(px, -3, VanCorreio.VAGA.z), 1, [loja.van.get_rid()]))
		alturas.append(snappedf(r["position"].y, 0.01) if not r.is_empty() else NAN)
	checar(alturas.all(func(a): return not is_nan(a) and absf(a - loja.altura_rua()) < 0.12), "a rua tem chão na altura das rodas, de esquina a esquina %s" % [alturas])
	Correio.por(_pacote(), "van", "serra")
	checar(loja.van.sair() == 1, "a van sai")
	checar(await ate(func(): return loja.van.estado == "fora", 20.0), "vira a esquina")
	checar(await ate(func(): return loja.van.parada(), 60.0), "e volta pra vaga")


func _voo() -> void:
	await _abrir()
	var p := _pacote()
	Correio.por(p, "van", "serra")
	var j := loja.jogador
	j.global_position = loja.van.global_position + Vector3(0, 0.05, -2.3)
	j.rotation.y = PI
	j.segurando = {"tipo": "vassoura"}
	await esperar(0.3)
	var cfg: Dictionary = Arremessaveis.cfg()["ferramentas"]["vassoura"]
	checar(Golpe.na_frente(j, cfg).any(func(r): return r[1] == loja.van), "a vassoura alcança a van")
	Golpe.acertar(j, "vassoura", cfg)
	checar(loja.van.has_meta("voando") and not loja.van.parada(), "a van sai voando")
	checar(loja.van.sair() == 0 and loja.van.acao(j) == "", "no ar ninguém despacha")
	await esperar(1.0)
	checar(loja.van._visual.global_position.y > 3.0, "sobe de verdade (%.1f m)" % loja.van._visual.global_position.y)
	checar(await ate(func(): return loja.van.parada(), 15.0), "volta de paraquedas")
	await esperar(0.2)
	checar(loja.van._visual.position.length() < 0.01 and loja.van._visual.visible and not loja.van._forma.disabled, "na mesma vaga, sólida")
	checar(p["onde"] == "van" and Correio.na_van() == 1, "com a carga dentro")
	checar(loja.van.sair() == 1, "e a rota sai normalmente")


func _enderecos() -> void:
	await _abrir()
	var corpo := CapsuleShape3D.new()
	corpo.radius = 0.28
	corpo.height = 1.4
	var l: Array = loja.entrega_local.enderecos().slice(0, 8)
	checar(l.size() >= 5, "tem endereço perto (%d)" % l.size())
	var espaco := loja.get_world_3d().direct_space_state
	for e: Dictionary in l:
		var pos: Vector3 = e["pos"]
		var livres := 0
		for k in 8:
			var a := TAU * k / 8.0
			var q := pos + Vector3(cos(a), 0, sin(a)) * 1.1
			var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 1.5, 0), q + Vector3(0, -1.5, 0), 1))
			if not r.is_empty() and _bate(corpo, Transform3D(Basis(), r["position"] + Vector3(0, 0.78, 0))).is_empty():
				livres += 1
		checar(livres >= 3, "%s a %d m: dá pra chegar no dono (%d de 8 lados)" % [e["id"], int(pos.length()), livres])


func _farda() -> void:
	await _abrir(false)
	for c in ["separador", "carteiro"]:
		var corpo := Funcionario.montar_corpo({"funcao": c, "sexo": "f", "id": "x", "nome": "Lia"})
		checar(corpo.name != "Placeholder" and corpo.find_child("Avental", true, false) != null, "%s tem corpo e farda" % c)
		corpo.free()
