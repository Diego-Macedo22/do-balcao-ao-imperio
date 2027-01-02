class_name Volume
extends RefCounted
## As encomendas grandes dos Correios (sofá, geladeira, piano...) e como elas viajam no caminhão. O pacote é o mesmo dicionário do
## Correio; aqui mora o que é só delas: medida de verdade, lugares fracos, partes que desmontam, cinta, engradado, estrago e a arrumação
## dentro do baú. Números em data/volumes.json (fontes_dados/volumes.py).
##   solto      desmontada (as partes viajam amarradas nela)
##   postos     quais pontos fracos já têm a proteção certa; protege = quanto disso está feito (0 a 1)
##   engradado  tem grade de madeira em volta; cinta = o quanto está firme (0 a 1)
##   escorrido  já saiu a água; travas = as fitas nas portas; vacuo = ensacada, sem ar e mais fina
##   dano       0 a 1, só cresce na estrada; quebra em num("quebra")
##   casa       [coluna, linha] da arrumação feita à mão no baú

const LUGARES := [Vector3(6.3, 0, 9.3), Vector3(8.5, 0, 9.3), Vector3(-3.1, 0, 9.4)]  # calçada: dois do lado do caminhão e um do outro lado da porta
const COLUNAS := 8
const LINHAS := 4
const FINO := 6  # marcas por casa na hora de desenhar
const LARGO := 12  # marcas na largura do baú
const MADEIRA := Color("#D9A066")

static var _cfg: Dictionary = {}
static var _mats := {}
static var _malhas: Dictionary = {}


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/volumes.json"))
	return _cfg


static func eh(p: Dictionary) -> bool:
	return Correio.especial(p) == "volume"


static func item(p: Dictionary) -> Dictionary:
	return cfg()["volumes"].get(str(p.get("cont", "")), {})


# As fichas descrevem o GLB em metros. Escale só o veículo, nunca a encomenda.
const ESCALA_CARRO := 1.06
static var _carros := {}


static func carro(modelo: String) -> Dictionary:
	if not _carros.has(modelo):
		var ficha: Dictionary = cfg()["carros"][modelo].duplicate(true)
		for campo in ["corpo", "bau", "banco", "olho", "volante", "eixos"]:
			for i in ficha[campo].size():
				ficha[campo][i] *= ESCALA_CARRO
		_carros[modelo] = ficha
	return _carros[modelo]


static func dano_num(k: String) -> float:
	return float(cfg()["dano"][k])


static func v3(a: Array, i := 0) -> Vector3:
	return Vector3(float(a[i]), float(a[i + 1]), float(a[i + 2]))


static func todos() -> Array:
	return cfg()["volumes"].keys()


## O que aparece pra despachar com a loja neste nível.
static func liberados() -> Array:
	return todos().filter(func(c): return Correio.liberado(str(Correio.cfg()["conteudos"][c]["pede"])))


static func na_loja() -> Array:
	return Correio.pacotes().values().filter(func(p): return eh(p) and p["etapa"] != "viagem")


static func na_van() -> Array:
	return Correio.em("van").filter(eh)


## Uma vaga livre na calçada; INF = está tudo tomado.
static func vaga() -> Vector3:
	for l: Vector3 in LUGARES:
		if not Correio.em("chao").any(func(p): return Correio.pos_de(p).distance_to(l) < 1.5):
			return l
	return Vector3.INF


## Tem lugar e nível pra mais um?
static func cabe_mais() -> bool:
	return not liberados().is_empty() and vaga().is_finite() and na_loja().size() < int(Correio.num("volumes_na_loja", 3))


static func desmonta(p: Dictionary) -> bool:
	return item(p).has("soltas")


static func engrada(p: Dictionary) -> bool:
	return fecho(p) == "engradado"


## Como ela se fecha: "cinta", "engradado", "filme" ou "vacuo".
static func fecho(p: Dictionary) -> String:
	return str(item(p).get("fecho", "cinta"))


## Como ela fica depois de tudo feito (o robô, o Mod Menu e quem prepara sem jogar).
static func pronta(p: Dictionary) -> Dictionary:
	return {"etapa": "pronto", "selo": p["destino"], "avaliado": true, "protege": 1.0, "cinta": 1.0, "engradado": engrada(p), "solto": desmonta(p), "vacuo": fecho(p) == "vacuo",
		"escorrido": true, "travas": range((item(p).get("travas", []) as Array).size()), "postos": range((item(p)["pontos"] as Array).size())}


