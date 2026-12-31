class_name PecaEsteira
extends ObjetoLoja
## Uma peça de esteira na loja. Ela só é o móvel: quem liga umas nas outras e move os pacotes é a RedeEsteiras. Mirando nela com a mão
## vazia dá pra pegar o pacote que estiver passando; com um pacote na mão, dá pra pôr em cima. No desvio, o toque vira a alavanca; na
## mesa de triagem, abre a triagem; no desviador automático sujo, a limpeza.

func preparar() -> void:
	add_to_group(Arremessaveis.ALVO)
	var blocos: Array = Dados.peca(id_peca).get("blocos_nav", [])
	if blocos.is_empty():
		return
	for c in get_children():  # a passagem: só as duas torres batem, o meio é livre
		if c is CollisionShape3D:
			c.free()
	for b: Array in blocos:
		var cs := CollisionShape3D.new()
		var cx := BoxShape3D.new()
		cx.size = Vector3(b[2], tamanho.y, b[3])
		cs.shape = cx
		cs.position = Vector3(b[0], tamanho.y / 2.0, b[1])
		add_child(cs)


func rede() -> RedeEsteiras:
	return (loja as LojaCorreios).rede


func tipo() -> String:
	return MapaEsteiras.tipo(id_peca)


func acao(j: Jogador) -> String:
	if rede() == null:
		return ""
	if j.segura("pacote"):
		if tipo() == "passagem":
			return ""
		if Correio.gigante(Correio.pacote(j.segurando["id"])):
			return "!" + Dados.t("cor_gigante_esteira")
		return Dados.t("cor_acao_por_esteira") if _tem_lugar(j) else "!" + Dados.t("cor_esteira_cheia")
	if not j.mao_vazia():
		return ""
	if tipo() == "auto":
		var suj := RedeEsteiras.sujeira(self)
		if suj >= 0.25:
			return Dados.t("cor_acao_regular", {"n": roundi(suj * 100.0)})
	if tipo() == "triagem":
		if em_uso():
			return "!" + Dados.t("cor_triagem_ocupada")
		var n := rede().fila_da(self)
		return Dados.t("cor_acao_triar", {"n": n}) if n > 0 else "!" + Dados.t("cor_triagem_vazia")
	var p := rede().mirado(j, self)
	if not p.is_empty() and not (tipo() == "desvio" and _na_alavanca(j)):
		return Dados.t("cor_acao_pegar", {"o": Correio.resumo(p)}) + _porque_parou(p)
	return Dados.t("cor_acao_virar") if tipo() == "desvio" else ""


## Alguém da equipe está triando aqui.
func em_uso() -> bool:
	return has_meta("quem") and is_instance_valid(get_meta("quem"))


## No desvio, quem mira o meio da peça mira a alavanca (a não ser que o pacote esteja bem ali).
func _na_alavanca(j: Jogador) -> bool:
	var q := rede().ponto_mirado(j, self)
	return Vector2(q.x - global_position.x, q.z - global_position.z).length() < 0.2 and rede().na_peca(self).is_empty()


## Pacote travado na saída: diz o motivo junto.
func _porque_parou(p: Dictionary) -> String:
	var it: RedeEsteiras.Item = rede().itens.get(int(p["id"]))
	if it == null or it.t.tipo != "saida" or it.s < it.t.comp - 0.02:
		return ""
	var m := rede().motivo_da_saida(it.t, p)
	return "  ·  " + Dados.t(m) if m != "" else ""


func _tem_lugar(j: Jogador) -> bool:
	var r := rede()
	var alvo := r.ponto_mirado(j, self)
	for t: MapaEsteiras.Trecho in r.mapa.da_peca[r.indice(self)] if r.indice(self) >= 0 else []:
		var q := t.mais_perto(alvo)
		for d in [0.0, 0.25, -0.25, 0.5, -0.5]:
			if r.cabe(t, clampf(q[0] + d, 0.0, t.comp)):
				return true
	return false


func interagir(j: Jogador) -> void:
	var a := acao(j)
	if a == "" or a.begins_with("!"):
		return
	if j.segura("pacote"):
		var p := Correio.pacote(j.segurando["id"])
		var de := j.mao.global_position
		if rede().por_perto(p, rede().ponto_mirado(j, self), de, 2.5, rede().indice(self)):
			j.esvaziar_mao()
		return
	if tipo() == "triagem":
		loja.triar(self)
		return
	if tipo() == "auto" and RedeEsteiras.sujeira(self) >= 0.25:
		loja.limpar_leitor(self)
		return
	var p := rede().mirado(j, self)
	if not p.is_empty() and not (tipo() == "desvio" and _na_alavanca(j)):
		rede().soltar(int(p["id"]))
		loja.pegar_pacote(j, p)
		return
	if tipo() != "desvio":
		return
	rede().virar_desvio(self)
	Visuais.tocar_em("interruptor", global_position, -4.0)


# --- Arremesso ------------------------------------------------------------------------------------

func _meio() -> Array:
	var r := rede()
	var i := r.indice(self) if r != null else -1
	if i < 0 or tipo() == "passagem":
		return []
	for t: MapaEsteiras.Trecho in r.mapa.da_peca[i]:
		for s in [t.comp * 0.5, 0.0, t.comp]:
			if r.cabe(t, s):
				return [t, s]
	return []


func aceita_arremesso(item: Dictionary) -> bool:
	return str(item.get("tipo", "")) == "pacote" and not Correio.pacote(item.get("id", 0)).is_empty() and not Correio.gigante(Correio.pacote(item["id"])) and not _meio().is_empty()


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	var m := _meio()
	return (m[0] as MapaEsteiras.Trecho).lugar(m[1]).origin + Vector3(0, 0.12, 0) if not m.is_empty() else to_global(Vector3(0, 0.75, 0))


func receber_arremesso(item: Dictionary, _quem: Node) -> bool:
	var m := _meio()
	if m.is_empty():
		return false
	rede().por(Correio.pacote(item["id"]), m[0], m[1])
	return true
