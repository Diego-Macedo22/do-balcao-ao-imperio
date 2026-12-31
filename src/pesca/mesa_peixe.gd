class_name MesaPeixe
extends ObjetoLoja
## Mesa de limpar peixe: tira o próximo da caixa de gelo e, bem limpo (MiniEscamar), ele rende porção de cozinha.

var em_uso := false


func acao(j: Jogador) -> String:
	var g := Pesca.gelo()
	if g.is_empty():
		return Dados.t("acao_sem_peixe")
	if not j.mao_vazia():
		return Dados.t("acao_mao_cheia")
	return Dados.t("acao_limpar_peixe", {"p": Dados.t("peixe_" + str(g[0]["e"])).to_lower()})


func interagir(j: Jogador) -> void:
	if Pesca.gelo().is_empty() or not j.mao_vazia():
		return
	em_uso = true
	var mini := MiniEscamar.new()
	mini.especie = str(Pesca.gelo()[0]["e"])
	var t := TelaMini.new()
	t.loja = loja
	t.movel = self
	t.mini = mini
	t.ao_acabar = func(nota: String):
		if nota == "":
			return
		var r := Pesca.limpar(0, nota)
		if not r.is_empty():
			Eventos.avisar(Dados.t("peixe_rendeu", {"n": r[1], "ing": Dados.nome_ingrediente(r[0]).to_lower()}), "bom")
	t.tree_exited.connect(func(): em_uso = false)
	loja.abrir_tela(t)
