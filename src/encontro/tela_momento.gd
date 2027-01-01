class_name TelaMomento
extends TelaBase
## O dono chamado numa mesa: arbitrar com a regra na mão, narrar o lance certo, servir de cabeça, ver quem bateu primeiro, fechar uma
## troca justa ou dar a nota do desfile. Cada um tem resposta que se descobre olhando: nenhuma é sorte.

const LANCES := ["virada", "defesa", "erro", "sorte", "combo"]
const LANCHES := ["suco", "pipoca", "agua", "pastel"]
const ICONE := {"suco": "🧃", "pipoca": "🍿", "agua": "💧", "pastel": "🥟"}
const PECAS := ["robo", "nave", "dragao", "maga", "carrinho", "monstro"]
const SEGUNDOS_NARRAR := 7.0

var vivo: EncontroVivo
var mesa: MesaEncontro
var tipo := ""
var certa := -1  # a opção certa da pergunta de agora (o teste usa)
var _rng := RandomNumberGenerator.new()
var _ponto := 0
var _passo := 0
var _t := 0.0
var _correndo := false
var _dados: Dictionary = {}
var _barra: ProgressBar
var _acabou := false
var _maos: Array = []


func montar() -> void:
	conteudo.custom_minimum_size.x = 720
	_rng.randomize()
	tipo = str(mesa.momento.get("tipo", ""))
	titulo.text = Dados.t("en_mom_" + tipo) if tipo != "" else ""
	if tipo == "":
		_sair.call_deferred()
		return
	call("_" + tipo)


func _nome(k: int) -> String:
	return (mesa.dupla[k] as Participante).apelido if k < mesa.dupla.size() and is_instance_valid(mesa.dupla[k]) else "?"


func _limpo() -> void:
	limpar_conteudo()
	titulo.text = Dados.t("en_mom_" + tipo)
	_barra = null


func _opcoes(textos: Array, ao_escolher: Callable) -> void:
	var v := AppKit.coluna(conteudo, 8)
	for k in textos.size():
		var b := AppKit.botao(v, "%d. %s" % [k + 1, textos[k]], func(): ao_escolher.call(k), Tema.CREME, Vector2(0, 60), 20)
		b.name = "Opcao%d" % k
		b.set_meta("opcao", k)


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	var k: int = e.keycode - KEY_1
	var b := conteudo.find_child("Opcao%d" % k, true, false) as Button if k >= 0 and k < 9 else null
	if b != null and not b.disabled:
		b.pressed.emit()
		get_viewport().set_input_as_handled()


## Mostra se foi bem e devolve o controle pra mesa.
func _fim(quanto: float, recado: String, lado := 0) -> void:
	if _acabou:
		return
	_acabou = true
	_correndo = false
	_limpo()
	conteudo.add_child(AppKit.rot(("✅ " if quanto >= 0.6 else "❌ ") + Dados.t("en_bom" if quanto >= 0.6 else "en_ruim"), 30, AppKit.VERDE if quanto >= 0.6 else Tema.ALERTA))
	conteudo.add_child(AppKit.paragrafo(recado, 20))
	Visuais.tocar("encaixe_perfeito" if quanto >= 0.6 else "encaixe_torto", -4.0)
	if is_instance_valid(vivo) and is_instance_valid(mesa):
		if tipo == "nota":
			vivo.avaliou(mesa.dupla[0], int(_dados["sua"]))
		else:
			vivo.resolvido(mesa, quanto, lado)
	AppKit.botao(conteudo, Dados.t("en_voltar"), _sair, Tema.SUCESSO, Vector2(0, 62), 22).name = "Voltar"


func _sair() -> void:
	loja.fechar_tela()


func _process(delta: float) -> void:
	if not _correndo:
		return
	_t += delta
	match tipo:
		"narrar":
			if _barra != null:
				_barra.value = 100.0 * (1.0 - _t / SEGUNDOS_NARRAR)
			if _t > SEGUNDOS_NARRAR:
				_narrou(-1)
		"servir":
			if _passo < 0 and _t > 4.5:
				_servir_proximo()
		"desempatar":
			_bater()


# --- Arbitrar -------------------------------------------------------------------------------------

