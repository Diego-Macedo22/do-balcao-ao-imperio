class_name Paredes
extends RefCounted
## A geometria das paredes de dentro, num lugar só: onde uma parede pode começar e acabar, como ela encontra as outras
## e como uma porta entra numa parede que já existe. O modo Obra (visto de cima) e o jeito de levar o móvel na mão
## (Construcao) perguntam aqui.
##
## Parede é um trecho reto no chão: {em_x, linha, a, b, y}. `em_x`: corre no eixo X (senão, no Z); `linha`: a coordenada
## fixa; `a` e `b`: as pontas. O comprimento vai no layout ("comp", em metros; sem ele, 1 m).
##
## Três regras que evitam vão, parede dobrada e quina aberta:
## 1. A grade é de 1 m a partir do canto da loja, mas a linha de uma parede que já está ali manda na da grade.
## 2. Parede pode encostar em parede (quina, T, cruz). Só não pode ficar em cima de outra nem atravessar no meio.
## 3. O que já existe não é mexido: o trecho que já tem parede é aproveitado, e só o que falta é construído.

const ESPESSURA := 0.15
const MEIA := ESPESSURA / 2.0
const PASSO := 1.0
const PUXA := 0.5  # a linha de uma parede a menos disto vale mais que a da grade
const TOL := 0.06
const PASSO_PORTA := 0.5  # a porta anda de meio em meio metro ao longo da parede
const ALCANCE_PORTA := 1.6  # mirou a menos disto da parede: a porta gruda nela
const FOLGA_PORTA := 0.55  # espaço livre pra passar, de cada lado
const LADO_MAX := 40.0


# --- Trechos ------------------------------------------------------------------------------

## Parede de dentro, porta ou janela na parede. ("provisoria": porta que ainda está só na prévia da compra.)
static func eh(o: ObjetoLoja) -> bool:
	return o != null and is_instance_valid(o) and not o.is_queued_for_deletion() and not o.has_meta("provisoria") and bool(Dados.peca(o.id_peca).get("obra", false))


## Abertura: porta ou janela. Ocupa o lugar de um pedaço da parede.
static func eh_abertura(id: String) -> bool:
	var cat := Dados.peca(id)
	return bool(cat.get("obra", false)) and id != "parede"


static func eh_porta(id: String) -> bool:
	return str(Dados.peca(id).get("script", "")) == "porta_parede"


static func eh_janela(id: String) -> bool:
	return str(Dados.peca(id).get("script", "")) in ["janela_parede", "janela_drive"]


## Porta ou janela de comprar, mover e trocar na ferramenta de portas (a janela de entrega, não).
static func eh_vao(id: String) -> bool:
	return eh_porta(id) or eh_janela(id)


static func trecho_de(pos: Vector3, giro: float, comp: float) -> Dictionary:
	var em_x := absf(sin(giro)) < 0.5
	var c := pos.x if em_x else pos.z
	return {"em_x": em_x, "linha": pos.z if em_x else pos.x, "a": c - comp / 2.0, "b": c + comp / 2.0, "y": pos.y}


static func trecho(o: ObjetoLoja) -> Dictionary:
	var t := trecho_de(o.position, o.rotation.y, o.tamanho.x)
	t["obj"] = o
	var c := casca_da(o)
	if c != "":
		t["casca"] = c
	return t


static func centro(t: Dictionary) -> Vector3:
	var c := (float(t["a"]) + float(t["b"])) / 2.0
	return Vector3(c, t["y"], t["linha"]) if t["em_x"] else Vector3(t["linha"], t["y"], c)


static func ponto(t: Dictionary, v: float) -> Vector3:
	return Vector3(v, t["y"], t["linha"]) if t["em_x"] else Vector3(t["linha"], t["y"], v)


static func trechos(loja: Loja, y: float, fora: Array = []) -> Array:
	var r := []
	for o in loja.pecas:
		if eh(o) and not o in fora and absf(o.position.y - y) < 0.3 and casca_da(o) == "":
			r.append(trecho(o))
	return r


# --- Paredes originais (as de fora) --------------------------------------------------------
# A parede de fora não é cortada em pedaços: ela é uma peça só, e a porta ou janela posta nela abre um vão no desenho e na
# colisão (ObjetoLoja.definir_vaos). O encaixe, a prévia e a compra são os mesmos das paredes de dentro.

const MARGEM_CASCA := 0.12  # da quina até a primeira abertura


## O pedaço de uma parede original onde cabe alguma coisa, de canto a canto por dentro da loja. {} = a peça não é da casca.
static func trecho_casca(loja: Loja, id: String) -> Dictionary:
	var c := loja._casca(id)
	if c.is_empty():
		return {}
	var r := loja.retangulo_lote()
	var em_x: bool = c[1].x > c[1].z
	var meio: float = c[0].x if em_x else c[0].z
	var meia: float = (c[1].x if em_x else c[1].z) / 2.0
	return {"em_x": em_x, "linha": c[0].z if em_x else c[0].x, "y": 0.0, "casca": id,
		"a": maxf(meio - meia, r.position.x if em_x else r.position.y), "b": minf(meio + meia, r.end.x if em_x else r.end.y)}


## Em que parede original esta abertura está ("" = numa parede construída).
static func casca_da(o: ObjetoLoja) -> String:
	if o.loja == null or not eh_abertura(o.id_peca) or o.position.y > 1.0:
		return ""
	var em_x := absf(sin(o.rotation.y)) < 0.5
	for id: String in Loja.CASCA:
		var t := trecho_casca(o.loja, id)
		var v := o.position.x if em_x else o.position.z
		if t["em_x"] == em_x and absf((o.position.z if em_x else o.position.x) - float(t["linha"])) < TOL and v > float(t["a"]) - 0.3 and v < float(t["b"]) + 0.3:
			return id
	return ""