## O que o preparo muda nela.
const FEITOS := ["solto", "postos", "protege", "cinta", "engradado", "espremido", "escorrido", "travas", "vacuo"]


static func medida(p: Dictionary) -> Vector3:
	var it := item(p)
	var m := v3(it["desmontada"] if p.get("solto", false) and it.has("desmontada") else (it["murcha"] if p.get("vacuo", false) and it.has("murcha") else it["medida"]))
	return m + Vector3(0.10, 0.10, 0.10) if p.get("engradado", false) else m


## Os gestos que faltam pra ela poder viajar.
static func passos(p: Dictionary) -> Array:
	return ["avaliar"] + (item(p).get("prepara", []) as Array) + (["desmontar"] if desmonta(p) else []) + ["proteger", fecho(p)]


## 0 a 1: o quanto ela aguenta o tranco. Frágil sem proteção não aguenta nada.
static func aguenta(p: Dictionary) -> float:
	var v := 0.10 if p["fragil"] else 0.40
	v += 0.42 * float(p.get("protege", 0.0)) + (0.22 if p.get("engradado", false) else 0.0) + (0.10 if p.get("solto", false) else 0.0)
	return clampf(v, 0.0, 0.94)


## Um tranco de força `f` (1 = batida a uns 18 km/h). Devolve quanto estragou. `arrumada`: nota da carga ("" = jogada lá dentro).
static func sacudir(p: Dictionary, f: float, arrumada := "", estavel := 0.0) -> float:
	var d := dano_num("batida") * f * (1.0 - aguenta(p)) * (1.0 - estavel)
	d *= lerpf(dano_num("solto"), 1.0, float(p.get("cinta", 0.0)))
	d *= {"perfeito": 0.7, "bom": 1.0, "torto": 1.35}.get(arrumada, 1.5)
	if p.get("espremido", false):
		d *= dano_num("espremido")
	p["dano"] = snappedf(clampf(float(p.get("dano", 0.0)) + d, 0.0, 1.0), 0.001)
	return d


static func quebrada(p: Dictionary) -> bool:
	return float(p.get("dano", 0.0)) >= dano_num("quebra")


## Viagem sem o jogador no volante: uns trancos sorteados, com a mesma conta.
static func viagem_sozinha(p: Dictionary, rng: RandomNumberGenerator) -> void:
	for i in 3:
		sacudir(p, rng.randf_range(0.3, 1.5), str(p.get("arrumada", "")))


# --- Entrega ----------------------------------------------------------------------------------------

## O que o dono acha: {nota 0.5..5, motivos [chaves], gorjeta}. `demorou`: 0 (na hora) a 1.
static func avaliar(p: Dictionary, metros: float, demorou := 0.0) -> Dictionary:
	var e: Dictionary = cfg()["entrega"]
	var dano := float(p.get("dano", 0.0))
	var nota := 2.6 + 0.5 * float(p.get("nota", 3.6)) - dano * 4.2 - demorou * 0.9
	var motivos := []
	if dano < 0.06:
		motivos.append("vol_mot_inteiro")
	elif dano < 0.3:
		motivos.append("vol_mot_risco")
	else:
		motivos.append("vol_mot_amassou")
	if float(p.get("protege", 0.0)) >= 0.99 and dano < 0.3:
		motivos.append("vol_mot_bem_embalado")
		nota += 0.2
	if demorou > 0.5:
		motivos.append("vol_mot_demorou")
	if p.get("montado_la", false):
		motivos.append("vol_mot_montou")
		nota += 0.5
	nota = clampf(nota, 0.5, 5.0)
	var g := (float(e["por_metro"]) * metros * 0.1 + float(p.get("preco", 0.0)) * float(e["gorjeta"])) * clampf((nota - 2.0) / 3.0, 0.0, 1.0)
	return {"nota": snappedf(nota, 0.1), "motivos": motivos, "gorjeta": snappedf(minf(g, float(e["gorjeta_max"])), 0.5)}


# --- No baú -----------------------------------------------------------------------------------------

