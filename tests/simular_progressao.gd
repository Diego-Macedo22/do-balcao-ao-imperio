extends Node
## Carreiras de mentira no motor de XP de verdade (Progressao): quanto tempo cada jeito de jogar leva pra cada nível, de onde vem
## o XP e se alguma repetição rende mais que jogar normal. Os tempos por tarefa são os do jogo (dia aberto de 6 min, prato de
## uns 25 s, varrida de 7 s, missão de 3,5 min...); o resto (metas, quedas, patrimônio, curva) é o código do jogo rodando.
## Uso: godot --headless res://tests/simular_progressao.tscn [-- horas]

const MARCAS := [2, 3, 5, 8, 10, 12, 15, 18, 20, 22, 25]
## fogo: parte dos pratos que o jogador faz; limpa: parte da sujeira que é dele; gere: capricho na gestão; obra: parte do que sobra de
## dinheiro que vira móvel; passeio: missões por dia; ramo.
const PERFIS := {
	"misto": {"fogo": 0.6, "limpa": 0.6, "gere": 0.6, "obra": 0.4, "passeio": 0.6},
	"cozinha": {"fogo": 1.0, "limpa": 0.3, "gere": 0.3, "obra": 0.15, "passeio": 0.0},
	"limpeza": {"fogo": 0.3, "limpa": 1.0, "gere": 0.4, "obra": 0.2, "passeio": 0.1},
	"administracao": {"fogo": 0.1, "limpa": 0.1, "gere": 1.0, "obra": 0.3, "passeio": 0.1},
	"construcao": {"fogo": 0.35, "limpa": 0.3, "gere": 0.4, "obra": 1.0, "passeio": 0.1},
	"exploracao": {"fogo": 0.3, "limpa": 0.2, "gere": 0.4, "obra": 0.15, "passeio": 2.2},
	"varejo_misto": {"ramo": "esportes", "fogo": 0.6, "limpa": 0.5, "gere": 0.7, "obra": 0.4, "passeio": 0.5},
	"correios_misto": {"ramo": "correios", "fogo": 0.6, "limpa": 0.5, "gere": 0.7, "obra": 0.4, "passeio": 0.5},
	"parado": {"fogo": 0.0, "limpa": 0.0, "gere": 0.0, "obra": 0.0, "passeio": 0.0},
}

var rng := RandomNumberGenerator.new()
var decor: Array = []


func _ready() -> void:
	Jogo.caminho_save = "user://simular_progressao.json"
	var limite := 110.0
	for a in OS.get_cmdline_user_args():
		limite = float(a)
	preparar()
	print("horas de jogo (dia) pra chegar em cada nível\n%-16s%s" % ["perfil", "".join(MARCAS.map(func(n): return ("L%d" % n).rpad(12)))])
	_rodar(limite)


## As peças de decoração à venda, da mais barata pra mais cara (o teste_progressao também usa).
func preparar() -> void:
	decor.clear()
	for id: String in Dados.construcao["pecas"]:
		var p: Dictionary = Dados.construcao["pecas"][id]
		if str(p.get("grupo", "")) == "decoracao" and float(p.get("preco", 0)) > 0:
			decor.append(id)
	decor.sort_custom(func(a, b): return float(Dados.peca(a)["preco"]) < float(Dados.peca(b)["preco"]))


