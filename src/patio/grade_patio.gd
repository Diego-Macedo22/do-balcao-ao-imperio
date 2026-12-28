class_name GradePatio
extends RefCounted
## O terreno em volta da loja, em quadrados, pra construir o estacionamento e a faixa do drive-thru (modo Obra → Pátio).
## Aqui ficam só a conta e as regras: onde cada quadrado cai, o que cabe nele, o que falta pra funcionar e quanto custa.
## Quem desenha e põe os carros pra andar é o PatioCarros; quem atende na janela é o DriveThru.
##
## Coluna `i` e fileira `k` (Vector2i): 0..nx-1 são as colunas na largura da loja, as negativas ficam à esquerda e de nx em
## diante, à direita; a fileira 0 encosta na guia da rua, a nz-1 na linha dos fundos e daí pra cima é atrás da loja.
## As linhas da grade encostam nas paredes: quando a loja amplia, o pátio vai junto.
##
## Guardado em loja.layout["patio_carros"]: {"nx", "nz", "cel": {"i,k": "via" | "vaga<dir>" | "fundo"}, "faixa": [[i, k]...],
## "obj": {"i,k": id}}. "via" é o corredor dos carros; "vaga2" é a boca de uma vaga que entra na direção 2, e o "fundo" é a
## outra metade dela; "faixa" é a do drive-thru, na ordem em que o carro passa.

const LADO := 2.6
const GUIA_Z := 13.0
const FOLGA_PAREDE := 0.25
const DIR: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const CHAVE := "patio_carros"
const DEVOLVE := 0.5  # do preço, quando se apaga
## Os enfeites e equipamentos: "beira" (na beirada de uma via ou faixa), "motorista" (do lado do motorista, na faixa).
const OBJETOS := {
	"totem_digital": {"preco": 1800, "nivel": 5, "onde": "motorista"},
	"painel_menu": {"preco": 480, "nivel": 4, "onde": "motorista"},
	"placa_patio": {"preco": 260, "nivel": 3, "onde": "beira"},
	"poste_patio": {"preco": 190, "nivel": 3, "onde": "beira"},
	"jardineira_patio": {"preco": 70, "nivel": 3, "onde": "beira"},
}
const PRECO := {"via": 28.0, "vaga": 110.0, "faixa": 36.0}
const NIVEL := {"via": 3, "vaga": 3, "faixa": 4}

var loja: Loja
var x0 := 0.0
var x1 := 0.0
var z0 := 0.0
var nx := 4
var nz := 7
var cel := {}  # Vector2i -> "via" | "vaga<dir>" | "fundo"
var faixa: Array[Vector2i] = []
var obj := {}  # Vector2i -> id


static func da_loja(p_loja: Loja) -> GradePatio:
	var g := GradePatio.new()
	g.loja = p_loja
	g.medir()
	g.ler(p_loja.layout.get(CHAVE, {}))
	return g


func medir() -> void:
	var r := loja.retangulo_lote()
	x0 = r.position.x - FOLGA_PAREDE
	x1 = r.end.x + FOLGA_PAREDE
	z0 = r.position.y - FOLGA_PAREDE
	nx = maxi(1, roundi((x1 - x0) / LADO))
	nz = maxi(3, roundi((GUIA_Z - z0) / LADO))


func copia() -> GradePatio:
	var g := GradePatio.new()
	g.loja = loja
	g.medir()
	g.cel = cel.duplicate()
	g.faixa = faixa.duplicate()
	g.obj = obj.duplicate()
	return g


func zerar() -> GradePatio:
	cel.clear()
	faixa.clear()
	obj.clear()
	return self


func vazia() -> bool:
	return cel.is_empty() and faixa.is_empty() and obj.is_empty()


# --- Guardar ---------------------------------------------------------------------------------------------------

func gravar() -> Dictionary:
	var c := {}
	for q: Vector2i in cel:
		c["%d,%d" % [q.x, q.y]] = cel[q]
	var o := {}
	for q: Vector2i in obj:
		o["%d,%d" % [q.x, q.y]] = obj[q]
	return {"nx": nx, "nz": nz, "cel": c, "faixa": faixa.map(func(q: Vector2i) -> Array: return [q.x, q.y]), "obj": o}


