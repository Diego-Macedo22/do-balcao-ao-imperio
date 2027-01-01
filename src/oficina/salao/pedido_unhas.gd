class_name PedidoUnhas
extends RefCounted
## O que o freguês quer nas unhas e como ele chegou. Um pedido = {id, parte, quesitos, modelo, pele, inicio, alvo, manchas}: `inicio` e
## `alvo` são listas de UnhaViva (uma por dedo, da esquerda pra direita na tela) e o serviço é levar uma até a outra. Cada serviço diz o
## que sorteia na chave "unhas" de data/servicos/salao.json. Também mora aqui o que falta (`falta`): dele saem o tutorial, a dica e o robô.

const CORES := {"vermelho": "#C8433B", "vinho": "#7A2A3F", "coral": "#F07F63", "rosa": "#E8709C", "rosinha": "#F3B8AC", "nude": "#C98F6C", "dourado": "#F2B33D", "verde": "#5C9E6A",
	"turquesa": "#4FA39A", "azul": "#4470B8", "lilas": "#B79BD6", "roxo": "#8E5BA6", "branco": "#FFF8F0", "preto": "#37323C"}
const PONTAS := ["branco", "dourado", "vermelho", "rosa", "turquesa", "preto"]  # as da francesinha
const AJUDA := [3, 8, 18]  # quantas mãos e pés já feitos até cada degrau de ajuda sumir
const PASSA := 0.86  # daqui pra cima o quesito está feito
const PESO := {"limpo": 1.0, "pele": 1.6, "cuticula": 1.2, "formato": 2.0, "cor": 2.6, "ponta": 2.2, "enfeite": 1.8, "gel": 1.6, "material": 1.2, "molho": 1.2}


static func eh(id: String) -> bool:
	return Servicos.servico(id).has("unhas")


static func feitos() -> int:
	var n := 0
	for id: String in Servicos.do_ramo("salao"):
		if Servicos.do_ramo("salao")[id].has("unhas"):
			n += Servicos.feitos(id)
	return n


## 0 = tutorial guiado; 1 = linhas e ferramenta marcada; 2 = só a lista do pedido; 3 = mestre.
static func nivel() -> int:
	var n := feitos()
	return AJUDA.filter(func(x): return n >= x).size()


## Sem freguês na loja: alguém da cidade vem só pra isso.
static func avulso(id: String, semente := -1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente if semente >= 0 else randi()
	var k := rng.randi_range(1, 30)
	var modelo := "cliente_normal" + ("" if k == 1 else "_%d" % k)
	var corpo := Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6))
	var r := novo(id, corpo, modelo, semente)
	corpo.free()
	return r