## As aberturas instaladas em cada parede original: {id: [objeto...]}.
static func aberturas_da_casca(loja: Loja, fora: ObjetoLoja = null) -> Dictionary:
	var r := {}
	for o in loja.pecas:
		if is_instance_valid(o) and o != fora and eh(o) and eh_abertura(o.id_peca):
			var c := casca_da(o)
			if c != "":
				r[c] = (r.get(c, []) as Array) + [o]
	return r


## Onde ainda cabe uma abertura nas paredes originais: sem as outras aberturas e partidas onde uma parede de dentro encosta.
static func faixas_casca(loja: Loja, y: float, fora: ObjetoLoja = null, para_porta := true) -> Array:
	var r := []
	if y > 1.0:
		return r
	var postas := aberturas_da_casca(loja, fora)
	var dentro := trechos(loja, y)
	for id: String in Loja.CASCA:
		var t := trecho_casca(loja, id)
		if t.is_empty():
			continue
		var tira := []  # [de, até] que não serve
		for o: ObjetoLoja in postas.get(id, []):
			var q := trecho(o)
			tira.append([q["a"], q["b"]])
		if para_porta:
			for u: Dictionary in dentro:
				if u["em_x"] != t["em_x"] and minf(absf(float(u["a"]) - float(t["linha"])), absf(float(u["b"]) - float(t["linha"]))) < 0.3:
					tira.append([float(u["linha"]) - MEIA, float(u["linha"]) + MEIA])
		tira.sort_custom(func(p, q): return p[0] < q[0])
		var margem := MARGEM_CASCA if para_porta else 0.0
		var a := float(t["a"]) + margem
		var fim := float(t["b"]) - margem
		for v: Array in tira + [[fim, fim]]:
			if minf(v[0], fim) - a > 0.3:
				var f := t.duplicate()
				f["a"] = a
				f["b"] = minf(v[0], fim)
				r.append(f)
			a = maxf(a, v[1])
	return r


## Cada parede original com os vãos das portas e janelas que estão nela, no desenho e na colisão. Chamar quando o layout muda.
static func abrir_casca(loja: Loja) -> void:
	var postas := aberturas_da_casca(loja)
	for p in loja.pecas:
		if not is_instance_valid(p) or not p.id_peca in Loja.CASCA:
			continue
		var t := trecho_casca(loja, p.id_peca)
		var vaos := []  # [x0, x1, y0, y1, é porta] ao longo da parede, no sentido do mundo, contado do meio dela
		for o: ObjetoLoja in postas.get(p.id_peca, []):
			var cfg := PortaParede.dados_porta(o.id_peca)
			var v: Array = cfg.get("vao", [0.9, 2.3])
			var eixo := o.global_basis.x if o.is_inside_tree() else o.basis.x
			var c: float = (o.position.x - p.position.x if t["em_x"] else o.position.z - p.position.z) + float(cfg.get("centro", 0.0)) * signf(eixo.x if t["em_x"] else eixo.z)
			vaos.append([snappedf(c - float(v[0]) / 2.0, 0.001), snappedf(c + float(v[0]) / 2.0, 0.001), float(cfg.get("peitoril", 0.0)), float(v[1]), eh_porta(o.id_peca)])
			(o as PortaParede).na_casca = true
		vaos.sort_custom(func(m, n): return m[0] < n[0])
		p.definir_vaos(vaos)
	for o in loja.pecas:
		if is_instance_valid(o) and o is PortaParede and o.na_casca and casca_da(o) == "":
			o.na_casca = false


## Os vãos da frente pra rua, [x0, x1, y0, y1, é porta] no x do mundo: a fachada não tapa nenhum.
static func vaos_da_frente(loja: Loja) -> Array:
	var r := []
	for p in loja.pecas:
		if is_instance_valid(p) and not p.is_queued_for_deletion() and p.id_peca in ["parede_frente_esq", "parede_frente_dir"]:
			for v: Array in p.vaos:
				r.append([v[0] + p.position.x, v[1] + p.position.x, v[2], v[3], v[4]])
	return r


## A loja cresceu: as aberturas das paredes originais vão junto com elas.
static func levar_na_casca(loja: Loja, postas: Dictionary) -> void:
	for id: String in postas:
		var t := trecho_casca(loja, id)
		for o: ObjetoLoja in postas[id]:
			var meia := o.tamanho.x / 2.0
			var v := clampf(o.position.x if t["em_x"] else o.position.z, float(t["a"]) + meia, float(t["b"]) - meia)
			o.position = ponto(t, v)
			loja._atualizar_dados_peca(o)


# --- Encostar na parede (quadro, TV, placa, vassoura) ---------------------------------------