## Casas (colunas x linhas) que a encomenda ocupa vista de lado, no baú do carro de agora.
static func casas(p: Dictionary) -> Vector2i:
	var b: Array = carro(str(Correio.veiculo()["modelo"]))["bau"]
	var m := medida(p)
	return Vector2i(clampi(ceili(m.x / ((float(b[1]) - float(b[0])) / COLUNAS) - 0.3), 1, COLUNAS), clampi(ceili(m.y / (float(b[3]) / LINHAS) - 0.3), 1, LINHAS))


## Dá pra pôr `p` com as outras grandes que já estão lá dentro?
static func cabe(p: Dictionary) -> bool:
	var grandes := na_van()
	if grandes.size() >= int(Correio.veiculo().get("volumes", 2)) or not Correio.ha_lugar(p):
		return false
	return MiniCarga.cabem(grandes + [p]) and entram(Correio.em("van") + [p], str(Correio.veiculo()["modelo"]))


## As grandes que foram postas no chão dividem o comprimento: cada uma perto da casa dela, sem uma tomar o lugar da outra.
static func _lado_a_lado(lista: Array, px: float) -> Dictionary:
	var casa := COLUNAS * FINO
	var fila := []  # [índice, começo, marcas]
	var soma := 0
	for i in lista.size():
		var p: Dictionary = lista[i]
		if eh(p) and p.has("casa") and int(p["casa"][1]) == 0:
			var n := clampi(ceili((Correio.medida(p).x + 0.06) / px), 1, casa)
			fila.append([i, clampi(roundi((float(p["casa"][0]) + casas(p).x / 2.0) * FINO - n / 2.0), 0, casa - n), n])
			soma += n
	if soma > casa:
		return {}
	fila.sort_custom(func(a, b): return a[1] + a[2] / 2.0 < b[1] + b[2] / 2.0)
	for k in range(1, fila.size()):
		fila[k][1] = maxi(fila[k][1], fila[k - 1][1] + fila[k - 1][2])
	var fim := casa
	for k in range(fila.size() - 1, -1, -1):
		fila[k][1] = mini(fila[k][1], fim - fila[k][2])
		fim = fila[k][1]
	var r := {}
	for x: Array in fila:
		r[x[0]] = x[1]
	return r


## Entram de verdade, sem furar o teto (dois sofás empilhados não passam).
static func entram(lista: Array, modelo: String) -> bool:
	var xf := arrumacao(lista, modelo)
	var b: Array = carro(modelo)["bau"]
	for i in lista.size():
		if (xf[i] as Transform3D).origin.y - float(b[2]) + Correio.medida(lista[i]).y > float(b[3]) + 0.01:
			return false
	return true


