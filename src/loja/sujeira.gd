class_name Sujeira
extends StaticBody3D
## Sujeira no chão, de três tipos (o desenho de cada uma vem do VisualSujeira, um draw call por peça):
## - "sujeira": varre com a vassoura. Três vassouradas e ela sai voando (de propósito);
##   com a pá de lixo liberada, são duas e a pá recolhe.
##   Com o aspirador ligado (Aspirador), some pela boca dele sem golpe nenhum.
## - "mancha": refri derramado (só aparece depois que o spray foi liberado). Borrifa uma vez
##   e esfrega duas com o pano, ou uma passada do esfregão.
## - "encardido": mancha grudada no piso (Dia 0). A vassoura não tira: sai com o esfregão (ou spray e pano).
## Com o taco: uma tacada manda qualquer sujeira longe (home run).

const VASSOURADAS := 3
const ESFREGADAS := 2
## Refri de verdade: cola (caramelo translúcido), laranja, guaraná e limão. Nada de "petróleo".
const CORES_MANCHA := [Color("#9C5A2E"), Color("#F29A2E"), Color("#E3B04B"), Color("#B9D36A")]
const TIPOS := ["sujeira", "mancha", "encardido"]

var loja: Node = null
var tipo := "sujeira"
var golpes := 0
var borrifada := false
var tamanho := 0.7  # m: lado da área de limpar (o encardido é maior)
var _visual: MeshInstance3D
var _sugada := 0.0  # 0 a 1: quanto o aspirador já puxou
var _esfregando := false  # o esfregão já está passando: outro toque não conta de novo


func preparar(p_loja: Node, p_tipo := "sujeira", p_tamanho := 0.7) -> void:
	loja = p_loja
	tipo = p_tipo
	tamanho = p_tamanho
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(tamanho, 0.25, tamanho)
	forma.shape = caixa
	forma.position.y = 0.12
	add_child(forma)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	match tipo:
		"mancha": _visual = VisualSujeira.poca(CORES_MANCHA[randi() % CORES_MANCHA.size()])
		"encardido": _visual = VisualSujeira.mancha_chao(rng, tamanho * 1.25)
		_: _visual = VisualSujeira.bagunca(rng)
	_visual.rotation.y = randf() * TAU
	add_child(_visual)


## Sai com pano molhado (esfregão ou spray); o resto é da vassoura.
func eh_mancha() -> bool:
	return tipo != "sujeira"


func golpes_vassoura() -> int:
	return VASSOURADAS - int(Ferramentas.tem("pa_lixo")) - int(Jogo.efeito("varrida", 0.0))


func acao(j: Jogador) -> String:
	if j.segura("taco"):
		return Dados.t("acao_tacada")
	if j.segura("aspirador") and not eh_mancha():
		var a := Aspirador.do_jogador(j)
		return a.acao() if a != null else ""
	if eh_mancha():
		if j.segura("esfregao"):
			return Dados.t("acao_passar_esfregao")
		if j.segura("spray"):
			if not borrifada:
				return Dados.t("acao_borrifar")
			return Dados.t("acao_esfregar", {"n": golpes + 1, "total": ESFREGADAS})
		if j.segura("vassoura"):
			return Dados.t("acao_vassoura_nao_tira")
		if j.segura("aspirador"):
			return Dados.t("asp_nao_tira")
		return Dados.t("acao_precisa_esfregao")
	if j.segura("vassoura"):
		return Dados.t("acao_varrer", {"n": golpes + 1, "total": golpes_vassoura()})
	return Dados.t("acao_precisa_vassoura")


## Esfregão: uma passada limpa a mancha inteira e deixa a placa de piso molhado.
func _esfregao(j: Jogador) -> void:
	_esfregando = false
	if loja.sujeiras.has(self):
		loja.sujeira_limpa(self, j, "esfregada")
		loja.por_placa_molhado(global_position, 6.0 * Jogo.efeito("secagem", 1.0), j)


func interagir(j: Jogador) -> void:
	if j.segura("taco"):
		var t := j.usar_ferramenta()
		get_tree().create_timer(t * 0.35).timeout.connect(_tacada.bind(j))  # no meio do golpe
		return
	if j.segura("aspirador"):
		var a := Aspirador.do_jogador(j)
		if a != null and not eh_mancha():
			a.alternar()
		return
	if eh_mancha():
		if j.segura("esfregao"):
			if _esfregando:
				return
			_esfregando = true
			var t := j.usar_ferramenta()
			Visuais.tocar("esfregar")
			# vai clareando enquanto o pano passa
			create_tween().tween_method(func(a: float): VisualSujeira.opacidade(_visual, a), 1.0, 0.25, maxf(t * 0.8, 0.1))
			get_tree().create_timer(t * 0.8).timeout.connect(_esfregao.bind(j))
			return
		if not j.segura("spray"):
			return
		if not borrifada:
			borrifada = true
			j.usar_ferramenta("borrifar")
			_brilho()
			return
		j.usar_ferramenta("esfregar")
		Visuais.tocar("esfregar")
		golpes += 1
		_encolher(float(golpes) / ESFREGADAS)
		if golpes >= ESFREGADAS:
			loja.sujeira_limpa(self, j, "esfregada")
		return
	if not j.segura("vassoura"):
		return
	golpes += 1
	var total := golpes_vassoura()
	var recolher := Ferramentas.tem("pa_lixo") and golpes >= total
	j.usar_ferramenta("recolher" if recolher else "")
	Visuais.tocar("vassoura")
	_encolher(float(golpes) / total * 0.6)
	if golpes >= total:
		loja.sujeira_limpa(self, j, "pa" if recolher else "voando")


## O aspirador puxa: a sujeira treme, encolhe e escorrega pra `boca`. true = foi inteira.
func sugar(quanto: float, boca: Vector3) -> bool:
	_sugada += quanto
	var f := clampf(_sugada, 0.0, 1.0)
	_visual.scale = Vector3.ONE * (1.0 - 0.85 * f)
	var pra := to_local(Vector3(boca.x, global_position.y, boca.z))
	_visual.position = pra * f * f + Vector3(randf_range(-0.012, 0.012), 0.0, randf_range(-0.012, 0.012))
	return _sugada >= 1.0


func _tacada(j: Jogador) -> void:
	if loja.sujeiras.has(self):
		loja.sujeira_limpa(self, j, "tacada")


## Fica menor a cada golpe (0 = inteira, 1 = sumiu).
func _encolher(f: float) -> void:
	var tw := create_tween()
	var s := maxf(0.15, 1.0 - f)
	tw.tween_property(_visual, "scale", Vector3(s, 1.0, s), 0.18).set_trans(Tween.TRANS_SINE)


## Depois de borrifar a mancha fica com espuminha.
func _brilho() -> void:
	for i in 5:
		var b := MeshInstance3D.new()
		var e := SphereMesh.new()
		e.radius = randf_range(0.025, 0.045)
		e.height = e.radius * 1.4
		b.mesh = e
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 1, 1, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		b.material_override = m
		b.position = Vector3(randf_range(-0.2, 0.2), 0.01, randf_range(-0.2, 0.2))
		b.scale = Vector3.ZERO
		_visual.add_child(b)
		var tw := b.create_tween()
		tw.tween_interval(0.25 + i * 0.05)
		tw.tween_property(b, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
