class_name MedirBalanco
extends Node
## Quanto cada filial rende por dia, nos dois ramos, em condições parecidas: mesma rua, gerente e a equipe do porte, tudo que
## o nível libera, 24 dias e 4 sorteios. Serve pra acertar custo e movimento sem adivinhar.
## godot --headless res://tests/medir_balanco.tscn [-- porte porte...]
##
## lucro/dia = o que sobra depois de mercadoria, salários e contas; volta = dias de lucro pra pagar o que se gastou pra abrir.

const DIAS := 24
const SORTEIOS := 4
const PORTES := ["lanchonete", "restaurante", "casarao", "palacete", "esp_bairro", "esp_avenida", "esp_mega", "esp_arena"]


func _ready() -> void:
	Jogo.caminho_save = "user://medir_balanco.json"
	var pedidos := OS.get_cmdline_user_args()
	print("%-12s %6s %8s %8s %8s %8s %8s %8s %6s %7s" % ["porte", "equipe", "vendas", "mercad.", "salários", "contas", "LUCRO", "fregues.", "perde", "volta"])
	for porte: String in (PORTES if pedidos.is_empty() else Array(pedidos)):
		_medir(porte)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _medir(porte: String) -> void:
	var t := medir(porte, DIAS, SORTEIOS)
	var lucro: float = t["lucro"]
	var abrir := float(Imperio.porte(porte)["preco"]) + 2900.0  # com um terreno dos baratos
	print("%-12s %6d %8.0f %8.0f %8.0f %8.0f %8.0f %8.0f %5.0f%% %7s" % [porte, t["equipe"], t["vendas"], t["mercadoria"], t["salarios"], t["fixo"],
		lucro, t["clientes"], 100.0 * t["perdidos"] / maxf(t["perdidos"] + t["clientes"], 1.0), "%.0f d" % (abrir / lucro) if lucro > 0.0 else "nunca"])


## A média de um dia nesse porte. Os 4 primeiros dias não contam: ainda gastam o estoque de abertura.
static func medir(porte: String, dias: int, sorteios: int) -> Dictionary:
	var p := Imperio.porte(porte)
	var t := {"vendas": 0.0, "mercadoria": 0.0, "salarios": 0.0, "fixo": 0.0, "lucro": 0.0, "clientes": 0.0, "perdidos": 0.0}
	var equipe := 0
	for s in sorteios:
		Jogo.novo_jogo("mina")
		Jogo.dia = 12
		Jogo.nivel = int(p["nivel"])
		Jogo.xp = Jogo.xp_do_nivel(Jogo.nivel)
		for ing: String in Dados.progressao["ingredientes"]:
			if int(Dados.progressao["ingredientes"][ing].get("nivel", 1)) <= Jogo.nivel and not Jogo.liberados.has(ing):
				Jogo.liberados.append(ing)
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + s
		var id := "terreno05"
		Imperio.meus_terrenos()[id] = {"dia": Jogo.dia, "preco": 1000.0, "obra": {"porte": porte, "comecou": Jogo.dia, "pronto": Jogo.dia}}
		Imperio.inaugurar(id)
		var n := Imperio.negocio(id)
		var quer := n.equipe_minima(int(p.get("equipe", 1)))
		quer["gerente"] = 1
		for cargo: String in quer:
			for k in int(quer[cargo]):
				(Imperio.campo(id, "funcionarios") as Array).append(Jogo.gerar_candidato(rng, cargo))
		equipe = Imperio.equipe(id).size()
		Imperio.estado_de(id)["dinheiro"] = 8000.0
		if n.eh_varejo():
			Imperio._dentro(Imperio.estado_de(id), func():
				var setores: Array = Mercadoria.estado()["setores"]
				for x: String in Mercadoria.dados()["setores"]:
					if int(Mercadoria.setor(x).get("nivel", 1)) <= Jogo.nivel and not setores.has(x):
						setores.append(x)
				(n as NegocioVarejo).preparar_unidade())
		for d in dias:
			Jogo.dia += 1
			var r := Imperio.simular(id, rng)
			if d < 4:
				continue
			for k in ["vendas", "salarios", "fixo", "lucro", "clientes", "perdidos"]:
				t[k] += float(r[k])
			t["vendas"] += float(r["gorjetas"])
			t["mercadoria"] += float(r.get("cmv", r["compras"]))
	for k in t:
		t[k] /= float((dias - 4) * sorteios)
	t["equipe"] = equipe
	return t
