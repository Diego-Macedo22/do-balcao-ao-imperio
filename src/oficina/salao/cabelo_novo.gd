class_name CabeloNovo
extends RefCounted
## O freguês sai do salão com o cabelo que foi feito: o do jogador fica exatamente como ele deixou na cadeira; o da equipe sai como
## no pedido, ou torto se a mão falhou. Vale pro corpo em pé e pro sentado (ClienteServico.usar_cabelo).

const PELE := 220  # a cabeça lisa dos fregueses tem sempre este tanto de vértices


## Ligado pela loja do ramo: na hora em que o serviço termina, o freguês ainda está reservado na cadeira.
## `pedido` é o que saiu do PalcoCabelo (vazio = quem fez foi alguém da equipe).
static func ao_terminar(id: String, nota: String, loja: LojaVarejo, pedido := {}) -> void:
	if not is_instance_valid(loja) or not PedidoCabelo.eh(id):
		return
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteServico and c.reservado and c.servico == id and not c.cabelo.is_empty():
			if pedido.has("final"):
				if is_same(pedido, c.cabelo):
					c.usar_cabelo(pedido["final"])
					return
			else:
				c.usar_cabelo(da_equipe(c.cabelo, nota))
				return


static func da_equipe(pedido: Dictionary, nota: String) -> CabeloVivo:
	var r: CabeloVivo = (pedido["alvo"] as CabeloVivo).copiar()
	if nota == "torto":
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for c in CabeloVivo.C:
			if r.comp[c] < CabeloVivo.raiz(c) - 0.03:
				r.comp[c] = minf(r.comp[c] + 0.05 * sin(c * 0.5), CabeloVivo.raiz(c))
		r.desarrumar(rng, 0.0, 0.5, 0.0)
	return r


## O quadrado da paleta que pinta o cabelo: o maior da cabeça tirando a pele (careca de barba pinta a barba). (-1, -1) = não deu pra saber.
static func quadrado(malha: Mesh, s: int) -> Vector2i:
	if Penteado._medidas.has(malha) and not Penteado._medidas[malha].is_empty():
		return Penteado._medidas[malha]["q"]
	var uv: PackedVector2Array = malha.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
	var votos := {}
	for u in uv:
		var q := Vector2i(int(u.x * 8.0), int(u.y * 4.0))
		votos[q] = int(votos.get(q, 0)) + 1
	var melhor := Vector2i(-1, -1)
	var pele := false
	for q: Vector2i in votos:
		if votos[q] == PELE:
			pele = true
		elif votos[q] > 100 and (melhor.x < 0 or votos[q] > votos[melhor]):
			melhor = q
	return melhor if pele else Vector2i(-1, -1)
