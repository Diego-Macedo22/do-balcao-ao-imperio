class_name HistoricoObra
extends RefCounted
## Desfazer e refazer do modo Obra. Antes de cada mudança tira uma foto do layout (quais peças, onde, de que cor); desfazer volta a
## loja pra foto e acerta o dinheiro e as contagens. As peças do layout são as mesmas entradas do save, então o que elas
## guardam (mercadoria do expositor) não é copiado: não dá pra duplicar nada desfazendo.
## Refazer é o mesmo caminho ao contrário: desfazer guarda a foto de como estava. Mudança nova apaga o que havia pra refazer.

const MAXIMO := 30
const CHAVES := ["pos", "giro", "comp", "tinta_frente", "tinta_tras"]

var _passos: Array = []
var _desfeitos: Array = []  # o que dá pra refazer, o último desfeito no fim


static func foto(loja: Loja) -> Dictionary:
	var pecas: Array = loja.layout["pecas"]
	var copias := []
	for d: Dictionary in pecas:
		var c := {}
		for k in CHAVES:
			if d.has(k):
				c[k] = d[k].duplicate() if d[k] is Array else d[k]
		copias.append(c)
	return {"pecas": pecas.duplicate(), "copias": copias, "pisos": (loja.layout.get("pisos_area", []) as Array).duplicate(true),
		"patio": (loja.layout.get(GradePatio.CHAVE, {}) as Dictionary).duplicate(true)}


## `custo`: quanto a mudança tirou do caixa (negativo = entrou). `contas`: o que ela somou nos contadores.
func guardar(antes: Dictionary, custo: float, contas := {}) -> void:
	_passos.append({"foto": antes, "custo": custo, "contas": contas})
	if _passos.size() > MAXIMO:
		_passos.pop_front()
	_desfeitos.clear()


func tem() -> bool:
	return not _passos.is_empty()


func tem_desfeito() -> bool:
	return not _desfeitos.is_empty()


func limpar() -> void:
	_passos.clear()
	_desfeitos.clear()


## Volta a última mudança. "" = desfez; senão, a chave do motivo (e nada muda).
func desfazer(loja: Loja) -> String:
	return "obra_nada_desfazer" if _passos.is_empty() else _trocar(loja, _passos, _desfeitos, "obra_desfaz_dinheiro")


## Faz de novo a última mudança desfeita: paga (ou recebe) outra vez.
func refazer(loja: Loja) -> String:
	return "obra_nada_refazer" if _desfeitos.is_empty() else _trocar(loja, _desfeitos, _passos, "obra_sem_dinheiro")