## A face de parede mais perto de `mira`, original ou construída, dos dois lados. Quem chega olhando de `olho` pega a face que
## vê primeiro. {} = nada a menos de `alcance`. Devolve {pos (centro do objeto no chão), giro (costas pra parede), n, d}.
static func face(loja: Loja, mira: Vector3, larg: float, prof: float, y: float, alcance := INF, olho := Vector3.INF, fora: Array = [], janelas := false) -> Dictionary:
	var lisas := []
	var ts := trechos(loja, y, fora)
	for f in _faixas(ts.filter(func(t): return (t["obj"] as ObjetoLoja).id_peca == "parede"), ts):
		lisas.append([f, MEIA, 1.0])
		lisas.append([f, MEIA, -1.0])
	var r := loja.retangulo_lote()
	var bordas := faixas_casca(loja, y, null, false) if not janelas and y < 1.0 else []
	if bordas.is_empty():  # no andar de cima, a borda da laje; pro que fica no chão, a parede toda
		bordas = [{"em_x": true, "linha": r.position.y - 0.1, "a": r.position.x, "b": r.end.x}, {"em_x": true, "linha": r.end.y + 0.1, "a": r.position.x, "b": r.end.x},
			{"em_x": false, "linha": r.position.x - 0.1, "a": r.position.y, "b": r.end.y}, {"em_x": false, "linha": r.end.x + 0.1, "a": r.position.y, "b": r.end.y}]
	for f: Dictionary in bordas:
		var meio := r.get_center().y if f["em_x"] else r.get_center().x
		lisas.append([f, 0.1, 1.0 if float(f["linha"]) < meio else -1.0])
	var melhor := {}
	var nota := INF
	for x: Array in lisas:
		var f: Dictionary = x[0]
		if float(f["b"]) - float(f["a"]) < larg - 0.01:
			continue
		var linha_f := float(f["linha"]) + float(x[1]) * float(x[2])
		var m := mira
		var perp := (m.z if f["em_x"] else m.x) - linha_f
		if olho.is_finite():
			var de := (olho.z if f["em_x"] else olho.x) - linha_f
			if de * float(x[2]) < 0.0:
				continue  # deste lado o jogador não vê
			if perp * float(x[2]) < 0.0:  # a mira passou da parede: vale onde ela cruzou
				m = olho.lerp(mira, de / (de - perp))
				perp = 0.0
		elif perp * float(x[2]) < -0.3:
			continue
		var v := clampf(snappedf(m.x if f["em_x"] else m.z, 0.25), float(f["a"]) + larg / 2.0, float(f["b"]) - larg / 2.0)
		var n := Vector3(0, 0, x[2]) if f["em_x"] else Vector3(x[2], 0, 0)
		var p := (Vector3(v, 0, linha_f) if f["em_x"] else Vector3(linha_f, 0, v)) + n * prof / 2.0
		var d := Vector2(p.x - m.x, p.z - m.z).length()
		if olho.is_finite():  # a parede da frente ganha da que está atrás dela
			d += 0.35 * Vector2(m.x - olho.x, m.z - olho.z).length()
		if d < nota:
			nota = d
			p.y = y
			melhor = {"pos": p, "giro": atan2(n.x, n.z), "n": n, "d": Vector2(p.x - m.x, p.z - m.z).length()}
	return melhor if not melhor.is_empty() and float(melhor["d"]) <= alcance else {}


## Quadro que ficou sem parede atrás (ela saiu, ou uma janela entrou ali) vai pra parede livre mais perto: nada fica no ar.
static func reassentar(loja: Loja) -> void:
	for o in loja.pecas:
		if not is_instance_valid(o) or o.is_queued_for_deletion() or not bool(Dados.peca(o.id_peca).get("na_parede", false)) or o.has_meta("provisoria"):
			continue
		var y := roundf(o.position.y / 0.01) * 0.01
		var f := face(loja, o.position, o.tamanho.x, o.tamanho.z, y, 0.3)
		if not f.is_empty() and absf(angle_difference(float(f["giro"]), o.rotation.y)) < 0.1:
			continue
		f = face(loja, o.position, o.tamanho.x, o.tamanho.z, y)
		if f.is_empty():
			continue
		o.position = f["pos"]
		o.rotation.y = f["giro"]
		loja._atualizar_dados_peca(o)


## Os quatro limites da loja no andar: no térreo a parede de fora já fica ali; em cima só tem a mureta, e a parede
## encostada nela entra pra dentro da laje.
static func limites(loja: Loja, y: float) -> Rect2:
	var r := loja.retangulo_lote()
	return r if y < 1.0 else r.grow(-MEIA - 0.005)


static func _na_borda(loja: Loja, em_x: bool, linha: float, y: float) -> bool:
	if y > 1.0:
		return false
	var r := loja.retangulo_lote()
	return (absf(linha - r.position.y) < TOL or absf(linha - r.end.y) < TOL) if em_x \
		else (absf(linha - r.position.x) < TOL or absf(linha - r.end.x) < TOL)


# --- Grade --------------------------------------------------------------------------------

## As linhas onde pode correr uma parede no eixo pedido, na faixa [de, ate] do outro eixo: a grade de 1 m da loja, com as
## linhas das paredes que já estão ali no lugar das da grade que ficam perto delas.
static func linhas(ts: Array, loja: Loja, y: float, em_x: bool, de: float, ate: float) -> Array:
	var lote := loja.retangulo_lote()
	var lim := limites(loja, y)
	var ini := lote.position.y if em_x else lote.position.x
	var fim := lote.end.y if em_x else lote.end.x
	var bordas := [lim.position.y, lim.end.y] if em_x else [lim.position.x, lim.end.x]
	var ja := []
	for t: Dictionary in ts:
		if t["em_x"] == em_x and float(t["b"]) > minf(de, ate) - TOL and float(t["a"]) < maxf(de, ate) + TOL \
				and not ja.any(func(v): return absf(v - float(t["linha"])) < TOL):
			ja.append(float(t["linha"]))
	var r := bordas.duplicate()
	r.append_array(ja)
	var ate_onde := fim
	if y < 1.0 and loja.tem_patio():
		ate_onde = loja.retangulo_patio().end.y if em_x else fim
	var v := ini + PASSO
	while v < ate_onde - TOL:
		if not ja.any(func(q): return absf(q - v) < PUXA - 0.01) and absf(v - fim) > TOL:
			r.append(v)
		v += PASSO
	r.sort()
	return r


static func perto(v: float, opcoes: Array) -> float:
	var melhor := v
	var d := INF
	for o: float in opcoes:
		if absf(o - v) < d - 0.0001:
			d = absf(o - v)
			melhor = o
	return melhor


# --- Planejar -----------------------------------------------------------------------------