static func novo(id: String, corpo: Node3D, modelo: String, semente := -1) -> Dictionary:
	var d: Dictionary = Servicos.servico(id, "salao").get("unhas", {})
	var rng := RandomNumberGenerator.new()
	rng.seed = semente if semente >= 0 else randi()
	var parte := str(d.get("parte", "mao"))
	var n: int = MaoViva.NOS[parte].size()
	var cores := Penteado.cores_de(corpo)
	var r := {"id": id, "parte": parte, "modelo": modelo, "pele": cores[1] if cores.size() > 1 else Color("#D9986C"), "quesitos": (d["quesitos"] as Array).duplicate()}
	var q: Array = r["quesitos"]
	var forma: String = _um(d.get("formas", ["redonda"]), rng)
	var paleta: Array = (_um(d.get("cores", [["vermelho"]]), rng) as Array)
	var ponta: String = _um(d.get("pontas", [""]), rng)
	var enfeites: Array = _um(d.get("enfeites", [[]]), rng)  # um por unha, da esquerda pra direita ("" = sem)
	var alvo := []
	var inicio := []
	var curtas: bool = d.get("curtas", forma in ["bailarina", "stiletto"])  # chega de unha curta: vai precisar alongar
	var cuidar: int = int(d.get("cuticulas", n))  # quantas unhas chegam com a cutícula por fazer
	var tem_cut := range(n)
	_embaralhar(tem_cut, rng)
	for k in n:
		var nome := ""
		if q.has("cor"):
			nome = paleta[k % paleta.size()] if n == 5 else paleta[(0 if k < 5 else 1) % paleta.size()]
		var a := UnhaViva.pronta(forma, Color(CORES.get(nome, "#FFFFFF")), nome, Color(CORES.get(ponta, "#FFFFFF")), ponta, str(enfeites[k]) if k < enfeites.size() else "", q.has("gel"))
		alvo.append(a)
		var u := UnhaViva.new()
		var comp: float = rng.randf_range(1.20, 1.32) if not curtas else rng.randf_range(0.84, 0.95)
		if not q.has("formato"):
			comp = 1.0
		u.descuidar(rng, comp, 0.55 if q.has("limpo") else 0.0, 1.0 if q.has("cuticula") and tem_cut.find(k) < cuidar else 0.0, 1 if q.has("cuticula") and tem_cut.find(k) < mini(2, cuidar) else 0)
		if not q.has("formato"):
			u.borda = a.borda.duplicate()
			u.larg = a.larg.duplicate()
		inicio.append(u)
	r["alvo"] = alvo
	r["inicio"] = inicio
	r["material"] = _um(d["materiais"], rng) if d.has("materiais") else ""  # o que aguenta a vida que ele leva
	for a: UnhaViva in alvo:
		a.material = r["material"]
	r["sustos"] = 0  # lixadeira parada no lugar, água pelando
	r["lixadeira"] = false  # o palco diz se o salão tem
	if q.has("molho"):
		r["spa"] = {"feito": false, "nota": 0.0, "maciez": 0.0, "essencia": _um(d.get("essencias", [""]), rng)}
	r["manchas"] = MaoViva.sortear_manchas(parte, rng, int(d.get("po", 4)), int(d.get("secas", 0)))
	r["paleta"] = paleta
	r["ponta"] = ponta
	r["forma"] = forma
	return r


static func _um(lista: Array, rng: RandomNumberGenerator) -> Variant:
	return lista[rng.randi() % lista.size()]


static func _embaralhar(a: Array, rng: RandomNumberGenerator) -> void:
	for k in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (k + 1)
		var x: Variant = a[k]
		a[k] = a[j]
		a[j] = x


## Nome curto do que ele pediu em cada quesito, pro cartão.
static func desejo(p: Dictionary, q: String) -> String:
	match q:
		"formato": return Dados.t("un_forma_" + str(p["forma"]))
		"cor":
			var vistas := []
			for c: String in p["paleta"]:
				if not vistas.has(c):
					vistas.append(c)
			return Dados.t("un_cor_" + str(vistas[0])) if vistas.size() == 1 else Dados.t("un_cores", {"n": vistas.size()})
		"material": return Dados.t("un_uso_" + str(p["material"]))
		"molho": return Dados.t("un_essencia_" + str(p["spa"]["essencia"]))
		"ponta": return Dados.t("un_ponta") + " · " + Dados.t("un_cor_" + str(p["ponta"]))
	return Dados.t("un_q_" + q)


static func cores_do_pedido(p: Dictionary) -> Array:
	var r := []
	for a: UnhaViva in p["alvo"]:
		if a.cor_nome != "" and not r.has(a.cor_nome):
			r.append(a.cor_nome)
	return r


# --- A nota -----------------------------------------------------------------------------------------------

static func nota_da_unha(u: UnhaViva, a: UnhaViva, q: String) -> float:
	match q:
		"limpo": return clampf(1.0 - maxf(u.media(2) - 0.004, 0.0) * 7.0, 0.0, 1.0)
		"cuticula": return u.nota_cuticula()
		"formato": return u.nota_forma(a)
		"cor": return u.nota_cor(a) * (1.0 - 0.25 * u.passou) * (1.0 - clampf(u.media(2) * 2.0, 0.0, 0.35)) * (1.0 if a.ponta_nome != "" else 1.0 - 0.6 * u.cobriu_ponta())
		"ponta": return u.nota_ponta(a)
		"enfeite": return 1.0 if u.enfeite == a.enfeite else (0.0 if a.enfeite != "" else 0.6)
		"gel": return smoothstep(0.35, 0.90, u.media(1)) * (1.0 if u.curado else 0.40 + 0.40 * clampf(u.cura, 0.0, 1.0)) * (1.0 - 0.50 * u.passou)
		"material": return 1.0 if u.material == a.material else (0.55 if u.material != "" else 0.0)
	return 1.0