## Leva a loja pra foto do último passo de `de` e deixa em `para` o passo contrário.
func _trocar(loja: Loja, de: Array, para: Array, sem_dinheiro: String) -> String:
	var p: Dictionary = de[-1]
	var contrario := {"foto": HistoricoObra.foto(loja), "custo": -float(p["custo"]), "contas": {}}
	for k in p["contas"]:
		contrario["contas"][k] = -int(p["contas"][k])
	var pecas: Array = loja.layout["pecas"]
	var antes: Array = p["foto"]["pecas"]
	var sai := []  # objetos que não estavam lá
	var entra := []  # entradas que tinham saído
	var volta := []  # [objeto, cópia] que mudaram de lugar ou de cor
	for d: Dictionary in pecas:
		if _achar(antes, d) < 0:
			var o := _objeto(loja, d)
			if o != null:
				sai.append(o)
	for i in antes.size():
		var d: Dictionary = antes[i]
		if _achar(pecas, d) < 0:
			entra.append([d, p["foto"]["copias"][i]])
			continue
		for k in CHAVES:
			if d.get(k) != p["foto"]["copias"][i].get(k):
				var o := _objeto(loja, d)
				if o != null:
					volta.append([o, p["foto"]["copias"][i]])
				break
	for o in sai + volta.map(func(v): return v[0]):
		if not Paredes.eh(o) and RegrasObra.motivo_uso(loja, o) != "":
			return "obra_desfaz_ocupado"
	if _atrapalha(loja, entra, volta, sai):
		return "obra_desfaz_ocupado"
	var muda_patio: bool = loja.layout.get(GradePatio.CHAVE, {}) != p["foto"]["patio"]
	if muda_patio:
		var g := loja.patio.grade.copia()
		g.ler(p["foto"]["patio"])
		if PincelPatio.em_uso(loja, g) != "":
			return "obra_desfaz_ocupado"
	if float(p["custo"]) < 0.0 and Jogo.dinheiro < -float(p["custo"]):
		return sem_dinheiro
	de.pop_back()
	para.append(contrario)
	for o: ObjetoLoja in sai:
		if o is Expositor:
			Mercadoria.esvaziar(o.get_meta("dados"))
		Paredes.tirar(loja, o)
	for v in volta:
		var o: ObjetoLoja = v[0]
		var d: Dictionary = o.get_meta("dados")
		var so_lugar: bool = d.get("tinta_frente") == v[1].get("tinta_frente") and d.get("tinta_tras") == v[1].get("tinta_tras") and d.get("comp") == v[1].get("comp")
		_devolver(d, v[1])
		if so_lugar:
			o.position = Vector3(d["pos"][0], d["pos"][1], d["pos"][2])
			o.rotation.y = loja.giro_da_entrada(d)
		else:
			loja.pecas.erase(o)
			o.queue_free()
			loja.colocar_peca(d)
	for e in entra:
		_devolver(e[0], e[1])
		pecas.append(e[0])
		loja.colocar_peca(e[0])
	if loja.layout.get("pisos_area", []) != p["foto"]["pisos"]:
		loja.layout["pisos_area"] = p["foto"]["pisos"]
		loja._montar_pisos_area()
	if muda_patio:
		loja.layout[GradePatio.CHAVE] = (p["foto"]["patio"] as Dictionary).duplicate(true)
	if float(p["custo"]) > 0.0:
		Jogo.receber(float(p["custo"]), "moveis")
	elif float(p["custo"]) < 0.0:
		Jogo.gastar(-float(p["custo"]), "compras")
	for k in p["contas"]:
		Jogo.contadores[k] = maxi(0, int(Jogo.contadores.get(k, 0)) - int(p["contas"][k]))
		Progressao.contar(k, -int(p["contas"][k]))
	loja.layout_mudou()
	return ""


## Com a loja aberta: o que volta cai em cima de alguém ou fecha a passagem?
static func _atrapalha(loja: Loja, entra: Array, volta: Array, sai: Array) -> bool:
	if not RegrasObra.loja_viva(loja):
		return false
	var nav := loja.montar_nav(null, Transform3D(), sai + volta.map(func(v): return v[0]))
	for e in entra.map(func(q): return [q[0], q[1]]) + volta.map(func(v): return [v[0].get_meta("dados"), v[1]]):
		var cat := Dados.peca(str(e[0]["id"]))
		if not bool(cat.get("bloqueia", true)):
			continue
		var c: Dictionary = e[1]
		var pos := Vector3(c["pos"][0], c["pos"][1], c["pos"][2])
		var t := Vector3(float(c.get("comp", cat["tamanho"][0])), cat["tamanho"][1], cat["tamanho"][2])
		var giro := deg_to_rad(float(c.get("giro", 0.0)))
		for g in loja.clientes + loja.funcionarios_nos:
			if is_instance_valid(g) and absf(g.global_position.y - pos.y) < 1.5 and Construcao._dentro(g.global_position, pos, Vector2(t.x, t.z) / 2.0 + Vector2.ONE * 0.3, giro):
				return true
		if pos.y < 0.5:
			nav.bloquear_peca(str(e[0]["id"]), pos, t, giro)
	return RegrasObra.passagens(loja).any(func(par): return loja.nav.ligado(par[0], par[1]) and not nav.ligado(par[0], par[1]))


static func _devolver(d: Dictionary, copia: Dictionary) -> void:
	for k in CHAVES:
		if copia.has(k):
			d[k] = copia[k]
		else:
			d.erase(k)


static func _achar(lista: Array, d: Dictionary) -> int:
	for i in lista.size():
		if is_same(lista[i], d):
			return i
	return -1


static func _objeto(loja: Loja, d: Dictionary) -> ObjetoLoja:
	for o in loja.pecas:
		if is_instance_valid(o) and o.has_meta("dados") and is_same(o.get_meta("dados"), d):
			return o
	return null