## Lê do save. Se a loja foi ampliada desde então, as colunas e fileiras vão pro lugar novo; o que não cabe mais some
## (devolve o que sumiu, em reais, em `sobrou`).
var sobrou := 0.0

func ler(d: Dictionary) -> void:
	cel.clear()
	faixa.clear()
	obj.clear()
	sobrou = 0.0
	if d.is_empty():
		return
	for t: String in d.get("cel", {}):
		cel[_chave(t)] = str(d["cel"][t])
	for p: Array in d.get("faixa", []):
		faixa.append(Vector2i(int(p[0]), int(p[1])))
	for t: String in d.get("obj", {}):
		obj[_chave(t)] = str(d["obj"][t])
	var ax := int(d.get("nx", nx))
	var az := int(d.get("nz", nz))
	if ax != nx or az != nz:
		_mudar_de_tamanho(ax, az)


static func _chave(t: String) -> Vector2i:
	var p := t.split(",")
	return Vector2i(int(p[0]), int(p[1]))


func _mudar_de_tamanho(ax: int, az: int) -> void:
	var antes := valor()
	var novo := func(q: Vector2i) -> Vector2i:
		return Vector2i(q.x if q.x < 0 else (q.x - ax + nx if q.x >= ax else mini(int(float(q.x) * nx / ax), nx - 1)),
			q.y - az + nz if q.y >= az else mini(int(float(q.y) * nz / az), nz - 1))
	# a faixa: leva cada quadrado e completa os buracos em linha reta
	var f := faixa
	faixa = [] as Array[Vector2i]
	for q in f:
		levar_faixa(novo.call(q), false)
	var c := cel
	cel = {}
	for q: Vector2i in c:
		if c[q] == "via":
			cel[novo.call(q)] = "via"
	for q: Vector2i in c:  # corredor esticado
		if c[q] == "via" and c.get(q + Vector2i(0, 1), "") == "via":
			var a: Vector2i = novo.call(q)
			var b: Vector2i = novo.call(q + Vector2i(0, 1))
			for k in range(a.y, b.y):
				cel[Vector2i(a.x, k)] = "via"
		if c[q] == "via" and c.get(q + Vector2i(1, 0), "") == "via":
			var a: Vector2i = novo.call(q)
			var b: Vector2i = novo.call(q + Vector2i(1, 0))
			for i in range(a.x, b.x):
				cel[Vector2i(i, a.y)] = "via"
	for q in faixa:
		cel.erase(q)
	for q: Vector2i in c:
		if str(c[q]).begins_with("vaga"):
			var p: Vector2i = novo.call(q)
			var d := int(str(c[q]).trim_prefix("vaga"))
			if not cel.has(p) and not cel.has(p + DIR[d]) and not p in faixa and not p + DIR[d] in faixa:
				cel[p] = "vaga%d" % d
				cel[p + DIR[d]] = "fundo"
	var o := obj
	obj = {}
	for q: Vector2i in o:
		var p: Vector2i = novo.call(q)
		if not obj.has(p):
			obj[p] = o[q]
	limpar_o_que_nao_cabe()
	sobrou = maxf(0.0, antes - valor())


## Tira o que caiu fora do terreno, dentro da loja, ou ficou sem par.
func limpar_o_que_nao_cabe() -> void:
	if faixa.any(func(q: Vector2i) -> bool: return motivo_terreno(q) != ""):
		faixa.clear()
	for q: Vector2i in cel.keys():
		if cel.has(q) and motivo_terreno(q) != "":
			apagar(q)
	for q: Vector2i in cel.keys():
		if str(cel.get(q, "")).begins_with("vaga") and cel.get(q - DIR[int(str(cel[q]).trim_prefix("vaga"))], "") != "via":
			apagar(q)
	for q: Vector2i in obj.keys():
		if motivo_objeto(q, obj[q]) != "":
			obj.erase(q)


# --- Onde cada quadrado cai ------------------------------------------------------------------------------------------

func _x(i: int) -> float:
	if i < 0:
		return x0 + i * LADO
	if i <= nx:
		return lerpf(x0, x1, float(i) / nx)
	return x1 + (i - nx) * LADO


## A beirada da fileira do lado da rua.
func _z(k: int) -> float:
	return lerpf(GUIA_Z, z0, float(k) / nz) if k <= nz else z0 - (k - nz) * LADO


