class_name Comodos
extends RefCounted
## Cômodo sem porta: as paredes fecham em volta e ninguém entra. Olha só as paredes (móvel no caminho é outra história).

const MENOR_M2 := 1.5  # um vãozinho entre duas paredes não é cômodo


## [{andar, centro, m2}] de cada cômodo fechado da loja.
static func fechados(loja: Loja) -> Array:
	var r: Array = []
	var lote := loja.retangulo_lote()
	for andar in loja.andares() + 1:
		var n := Navegacao.new(lote, float(Dados.construcao.get("grade", 0.5)))
		loja._bloquear_portas(n, andar)
		for o in loja.pecas:
			if is_instance_valid(o) and not o.is_queued_for_deletion() and o.bloqueia and loja.andar_de(o.position.y) == andar \
					and (Paredes.eh(o) or str(o.id_peca).begins_with("parede")):
				n.bloquear_parede(o.global_position, o.tamanho.x, o.rotation.y)
		var entradas := [loja.porta_entrada - Vector3(0, 0, 0.75)]
		if andar > 0:
			entradas = loja.passagens(andar).map(func(o): return o.global_position)
			if entradas.is_empty():
				continue
		for ilha: Array in n.ilhas(entradas):
			var m2 := ilha.size() * n.tamanho * n.tamanho
			if m2 < MENOR_M2:
				continue
			var soma := Vector3.ZERO
			for p: Vector3 in ilha:
				soma += p
			r.append({"andar": andar, "centro": soma / ilha.size(), "m2": m2})
	return r