## {caso, args, ops: [textos], certa}. Os números mudam; a regra está escrita e decide.
static func caso(jogo: String, rng: RandomNumberGenerator, nome: String) -> Dictionary:
	var casos := ["tempo"]
	match jogo:
		"cartas": casos += ["mao", "mao"]
		"tabuleiro": casos += ["dado", "dado"]
		"console": casos += ["pausa", "pausa"]
		_: casos += ["pausa", "queda"]
	var c: String = casos[rng.randi() % casos.size()]
	var a := {"nome": nome}
	var r := 0
	var ops: Array = []
	match c:
		"tempo":
			var lim: int = [20, 30, 45][rng.randi() % 3]
			r = rng.randi() % 3
			a.merge({"lim": lim, "x": [lim - 1 - rng.randi() % 4, lim + 2 + rng.randi() % 8, lim + 11 + rng.randi() % 9][r]})
			ops = ["segue", "advertencia", "ponto"]
		"mao":
			var lim2 := 5 + rng.randi() % 4
			r = rng.randi() % 2
			a.merge({"lim": lim2, "x": lim2 - rng.randi() % 2 if r == 0 else lim2 + 1 + rng.randi() % 3})
			a["d"] = maxi(int(a["x"]) - lim2, 1)
			ops = ["segue", "descarta", "ponto"]
		"dado":
			r = rng.randi() % 2
			a["fato"] = "fora" if r == 1 else ["borda", "virado"][rng.randi() % 2]
			ops = ["vale", "rola", "vez"]
		"pausa":
			var lim3: int = [30, 60][rng.randi() % 2]
			var vez := 1 + rng.randi() % 2
			var longa := rng.randf() < 0.4
			r = 1 if vez == 2 or longa else 0
			a.merge({"lim": lim3, "vez": vez, "x": lim3 + 5 + rng.randi() % 20 if longa else lim3 - 3 - rng.randi() % 15})
			ops = ["segue", "ponto", "partida"]
		"queda":
			var lim4: int = [40, 50, 60][rng.randi() % 3]
			r = rng.randi() % 2
			a.merge({"lim": lim4, "x": lim4 - 4 - rng.randi() % 15 if r == 0 else lim4 + 4 + rng.randi() % 15})
			ops = ["recomeca", "placar", "dois"]
	return {"caso": c, "args": a, "ops": ops.map(func(o): return Dados.t("en_op_" + o, a)), "certa": r, "fato": Dados.t("en_caso_%s_%s" % [c, a["fato"]] if a.has("fato") else "en_caso_" + c, a), "regra": Dados.t("en_regra_" + c, a)}


func _arbitrar() -> void:
	_dados = caso(mesa.tipo, _rng, _nome(_rng.randi() % 2))
	certa = _dados["certa"]
	var r := AppKit.cartao(conteudo, Color("#E5ECF6"))
	r.add_child(AppKit.rot("📖 " + Dados.t("en_regra"), 18, Tema.DESTAQUE))
	r.add_child(AppKit.paragrafo(_dados["regra"], 20))
	conteudo.add_child(AppKit.paragrafo(_dados["fato"], 24))
	_opcoes(_dados["ops"], func(k): _fim(1.0 if k == certa else 0.0, Dados.t("en_arb_certo" if k == certa else "en_arb_errado", {"certo": _dados["ops"][certa]})))


# --- Narrar ---------------------------------------------------------------------------------------

func _narrar() -> void:
	_passo = 0
	_dados = {"ordem": LANCES.duplicate()}
	for k in range(LANCES.size() - 1, 0, -1):
		var q := _rng.randi() % (k + 1)
		var x: String = _dados["ordem"][k]
		_dados["ordem"][k] = _dados["ordem"][q]
		_dados["ordem"][q] = x
	_narrar_lance()


func _narrar_lance() -> void:
	_limpo()
	titulo.text = "%s (%d/3)" % [Dados.t("en_mom_narrar"), _passo + 1]
	var ordem: Array = _dados["ordem"]
	var l: String = ordem[_passo]
	conteudo.add_child(AppKit.paragrafo(Dados.t("en_lance_" + l, {"a": _nome(_passo % 2), "b": _nome(1 - _passo % 2)}), 24))
	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.custom_minimum_size.y = 14
	conteudo.add_child(_barra)
	var ops := [l, ordem[3], ordem[4]]
	var giro := _rng.randi() % 3
	ops = ops.slice(giro) + ops.slice(0, giro)
	certa = ops.find(l)
	_opcoes(ops.map(func(o): return "“%s”" % Dados.t("en_narra_" + o, {"a": _nome(_passo % 2)})), _narrou)
	_t = 0.0
	_correndo = true


func _narrou(k: int) -> void:
	_ponto += int(k == certa)
	Visuais.tocar("torcida_curta" if k == certa else "erro_pedido", -6.0)
	if k == certa and is_instance_valid(mesa):
		mesa.lance(_passo % 2, false)
	_passo += 1
	if _passo >= 3:
		_fim(_ponto / 3.0, Dados.t("en_narrou", {"n": _ponto}))
	else:
		_narrar_lance()


# --- Servir ---------------------------------------------------------------------------------------