## Uma parede reta de `a` até `b` (manda o lado mais comprido). Devolve os trechos: {em_x, linha, a, b, y, pos, giro, comp,
## estado}. estado: "nova" (vai ser construída) ou "tem" (já tem parede ali: aproveita).
static func linha(loja: Loja, a: Vector3, b: Vector3, y: float) -> Array:
	if Vector2(b.x - a.x, b.z - a.z).length() < 0.35:
		return []  # um tremido do dedo não é parede
	var ts := trechos(loja, y)
	var em_x := absf(b.x - a.x) >= absf(b.z - a.z)
	var va := a.x if em_x else a.z
	var vb := b.x if em_x else b.z
	var l := perto(a.z if em_x else a.x, linhas(ts, loja, y, em_x, va, vb))
	var pontas := linhas(ts, loja, y, not em_x, l, l)
	return _cortar(ts, loja, y, em_x, l, perto(va, pontas), perto(vb, pontas))


## As quatro paredes de um cômodo com cantos em `a` e `b`. [] se ficou pequeno demais.
static func comodo(loja: Loja, a: Vector3, b: Vector3, y: float) -> Array:
	var r := cantos(loja, a, b, y)
	if not r.has_area():
		return []
	var ts := trechos(loja, y)
	return _cortar(ts, loja, y, true, r.position.y, r.position.x, r.end.x) + _cortar(ts, loja, y, true, r.end.y, r.position.x, r.end.x) \
		+ _cortar(ts, loja, y, false, r.position.x, r.position.y, r.end.y) + _cortar(ts, loja, y, false, r.end.x, r.position.y, r.end.y)


## O retângulo do cômodo já encaixado na grade e nas paredes de perto (x, z).
static func cantos(loja: Loja, a: Vector3, b: Vector3, y: float) -> Rect2:
	var ts := trechos(loja, y)
	var xs := linhas(ts, loja, y, false, a.z, b.z)
	var zs := linhas(ts, loja, y, true, a.x, b.x)
	var x0 := perto(minf(a.x, b.x), xs)
	var x1 := perto(maxf(a.x, b.x), xs)
	var z0 := perto(minf(a.z, b.z), zs)
	var z1 := perto(maxf(a.z, b.z), zs)
	if x1 - x0 < 0.9 or z1 - z0 < 0.9:
		return Rect2()
	return Rect2(x0, z0, x1 - x0, z1 - z0)


## Corta a parede onde ela encontra outras (e na grade, pra cada pedaço ter perto de 1 m) e separa o que já existe.
static func _cortar(ts: Array, loja: Loja, y: float, em_x: bool, l: float, va: float, vb: float) -> Array:
	var de := minf(va, vb)
	var ate := maxf(va, vb)
	if ate - de < 0.3 or ate - de > LADO_MAX:
		return []
	var firmes := [de, ate]
	var iguais := []
	for t: Dictionary in ts:
		if t["em_x"] == em_x:
			if absf(float(t["linha"]) - l) < TOL:
				iguais.append(t)
				for v: float in [t["a"], t["b"]]:
					if v > de and v < ate:
						firmes.append(v)
		elif float(t["linha"]) > de and float(t["linha"]) < ate and l > float(t["a"]) - TOL and l < float(t["b"]) + TOL:
			firmes.append(float(t["linha"]))
	var cortes := firmes.duplicate()
	var lote := loja.retangulo_lote()
	var v0 := lote.position.x if em_x else lote.position.y
	var v := v0 + ceilf((de - v0) / PASSO) * PASSO
	while v < ate:
		if not firmes.any(func(f): return absf(f - v) < 0.35):
			cortes.append(v)
		v += PASSO
	cortes.sort()
	var r := []
	var borda := _na_borda(loja, em_x, l, y)
	for i in cortes.size() - 1:
		var p := float(cortes[i])
		var q := float(cortes[i + 1])
		if q - p < 0.05:
			continue
		var t := {"em_x": em_x, "linha": l, "a": p, "b": q, "y": y}
		var meio := (p + q) / 2.0
		var dono: Array = iguais.filter(func(o): return meio > float(o["a"]) and meio < float(o["b"]))
		r.append(completar(t, "tem" if borda or not dono.is_empty() else "nova"))
		if not dono.is_empty():
			r[-1]["obj"] = dono[0]["obj"]
	return r


static func completar(t: Dictionary, estado := "nova") -> Dictionary:
	t["pos"] = centro(t)
	t["giro"] = 0.0 if t["em_x"] else PI / 2.0
	t["comp"] = float(t["b"]) - float(t["a"])
	t["estado"] = estado
	return t


# --- Encontros ----------------------------------------------------------------------------

## Duas paredes no mesmo andar podem conviver? "" = sim (longe, quina, T, cruz na emenda); senão, o motivo.
static func conflito(p: Dictionary, q: Dictionary, p_abertura := false, q_abertura := false) -> String:
	if p["em_x"] == q["em_x"]:
		var juntas: float = minf(p["b"], q["b"]) - maxf(p["a"], q["a"])
		var dist := absf(float(p["linha"]) - float(q["linha"]))
		if juntas < 0.03 or dist > ESPESSURA + 0.1:
			return ""
		return "motivo_ja_tem_parede" if dist < TOL else "motivo_parede_colada"
	if float(q["linha"]) < float(p["a"]) - MEIA or float(q["linha"]) > float(p["b"]) + MEIA \
			or float(p["linha"]) < float(q["a"]) - MEIA or float(p["linha"]) > float(q["b"]) + MEIA:
		return ""
	var ponta_p: bool = minf(absf(float(q["linha"]) - float(p["a"])), absf(float(q["linha"]) - float(p["b"]))) < 0.1
	var ponta_q: bool = minf(absf(float(p["linha"]) - float(q["a"])), absf(float(p["linha"]) - float(q["b"]))) < 0.1
	if (p_abertura and not ponta_p) or (q_abertura and not ponta_q):
		return "motivo_porta_parede"  # parede chegando no meio de uma porta
	return "" if ponta_p or ponta_q else "motivo_cruza_parede"


