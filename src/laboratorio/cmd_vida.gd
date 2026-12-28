class_name CmdVida
extends RefCounted
## Mod Menu: a cidade viva, o estacionamento e a faixa do drive-thru, sem esperar a sorte.


static func comandos(loja: Loja) -> Array:
	return [
		{"id": "pt_modelo", "cat": "construcao", "icone": "obra_patio", "nome": "lab_pt_modelo", "opcoes": func(): return modelos(loja)},
		{"id": "pt_fregues", "cat": "npcs", "icone": "patio_vaga", "nome": "lab_pt_fregues", "acao": func(): de_carro(loja)},
		{"id": "pt_limpar", "cat": "construcao", "icone": "obra_apagar", "nome": "lab_pt_limpar", "acao": func(): por(loja, null)},
		{"id": "vida_praia", "cat": "mundo", "icone": "icone_mapa", "nome": "lab_vida_praia", "fecha": true, "se": loja.cidade != null, "acao": func(): praia(loja)},
	]


static func modelos(loja: Loja) -> Array:
	var r := []
	for m: String in ["estacionamento"] + (["volta", "volta_comprida"] if DriveThru.serve_pro_ramo() else []):
		r.append([Dados.t("pt_modelo_" + m), "patio_vaga" if m == "estacionamento" else "patio_faixa", func():
			var g := loja.patio.grade.copia()
			if m == "estacionamento":
				g = g.estacionamento()
			else:
				g.faixa.clear()
				g.faixa = g.volta() if m == "volta" else g.volta_comprida()
			if g == null or (m != "estacionamento" and g.faixa.is_empty()):
				Eventos.avisar(Dados.t("pt_modelo_nao_cabe"), "ruim")
			else:
				por(loja, g)])
	return r


static func por(loja: Loja, g: GradePatio) -> void:
	loja.patio.limpar()
	loja.drive.limpar()
	loja.layout[GradePatio.CHAVE] = g.gravar() if g != null else GradePatio.da_loja(loja).copia().zerar().gravar()
	loja.layout_mudou()


## Um freguês que vem de carro, se tem vaga; senão vem a pé, como na vida.
static func de_carro(loja: Loja) -> void:
	if Jogo.fase != "aberta":
		Eventos.avisar(Dados.t("lab_pt_fechada"), "ruim")
		return
	loja.patio.certo = true
	loja._novo_cliente()
	loja.patio.certo = false


static func praia(loja: Loja) -> void:
	var melhor := Vector3.INF
	if loja.vida != null and loja.vida.praia != null:
		for a: Dictionary in loja.vida.praia.ancoras:
			melhor = loja.vida.no_mundo(a["p"] + Vector2(3, 3), 0.4)
			break
	if melhor != Vector3.INF:
		CmdMundo.levar(loja, melhor)