## Onde cada coisa fica de verdade dentro do baú (espaço do modelo): o que foi arrumado à mão primeiro, o resto encaixado do fundo pra
## porta. O chão do baú é uma régua fina com a altura do que já tem em cada ponto: nada flutua, nada entra no outro.
static func arrumacao(lista: Array, modelo: String, compacta := false) -> Array:
	var b: Array = carro(modelo)["bau"]
	var casa := COLUNAS * FINO
	var px := (float(b[1]) - float(b[0]) - 0.04) / casa
	var pz := (float(b[4]) - 0.02) / LARGO
	var alto := PackedFloat32Array()
	alto.resize(casa * LARGO)
	var ordem := range(lista.size())
	# Em caso de transbordo tente encaixar as caixas largas antes das pequenas,
	# preservando a posição dos móveis. Não gaste essa busca na carga comum.
	if compacta:
		var prioridade := []
		for p: Dictionary in lista:
			var medida_caixa := Correio.medida(p)
			prioridade.append(_vez(p) if eh(p) else 40.0 - medida_caixa.x * medida_caixa.z)
		ordem.sort_custom(func(i, k): return prioridade[i] < prioridade[k])
	else:
		ordem.sort_custom(func(i, k): return _vez(lista[i]) < _vez(lista[k]))
	var r := []
	r.resize(lista.size())
	var chao := _lado_a_lado(lista, px)
	for i: int in ordem:
		var p: Dictionary = lista[i]
		var m := Correio.medida(p)
		var grande := eh(p)
		var n := clampi(ceili((m.x + (0.06 if grande else 0.01)) / px), 1, casa)
		var w := clampi(ceili((m.z + (0.06 if grande else 0.01)) / pz), 1, LARGO)
		var quer := casa - n
		if p.has("casa"):
			quer = clampi(roundi((float(p["casa"][0]) + casas(p).x / 2.0) * FINO - n / 2.0) if grande else int(p["casa"][0]) * FINO, 0, casa - n)
		quer = int(chao.get(i, quer))
		var puxa := 0.05 if p.has("casa") and (grande or not compacta) else 0.002
		var melhor := [INF, 0, 0, 0.0]  # nota (menor é melhor), coluna, fileira, altura
		for c in range(casa - n, -1, -1 if grande or compacta else -FINO / 2):
			for f in ([(LARGO - w) / 2] if grande else range(0, LARGO - w + 1)):
				var longe := absf(c - quer) * puxa + absf(f - (LARGO - w) / 2.0) * 0.001
				if longe >= melhor[0]:
					continue
				var y := 0.0
				for k in n:
					for g in w:
						y = maxf(y, alto[(c + k) * LARGO + f + g])
				var apoio := alto[(c + n / 2) * LARGO + f + w / 2]  # o meio tem de ter em que se apoiar
				var nota := y + longe + (100.0 + y if y + m.y > float(b[3]) + 0.005 or apoio < y - 0.01 else 0.0)
				if nota < melhor[0] - 0.0005:
					melhor = [nota, c, f, y]
		if not grande and not compacta and melhor[0] >= 100.0:
			return arrumacao(lista, modelo, true)
		for k in n:
			for g in w:
				var t := m.y + 0.005
				if grande and item(p).has("perfil") and not p.get("engradado", false):  # encosto alto, assento baixo; nas que não têm tampo, nada em cima
					t = 0.0
					for x: Array in item(p)["perfil"]:
						if (g + 0.5) / w >= float(x[0]) and (g + 0.5) / w <= float(x[1]):
							t = float(x[2])
				alto[(melhor[1] + k) * LARGO + melhor[2] + g] = melhor[3] + t
		r[i] = Transform3D(Basis(), Vector3(float(b[0]) + 0.02 + (melhor[1] + n / 2.0) * px, float(b[2]) + melhor[3], (melhor[2] + w / 2.0 - LARGO / 2.0) * pz))
	return r


static func _vez(p: Dictionary) -> float:
	if eh(p) and not p.get("engradado", false) and (item(p).get("perfil", []) as Array).any(func(x): return float(x[2]) > 5.0):
		return 15.0  # nada vai em cima desta: entra depois das outras grandes
	if p.has("casa"):  # as grandes primeiro, sempre no chão; as caixas se encaixam em volta
		return float(p["casa"][1]) + (0.0 if eh(p) else 20.0)
	return 14.0 - float(p["peso"]) * 0.05 if eh(p) else 40.0 - float(p["peso"]) * 0.01


# --- Desenho ----------------------------------------------------------------------------------------

static func sinal(p: Dictionary) -> String:
	return "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [p["cont"], p.get("solto", false), p.get("sem", []), p.get("postos", []), p.get("engradado", false), _cintas(p), p.get("selo", ""), p.get("travas", []), p.get("vacuo", false)]


static func _cintas(p: Dictionary) -> int:
	return int(p.get("cintas", 2 if float(p.get("cinta", 0.0)) > 0.0 and fecho(p) == "cinta" else 0))