## As quinas fechadas: em cada encontro uma parede passa reto e a outra para na face dela; na quina em L, uma cresce meia
## espessura e cobre o canto. Vale igual pra porta e janela. Só o desenho muda (a conta de lugar continua de linha a linha).
static func ajustar_pontas(loja: Loja) -> void:
	var todos := []
	for o in loja.pecas:
		if eh(o) and casca_da(o) == "":
			todos.append(trecho(o))
	for t: Dictionary in todos:
		var o: ObjetoLoja = t["obj"]
		var em_a := _sobra_na_ponta(todos, t, float(t["a"]), true)
		var em_b := _sobra_na_ponta(todos, t, float(t["b"]), false)
		var inverte := cos(o.rotation.y) < 0.0 if t["em_x"] else sin(o.rotation.y) > 0.0  # o -X da peça é a ponta b?
		o.definir_pontas(Vector2(em_b, em_a) if inverte else Vector2(em_a, em_b))


## Quanto o desenho de `t` passa (+) ou falta (-) na ponta `v`.
static func _sobra_na_ponta(todos: Array, t: Dictionary, v: float, na_a: bool) -> float:
	var antes := false  # tem parede atravessada vindo de cada lado da linha
	var depois := false
	var continua := false  # e outra na mesma linha, logo em seguida
	var outra_lisa := false
	for u: Dictionary in todos:
		if u == t or absf(float(u["y"]) - float(t["y"])) > 0.3:
			continue
		if u["em_x"] == t["em_x"]:
			continua = continua or (absf(float(u["linha"]) - float(t["linha"])) < TOL and absf(float(u["b"] if na_a else u["a"]) - v) < TOL)
			continue
		if absf(float(u["linha"]) - v) > 0.1 or float(t["linha"]) < float(u["a"]) - 0.1 or float(t["linha"]) > float(u["b"]) + 0.1:
			continue
		antes = antes or float(u["a"]) < float(t["linha"]) - 0.1
		depois = depois or float(u["b"]) > float(t["linha"]) + 0.1
		outra_lisa = (u["obj"] as ObjetoLoja).id_peca == "parede"
	var atravessa := antes and depois
	if continua:
		return -MEIA if atravessa and not t["em_x"] else 0.0  # na cruz, passa reto quem corre em X
	if atravessa:
		return -MEIA
	if not antes and not depois:
		return 0.0
	# quina em L: a parede lisa cobre o canto; entre duas iguais, a que corre em X
	var lisa := (t["obj"] as ObjetoLoja).id_peca == "parede"
	return MEIA if (t["em_x"] if lisa == outra_lisa else lisa) else -MEIA


# --- Pôr, tirar e emendar -----------------------------------------------------------------

static func entrada(t: Dictionary, id := "parede") -> Dictionary:
	var p := centro(t)
	var d := {"id": id, "pos": [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)], "giro": 0.0 if t["em_x"] else 90.0}
	var comp := snappedf(float(t["b"]) - float(t["a"]), 0.001)
	if id == "parede" and not is_equal_approx(comp, 1.0):
		d["comp"] = comp
	return d


static func por(loja: Loja, t: Dictionary, tintas := {}) -> ObjetoLoja:
	var d := entrada(t)
	d.merge(tintas_da_entrada(tintas, float(d["giro"])))
	(loja.layout["pecas"] as Array).append(d)
	return loja.colocar_peca(d)


static func tirar(loja: Loja, o: ObjetoLoja) -> void:
	loja.pecas.erase(o)
	(loja.layout["pecas"] as Array).erase(o.get_meta("dados", {}))
	o.visible = false
	o.collision_layer = 0
	o.queue_free()


## As cores de cada face pelo lado do mundo ({"mais": pintura, "menos": pintura}), pra passar de uma peça pra outra virada.
## Vai junto o "gratis" da parede feita com o material da aula: a sobra dela também não rende dinheiro.
static func tintas(o: ObjetoLoja) -> Dictionary:
	var d: Dictionary = o.get_meta("dados", {})
	var em_x := absf(sin(o.rotation.y)) < 0.5
	var frente_mais := cos(o.rotation.y) > 0.0 if em_x else sin(o.rotation.y) > 0.0
	var r := {}
	if d.has("tinta_frente"):
		r["mais" if frente_mais else "menos"] = d["tinta_frente"]
	if d.has("tinta_tras"):
		r["menos" if frente_mais else "mais"] = d["tinta_tras"]
	if o.id_peca == "parede" and d.get("gratis", false):
		r["gratis"] = true
	return r


static func tintas_da_entrada(t: Dictionary, giro_graus: float) -> Dictionary:
	var a := deg_to_rad(giro_graus)
	var frente_mais := cos(a) > 0.0 if absf(sin(a)) < 0.5 else sin(a) > 0.0
	var r := {}
	if t.has("mais"):
		r["tinta_frente" if frente_mais else "tinta_tras"] = t["mais"]
	if t.has("menos"):
		r["tinta_tras" if frente_mais else "tinta_frente"] = t["menos"]
	if t.get("gratis", false):
		r["gratis"] = true
	return r


