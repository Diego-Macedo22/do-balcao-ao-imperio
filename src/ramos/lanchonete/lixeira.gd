class_name Lixeira
extends ObjetoLoja
## Lixeira da cozinha: carne queimada, carne sobrando e lanche errado vão pra cá.
## A tampa abre quando joga alguma coisa (no modelo da Marin, a peça "tampa" com pivô na dobradiça).

const ACEITA := ["carne", "lanche", "fritas", "batata_palito"]

var _tampa: Node3D


func preparar() -> void:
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
	var tw := create_tween()
	tw.tween_property(_tampa, "rotation:x", -1.3, 0.12)
	tw.tween_interval(0.35)
	tw.tween_property(_tampa, "rotation:x", 0.0, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