## Como ela está agora: montada ou não, com o que já se pôs em volta.
static func visual(p: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Pacote"
	var mi := MeshInstance3D.new()
	var s := sinal(p)
	if not _malhas.has(s):
		if _malhas.size() > 60:
			_malhas.clear()
		_malhas[s] = _montar(p)
	mi.mesh = _malhas[s]
	raiz.add_child(mi)
	# o que se vê através fica fora do desenho juntado: cada um com o seu material
	var it := item(p)
	var sobe := v3(it["corpo"]) if it.has("corpo") and not p.get("solto", false) else Vector3.ZERO
	if it.has("vidro"):
		if not p.get("escorrido", false):
			raiz.add_child(transparente(v3(it["agua"]), v3(it["agua"], 3) + sobe, Color(0.30, 0.66, 0.86, 0.48)))
		raiz.add_child(transparente(v3(it["vidro"]), v3(it["vidro"], 3) + sobe, Color(0.82, 0.95, 1.0, 0.22)))
	if fecho(p) == "filme" and float(p.get("cinta", 0.0)) > 0.0:
		raiz.add_child(filme(medida(p), 0.0, 1.0))
	if p.get("vacuo", false):
		raiz.add_child(saco(medida(p), 1.0))
	return raiz


static func transparente(t: Vector3, em: Vector3, cor: Color, aspereza := 0.12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cx := BoxMesh.new()
	cx.size = t
	mi.mesh = cx
	var k := "vidro|%s|%.2f" % [cor.to_html(), aspereza]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = aspereza
		_mats[k] = m
	cx.material = _mats[k]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = em
	return mi


## O filme plástico enrolado da altura `de` até `ate` (0 a 1): uma pele quase transparente com as voltas aparecendo.
static func filme(m: Vector3, de: float, ate: float) -> Node3D:
	var n := Node3D.new()
	var g := 0.022
	var alto := m.y * (ate - de)
	var meio := m.y * (de + ate) / 2.0
	n.add_child(transparente(Vector3(m.x + g, alto, m.z + g), Vector3(0, meio, 0), Color(0.80, 0.92, 0.98, 0.26)))
	var voltas := maxi(roundi(alto / 0.085), 1)
	for i in voltas:
		var y := m.y * de + alto * (i + 0.5) / voltas
		var t := transparente(Vector3(m.x + g + 0.008, 0.016, m.z + g + 0.008), Vector3(0, y, 0), Color(1, 1, 1, 0.40))
		t.rotation.z = (0.018 if i % 2 == 0 else -0.018) / maxf(m.x, 0.6)
		n.add_child(t)
	return n


## O saco do vácuo cobrindo `ate` do comprimento, com a válvula em cima.
static func saco(m: Vector3, ate: float) -> Node3D:
	var n := Node3D.new()
	var t := Vector3((m.x + 0.05) * ate, m.y + 0.025, m.z + 0.05)
	n.add_child(transparente(t, Vector3(-(m.x + 0.05) * (1.0 - ate) / 2.0, t.y / 2.0, 0), Color(0.72, 0.88, 0.97, 0.34)))
	for i in int(7 * ate):  # as rugas
		var r := transparente(Vector3(0.012, t.y + 0.008, t.z + 0.006), Vector3(-m.x / 2.0 + 0.10 + i * (m.x - 0.20) / 6.0, t.y / 2.0, 0), Color(1, 1, 1, 0.30))
		r.rotation.y = 0.10 if i % 2 == 0 else -0.08
		n.add_child(r)
	if ate >= 1.0:
		n.add_child(_de(Forma.cilindro(0.045, 0.02, Color("#F4793B"), Vector3(m.x * 0.30, t.y + 0.008, m.z * 0.22), 0.3), "mtborracha"))
		n.add_child(_de(Forma.cilindro(0.026, 0.03, Color("#FFF3DC"), Vector3(m.x * 0.30, t.y + 0.018, m.z * 0.22), 0.3), "mtborracha"))
	return n


## A fita que segura uma porta ou gaveta: [x, y, z, comprido em x, comprido em y].
static func trava(t: Array, ate := 1.0) -> Node3D:
	var n := Node3D.new()
	var deitada := float(t[3]) > float(t[4])
	var c := (float(t[3]) if deitada else float(t[4])) * ate
	var cor := Color(str(cfg()["materiais"]["trava"]["cor"]))
	n.add_child(_de(Forma.caixa(Vector3(c, 0.052, 0.005) if deitada else Vector3(0.052, c, 0.005), cor, Vector3.ZERO, 0.2), "mtborracha", 0.5))
	for k in int(c / 0.05):
		var a := (k + 0.5) * 0.05 - c / 2.0
		n.add_child(_de(Forma.caixa(Vector3(0.012, 0.052, 0.006), Color("#2E3440"), Vector3(a, 0, 0) if deitada else Vector3(0, a, 0), 0.2), "mtborracha", 0.5))
	n.position = v3(t) + Vector3(0, 0, 0.004)
	return _pronto(n)


static func parte(modelo: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ModeloMercadoria.malha_tipo(modelo, Color.WHITE, Color.WHITE)
	return mi


## Onde a parte solta `s` prende na encomenda montada, ou onde viaja.
static func lugar_da_parte(s: Dictionary, guardada: bool) -> Transform3D:
	var a: Array = s["guarda" if guardada else "em"]
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(a[3]), deg_to_rad(a[4]), deg_to_rad(a[5]))), v3(a))