## Passa a cor das faces da parede ({"mais", "menos"}) pra porta que entrou nela.
static func vestir(loja: Loja, o: ObjetoLoja, cor: Dictionary) -> void:
	var d: Dictionary = o.get_meta("dados")
	var nova := tintas_da_entrada(cor, rad_to_deg(o.rotation.y))
	nova.erase("gratis")  # a parede era da aula; a porta, não
	if nova.get("tinta_frente") == d.get("tinta_frente") and nova.get("tinta_tras") == d.get("tinta_tras"):
		return
	d.erase("tinta_frente")
	d.erase("tinta_tras")
	d.merge(nova)
	loja.revestir(o)


## Junta os pedaços vizinhos da mesma cor e corta de novo na grade de 1 m: depois de uma porta ir embora, a parede fica
## com as mesmas emendas de antes dela. Quina e T continuam sendo emenda.
static func emendar(loja: Loja, em_x: bool, l: float, y: float) -> void:
	var ts := trechos(loja, y).filter(func(t): return t["em_x"] == em_x and absf(float(t["linha"]) - l) < TOL \
		and (t["obj"] as ObjetoLoja).id_peca == "parede")
	ts.sort_custom(func(p, q): return p["a"] < q["a"])
	var fila := []
	for i in ts.size():
		var t: Dictionary = ts[i]
		if not fila.is_empty() and (absf(float(fila[-1]["b"]) - float(t["a"])) > TOL or _tem_encontro(loja, t, float(t["a"])) or tintas(fila[-1]["obj"]) != tintas(t["obj"])):
			_recortar(loja, fila)
			fila = []
		fila.append(t)
	_recortar(loja, fila)


static func _recortar(loja: Loja, fila: Array) -> void:
	if fila.size() < 2:
		return
	var em_x: bool = fila[0]["em_x"]
	var de := float(fila[0]["a"])
	var ate := float(fila[-1]["b"])
	var cortes := [de]
	var v := _na_grade(loja, em_x, de)
	while v < ate - 0.35:
		if v > de + 0.35:
			cortes.append(v)
		v += PASSO
	cortes.append(ate)
	# só mexe no que mudou: do primeiro corte diferente até o último
	var tem := fila.map(func(t): return float(t["a"])) + [ate]
	var falta := func(c: float, lista: Array) -> bool: return not lista.any(func(q): return absf(q - c) < 0.02)
	if not cortes.any(func(c): return falta.call(c, tem)) and not tem.any(func(c): return falta.call(c, cortes)):
		return
	var cor := tintas(fila[0]["obj"])
	for i in cortes.size() - 1:
		var a := float(cortes[i])
		var b := float(cortes[i + 1])
		if not fila.any(func(t): return absf(float(t["a"]) - a) < 0.02 and absf(float(t["b"]) - b) < 0.02):
			for t in fila:
				if float(t["a"]) < b - 0.02 and float(t["b"]) > a + 0.02 and is_instance_valid(t["obj"]) and eh(t["obj"]):
					tirar(loja, t["obj"])
			por(loja, {"em_x": em_x, "linha": fila[0]["linha"], "a": a, "b": b, "y": fila[0]["y"]}, cor)


## A primeira linha da grade da loja a partir de `v`.
static func _na_grade(loja: Loja, em_x: bool, v: float) -> float:
	var lote := loja.retangulo_lote()
	var v0 := lote.position.x if em_x else lote.position.y
	return v0 + ceilf((v - v0) / PASSO - 0.001) * PASSO


## Alguma parede atravessada encosta neste ponto da linha?
static func _tem_encontro(loja: Loja, t: Dictionary, v: float) -> bool:
	return trechos(loja, t["y"]).any(func(u): return u["em_x"] != t["em_x"] and absf(float(u["linha"]) - v) < 0.1 \
		and float(t["linha"]) > float(u["a"]) - 0.1 and float(t["linha"]) < float(u["b"]) + 0.1)


# --- Portas e janelas numa parede ---------------------------------------------------------

## Onde uma abertura de `largura` cabe na parede mais perto de `mira`. `fora`: a abertura que está sendo levada (o lugar dela
## volta a ser parede). Devolve {motivo, em_x, linha, a, b, y, pos, giro}; motivo "" = cabe.
static func encaixar(loja: Loja, mira: Vector3, largura: float, y: float, fora: ObjetoLoja = null, de_onde := {}) -> Dictionary:
	var ts := trechos(loja, y, [fora])
	var paredes := ts.filter(func(t): return (t["obj"] as ObjetoLoja).id_peca == "parede")
	if not de_onde.is_empty() and not de_onde.has("casca"):
		paredes.append(de_onde)
	var melhor := {"motivo": "motivo_porta_sem_parede"}
	var melhor_d := ALCANCE_PORTA
	var curta := {}
	var curta_d := 0.5
	for f in _faixas(paredes, ts) + faixas_casca(loja, y, fora):
		var v := mira.x if f["em_x"] else mira.z
		var fora_da_linha := absf((mira.z if f["em_x"] else mira.x) - float(f["linha"]))
		var a := float(f["a"])
		var b := float(f["b"])
		if b - a < largura - 0.02:
			var dc := Vector2(fora_da_linha, maxf(maxf(a - v, v - b), 0.0)).length()
			if dc < curta_d:
				curta_d = dc
				curta = {"motivo": "motivo_parede_curta"}
			continue
		var ini := clampf(v - largura / 2.0, a, maxf(a, b - largura))
		var na_grade := a + roundf((ini - a) / PASSO_PORTA) * PASSO_PORTA
		if na_grade > b - largura + 0.01 or absf(b - largura - ini) < absf(na_grade - ini):
			na_grade = maxf(a, b - largura)
		var c := na_grade + largura / 2.0
		var d := Vector2(fora_da_linha, c - v).length()
		if d < melhor_d:
			melhor_d = d
			melhor = {"motivo": "", "em_x": f["em_x"], "linha": f["linha"], "a": na_grade, "b": na_grade + largura, "y": y}
			if f.has("casca"):
				melhor["casca"] = f["casca"]
	if melhor["motivo"] != "":
		return curta if not curta.is_empty() else melhor
	melhor["pos"] = centro(melhor)
	melhor["giro"] = 0.0 if melhor["em_x"] else PI / 2.0
	return melhor


