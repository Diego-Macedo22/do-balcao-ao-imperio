extends Node
## Modo Obra na mão de um jogador imprevisível: gestos sorteados (cômodo, parede, porta, mover, trocar, demolir, desfazer) e,
## depois de cada um, as regras que nunca podem quebrar. O teste_obra confere o que se imaginou; este procura o que não se
## imaginou. Uso: godot --headless --fixed-fps 60 res://tests/teste_obra_sorte.tscn -- [semente inicial] [quantas] [gestos]
## Achou um defeito: ele imprime a semente e os últimos gestos, e a mesma semente repete tudo igual.

var base: Node  # o teste_obra, pelos gestos prontos
var m: ModoObra
var loja: Loja
var rng := RandomNumberGenerator.new()
var diario: Array = []
var defeitos := {}
var checagens := 0
var feitos := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var de := int(a[0]) if a.size() > 0 else 1
	var quantas := int(a[1]) if a.size() > 1 else 6
	var gestos := int(a[2]) if a.size() > 2 else 40
	base = (load("res://tests/teste_obra.gd") as GDScript).new()
	Jogo.caminho_save = "user://teste_obra_sorte_%d.json" % OS.get_process_id()
	base.set("so_gestos", true)
	add_child(base)
	for s in range(de, de + quantas):
		rng.seed = s
		diario = ["semente %d" % s]
		await base.abrir(false, s % 3 != 0)
		loja = base.loja
		m = base.m
		m.giro = rng.randf_range(-PI, PI) if s % 2 == 0 else 0.0
		m._atualizar_camera()
		if s % 5 == 4:
			Jogo.obra["liberados"] = ["comodo", "andar2"]
			loja._montar_teto()
			m.trocar_andar()
		for i in gestos:
			await gesto()
			conferir()
		await tudo_de_volta()
		await salvar_e_abrir()
		base._soltar()
		await get_tree().process_frame
	print("gestos: ", feitos)
	print("\n%d checagens, %d tipos de defeito" % [checagens, defeitos.size()])
	for k in defeitos:
		print("DEFEITO ", k, " x", defeitos[k][0], "\n   ", "\n   ".join(defeitos[k][1]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit(1 if not defeitos.is_empty() else 0)


func ruim(que: String, detalhe := "") -> void:
	if not defeitos.has(que):
		defeitos[que] = [0, diario.slice(0, 1) + diario.slice(-6) + [detalhe]]
	defeitos[que][0] += 1


func checar(ok: bool, que: String, detalhe := "") -> void:
	checagens += 1
	if not ok:
		ruim(que, detalhe)


func ponto() -> Vector3:
	var r := loja.retangulo_lote()
	return Vector3(rng.randf_range(r.position.x - 0.3, r.end.x + 0.3), m.altura(), rng.randf_range(-2.5, r.end.y + 0.3))


# --- Gestos -----------------------------------------------------------------------------------

func gesto() -> void:
	var g: String = ["comodo", "comodo", "parede", "parede", "porta", "porta", "mover_porta", "mover_porta", "trocar", "demolir", "demolir", "mover_parede", "desfazer", "refazer"][rng.randi() % 14]
	feitos[g] = int(feitos.get(g, 0)) + 1
	Jogo.dinheiro = maxf(Jogo.dinheiro, 50000.0)
	var antes := cobertura()
	var foto: Array = base.retrato()
	var din := Jogo.dinheiro
	match g:
		"comodo", "parede":
			var a := ponto()
			var b := ponto()
			m.escolher(g)
			base.arrastar(a, b)
			diario.append("%s %s -> %s: %s" % [g, _p(a), _p(b), m.plano.motivo])
			checar(base.retrato() == foto and Jogo.dinheiro == din, "a prévia mexeu na loja")
			if not m.plano.existe():
				return
			var ts := m.plano.trechos.duplicate()
			var motivo := m.plano.motivo
			m.confirmar()
			if motivo != "":
				checar(base.retrato() == foto and Jogo.dinheiro == din, "construiu um plano vermelho")
				m.cancelar()
				return
			var depois := cobertura()
			for t in ts:
				checar(_tem(depois, t) or m.altura() < 1.0 and Paredes._na_borda(loja, t["em_x"], t["linha"], 0.0), "trecho verde que não virou parede", str(t))
			for t in antes:
				checar(_tem(depois, t), "construir abriu vão numa parede que já existia", str(t))
			for l in foto:
				checar(l in base.retrato(), "construir mexeu numa parede que já existia", l)
		"porta":
			var ms := ModoObra.modelos_de_porta().filter(func(i): return Jogo.movel_liberado(i))
			var id: String = ms[rng.randi() % ms.size()]
			m.escolher("porta")
			var mira := ponto()
			if not m.comecar_porta(id, mira):
				return
			await _mexer(id, antes, foto, din)
		"mover_porta", "trocar", "mover_parede":
			var ops: Array = base.portas() if g != "mover_parede" else base.paredes().filter(func(o): return o.id_peca == "parede")
			ops = ops.filter(func(o): return absf(o.position.y - m.altura()) < 0.3)
			if ops.is_empty():
				return
			var o: ObjetoLoja = ops[rng.randi() % ops.size()]
			m.escolher("mover")
			m._selecionar(o, false)
			if g == "trocar":
				var ms := ModoObra.modelos_de_porta().filter(func(i): return Jogo.movel_liberado(i))
				var id: String = ms[rng.randi() % ms.size()]
				diario.append("trocar %s em %s por %s" % [o.id_peca, _p(o.position), id])
				var deu := m.trocar_porta(id)
				checar(cobertura() == antes, "trocar de porta mudou a parede", _dif(antes, cobertura()))
				if not deu:
					m.cancelar()
					checar(base.retrato() == foto and Jogo.dinheiro == din, "troca recusada mudou a loja")
				else:
					m._soltar_selecao(false)
			else:
				await _mexer(o.id_peca, antes, foto, din)
		"demolir":
			var ops: Array = base.paredes().filter(func(o): return absf(o.position.y - m.altura()) < 0.3 and o.position.z > -1.0)
			if ops.is_empty():
				return
			var o: ObjetoLoja = ops[rng.randi() % ops.size()]
			var porta := Paredes.eh_porta(o.id_peca)
			diario.append("demolir %s em %s" % [o.id_peca, _p(o.position)])
			m.escolher("apagar")
			m._apagar_parede(o)
			if porta:
				checar(cobertura() == antes, "tirar a porta deixou vão", _dif(antes, cobertura()))
		"desfazer":
			diario.append("desfazer")
			var tinha := m.historico.tem()
			m.desfazer()
			if tinha:
				m.refazer()
				checar(base.retrato() == foto and is_equal_approx(Jogo.dinheiro, din), "desfazer e refazer não voltou igual", "R$ %s -> %s" % [din, Jogo.dinheiro])
				m.desfazer()
		"refazer":
			diario.append("refazer")
			m.refazer()


## Peça escolhida: arrasta (uma ou duas vezes), talvez gira, e confirma, cancela ou toca fora.
func _mexer(id: String, antes: Array, foto: Array, din: float) -> void:
	var nova := m._sel_nova
	var parede := id == "parede"
	for i in rng.randi_range(0, 2):
		var p := ponto()
		m._sel_xf_antes = m._sel.global_transform
		m._arrastando_peca = true
		m._arrastar_peca(p)
		m._arrastando_peca = false
	if rng.randf() < 0.3:
		m._girar_selecao()
	var ok := m._sel_ok
	var fim: String = ["confirmar", "confirmar", "cancelar", "fora"][rng.randi() % 4]
	diario.append("%s %s -> %s %s (%s)" % ["pôr" if nova else "mover", id, _p(m._sel.global_position), fim, "cabe" if ok else "não cabe"])
	match fim:
		"confirmar":
			m.confirmar()
			if not ok:
				checar(m._sel != null, "confirmou sem caber")
				m.cancelar()
		"cancelar":
			m.cancelar()
		"fora":
			m._soltar_selecao(false)
	checar(m._sel == null, "a peça continuou escolhida")
	if fim != "confirmar" or not ok:
		checar(base.retrato() == foto and is_equal_approx(Jogo.dinheiro, din), "sem confirmar, a loja mudou", _dif(antes, cobertura()))
	elif not parede:
		checar(cobertura() == antes, "porta deixou vão ou dobrou parede", _dif(antes, cobertura()))


# --- Regras -----------------------------------------------------------------------------------

func conferir() -> void:
	checar(not m.plano.existe() and m._sel == null, "sobrou coisa pela metade")
	checar(m.plano._escondidas.is_empty() and m.plano._troca.is_empty(), "a prévia da porta ficou na tela")
	for o: ObjetoLoja in base.paredes():
		checar(o.visible or m.andar == 0, "parede invisível", o.id_peca)
		checar(o.visual != null and o.visual.visible, "parede sem desenho", o.id_peca)
		checar((loja.layout["pecas"] as Array).any(func(d): return is_same(d, o.get_meta("dados"))), "parede fora do save", o.id_peca)
	checar((loja.layout["pecas"] as Array).all(func(d): return loja.pecas.any(func(o): return is_instance_valid(o) and is_same(o.get_meta("dados", {}), d)) or Dados.peca(d["id"]).is_empty()), "peça do save sem objeto")
	var ts := Paredes.trechos(loja, m.altura())
	for i in ts.size():
		checar(ts[i]["b"] - ts[i]["a"] > 0.1, "lasca de parede", str(ts[i]["b"] - ts[i]["a"]))
		for k in range(i + 1, ts.size()):
			var c := Paredes.conflito(ts[i], ts[k], ts[i]["obj"].id_peca != "parede", ts[k]["obj"].id_peca != "parede")
			checar(c == "", "duas paredes brigando: " + c, "%s %s | %s %s" % [ts[i]["obj"].id_peca, _t(ts[i]), ts[k]["obj"].id_peca, _t(ts[k])])
	_quinas(ts)


## Em cada encontro, os quatro cantinhos do quadrado do canto têm que estar cobertos por uma parede desenhada, e só uma.
func _quinas(ts: Array) -> void:
	var caixas := []
	for t: Dictionary in ts:
		var o: ObjetoLoja = t["obj"]
		var x := Vector2(-o.tamanho.x, o.tamanho.x) / 2.0 * o.visual.scale.x + Vector2.ONE * o.visual.position.x
		if o is PortaParede:  # a porta muda a malha em volta do vão, não a escala
			var b := (o as PortaParede)._parede.mesh.get_aabb()
			x = Vector2(b.position.x, b.end.x)
		var c: Vector3 = o.position + o.basis.x.normalized() * (x.x + x.y) / 2.0
		var meio := (x.y - x.x) / 2.0
		caixas.append(Rect2(c.x - meio, c.z - 0.075, meio * 2.0, 0.15) if t["em_x"] else Rect2(c.x - 0.075, c.z - meio, 0.15, meio * 2.0))
	for p: Dictionary in ts:
		if not p["em_x"]:
			continue
		for q: Dictionary in ts:
			if q["em_x"] or q["linha"] < p["a"] - 0.05 or q["linha"] > p["b"] + 0.05 or p["linha"] < q["a"] - 0.05 or p["linha"] > q["b"] + 0.05:
				continue
			var falta := 0
			var dobra := 0
			for dx in [-0.04, 0.04]:
				for dz in [-0.04, 0.04]:
					var n := caixas.filter(func(r): return (r as Rect2).has_point(Vector2(q["linha"] + dx, p["linha"] + dz))).size()
					falta += 1 if n == 0 else 0
					dobra += 1 if n > 1 else 0
			var quem := "com porta" if p["obj"].id_peca != "parede" or q["obj"].id_peca != "parede" else "só parede"
			checar(falta == 0, "quina aberta (%s)" % quem, "%s | %s falta %d" % [_t(p), _t(q), falta])
			checar(dobra == 0, "quina dobrada (%s)" % quem, "%s | %s dobra %d" % [_t(p), _t(q), dobra])


func tudo_de_volta() -> void:
	diario.append("desfazer tudo")
	var fotos := []
	while m.historico.tem():
		fotos.append(base.retrato())
		var n := m.historico._passos.size()
		m.desfazer()
		if m.historico._passos.size() == n:
			ruim("desfazer travou", m._info.text)
			return
	conferir()
	while m.historico.tem_desfeito() and not fotos.is_empty():  # o que já estava desfeito antes não tem foto
		m.refazer()
		var era: Array = fotos.pop_back()
		var ficou: Array = base.retrato()
		checar(ficou == era, "refazer não repetiu o mesmo passo", "era %s | ficou %s" % [era.filter(func(l): return not l in ficou), ficou.filter(func(l): return not l in era)])
	checar(fotos.is_empty(), "refazer parou no meio")


func salvar_e_abrir() -> void:
	diario.append("salvar e abrir")
	var antes: Array = base.retrato()
	var pontas := _pontas()
	var obra := Jogo.obra.duplicate(true)
	base._soltar()
	Jogo.layout = {}
	checar(Jogo.carregar(), "o save não abriu")
	Jogo.obra = obra
	await base.montar()
	loja = base.loja
	m = base.m
	checar(base.retrato() == antes, "a loja voltou diferente do save")
	checar(_pontas() == pontas, "as quinas voltaram diferentes do save")


func _pontas() -> Array:
	var r: Array = base.paredes().map(func(o): return "%.2f %.2f %.2f %s" % [o.position.x, o.position.y, o.position.z, o._pontas])
	r.sort()
	return r


## As faixas contínuas de parede ou porta do andar: não importa em quantos pedaços.
func cobertura() -> Array:
	var ts := Paredes.trechos(loja, m.altura())
	ts.sort_custom(func(p, q):
		if p["em_x"] != q["em_x"]:
			return p["em_x"]
		if absf(p["linha"] - q["linha"]) > 0.02:
			return p["linha"] < q["linha"]
		return p["a"] < q["a"])
	var r := []
	for t in ts:
		if not r.is_empty() and r[-1]["em_x"] == t["em_x"] and absf(r[-1]["linha"] - t["linha"]) < 0.02 and absf(r[-1]["b"] - t["a"]) < 0.02:
			r[-1]["b"] = snappedf(t["b"], 0.01)
		else:
			r.append({"em_x": t["em_x"], "linha": snappedf(t["linha"], 0.01), "a": snappedf(t["a"], 0.01), "b": snappedf(t["b"], 0.01)})
	return r


func _tem(cob: Array, t: Dictionary) -> bool:
	return cob.any(func(c): return c["em_x"] == t["em_x"] and absf(c["linha"] - t["linha"]) < 0.02 and c["a"] <= t["a"] + 0.02 and c["b"] >= t["b"] - 0.02)


func _dif(a: Array, b: Array) -> String:
	return "antes %s | depois %s" % [a.filter(func(t): return not t in b).map(_t), b.filter(func(t): return not t in a).map(_t)]


func _t(t: Dictionary) -> String:
	return "%s=%.2f [%.2f, %.2f]" % ["z" if t["em_x"] else "x", t["linha"], t["a"], t["b"]]


func _p(p: Vector3) -> String:
	return "(%.2f, %.2f)" % [p.x, p.z]
