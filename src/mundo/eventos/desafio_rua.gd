extends EventoVivo
## Alguém para na porta e desafia: repetir os passos sem errar demais.

var _pessoa: Node3D


func comecar() -> void:
	_pessoa = Node3D.new()
	add_child(_pessoa)
	_pessoa.position = ponto_da_calcada(0.9, 0.9)
	var corpo := CoisaMissao.gente(["teco", "rafa", "bruno", "bia"][Jogo.dia % 4])
	_pessoa.add_child(corpo)
	Visuais.animar(corpo, "feliz", "parado")
	PontoToque.criar(_pessoa, Vector3(1.1, 1.9, 1.1), Vector3(0, 0.95, 0), func(): return Dados.t("mv_ev_desafio_rua_acao"), func(_j): _abrir())
	pino("evento_desafio", Vector3(0, 2.3, 0), _pessoa).pixel_size = 0.0026


func alvo() -> Variant:
	return _pessoa.global_position


func _abrir() -> void:
	var t := TelaDesafio.new()
	t.loja = loja
	t.modo = "setas"
	t.dificil = true
	t.nome = Dados.t("mv_ev_desafio_rua")
	t.ao_vencer = func(): somar()
	loja.abrir_tela(t)