func ret(q: Vector2i) -> Rect2:
	var a := _z(q.y + 1)
	return Rect2(_x(q.x), a, _x(q.x + 1) - _x(q.x), _z(q.y) - a)


func centro(q: Vector2i) -> Vector3:
	var r := ret(q)
	return Vector3(r.get_center().x, 0, r.get_center().y)


func em(p: Vector3) -> Vector2i:
	var i := floori((p.x - x0) / LADO) if p.x < x0 else (nx + floori((p.x - x1) / LADO) if p.x >= x1 else clampi(int((p.x - x0) / (x1 - x0) * nx), 0, nx - 1))
	var k := nz + floori((z0 - p.z) / LADO) if p.z < z0 else floori((GUIA_Z - p.z) / (GUIA_Z - z0) * nz)
	return Vector2i(i, k)


static func terreno() -> Rect2:
	return Cidade.LIVRE if Cidade.origem == "loja" else Cidade.LIVRE_FILIAL


## O quadrado existe pra construir? ("" = sim; senão, a chave do porquê)
func motivo_terreno(q: Vector2i) -> String:
	if q.y < 0:
		return "pt_rua"
	var r := ret(q)
	var t := terreno()
	if r.position.x < t.position.x - 0.06 or r.end.x > t.end.x + 0.06 or r.position.y < t.position.y - 0.06:
		return "pt_fora"
	if q.x >= 0 and q.x < nx and q.y < nz:
		return "pt_frente" if r.get_center().y > loja.retangulo_lote().end.y - 0.3 else "pt_loja"
	if q.y == 0 and loja.get("van_correio") != null and r.position.x < 7.9 and r.end.x > 3.3:
		return "pt_van"
	return ""


## Tudo que já está construído em cima deste quadrado ("" = nada).
func tem(q: Vector2i) -> String:
	if q in faixa:
		return "faixa"
	return str(cel.get(q, ""))


## Uma peça da loja (mesa, cavalete, planta) no caminho? Devolve o nome dela.
func movel_em(q: Vector2i) -> String:
	var r := ret(q)
	for o: ObjetoLoja in loja.pecas:
		if not is_instance_valid(o) or o.is_queued_for_deletion() or o.position.y > 1.5 or o.id_peca in Loja.CASCA or o.id_peca == "parede" or Paredes.eh_abertura(o.id_peca):
			continue
		if o.tamanho.y > 0.05 and r.grow(-0.1).has_point(Vector2(o.position.x, o.position.z)):
			return o.id_peca
	return ""


func motivo_livre(q: Vector2i) -> String:
	var m := motivo_terreno(q)
	if m != "":
		return m
	if tem(q) != "":
		return "pt_ocupado"
	return "pt_objeto" if movel_em(q) != "" else ""


# --- Construir ---------------------------------------------------------------------------------------------------

func por_via(q: Vector2i) -> String:
	if tem(q) == "via":
		return ""
	var m := motivo_livre(q)
	if m == "":
		cel[q] = "via"
	return m


## Põe uma vaga com a boca virada pro corredor do lado. O lugar tocado é a boca (ou o fundo, se for ele que dá certo).
func por_vaga(q: Vector2i) -> String:
	if tem(q) != "":
		return "pt_ocupado"
	var m := motivo_livre(q)
	if m != "":
		return m
	if q.y == 0:
		return "pt_vaga_calcada"
	var pior := "pt_vaga_sem_via"
	for d in [0, 2, 1, 3]:
		if cel.get(q - DIR[d], "") != "via":
			continue
		var f: Vector2i = q + DIR[d]
		m = motivo_livre(f)
		if m != "":
			pior = "pt_vaga_curta"
			continue
		if not manobra(q, d):
			pior = "pt_vaga_manobra"
			continue
		cel[q] = "vaga%d" % d
		cel[f] = "fundo"
		return ""
	return pior


## O carro sai de ré e vira: precisa de um quadrado de corredor pro outro lado da saída. Ou então a vaga dá direto pra rua.
func manobra(boca: Vector2i, d: int) -> bool:
	var a := boca - DIR[d]
	if a.y == 0 and d == 1:
		return true
	var saida := caminho(a, saida_de(a))
	if saida.size() < 2:
		return false
	var e: Vector2i = saida[1] - saida[0]
	return cel.get(a - e, "") == "via"