## Uma nota por quesito, na média das unhas (e das manchas da pele).
## `vistas` = as notas de cada unha já contadas (o palco só refaz a da unha mexida).
static func notas(us: Array, manchas: Array, p: Dictionary, vistas: Array = []) -> Dictionary:
	var r := {}
	for q: String in p["quesitos"]:
		if q == "pele":
			r[q] = 1.0 - _sobra(manchas, "seca")
			continue
		if q == "molho":
			r[q] = float(p["spa"]["nota"])
			continue
		var s := 0.0
		var n := 0
		for k in us.size():
			if q == "enfeite" and (p["alvo"][k] as UnhaViva).enfeite == "" and (us[k] as UnhaViva).enfeite == "":
				continue
			s += float(vistas[k][q]) if not vistas.is_empty() else nota_da_unha(us[k], p["alvo"][k], q)
			n += 1
		r[q] = s / maxi(n, 1)
		if q == "limpo":
			r[q] = r[q] * 0.6 + 0.4 * (1.0 - _sobra(manchas, "po"))
	return r


static func _sobra(manchas: Array, tipo: String) -> float:
	var s := 0.0
	var n := 0
	for m: Dictionary in manchas:
		if m["tipo"] == tipo:
			s += float(m["q"])
			n += 1
	return s / maxi(n, 1)


## 0 a 1: o quanto ele gostou. Um quesito esquecido puxa pra baixo mais do que a média deixaria.
static func satisfacao(us: Array, manchas: Array, p: Dictionary) -> float:
	var n := notas(us, manchas, p)
	var s := 0.0
	var t := 0.0
	var pior := 1.0
	for q: String in n:
		s += float(n[q]) * float(PESO[q])
		t += float(PESO[q])
		if PESO[q] > 1.3:
			pior = minf(pior, float(n[q]))
	return s / maxf(t, 1.0) * (0.80 + 0.20 * pior) * (1.0 - 0.03 * mini(int(p.get("sustos", 0)), 4))


static func nota(sat: float) -> String:
	return "perfeito" if sat >= 0.87 else ("bom" if sat >= 0.60 else "torto")


static func minutos(p: Dictionary) -> int:
	var s := 12.0
	for q: String in p["quesitos"]:
		s += float({"limpo": 12, "pele": 12, "gel": 24, "enfeite": 10, "material": 14, "molho": 18}.get(q, 22)) * (1.5 if p["parte"] == "pes" and q in ["cor"] else 1.0)
	return maxi(roundi(s / 60.0), 1)


# --- O que falta ------------------------------------------------------------------------------------------------

