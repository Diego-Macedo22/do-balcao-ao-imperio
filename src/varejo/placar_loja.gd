class_name PlacarLoja
extends ObjetoLoja
## Placar eletrônico da loja: passa os jogos da rodada do campeonato inventado. Torcedor adora.

var _l: Label3D
var _t := 0.0
var _i := -1


func preparar() -> void:
	_l = Label3D.new()
	_l.font = Tema.fonte()
	_l.font_size = 40
	_l.pixel_size = 0.0021
	_l.width = 620
	_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_l.modulate = Color("#FFC93C")
	_l.outline_size = 0
	_l.position = Vector3(0, visual.position.y + tamanho.y / 2.0, tamanho.z / 2.0 + 0.012)
	add_child(_l)
	_passar()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_passar()


func _passar() -> void:
	_t = 4.0
	var jogos: Array = Campeonato.estado().get("jogos", [])
	_i += 1
	if _i >= jogos.size():
		_i = -1
		var c := Campeonato.classificacao()
		_l.text = "%s\n1. %s\n2. %s" % [Dados.t("liga_tabela"), Campeonato.time(c[0])["nome"], Campeonato.time(c[1])["nome"]]
		return
	var j: Array = jogos[_i]
	_l.text = "%s\n%d  x  %d\n%s" % [Campeonato.time(str(j[0]))["nome"], int(j[1]), int(j[3]), Campeonato.time(str(j[2]))["nome"]]


func acao(_j: Jogador) -> String:
	return Dados.t("vj_acao_placar")


func interagir(_j: Jogador) -> void:
	loja.abrir_computador("campeonato")