## Leva a faixa do drive-thru até `q`: em L, a partir de onde ela parou. "" = foi.
func levar_faixa(q: Vector2i, conferir := true) -> String:
	if faixa.is_empty():
		var m := motivo_livre(q) if conferir else ""
		if m == "" and q.y != 0 and conferir:
			m = "pt_faixa_comeca"
		if m == "":
			faixa.append(q)
		return m
	if q in faixa:
		return ""
	var antes := faixa.duplicate()
	var de := faixa[-1]
	var pior := ""
	for primeiro in [0, 1]:  # tenta o L pelos dois lados
		var p := de
		pior = ""
		for eixo in [primeiro, 1 - primeiro]:
			while p[eixo] != q[eixo] and pior == "":
				p[eixo] += signi(q[eixo] - p[eixo])
				var m := (motivo_livre(p) if conferir else "")
				if m == "" and p in faixa:
					m = "pt_faixa_cruza"
				if m == "pt_ocupado" and p in faixa:
					m = "pt_faixa_cruza"
				pior = m
				if m == "":
					faixa.append(p)
		if pior == "":
			return ""
		faixa.assign(antes)
	return pior


func faixa_pronta() -> bool:
	return faixa.size() >= 4 and faixa[0].y == 0 and faixa[-1].y == 0


## Apaga o que tem no quadrado: a vaga sai inteira, a faixa sai dali em diante. Diz o que saiu ("" = nada).
func apagar(q: Vector2i) -> String:
	if obj.has(q):
		var id: String = obj[q]
		obj.erase(q)
		return id
	if q in faixa:
		var i := faixa.find(q)
		for p in faixa.slice(i):
			obj.erase(p)
		faixa = faixa.slice(0, i)
		return "faixa"
	var t := tem(q)
	if t == "via":
		cel.erase(q)
		return "via"
	if t.begins_with("vaga"):
		cel.erase(q)
		cel.erase(q + DIR[int(t.trim_prefix("vaga"))])
		return "vaga"
	if t == "fundo":
		for d in 4:
			if cel.get(q - DIR[d], "") == "vaga%d" % d:
				return apagar(q - DIR[d])
		cel.erase(q)
	return ""


## Pra que lado da pista fica a beirada livre do quadrado (pro poste, a placa e a jardineira). Vector2i.ZERO = não tem.
func beira(q: Vector2i) -> Vector2i:
	for d: Vector2i in [DIR[0], DIR[2], DIR[1], DIR[3]]:
		if tem(q + d) == "" and not (q.y == 0 and d.y == -1):
			return d
	return Vector2i.ZERO


func motivo_objeto(q: Vector2i, id: String) -> String:
	var onde: String = OBJETOS[id]["onde"]
	if onde == "motorista":
		var i := faixa.find(q)
		if i < 0:
			return "pt_so_na_faixa"
		return "" if lado_do_motorista(i) != Vector2i.ZERO else "pt_sem_beira"
	if tem(q) != "" and tem(q) != "via" and tem(q) != "faixa":
		return "pt_ocupado"
	if tem(q) == "":
		var m := motivo_livre(q)
		return m if m != "" else ("pt_na_calcada" if q.y == 0 else "")
	return "" if beira(q) != Vector2i.ZERO else "pt_sem_beira"


## A beirada do lado do motorista (o da loja) neste ponto da faixa; numa curva ou encostada em outra faixa não tem.
func lado_do_motorista(i: int) -> Vector2i:
	if i <= 0 or i >= faixa.size() - 1:
		return Vector2i.ZERO
	var v := faixa[i + 1] - faixa[i]
	if v != faixa[i] - faixa[i - 1]:
		return Vector2i.ZERO
	var e := Vector2i(-v.y, v.x)  # (i, k): k cresce pra -z, então a esquerda de quem vai pra +k é -i
	var t := tem(faixa[i] + e)
	return e if t == "" else Vector2i.ZERO


func por_objeto(q: Vector2i, id: String) -> String:
	if obj.get(q, "") == id:
		return ""
	var m := motivo_objeto(q, id)
	if m == "" and obj.has(q):
		m = "pt_ocupado"
	if m == "" and id in ["totem_digital", "painel_menu"] and id in obj.values():
		m = "pt_um_so"
	if m == "":
		obj[q] = id
	return m


func quantos(id: String) -> int:
	return obj.values().count(id)


# --- O que falta pra funcionar --------------------------------------------------------------------------------------