## Diz de que a peça é feita (Materia.DITAS), em vez de deixar o jogo adivinhar pela cor.
static func _de(mi: MeshInstance3D, feito: String, aspereza := 0.92, metal := 0.0) -> MeshInstance3D:
	var k := "%s|%s" % [feito, (mi.mesh as PrimitiveMesh).material.albedo_color.to_html()]
	if not _mats.has(k):
		var m := (mi.mesh as PrimitiveMesh).material.duplicate() as StandardMaterial3D
		m.resource_name = "volume_" + feito
		m.roughness = aspereza
		m.metallic = metal
		_mats[k] = m
	(mi.mesh as PrimitiveMesh).material = _mats[k]
	return mi


## Junta as peças de `n` num desenho só, com o material de cada uma.
static func _pronto(n: Node3D) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Visuais._mesclar(n, "/produtos/volume")["mesh"]
	Forma.remover_filhos(n)
	n.add_child(mi)
	return n


## A proteção de um ponto fraco: cantoneira de papelão, placa de espuma ou manta com debrum.
static func protecao(pt: Array) -> Node3D:
	var n := Node3D.new()
	var t := v3(pt, 4)
	var cor := Color(str(cfg()["materiais"][pt[0]]["cor"]))
	var feito: String = {"canto": "mtpapelao", "espuma": "mtborracha", "manta": "mttecido"}[str(pt[0])]
	n.add_child(_de(Forma.caixa(t + Vector3(0.016, 0.012, 0.016), cor, Vector3.ZERO, 0.05), feito))
	match str(pt[0]):
		"canto":
			n.add_child(_de(Forma.caixa(Vector3(t.x + 0.022, 0.022, t.z + 0.022), cor.darkened(0.18), Vector3(0, t.y * 0.22, 0), 0.05), feito))
		"espuma":
			for k in 3:
				n.add_child(_de(Forma.caixa(Vector3(0.012, t.y + 0.018, t.z + 0.022), cor.darkened(0.10), Vector3((k - 1) * t.x * 0.3, 0, 0), 0.05), feito))
		"manta":
			for k in 2:
				n.add_child(_de(Forma.caixa(Vector3(0.02, t.y + 0.020, t.z + 0.024), cor.lightened(0.45), Vector3((k * 2 - 1) * t.x * 0.42, 0, 0), 0.05), feito))
			n.add_child(_de(Forma.caixa(Vector3(t.x * 0.8, t.y + 0.016, t.z + 0.020), cor.lightened(0.12), Vector3.ZERO, 0.05), feito))
	n.position = v3(pt, 1)
	return _pronto(n)


## Uma volta de cinta em x = `x`, com a catraca em cima.
static func cinta(m: Vector3, x: float) -> Node3D:
	var n := Node3D.new()
	var cor := Color(str(cfg()["materiais"]["cinta"]["cor"]))
	var g := 0.014
	for s in [-1, 1]:
		n.add_child(_de(Forma.caixa(Vector3(0.06, m.y + g, 0.008), cor, Vector3(0, m.y / 2.0, s * (m.z / 2.0 + g)), 0.1), "mttecido"))
	n.add_child(_de(Forma.caixa(Vector3(0.06, 0.008, m.z + g * 2.0 + 0.008), cor, Vector3(0, m.y + g / 2.0, 0), 0.1), "mttecido"))
	n.add_child(_de(Forma.caixa(Vector3(0.085, 0.035, 0.10), Color("#4A505C"), Vector3(0, m.y + 0.026, m.z * 0.18), 0.5), "mtmetal", 0.35, 0.8))
	n.add_child(_de(Forma.caixa(Vector3(0.07, 0.016, 0.05), Color("#C9CED4"), Vector3(0, m.y + 0.05, m.z * 0.18), 0.5), "mtmetal", 0.35, 0.8))
	n.position.x = x
	return _pronto(n)


