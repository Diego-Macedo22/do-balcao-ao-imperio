class_name Lixeira
extends ObjetoLoja
## Lixeira da cozinha: carne queimada, carne sobrando e lanche errado vão pra cá.
## A tampa abre quando joga alguma coisa (no modelo da Marin, a peça "tampa" com pivô na dobradiça).

const ACEITA := ["carne", "lanche", "fritas", "batata_palito", "bebida"]

var _tampa: Node3D
var _pedal: Node3D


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
	if str(j.segurando.get("tipo", "")) in ACEITA:
		return Dados.t("acao_jogar_lixo")
	return ""


func interagir(j: Jogador) -> void:
	if not str(j.segurando.get("tipo", "")) in ACEITA:
		return
	j.esvaziar_mao()
	jogar_fora()


## Abre a tampa, cai lá dentro, fecha (jogador ou cozinheiro).
func jogar_fora() -> void:
	Visuais.tocar("lixo")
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