func _servir() -> void:
	var quem := [_nome(0), _nome(1)]
	for p in vivo.gente:
		if is_instance_valid(p) and not quem.has(p.apelido) and quem.size() < 3:
			quem.append(p.apelido)
	while quem.size() < 3:
		quem.append(Dados.t("en_plateia"))
	_dados = {"quem": quem, "quer": quem.map(func(_q): return LANCHES[_rng.randi() % LANCHES.size()])}
	conteudo.add_child(AppKit.paragrafo(Dados.t("en_servir_dica"), 20))
	var h := AppKit.linha(conteudo, 14)
	for k in 3:
		var c := AppKit.cartao(h, Color("#FFF1C9"))
		c.add_child(AppKit.rot(quem[k], 20, Tema.DESTAQUE))
		c.add_child(AppKit.rot(ICONE[_dados["quer"][k]] + " " + Dados.t("en_lanche_" + str(_dados["quer"][k])), 24))
	AppKit.botao(conteudo, Dados.t("en_decorei"), _servir_proximo, Tema.SUCESSO, Vector2(0, 58), 20).name = "Decorei"
	_passo = -1
	_t = 0.0
	_correndo = true


func _servir_proximo() -> void:
	_passo += 1
	if _passo >= 3:
		_fim(_ponto / 3.0, Dados.t("en_serviu", {"n": _ponto, "v": Dados.reais(_ponto * EncontroVivo.LANCHE)}))
		return
	_limpo()
	conteudo.add_child(AppKit.rot(Dados.t("en_servir_quem", {"nome": _dados["quem"][_passo]}), 26))
	certa = LANCHES.find(_dados["quer"][_passo])
	_opcoes(LANCHES.map(func(l): return ICONE[l] + " " + Dados.t("en_lanche_" + l)), func(k):
		_ponto += int(k == certa)
		Visuais.tocar("servir_bebida" if k == certa else "erro_pedido", -6.0)
		_servir_proximo())


# --- Desempatar: quem bateu no sino primeiro ------------------------------------------------------

func _desempatar() -> void:
	var dif := clampf(0.15 * vivo.historico.size(), 0.0, 0.5)
	var folga := lerpf(0.16, 0.07, dif)
	certa = _rng.randi() % 2
	_dados = {"bate": [0.9 + _rng.randf() * 0.4, 0.0], "vezes": 0}
	_dados["bate"][1] = _dados["bate"][0] + folga * (1 if certa == 0 else -1)
	_correr_maos()


func _correr_maos() -> void:
	_limpo()
	_dados["vezes"] = int(_dados["vezes"]) + 1
	conteudo.add_child(AppKit.paragrafo(Dados.t("en_desempate_dica"), 20))
	var area := Panel.new()
	area.name = "Mesa"
	area.custom_minimum_size = Vector2(700, 250)
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#2E5A4C")
	s.set_corner_radius_all(18)
	area.add_theme_stylebox_override("panel", s)
	conteudo.add_child(area)
	_maos = []
	for k in 2:
		var sino := Label.new()
		sino.text = "🛎"
		sino.add_theme_font_size_override("font_size", 46)
		sino.position = Vector2(150 + k * 340, 180)
		area.add_child(sino)
		var mao := Label.new()
		mao.text = "✋"
		mao.add_theme_font_size_override("font_size", 64)
		mao.position = Vector2(142 + k * 340, 10)
		area.add_child(mao)
		var n := AppKit.rot(_nome(k), 20, Color("#FFF8EE"))
		n.position = Vector2(222 + k * 340, 196)
		area.add_child(n)
		_maos.append([mao, sino, false])
	_t = 0.0
	_correndo = true


func _bater() -> void:
	for k in 2:
		var fim: float = _dados["bate"][k]
		var f := clampf(1.0 - (fim - _t) / 0.38, 0.0, 1.0)
		var mao: Label = _maos[k][0]
		if is_instance_valid(mao):
			mao.position.y = lerpf(10.0, 138.0, f * f) + (sin(_t * 9.0 + k * 2.0) * 5.0 if f <= 0.0 else 0.0)
		if f >= 1.0 and not _maos[k][2]:
			_maos[k][2] = true
			Visuais.tocar("sino_bancada", -4.0, 1.0 + 0.25 * k)
			(_maos[k][1] as Label).modulate = Color("#FFD23F")
			(_maos[k][1] as Label).create_tween().tween_property(_maos[k][1], "modulate", Color.WHITE, 0.25)
	if _t > maxf(_dados["bate"][0], _dados["bate"][1]) + 0.5:
		_correndo = false
		_opcoes([_nome(0), _nome(1)], func(k): _fim(1.0 if k == certa else 0.0, Dados.t("en_des_certo" if k == certa else "en_des_errado", {"nome": _nome(certa)}), k))
		if int(_dados["vezes"]) < 2:
			AppKit.botao(conteudo, Dados.t("en_de_novo"), _correr_maos, Tema.CREME, Vector2(0, 50), 18).name = "DeNovo"