## {} = está tudo certo; senão {"motivo": chave, "q": quadrado}.
func problema() -> Dictionary:
	for q: Vector2i in cel:
		if cel[q] == "via" and entrada_de(q) == Vector2i.MIN:
			return {"motivo": "pt_via_sem_rua", "q": q}
	for q: Vector2i in cel:
		if str(cel[q]).begins_with("vaga"):
			var d := int(str(cel[q]).trim_prefix("vaga"))
			if cel.get(q - DIR[d], "") != "via":
				return {"motivo": "pt_vaga_sem_via", "q": q}
			if not manobra(q, d):
				return {"motivo": "pt_vaga_manobra", "q": q}
	if not faixa.is_empty():
		if faixa[0].y != 0:
			return {"motivo": "pt_faixa_comeca", "q": faixa[0]}
		if not faixa_pronta():
			return {"motivo": "pt_faixa_incompleta", "q": faixa[-1]}
		if absi(faixa[0].x - faixa[-1].x) < 2:
			return {"motivo": "pt_faixa_junta", "q": faixa[-1]}
	for q: Vector2i in obj:
		if motivo_objeto(q, obj[q]) != "":
			return {"motivo": motivo_objeto(q, obj[q]), "q": q}
	return {}


## O motorista senta do lado esquerdo: a loja tem que ficar à esquerda de quem passa. Vira a faixa se foi desenhada ao contrário.
func orientar() -> void:
	if faixa.size() < 3:
		return
	var soma := 0
	for i in range(1, faixa.size() - 1):
		var v := faixa[i + 1] - faixa[i]
		for lado in [1, -1]:
			var p: Vector2i = faixa[i] + Vector2i(-v.y, v.x) * lado
			if p.x >= 0 and p.x < nx and p.y >= 0 and p.y < nz:
				soma += lado
	if soma < 0:
		faixa.reverse()


# --- Os caminhos do estacionamento --------------------------------------------------------------------------------------

## Do quadrado `de` até `ate`, só por corredor.
func caminho(de: Vector2i, ate: Vector2i) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	if ate == Vector2i.MIN or cel.get(de, "") != "via":
		return r
	var veio := {de: de}
	var fila: Array[Vector2i] = [de]
	while not fila.is_empty():
		var q: Vector2i = fila.pop_front()
		if q == ate:
			while q != de:
				r.push_front(q)
				q = veio[q]
			r.push_front(de)
			return r
		for d in DIR:
			if cel.get(q + d, "") == "via" and not veio.has(q + d):
				veio[q + d] = q
				fila.append(q + d)
	return r


## As bocas pra rua do corredor onde está `q`, da direita pra esquerda (os carros vêm da direita).
func bocas(q: Vector2i) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	if cel.get(q, "") != "via":
		return r
	var vistos := {q: true}
	var fila: Array[Vector2i] = [q]
	while not fila.is_empty():
		var p: Vector2i = fila.pop_front()
		if p.y == 0:
			r.append(p)
		for d in DIR:
			if cel.get(p + d, "") == "via" and not vistos.has(p + d):
				vistos[p + d] = true
				fila.append(p + d)
	r.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x > b.x)
	return r


func entrada_de(q: Vector2i) -> Vector2i:
	var b := bocas(q)
	return b[0] if not b.is_empty() else Vector2i.MIN


func saida_de(q: Vector2i) -> Vector2i:
	var b := bocas(q)
	return b[-1] if not b.is_empty() else Vector2i.MIN


## [{q: a boca, d: direção de quem entra}]
func vagas() -> Array:
	var r := []
	for q: Vector2i in cel:
		if str(cel[q]).begins_with("vaga"):
			r.append({"q": q, "d": int(str(cel[q]).trim_prefix("vaga"))})
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["q"].y < b["q"].y or (a["q"].y == b["q"].y and a["q"].x < b["q"].x))
	return r


# --- Quanto custa ---------------------------------------------------------------------------------------------------------

func _contas() -> Dictionary:
	var c := {"via": 0, "vaga": 0, "faixa": faixa.size()}
	for t: String in cel.values():
		if t == "via":
			c["via"] += 1
		elif t.begins_with("vaga"):
			c["vaga"] += 1
	for id: String in obj.values():
		c[id] = int(c.get(id, 0)) + 1
	return c