## O lugar livre mais perto de `mira` onde uma abertura de `largura` cabe, em qualquer parede do andar. {} = não tem.
## `giro`: de onde a câmera olha; parede de frente pra ela ganha da que se vê de quina.
static func melhor_lugar(loja: Loja, mira: Vector3, largura: float, y: float, giro := 0.0) -> Dictionary:
	var ts := trechos(loja, y)
	var opcoes := []
	for f in _faixas(ts.filter(func(t): return (t["obj"] as ObjetoLoja).id_peca == "parede"), ts) + faixas_casca(loja, y):
		var a := float(f["a"])
		while a <= float(f["b"]) - largura + 0.02:
			var t := {"motivo": "", "em_x": f["em_x"], "linha": f["linha"], "a": a, "b": a + largura, "y": y}
			if f.has("casca"):
				t["casca"] = f["casca"]
			t["pos"] = centro(t)
			t["giro"] = 0.0 if t["em_x"] else PI / 2.0
			opcoes.append(t)
			a += PASSO_PORTA
	var de_frente := absf(sin(giro)) < 0.72
	var nota := func(t: Dictionary) -> float: return (t["pos"] as Vector3).distance_to(mira) + (0.0 if t["em_x"] == de_frente else 2.5)
	opcoes.sort_custom(func(p, q): return nota.call(p) < nota.call(q))
	for t in opcoes.slice(0, 40):
		if na_frente(loja, t) == null:
			return t
	return opcoes[0] if not opcoes.is_empty() else {}


## Pedaços contínuos de parede lisa, partidos onde outra parede encosta.
static func _faixas(paredes: Array, todos: Array) -> Array:
	var r := []
	var resto := paredes.duplicate()
	resto.sort_custom(func(p, q):
		if p["em_x"] != q["em_x"]:
			return p["em_x"]
		if absf(float(p["linha"]) - float(q["linha"])) > TOL:
			return p["linha"] < q["linha"]
		return p["a"] < q["a"])
	for t: Dictionary in resto:
		var u: Dictionary = r[-1] if not r.is_empty() else {}
		if not u.is_empty() and u["em_x"] == t["em_x"] and absf(float(u["linha"]) - float(t["linha"])) < TOL and absf(float(u["b"]) - float(t["a"])) < TOL \
				and not _encosta(todos, t, float(t["a"])):
			u["b"] = t["b"]
		else:
			r.append({"em_x": t["em_x"], "linha": t["linha"], "a": t["a"], "b": t["b"], "y": t["y"]})
	# parede atravessada que chega no meio de um pedaço também parte
	var partidos := []
	for f: Dictionary in r:
		var cortes := [float(f["a"]), float(f["b"])]
		for u: Dictionary in todos:
			if u["em_x"] != f["em_x"] and float(u["linha"]) > float(f["a"]) + 0.1 and float(u["linha"]) < float(f["b"]) - 0.1 \
					and float(f["linha"]) > float(u["a"]) - 0.1 and float(f["linha"]) < float(u["b"]) + 0.1:
				cortes.append(float(u["linha"]))
		cortes.sort()
		for i in cortes.size() - 1:
			if cortes[i + 1] - cortes[i] > 0.05:
				partidos.append({"em_x": f["em_x"], "linha": f["linha"], "a": cortes[i], "b": cortes[i + 1], "y": f["y"]})
	return partidos


static func _encosta(todos: Array, t: Dictionary, v: float) -> bool:
	return todos.any(func(u): return u["em_x"] != t["em_x"] and absf(float(u["linha"]) - v) < 0.1 \
		and float(t["linha"]) > float(u["a"]) - 0.1 and float(t["linha"]) < float(u["b"]) + 0.1)


## As paredes que cedem lugar pra uma abertura em `enc`, com o que sobra de cada uma: [{obj, sobras: [trecho]}].
static func cede(loja: Loja, enc: Dictionary, fora: ObjetoLoja = null) -> Array:
	var r := []
	for t in trechos(loja, enc["y"], [fora]):
		if (t["obj"] as ObjetoLoja).id_peca != "parede" or t["em_x"] != enc["em_x"] or absf(float(t["linha"]) - float(enc["linha"])) > TOL:
			continue
		if minf(t["b"], enc["b"]) - maxf(t["a"], enc["a"]) < 0.02:
			continue
		var sobras := []
		if float(enc["a"]) - float(t["a"]) > 0.05:
			sobras.append({"em_x": t["em_x"], "linha": t["linha"], "a": t["a"], "b": enc["a"], "y": t["y"]})
		if float(t["b"]) - float(enc["b"]) > 0.05:
			sobras.append({"em_x": t["em_x"], "linha": t["linha"], "a": enc["b"], "b": t["b"], "y": t["y"]})
		r.append({"obj": t["obj"], "sobras": sobras})
	return r


## Abre o lugar na parede: troca as paredes que cedem pelas sobras delas. Devolve as cores da parede (pra porta herdar).
static func abrir_lugar(loja: Loja, enc: Dictionary, fora: ObjetoLoja = null) -> Dictionary:
	var cor := {}
	for c in cede(loja, enc, fora):
		var t := tintas(c["obj"])
		if cor.is_empty():
			cor = t
		tirar(loja, c["obj"])
		for s in c["sobras"]:
			por(loja, s, t)
	return cor