# --- Trocar ---------------------------------------------------------------------------------------

## Duas peças com preço de tabela e um defeito cada. {pecas: [{peca, tabela, defeito, tira}], dif: a vale quanto a mais que b}
static func troca(rng: RandomNumberGenerator) -> Dictionary:
	var r: Array = []
	var dif: int = [0, 20, -20, 30, -30][rng.randi() % 5]
	var defeitos := {"nenhum": 0, "caixa": 10, "sem_caixa": 30, "risco": 20}
	var nomes := PECAS.duplicate()
	for k in 2:
		var d: String = defeitos.keys()[rng.randi() % 4]
		r.append({"peca": nomes.pop_at(rng.randi() % nomes.size()), "defeito": d, "tira": defeitos[d]})
	r[1]["tabela"] = 70 + 10 * (rng.randi() % 6)
	r[0]["tabela"] = int(r[1]["tabela"]) - int(r[1]["tira"]) + int(r[0]["tira"]) + dif
	return {"pecas": r, "dif": dif}


func _trocar() -> void:
	_dados = troca(_rng)
	conteudo.add_child(AppKit.paragrafo(Dados.t("en_trocar_dica"), 20))
	var h := AppKit.linha(conteudo, 14)
	for k in 2:
		var p: Dictionary = _dados["pecas"][k]
		var c := AppKit.cartao(h, Color("#E7F0E2") if k == 0 else Color("#E5ECF6"))
		c.add_child(AppKit.rot(_nome(k), 20, Tema.DESTAQUE))
		c.add_child(AppKit.rot(Dados.t("en_peca_" + str(p["peca"])), 24))
		AppKit.par(c, Dados.t("en_tabela"), "R$ %d" % p["tabela"], Tema.TEXTO, 19)
		AppKit.par(c, Dados.t("en_def_" + str(p["defeito"])), "− R$ %d" % p["tira"] if int(p["tira"]) > 0 else "—", Tema.ALERTA if int(p["tira"]) > 0 else AppKit.VERDE, 19)
	var d: int = _dados["dif"]
	var v := absi(d) if d != 0 else 20
	certa = 0 if d == 0 else (2 if d > 0 else 1)
	_opcoes([Dados.t("en_troca_direta"), Dados.t("en_completa", {"nome": _nome(0), "v": v}), Dados.t("en_completa", {"nome": _nome(1), "v": v})],
		func(k): _fim(1.0 if k == certa else 0.0, Dados.t("en_troca_certa" if k == certa else "en_troca_errada")))


# --- A nota do desfile ----------------------------------------------------------------------------

func _nota() -> void:
	var p: Participante = mesa.dupla[0]
	var tema := str(vivo.m.get("tema", "bichos"))
	certa = Encontro.nota_justa(p.traje, tema) - 1
	titulo.text = Dados.t("en_nota_titulo", {"nome": p.apelido, "traje": p.traje.get("nome", "")})
	var h := AppKit.linha(conteudo, 16)
	h.add_child(TelaEncontro.retrato(p._modelo_id, p.traje, 250.0))
	var v := AppKit.coluna(h, 8)
	AppKit.par(v, Dados.t("en_tema_de_hoje"), Dados.t("en_tema_" + tema), Tema.DESTAQUE, 20)
	AppKit.par(v, Dados.t("en_mundo"), Dados.t("en_tema_" + str(p.traje["tema"])), Tema.TEXTO, 20)
	AppKit.par(v, Dados.t("en_nota_detalhes"), "🎀 ".repeat(int(p.traje["detalhes"])) if int(p.traje["detalhes"]) > 0 else Dados.t("en_nota_nenhum"), Tema.TEXTO, 20)
	AppKit.par(v, Dados.t("en_nota_pose"), Dados.t("en_pose_firme" if p.traje["pose"] else "en_pose_tropecou"), AppKit.VERDE if p.traje["pose"] else Tema.ALERTA, 20)
	v.add_child(AppKit.paragrafo("📖 " + Dados.t("en_nota_regra"), 17, Tema.fraco(0.85)))
	var b := AppKit.linha(conteudo, 10)
	for k in 5:
		var x := AppKit.botao(b, "★".repeat(k + 1), func():
			_dados = {"sua": k + 1}
			var d := absi(k - certa)
			_fim(clampf(1.0 - 0.45 * d, 0.0, 1.0), Dados.t("en_nota_certa" if d == 0 else ("en_nota_perto" if d == 1 else "en_nota_longe"))), Color("#FFE08A"), Vector2(128, 64), 20)
		x.name = "Opcao%d" % k