static func preco_de(id: String) -> float:
	return float(PRECO[id]) if PRECO.has(id) else float(OBJETOS[id]["preco"])


static func nivel_de(id: String) -> int:
	return int(NIVEL[id]) if NIVEL.has(id) else int(OBJETOS[id]["nivel"])


func valor() -> float:
	var v := 0.0
	var c := _contas()
	for id: String in c:
		v += preco_de(id) * int(c[id])
	return v


## Quanto custa sair de `antes` e ficar assim (negativo = devolve).
func custo(antes: GradePatio) -> float:
	var a := antes._contas()
	var b := _contas()
	var v := 0.0
	for id: String in PRECO.keys() + OBJETOS.keys():
		var d := int(b.get(id, 0)) - int(a.get(id, 0))
		v += preco_de(id) * d * (1.0 if d > 0 else DEVOLVE)
	return roundf(v)


func igual(o: GradePatio) -> bool:
	return cel == o.cel and faixa == o.faixa and obj == o.obj


## Os quadrados que são diferentes em `o`.
func mudou(o: GradePatio) -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	var todos := {}
	for q: Vector2i in cel.keys() + faixa + obj.keys() + o.cel.keys() + o.faixa + o.obj.keys():
		todos[q] = true
	for q: Vector2i in todos:
		if tem(q) != o.tem(q) or obj.get(q, "") != o.obj.get(q, ""):
			r.append(q)
	return r


# --- Modelos prontos ---------------------------------------------------------------------------------------------------------

## A volta na loja: entra pela direita, contorna por trás e sai pela esquerda. [] = não cabe neste terreno.
func volta() -> Array[Vector2i]:
	for s in [2, 0]:  # se der, entra e sai mais longe da porta: as motos param ali
		var r: Array[Vector2i] = []
		if s > 0:
			r.append(Vector2i(nx + s, 0))
		for i in range(nx + s, nx, -1):
			r.append(Vector2i(i, 1))
		for k in range(1 if s > 0 else 0, nz + 1):
			r.append(Vector2i(nx, k))
		for i in range(nx - 1, -2, -1):
			r.append(Vector2i(i, nz))
		for k in range(nz - 1, 0 if s > 0 else -1, -1):
			r.append(Vector2i(-1, k))
		for i in range(-2, -2 - s, -1):
			r.append(Vector2i(i, 1))
		if s > 0:
			r.append(Vector2i(-1 - s, 0))
		if r.all(func(q: Vector2i) -> bool: return motivo_terreno(q) == "" and tem(q) == ""):
			return r
	return [] as Array[Vector2i]


## A volta com uma dobra a mais do lado direito: cabe bem mais carro antes do totem.
func volta_comprida() -> Array[Vector2i]:
	var r: Array[Vector2i] = []
	for k in nz + 1:
		r.append(Vector2i(nx + 2, k))
	r.append(Vector2i(nx + 1, nz))
	for k in range(nz - 1, 1, -1):
		r.append(Vector2i(nx + 1, k))
	for k in range(2, nz + 1):
		r.append(Vector2i(nx, k))
	for i in range(nx - 1, -2, -1):
		r.append(Vector2i(i, nz))
	for k in range(nz - 1, -1, -1):
		r.append(Vector2i(-1, k))
	for q in r:
		if motivo_terreno(q) != "":
			return [] as Array[Vector2i]
	return r


## Um estacionamento que cabe agora: corredor com vagas dos dois lados, do lado da loja onde houver mais lugar.
func estacionamento() -> GradePatio:
	var melhor: GradePatio = null
	for i in [nx + 2, nx + 1, nx + 3, nx, -3, -2, -4, -1]:
		var g := copia()
		var fundo := 0
		for k in nz + 2:
			if g.por_via(Vector2i(i, k)) != "":
				break
			fundo = k
		if fundo < 1:
			continue
		for k in range(1, fundo):
			g.por_vaga(Vector2i(i + 1, k))
			g.por_vaga(Vector2i(i - 1, k))
		if g.vagas().size() == vagas().size():  # sem espaço dos lados: uma vaga só, no fundo
			g = copia()
			if g.por_via(Vector2i(i, 0)) != "" or g.por_vaga(Vector2i(i, 1)) != "":
				continue
		if g.vagas().size() > (melhor.vagas().size() if melhor != null else vagas().size()):
			melhor = g
	return melhor