## As tábuas do engradado: [meio, tamanho], na ordem de pregar. `m` é a medida da coisa.
static func tabuas(m: Vector3) -> Array:
	var e := 0.028
	var t := Vector3(m.x / 2.0 + e, 0, m.z / 2.0 + e)
	var r := []
	for s in [-1, 1]:  # os quatro pés em pé, dois a dois
		for z in [-1, 1]:
			r.append([Vector3(s * t.x, m.y / 2.0 + 0.02, z * t.z), Vector3(0.075, m.y + 0.06, 0.03)])
	for z in [1, -1]:
		for y in [0.10, 0.5, 0.92]:
			r.append([Vector3(0, m.y * y + 0.01, z * (t.z + 0.022)), Vector3(m.x + 0.16, 0.085, 0.02)])
	for s in [-1, 1]:
		for y in [0.28, 0.75]:
			r.append([Vector3(s * (t.x + 0.030), m.y * y + 0.01, 0), Vector3(0.02, 0.085, m.z + 0.14)])
	for z in [-0.3, 0.3]:
		r.append([Vector3(0, m.y + 0.055, z * m.z), Vector3(m.x + 0.16, 0.02, 0.10)])
	return r


static func tabua(t: Array, i: int) -> MeshInstance3D:
	var mi := _de(Forma.caixa(t[1], MADEIRA.darkened(0.05 * (i % 3)), Vector3.ZERO, 0.05), "mtmadeira", 0.7)
	var n := Node3D.new()
	n.add_child(mi)
	var r := MeshInstance3D.new()
	r.mesh = Visuais._mesclar(n, "/produtos/volume")["mesh"]
	n.free()
	r.position = t[0]
	return r


static func _montar(p: Dictionary) -> Mesh:
	var it := item(p)
	var temp := Node3D.new()
	var corpo := parte("coisa_" + str(p["cont"]))
	var solto: bool = p.get("solto", false)
	if it.has("corpo") and not solto:
		corpo.position = v3(it["corpo"])
	temp.add_child(corpo)
	var sem: Array = p.get("sem", [])
	var soltas: Array = it.get("soltas", [])
	for i in soltas.size():
		if not sem.has(i):
			var x := parte(str(soltas[i]["modelo"]))
			x.transform = lugar_da_parte(soltas[i], solto)
			temp.add_child(x)
	if str(p["cont"]) == "bicicleta" and (solto or sem.has(0)):  # sem a roda da frente, o garfo descansa num calço
		temp.add_child(_de(Forma.caixa(Vector3(0.20, 0.27, 0.22), Correio.PAPELAO, Vector3(0.46, 0.135, 0), 0.05), "mtpapelao"))
	for i in (it["pontos"] as Array).size():
		if (p.get("postos", []) as Array).any(func(k): return int(k) == i):
			temp.add_child(protecao(it["pontos"][i]))
	for i: int in range((it.get("travas", []) as Array).size()):
		if (p.get("travas", []) as Array).any(func(k): return int(k) == i):
			temp.add_child(trava(it["travas"][i]))
	if p.get("vacuo", false) and it.has("murcha"):  # sem ar, tudo que está no saco achata junto
		var achata := Transform3D(Basis.from_scale(Vector3(1.0, float(it["murcha"][1]) / float(it["medida"][1]), 1.0)), Vector3.ZERO)
		for c: Node3D in temp.get_children():
			c.transform = achata * c.transform
	var limpa := p.duplicate()
	limpa.erase("engradado")
	var m := medida(limpa)
	if p.get("engradado", false):
		var t := tabuas(m)
		for i in t.size():
			temp.add_child(tabua(t[i], i))
	var quantas := _cintas(p)
	for i in quantas:
		temp.add_child(cinta(m, (i * 2 - 1) * m.x * 0.27))
	if str(p.get("selo", "")) != "":  # a etiqueta, na cor do destino
		var z := medida(p).z / 2.0 + (0.012 if p.get("engradado", false) else (0.032 if fecho(p) == "vacuo" else 0.019))
		var y := m.y * (0.5 if p.get("engradado", false) else 0.42) + 0.01
		temp.add_child(Forma.caixa(Vector3(0.20, 0.14, 0.008), Color("#FFF8EE"), Vector3(0.0, y, z), 0.1))
		temp.add_child(Forma.caixa(Vector3(0.20, 0.045, 0.010), Correio.cor_destino(str(p["selo"])), Vector3(0.0, y + 0.0475, z), 0.1))
	var r: Mesh = Visuais._mesclar(temp, "/produtos/volume")["mesh"]
	temp.free()
	return r
