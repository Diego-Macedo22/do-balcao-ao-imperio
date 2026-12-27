class_name MesaEmbalar
extends ObjetoLoja
## Mesa de embalar: caixa, bolha, fita e carimbo. Chegue com o pacote na mão (ou trabalhe o que a esteira deixou aqui).

const VAGAS := [Vector3(-0.66, 0.76, 0.12), Vector3(0.66, 0.76, 0.12)]


func vaga() -> Vector3:
	for v in VAGAS:
		var g := to_global(v)
		if not Correio.em("mesa").any(func(p): return Correio.pos_de(p).distance_to(g) < 0.3):
			return g
	return Vector3.INF


## O que está em cima desta mesa esperando embalagem.
func esperando() -> Dictionary:
	for p: Dictionary in Correio.em("mesa"):
		if p["etapa"] == "recebido" and not p.get("reservado", false) and Correio.pos_de(p).distance_to(global_position) < 1.4:
			return p
	return {}


func em_uso() -> bool:
	return has_meta("quem") and is_instance_valid(get_meta("quem"))


func acao(j: Jogador) -> String:
	if em_uso():
		return "!" + Dados.t("cor_mesa_ocupada")
	if j.segura("pacote"):
		var p := Correio.pacote(j.segurando["id"])
		if str(p.get("etapa", "")) != "recebido":
			return "!" + Dados.t("cor_ja_pronto")
		return Dados.t("cor_acao_carimbar" if str(p["caixa"]) != "" else "cor_acao_embalar", {"o": Correio.conteudo(p)})
	if j.mao_vazia():
		var p := esperando()
		return Dados.t("cor_acao_embalar", {"o": Correio.conteudo(p)}) if not p.is_empty() else ""
	return ""


func interagir(j: Jogador) -> void:
	var a := acao(j)
	if a == "" or a.begins_with("!"):
		return
	var p := esperando()
	if j.segura("pacote"):
		p = Correio.pacote(j.esvaziar_mao()["id"])
		var v := vaga()
		Correio.por(p, "mesa", "", v if v.is_finite() else to_global(Vector3(0, 0.76, 0.1)))
	loja.embalar(j, p, self)
