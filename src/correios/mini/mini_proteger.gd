class_name MiniProteger
extends MiniVolume
## Proteger os lugares fracos: cantoneira na quina, espuma no que trinca, manta no que risca. Cada peça custa; a errada escorrega e vai
## pro lixo do mesmo jeito. Dá pra parar antes ("Assim está bom"): sai mais barato e mais arriscado.

const TIPOS := ["canto", "espuma", "manta"]

var _pilhas: Array = []  # a amostra de cada material no chão
var _pontos: Array = []  # {pt, no (fantasma), feito}
var _na_mao: Node3D
var _tipo := ""


## Um passo atrás: as três pilhas e o preço delas cabem em cima do botão.
func vista() -> Array:
	var v := super()
	var t := tamanho()
	return [(v[0] as Vector3) + Vector3(0, 0.16, 0.42 + maxf(0.5 - t.x * 0.35, 0.0)), Vector3(0, t.y * 0.34, 0.26), v[2]]


func comecar() -> void:
	arrasta = true
	desenhar({"postos": []})
	var z := tamanho().z / 2.0 + 0.62
	for i in TIPOS.size():
		var b := Node3D.new()
		b.position = Vector3((i - 1) * 0.55, 0.0, z)
		add_child(b)
		b.add_child(Forma.caixa(Vector3(0.44, 0.05, 0.30), Color("#159A8C"), Vector3(0, 0.035, 0), 0.1))
		for k in 3:
			var m := _amostra(TIPOS[i])
			m.position = Vector3(0, 0.10 + k * 0.05, 0)
			m.rotation.y = 0.12 * (k - 1)
			b.add_child(m)
		var l := letreiro("%s · R$ %s" % [Dados.t("vol_mat_" + TIPOS[i]), Dados.reais(float(Volume.cfg()["materiais"][TIPOS[i]]["custo"]))], 30)
		l.pixel_size = 0.0019
		l.position = Vector3(0, 0.02, 0.24)
		b.add_child(l)
		_pilhas.append(b)
	for pt: Array in Volume.item(pacote)["pontos"]:
		var n := Volume.protecao(pt)
		add_child(n)
		Forma.fantasma(n, Color(Color(str(Volume.cfg()["materiais"][pt[0]]["cor"])).lightened(0.2), 0.42) if fez.get("avaliado", false) else Color(1, 1, 1, 0.35))
		_pontos.append({"pt": pt, "no": n, "feito": false})
	fez["postos"] = []
	fez["protege"] = 0.0


func _amostra(tipo: String) -> Node3D:
	var t := {"canto": [0.20, 0.07, 0.14], "espuma": [0.30, 0.06, 0.20], "manta": [0.32, 0.05, 0.22]}[tipo] as Array
	return Volume.protecao([tipo, 0, 0, 0] + t)


func progresso() -> float:
	return float(_pontos.filter(func(x): return x["feito"]).size()) / maxf(_pontos.size(), 1.0)


func apertar() -> void:
	for i in TIPOS.size():
		if em_cima(_pilhas[i].position + Vector3(0, 0.14, 0), 0.11):
			_tipo = TIPOS[i]
			_na_mao = _amostra(_tipo)
			add_child(_na_mao)
			_na_mao.position = na_mao()
			Visuais.tocar("pegar", -8.0)
			return


func _onde(x: Dictionary) -> Vector3:
	var pt: Array = x["pt"]
	return Volume.v3(pt, 1) + Vector3(0, 0, Volume.v3(pt, 4).z / 2.0)


func soltar() -> void:
	if _na_mao == null:
		return
	var melhor := {}
	var d := 0.12
	for x: Dictionary in _pontos:
		var q := na_tela(_onde(x)).distance_to(na_tela(ponta))
		if not x["feito"] and (q < d or q < d + 0.03 and not melhor.is_empty() and melhor["pt"][0] != _tipo and x["pt"][0] == _tipo):
			d = q
			melhor = x
	var mao := _na_mao
	_na_mao = null
	if melhor.is_empty():
		mao.queue_free()
		return
	fez["material"] = float(fez.get("material", 0.0)) + float(Volume.cfg()["materiais"][_tipo]["custo"])
	if melhor["pt"][0] != _tipo:  # escorrega e cai
		var tw := mao.create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(mao, "position:y", 0.03, 0.4)
		tw.tween_property(mao, "rotation:z", 1.4, 0.4)
		tw.chain().tween_interval(0.5)
		tw.chain().tween_callback(mao.queue_free)
		falhou(_onde(melhor), "vol_errado_" + str(melhor["pt"][0]))
		return
	mao.queue_free()
	melhor["feito"] = true
	(melhor["no"] as Node3D).queue_free()
	var certo := Volume.protecao(melhor["pt"])
	add_child(certo)
	Efeitos.pulinho(certo, 0.03)
	Visuais.tocar("encaixe_bom", -6.0, 0.9 + 0.3 * progresso())
	(fez["postos"] as Array).append(_pontos.find(melhor))
	fez["protege"] = progresso()
	if progresso() >= 1.0:
		_fechar()


func texto_confirmar() -> String:
	return Dados.t("vol_assim_esta_bom") if progresso() > 0.0 and not terminou else ""


func confirmar() -> void:
	_fechar()


func _fechar() -> void:
	if terminou:
		return
	var n := nota_de(progresso() - erros * 0.10 - maxf(tempo - 6.0 * _pontos.size(), 0.0) * 0.006)
	aviso(Dados.t("vol_protegido_" + n), Vector3(0, tamanho().y + 0.22, 0), cor_nota(n), 56, 1.1)
	fim(n, 1.0)


func andar(delta: float) -> void:
	if _na_mao != null:
		_na_mao.position = _na_mao.position.lerp(na_mao(), minf(delta * 22.0, 1.0))


func demo() -> Array:
	var g := gesto()
	return demo_arrastar(g[0], g[1], 1.1) if progresso() == 0.0 and not g.is_empty() else []


func gesto() -> Array:
	if _na_mao != null:
		return []
	for x: Dictionary in _pontos:
		if not x["feito"]:
			return [no_plano(_pilhas[TIPOS.find(x["pt"][0])].position + Vector3(0, 0.14, 0)), no_plano(_onde(x))]
	return []