## Fecha com parede o lugar de onde uma abertura saiu, na cor que ela tinha, e emenda com os vizinhos.
static func fechar_lugar(loja: Loja, t: Dictionary, cor := {}) -> void:
	if t.has("casca"):
		return  # a parede original se fecha sozinha (abrir_casca)
	var n := maxi(1, roundi((float(t["b"]) - float(t["a"])) / PASSO))
	var passo := (float(t["b"]) - float(t["a"])) / n
	for i in n:
		por(loja, {"em_x": t["em_x"], "linha": t["linha"], "a": float(t["a"]) + passo * i, "b": float(t["a"]) + passo * (i + 1), "y": t["y"]}, cor)
	emendar(loja, t["em_x"], t["linha"], t["y"])


## Móvel na passagem da porta em `enc`? Devolve a peça que atrapalha (null = livre).
static func na_frente(loja: Loja, enc: Dictionary, fora: Array = []) -> ObjetoLoja:
	var meia := Vector2((float(enc["b"]) - float(enc["a"])) / 2.0 - 0.12, MEIA + FOLGA_PORTA)
	for o in loja.pecas:
		if not is_instance_valid(o) or o in fora or eh(o) or not o.bloqueia or o.id_peca in Loja.CASCA or absf(o.position.y - float(enc["y"])) > 0.3 \
				or Construcao.nao_ocupa_chao(o.id_peca):
			continue
		if Construcao._sobrepoe(enc["pos"], meia, enc["giro"], o.global_position, Vector2(o.tamanho.x, o.tamanho.z) / 2.0 - Vector2.ONE * 0.02, o.rotation.y):
			return o
	return null


# --- Pose de uma parede solta (mover um trecho, ou levar na mão) ----------------------------

## Encaixa um trecho de `comp` m perto de `mira`, na linha e na ponta mais próximas.
static func pose(loja: Loja, mira: Vector3, giro: float, comp: float, y: float, fora: ObjetoLoja = null) -> Transform3D:
	giro = roundf(giro / (PI / 2.0)) * PI / 2.0
	var em_x := absf(sin(giro)) < 0.5
	var ts := trechos(loja, y, [fora])
	var v := mira.x if em_x else mira.z
	var l := perto(mira.z if em_x else mira.x, linhas(ts, loja, y, em_x, v - comp / 2.0, v + comp / 2.0))
	var pontas := linhas(ts, loja, y, not em_x, l, l)
	for t: Dictionary in ts:  # emenda também na ponta de uma parede da mesma linha
		if t["em_x"] == em_x and absf(float(t["linha"]) - l) < TOL:
			pontas.append_array([float(t["a"]), float(t["b"])])
	var a := perto(v - comp / 2.0, pontas)
	var b := perto(v + comp / 2.0, pontas)
	var c := a + comp / 2.0 if absf(a - (v - comp / 2.0)) <= absf(b - (v + comp / 2.0)) else b - comp / 2.0
	return Transform3D(Basis(Vector3.UP, giro), Vector3(c, 0, l) if em_x else Vector3(l, 0, c))


# --- A loja muda de tamanho ---------------------------------------------------------------

## Paredes cuja ponta encosta na linha dada (parede de fora ou da cozinha): [{obj, na_b}].
static func encostadas(loja: Loja, em_x: bool, l: float) -> Array:
	var r := []
	for o in loja.pecas:
		if not eh(o) or o.position.y > 1.0 or casca_da(o) != "":
			continue
		var t := trecho(o)
		if t["em_x"] == em_x:
			continue
		if absf(float(t["a"]) - l) < 0.1:
			r.append({"obj": o, "na_b": false})
		elif absf(float(t["b"]) - l) < 0.1:
			r.append({"obj": o, "na_b": true})
	return r


## Leva a ponta de cada parede encostada até a linha nova (a loja cresceu, a parede da cozinha andou): cresce ou encolhe.
static func seguir(loja: Loja, lista: Array, de: float, para: float) -> void:
	for e: Dictionary in lista:
		var o: ObjetoLoja = e["obj"]
		if not is_instance_valid(o) or not eh(o):
			continue
		var t := trecho(o)
		var cor := tintas(o)
		var cresce := (para - de) if e["na_b"] else (de - para)
		if cresce > 0.0:
			var novo := {"em_x": t["em_x"], "linha": t["linha"], "a": de if e["na_b"] else para, "b": para if e["na_b"] else de, "y": t["y"]}
			var n := maxi(1, roundi(cresce / PASSO))
			for i in n:
				por(loja, {"em_x": t["em_x"], "linha": t["linha"], "a": float(novo["a"]) + cresce / n * i, "b": float(novo["a"]) + cresce / n * (i + 1), "y": t["y"]}, cor)
			emendar(loja, t["em_x"], t["linha"], t["y"])
		elif o.id_peca == "parede":
			t["b" if e["na_b"] else "a"] = para
			tirar(loja, o)
			if float(t["b"]) - float(t["a"]) > 0.05:
				por(loja, t, cor)


## Dá pra encolher as encostadas em `cresce` metros (negativo)? Porta não encolhe e parede não some.
static func pode_seguir(lista: Array, de: float, para: float) -> bool:
	for e: Dictionary in lista:
		var o: ObjetoLoja = e["obj"]
		var cresce := (para - de) if e["na_b"] else (de - para)
		if cresce < 0.0 and (o.id_peca != "parede" or o.tamanho.x + cresce < 0.2):
			return false
	return true


## Save antigo: a folha da porta vai-e-vem era uma peça solta em cima da moldura (e ficava pra trás quando a parede mudava de
## lugar). Agora a porta é uma peça só.
static func arrumar_layout(layout: Dictionary) -> void:
	var ps: Array = layout.get("pecas", [])
	for d in ps.duplicate():
		if str((d as Dictionary).get("id", "")) == "porta_vaivem":
			ps.erase(d)