func _rodar(limite: float) -> void:
	var linhas := []
	for p: String in PERFIS:
		linhas.append(_carreira(p, PERFIS[p], limite))
	print("\nde onde veio o XP (% do total) e ritmo")
	for l in linhas:
		print(l)
	print("\nrepetir uma coisa só, 10 min por dia (XP por minuto; o jogo normal rende uns %d)" % roundi(_normal))
	_farm()
	if FileAccess.file_exists(Jogo.caminho_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


var _normal := 0.0


func _carreira(nome: String, f: Dictionary, limite: float, quieto := false) -> String:
	rng.seed = 7
	Jogo.novo_jogo("mina", false, str(f.get("ramo", "lanchonete")))
	Jogo.dia = 1
	if Jogo.layout.is_empty():
		Jogo.layout = Dados.layout_inicial(Jogo.ramo)
	Progressao.conferir_obra()
	var min_total := 0.0
	var chegou := {}
	var esperando := 0
	var missoes_feitas := 0
	var varejo := Progressao.motor() != "restaurante"
	var receitas: Array = Jogo.receitas_disponiveis() if not varejo else range(120)
	while min_total < limite * 60.0:
		Jogo.registro = Jogo.registro_novo()
		var dia := Jogo.dia
		var equipe := Jogo.funcionarios.size()
		# --- quantos clientes: o que a rua manda e o que as mãos dão conta
		var demanda := 360.0 / (13.0 * (3.0 if dia == 1 else (2.2 if dia == 2 else 1.5 if dia < 5 else 1.05)))
		demanda *= 1.0 + 0.012 * Jogo.nivel + Progressao.bonus("movimento")
		var maos := (0.6 + 0.04 * minf(dia, 10)) * 17.0 * maxf(sqrt(float(f["fogo"])), 0.5 if float(f["gere"]) >= 0.4 else 0.0) + equipe * 4.5
		var clientes := int(minf(demanda, maos))
		var minutos := 6.6 + 2.2 + (2.4 if dia < 3 else 0.0)  # aberto, preparo e fechamento
		var renda := 0.0
		var sujeira := 0
		var nota_dia := clampf(3.6 + minf(dia, 25) * 0.03, 0.0, 4.5)
		for c in clientes:
			var nota := clampf(nota_dia + rng.randf_range(-0.7, 0.6), 1.0, 5.0)
			var meu := rng.randf() < float(f["fogo"])
			var atendi := meu or rng.randf() < 0.5 * float(f["fogo"]) + 0.15
			(Jogo.registro["notas"] as Array).append(nota)
			Jogo.registrar_atendimento(nota, atendi)
			Jogo.contar("atendidos")
			renda += rng.randf_range(16.0, 30.0) * (1.0 + 0.03 * Jogo.nivel)
			var id := str(receitas[mini(int(rng.randf() * rng.randf() * receitas.size()), receitas.size() - 1)])
			match Progressao.motor():
				"restaurante":
					if meu:
						Progressao.prato_entregue(4 + rng.randi() % 5, nota)
					if atendi:
						Progressao.ganhar("anotar_pedido")
					Progressao.serviu(id, meu)
					if nota >= 4.75:
						Jogo.contar("perfeitos")
						if meu:
							Progressao.ganhar("prato_perfeito")
				"varejo":
					var itens := 1 + rng.randi() % 3
					if atendi:
						Progressao.ganhar("venda_ajudada")
						Progressao.ganhar("venda_item", itens)
					Progressao.contar("vendidos", itens)
					Progressao.serviu("%d" % (rng.randi() % mini(20 + Jogo.nivel * 8, 120)))
				_:
					if atendi:
						Progressao.ganhar("balcao_postal")
					if rng.randf() < 0.6:
						if meu:
							Progressao.ganhar("embalar", 1, "", 12.0)
						Progressao.contar("pacotes")
						Progressao.ganhar("despachar")
					Progressao.serviu("%d" % (rng.randi() % mini(6 + Jogo.nivel, 20)))
			if rng.randf() < 0.5:
				sujeira += 1
		# --- limpeza
		var minhas := int(sujeira * float(f["limpa"]))
		Progressao.ganhar("sujeira", int(minhas * 0.65))
		Progressao.ganhar("mancha", int(minhas * 0.35))
		Progressao.contar("limpezas", sujeira)
		if not varejo:
			Progressao.ganhar("louca", int(clientes * 0.5 * float(f["limpa"])))
		if rng.randf() < float(f["limpa"]):
			Progressao.ganhar("lixo")
		Jogo.registro["sujeira_noite"] = 0 if rng.randf() < 0.45 + 0.5 * float(f["limpa"]) else 1
		# --- gestão
		if varejo:
			Progressao.ganhar("repor_movel", int(8 * float(f["fogo"]) + 3))
			Progressao.ganhar("guardar_caixa", 2)
			if dia % 2 == 0:
				Progressao.ganhar("pedido_fornecedor", 1, "", Progressao.xp_do_pedido(300.0))
		else:
			Progressao.ganhar("repor_estacao", int(5 * float(f["fogo"]) + 1))
			Progressao.ganhar("comprar_caixa", 5)
			Progressao.ganhar("precorte", int(5 * float(f["fogo"])))
		Progressao.ganhar("guardar_dinheiro", clientes / 2)
		Jogo.dinheiro += renda * 0.5 - equipe * 9.0
		var g := float(f["gere"])
		minutos += 1.0 * g
		_gerir(dia, g)
		# --- obra
		var sobra := Jogo.dinheiro - 350.0
		var amp: Array = Dados.layout_inicial(Jogo.ramo).get("ampliacoes", [])
		var ja := int(Jogo.layout.get("ampliacao", 0))
		if ja + 1 < amp.size() and Progressao.nivel_de_ampliar() >= int(amp[ja + 1]["nivel"]) and sobra > float(amp[ja + 1]["preco"]):
			Jogo.dinheiro -= float(amp[ja + 1]["preco"])
			Jogo.layout["ampliacao"] = ja + 1
			Progressao.ganhar("ampliar", 1, str(ja + 1))
			minutos += 2.0
		elif sobra > 60.0 and rng.randf() < 0.25 + 0.6 * float(f["obra"]):
			var gasto := sobra * float(f["obra"]) * 0.6
			var k := 0
			while gasto > 20.0 and k < 12:
				var cabe := decor.filter(func(x): return float(Dados.peca(x)["preco"]) <= gasto)
				if cabe.is_empty():
					break
				var x: String = cabe[int(rng.randf() * cabe.size())]
				gasto -= float(Dados.peca(x)["preco"])
				Jogo.dinheiro -= float(Dados.peca(x)["preco"])
				(Jogo.layout["pecas"] as Array).append({"id": x, "pos": [0, 0, 0]})
				k += 1
			minutos += 0.8 + 0.35 * k
			if (Jogo.layout["pecas"] as Array).size() > 260:  # não cabe mais: troca o barato pelo caro
				(Jogo.layout["pecas"] as Array).sort_custom(func(a, b): return float(Dados.peca(a["id"]).get("preco", 0)) > float(Dados.peca(b["id"]).get("preco", 0)))
				(Jogo.layout["pecas"] as Array).resize(240)
		if dia % 9 == 0 and int(Progressao.conta("obras")) < 7 and Jogo.nivel >= [1, 2, 3, 3, 5, 7, 11][Progressao.conta("obras")] and rng.randf() < 0.3 + float(f["obra"]):
			var n := Progressao.conta("obras") + 1
			Progressao.ganhar("obra_missao", 1, "o%d" % n, 250.0 + 70.0 * n)
			Progressao.contar("obras")
			minutos += 4.0
		# --- mundo
		var vai := int(f["passeio"]) + int(rng.randf() < fmod(float(f["passeio"]), 1.0))
		for m in vai:
			Progressao.ganhar("missao", 1, "", 260.0)
			Progressao.contar("missoes")
			minutos += 3.5
			missoes_feitas += 1
			if missoes_feitas % 3 == 0:
				Progressao.ganhar("lugar_novo", 1, "l%d" % mini(missoes_feitas / 3, 35))
				Progressao.ganhar("figurinha", 1, "f%d" % mini(missoes_feitas / 3, 30))
		if dia % 4 == 0 and vai > 0:
			Progressao.ganhar("evento_cidade")
			Progressao.ganhar("missao", 1, "", 350.0)
			minutos += 3.0
		Progressao.fechar_dia(renda * 0.5 - equipe * 9.0 - 40.0)
		if int(Jogo.registro["atendidos"]) >= Jogo.meta_do_dia():
			Jogo.contar("metas")
		if Progressao.espera_metas():
			esperando += 1
			if OS.has_environment("VER_METAS") and esperando % 25 == 1:
				print("   ", nome, " dia ", dia, " L", Jogo.nivel, " espera ", Progressao.metas(Jogo.nivel + 1).filter(func(x): return not x["feita"]).map(func(x): return "%s %s/%s" % [x["tipo"], x["tem"], x["alvo"]]))
		Jogo.dia += 1
		min_total += minutos
		for n in MARCAS:
			if Jogo.nivel >= n and not chegou.has(n):
				chegou[n] = [min_total / 60.0, dia]
		if Jogo.nivel >= Progressao.nivel_max():
			break
	if not quieto:
		print("%-16s%s" % [nome, "".join(MARCAS.map(func(n): return ("%.1fh (%d)" % [chegou[n][0], chegou[n][1]] if chegou.has(n) else "-").rpad(12)))])
	if nome == "misto":
		_normal = Jogo.xp / min_total
	var t: Dictionary = Jogo.progresso["total"]
	var partes := (Dados.evolucao["categorias"] as Dictionary).keys().map(func(c): return "%s %2d" % [str(c).left(6), roundi(100.0 * int(t.get(c, 0)) / maxi(Jogo.xp, 1))])
	return "%-16s%s | %.0f XP/min, %.0f/dia, nível %d com %.0f h, %d dias esperando metas" % [nome, "  ".join(partes), Jogo.xp / min_total, float(Jogo.xp) / Jogo.dia, Jogo.nivel, min_total / 60.0, esperando]


func _gerir(dia: int, g: float) -> void:
	var limite := 1 + Jogo.nivel / 2
	var teto := 9
	if Jogo.nivel >= 3 and Jogo.funcionarios.size() < mini(limite, teto) and Jogo.dinheiro > 300.0 and rng.randf() < 0.7 * g:
		var c := Jogo.gerar_candidato(rng, ["cozinheiro", "garcom", "zelador", "atendente"][rng.randi() % 4])
		Jogo.dinheiro -= 90.0
		Jogo.contratar(c)
	if not Jogo.funcionarios.is_empty():
		if dia % 11 == 0:
			var d: Dictionary = Jogo.funcionarios[rng.randi() % Jogo.funcionarios.size()]
			if int(d["nivel"]) < 10:
				d["nivel"] = int(d["nivel"]) + 1
				Progressao.ganhar("funcionario_nivel", 1, "%s_%d" % [d["id"], d["nivel"]])
		if Jogo.nivel >= 3 and Jogo.dinheiro > 500.0 and rng.randf() < 0.12 * g:
			Jogo.dinheiro -= 90.0
			Progressao.ganhar("treinar")
			Progressao.ganhar("curso_concluido")
			Progressao.contar("cursos")
	for tipo in ["ingrediente", "equipamento"]:
		for id: String in Dados.progressao["ingredientes" if tipo == "ingrediente" else "equipamentos"]:
			if Jogo.situacao(tipo, id) == "a_venda" and Jogo.dinheiro > Jogo.preco_progressao(tipo, id) + 250.0 and rng.randf() < 0.3:
				Jogo.dinheiro -= Jogo.preco_progressao(tipo, id)
				(Jogo.liberados if tipo == "ingrediente" else Jogo.equipamentos).append(id)
				Progressao.ganhar("desbloquear", 1, id, Progressao.xp_de_desbloquear(Jogo.preco_progressao(tipo, id)))
	if Progressao.motor() == "varejo" and dia % 12 == 0 and (Jogo.mercadoria.get("setores", []) as Array).size() < 10:
		(Jogo.mercadoria.get_or_add("setores", []) as Array).append("s%d" % dia)
		Progressao.ganhar("abrir_setor", 1, "s%d" % dia)


## Quem só repete uma coisa barata o dia todo: quanto rende por minuto.
func _farm() -> void:
	for x: Array in [["sujeira", 7.0], ["louca", 5.0], ["lixo", 12.0], ["repor_estacao", 8.0], ["repor_movel", 14.0], ["guardar_dinheiro", 6.0], ["arremesso", 5.0], ["comprar_caixa", 4.0], ["missao", 200.0]]:
		Jogo.novo_jogo("mina")
		var ganhou := 0
		for d in 5:
			Jogo.dia = d + 1
			ganhou += Progressao.ganhar(x[0], int(600.0 / float(x[1])), "", 260.0 if x[0] == "missao" else -1.0)
		print("  %-18s %.1f" % [x[0], ganhou / 50.0])