## O próximo passo de uma unha: {ferramenta, op, passo}. {} = ela está pronta (o gel só seca no fim, na cabine, todas juntas).
static func falta_da_unha(u: UnhaViva, a: UnhaViva, p: Dictionary) -> Dictionary:
	var q: Array = p["quesitos"]
	if q.has("limpo") and nota_da_unha(u, a, "limpo") < 0.93:
		return {"ferramenta": "esponja", "op": 0, "passo": "limpar"}
	if q.has("cuticula"):
		if not u.peles.is_empty():
			return {"ferramenta": "cuticula", "op": 1, "passo": "pele_solta"}
		if u.nota_cuticula() < 0.90:
			return {"ferramenta": "cuticula", "op": 0, "passo": "cuticula"}
	if q.has("formato") and u.nota_forma(a) < 0.88:
		if u.comprimento() < a.comprimento() - 0.07:
			return {"ferramenta": "alongar", "op": maxi(MaterialUnha.ORDEM.find(a.material), 0), "passo": "alongar", "material": a.material}
		if u.relevo > 0.12:
			if p.get("lixadeira", false):
				return {"ferramenta": "lixadeira", "op": 0, "passo": "alisar"}
			return {"ferramenta": "lixa", "op": UnhaViva.FORMAS.find(a.forma), "passo": "alisar"}
		return {"ferramenta": "lixa", "op": UnhaViva.FORMAS.find(a.forma), "passo": "lixar"}
	if u.po_claro and u.media(2) > 0.02 and not q.has("limpo"):
		return {"ferramenta": "esponja", "op": 0, "passo": "limpar_po"}
	if q.has("cor") and a.ponta_nome == "" and u.cobriu_ponta() > 0.15:
		return {"ferramenta": "algodao", "op": 0, "passo": "apagar"}
	if q.has("cor") and u.nota_cor(a) < 0.93:
		return {"ferramenta": "esmalte", "op": CORES.keys().find(a.cor_nome), "passo": "pintar", "cor": a.cor_nome}
	if q.has("ponta") and u.nota_ponta(a) < 0.90:
		return {"ferramenta": "francesa", "op": PONTAS.find(a.ponta_nome), "passo": "francesinha", "cor": a.ponta_nome}
	if q.has("enfeite") and u.enfeite != a.enfeite:
		return {"ferramenta": "enfeite", "op": UnhaViva.ENFEITES.find(a.enfeite) if a.enfeite != "" else UnhaViva.ENFEITES.size(), "passo": "enfeite" if a.enfeite != "" else "sem_enfeite", "enfeite": a.enfeite}
	if u.passou > 0.35 and p.get("lixadeira", false):
		return {"ferramenta": "lixadeira", "op": 3, "passo": "polir"}
	if q.has("gel") and not u.curado and u.media(1) < 0.86:
		return {"ferramenta": "gel", "op": 0, "passo": "gel"}
	return {}


## Todas as notas de uma unha, de uma vez.
static func notas_da_unha(u: UnhaViva, a: UnhaViva, p: Dictionary) -> Dictionary:
	var r := {}
	for q: String in p["quesitos"]:
		r[q] = nota_da_unha(u, a, q)
	return r


## O que fazer agora, olhando a unha `atual` (-1 = a mão inteira). Traz também "unha": em qual (-1 = na mão inteira).
## `vistas` = o que falta em cada unha, já contado.
static func falta(us: Array, manchas: Array, p: Dictionary, atual: int, vistas: Array = []) -> Dictionary:
	if p["quesitos"].has("molho") and not p["spa"]["feito"]:
		return {"ferramenta": "spa", "op": 0, "passo": "spa", "unha": -1}
	var po: bool = p["quesitos"].has("limpo") and _sobra(manchas, "po") > 0.12
	var seca: bool = p["quesitos"].has("pele") and _sobra(manchas, "seca") > 0.10
	if atual < 0:
		if po:
			return {"ferramenta": "esponja", "op": 0, "passo": "limpar_pele", "unha": -1}
		if seca:
			return {"ferramenta": "lixa_pe", "op": 0, "passo": "lixa_pe", "unha": -1}
	var n := us.size()
	for k in n:
		var i := (maxi(atual, 0) + k) % n
		var f: Dictionary = (vistas[i] as Dictionary).duplicate() if not vistas.is_empty() else falta_da_unha(us[i], p["alvo"][i], p)
		if not f.is_empty():
			f["unha"] = i
			return f
	if po:
		return {"ferramenta": "esponja", "op": 0, "passo": "limpar_pele", "unha": -1}
	if seca:
		return {"ferramenta": "lixa_pe", "op": 0, "passo": "lixa_pe", "unha": -1}
	if p["quesitos"].has("gel") and us.any(func(u): return not u.curado):
		return {"ferramenta": "cabine", "op": MaterialUnha.botao_certo(us), "passo": "cabine", "unha": atual}
	return {}
