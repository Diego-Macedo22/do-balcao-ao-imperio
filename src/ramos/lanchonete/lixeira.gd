class_name Lixeira
extends ObjetoLoja
## Lixeira da cozinha: carne queimada, carne sobrando e lanche errado vão pra cá.
## A tampa abre quando joga alguma coisa (no modelo da Marin, a peça "tampa" com pivô na dobradiça).

const ACEITA := ["carne", "lanche", "fritas", "batata_palito", "bebida", "copo", "extra", "pizza", "asinhas", "pastel_cru", "embalagem", "lixo_praia"]

var _tampa: Node3D
var _pedal: Node3D
var itens := 0  # quanto lixo já tem no saco
var _saco: Node3D  # o saco amarrado aparecendo em cima quando enche


func capacidade() -> int:
	return int(Dados.cfg("lixeira_capacidade", 10))


func cheia() -> bool:
	return itens >= capacidade()


func preparar() -> void:
	_pedal = visual.find_child("pedal", true, false) as Node3D
	var dobradica := visual.find_child("dobradica", true, false) as Node3D
	if dobradica != null and visual.find_child("tampa_topo", true, false) != null:
		# lixeira nova da Marin: a tampa vem em três peças soltas; vão pra um pivô na dobradiça
		var piv := Node3D.new()
		piv.name = "PivoTampa"
		piv.position = dobradica.position
		dobradica.get_parent().add_child(piv)
		for nome in ["tampa", "tampa_topo", "puxador"]:
			var peca := visual.find_child(nome, true, false) as Node3D
			if peca != null:
				var xf := peca.transform
				peca.get_parent().remove_child(peca)
				piv.add_child(peca)
				peca.transform = Transform3D(xf.basis, xf.origin - piv.position)
		_tampa = piv
		return
	_tampa = visual.find_child("tampa", true, false) as Node3D
	if _tampa == null:
		# placeholder: tampa com a dobradiça atrás
		_tampa = Node3D.new()
		_tampa.name = "tampa"
		_tampa.position = Vector3(0, tamanho.y, -tamanho.z / 2.0)
		var mi := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(tamanho.x + 0.02, 0.04, tamanho.z + 0.02)
		mi.mesh = m
		mi.material_override = Visuais.material(Color("#2F5E44"))
		mi.position = Vector3(0, 0.02, tamanho.z / 2.0)
		_tampa.add_child(mi)
		visual.add_child(_tampa)


func acao(j: Jogador) -> String:
	if j.segura("aspirador"):
		var n := int(j.segurando.get("po", 0))
		if n == 0:
			return ""
		return "!" + Dados.t("acao_lixeira_cheia") if cheia() else Dados.t("asp_esvaziar", {"n": n, "t": Aspirador.capacidade()})
	if cheia():
		if j.mao_vazia():
			return Dados.t("acao_tirar_saco")
		if str(j.segurando.get("tipo", "")) in ACEITA:
			return "!" + Dados.t("acao_lixeira_cheia")
		return ""
	if str(j.segurando.get("tipo", "")) in ACEITA:
		return Dados.t("acao_jogar_lixo")
	return ""


func interagir(j: Jogador) -> void:
	if j.segura("aspirador"):
		var a := Aspirador.do_jogador(j)
		if a != null and a.po() > 0 and not cheia():
			a.esvaziar()
			jogar_fora()  # o copo inteiro vira um punhado só no saco
		return
	if cheia():
		if j.mao_vazia():
			j.segurar(tirar_saco())
		return
	if not str(j.segurando.get("tipo", "")) in ACEITA:
		return
	itens += maxi(LixoAreia.na_mao(j.segurando).size() - 1, 0)  # o punhado da praia enche mais
	var item := j.esvaziar_mao()
	if loja is LojaQuiosque:
		(loja as LojaQuiosque).copos.devolver(item)
	jogar_fora()


## Tira o saco cheio (jogador ou zelador) e põe um vazio.
func tirar_saco() -> Dictionary:
	itens = 0
	if _saco != null:
		_saco.queue_free()
		_saco = null
	Visuais.tocar("lixo", -4.0)
	var tw := create_tween()
	tw.tween_property(_tampa, "rotation:x", -1.3, 0.12)
	tw.tween_interval(0.3)
	tw.tween_property(_tampa, "rotation:x", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return {"tipo": "saco_lixo"}


func _mostrar_saco() -> void:
	if _saco != null:
		return
	_saco = Ferramentas.modelo("saco_lixo")
	_saco.scale = Vector3.ONE * 0.55
	_saco.position = Vector3(0, tamanho.y - 0.12, 0)
	add_child(_saco)
	_saco.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_saco, "scale", Vector3.ONE * 0.55, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Eventos.avisar(Dados.t("aviso_lixeira_cozinha_praia" if loja is LojaQuiosque else "aviso_lixeira_cheia"))


## Abre a tampa, cai lá dentro, fecha (jogador ou cozinheiro).
func jogar_fora() -> void:
	Visuais.tocar("lixo")
	itens += 1
	if cheia():
		_mostrar_saco()
	if _pedal != null:  # o pé pisa no pedal
		var y0 := _pedal.position.y
		var tp := _pedal.create_tween()
		tp.tween_property(_pedal, "position:y", y0 - 0.02, 0.08)
		tp.tween_interval(0.4)
		tp.tween_property(_pedal, "position:y", y0, 0.15)
	var tw := create_tween()
	tw.tween_property(_tampa, "rotation:x", -1.3, 0.12)
	tw.tween_interval(0.35)
	tw.tween_property(_tampa, "rotation:x", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
