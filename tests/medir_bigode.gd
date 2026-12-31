extends "res://tests/caso.gd"
## Quantos dos primeiros 30 dias têm o Seu Bigode em pessoa? Só o sorteio da manhã (AgendaBigode), várias carreiras seguidas.
## Antes da agenda (dia_min 6, nível 4, folga de 3 dias, no máximo uma chance de 50%): 8% dos dias e sumiços típicos de 15 dias.
## PROJ=. g.sh 120 medir_bigode            (não é prova: imprime a tabela)

const CARREIRAS := 60
const NIVEL := [1, 1, 2, 2, 3, 3, 4, 4, 4, 5, 5, 5, 5, 6, 6, 6, 6, 6, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8, 9, 9]  # dia a dia, uma carreira comum


func provas() -> Array:
	return [_tabela]


func _tabela() -> void:
	for ramo in ["lanchonete", "correios"]:
		await _ramo(ramo)


func _ramo(ramo: String) -> void:
	var loja := await nova_loja(ramo, 1)
	loja.set_process(false)
	loja.seguranca.set_process(false)
	var por_dia := []
	por_dia.resize(30)
	por_dia.fill(0)
	var buracos := []
	var nunca := 0
	var total := 0
	var tipos := {}
	var vistos := {}
	for c in CARREIRAS:
		Jogo.extras.erase("bigode")
		Jogo.extras.erase("seguranca")
		Jogo.rival = {}
		var vazio := 0
		var maior := 0
		var veio := 0
		for d in range(1, 31):
			Jogo.dia = d
			Jogo.nivel = NIVEL[d - 1]
			Jogo.reputacao = minf(3.0 + d * 0.05, 4.4)
			var rng := RandomNumberGenerator.new()
			rng.randomize()
			DiaEspecial.sortear(d, rng, [])
			loja.seguranca._planejar()
			for p: Dictionary in Seguranca.aqui()["plano"]:
				if str(p["tipo"]) == "ladrao":
					Seguranca.aqui()["ultimo"] = d
			var n := 0
			for x: Dictionary in AgendaBigode.cenas():
				n += 1
				tipos[x["tipo"]] = int(tipos.get(x["tipo"], 0)) + 1
				match str(x["tipo"]):
					"ponta": AgendaBigode.veio(str(x["id"]) if str(x["id"]) != "" else AgendaBigode.escolher_ponta())
					"trapaca":
						Bigode.memoria()["ultima_trapaca"] = d
						var e := AgendaBigode.escolher_estrago(ramo)
						vistos[e] = true
						AgendaBigode.veio("e:" + e)
						if randf() < 0.5:  # metade das vezes ele é pego
							Bigode.memoria()["vergonha"] = d + 1 + int(Bigode.cfg()["vergonha_dias"])
							AgendaBigode.irritar()
							AgendaBigode.respeitar(1)
					"golpe":
						Bigode.memoria()["golpe"] = {}
						Bigode.memoria()["golpe_id"] = str(x["id"])
						Bigode.memoria()["golpe_ultimo"] = d
						AgendaBigode.veio("g:" + str(x["id"]))
			for k in Bigode.memoria()["hist"]:
				vistos[k["k"]] = true
			if n > 0:
				por_dia[d - 1] += 1
				veio += 1
				vazio = 0
			else:
				vazio += 1
				maior = maxi(maior, vazio)
		total += veio
		nunca += int(veio == 0)
		buracos.append(maior)
	buracos.sort()
	print("%s: em média %.1f dos 30 dias têm o Bigode em pessoa (%.0f%%); carreiras em que ele nunca veio: %d de %d; maior sumiço típico: %d dias (pior: %d)" % [ramo,
		float(total) / CARREIRAS, 100.0 * total / CARREIRAS / 30.0, nunca, CARREIRAS, buracos[CARREIRAS / 2], buracos[-1]])
	print("  por carreira: %s; coisas diferentes vistas: %d" % [", ".join(tipos.keys().map(func(t): return "%s %.1f" % [t, float(tipos[t]) / CARREIRAS])), vistos.size()])
	print("  %% por dia: %s" % " ".join(por_dia.map(func(x): return "%d" % roundi(100.0 * x / CARREIRAS))))
