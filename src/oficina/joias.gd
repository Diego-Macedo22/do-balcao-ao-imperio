class_name Joias
extends RefCounted
## A joalheria: o que cada peça é de verdade, o que o dono diz que é, o que cada exame mostra e quanto vale. Nada aqui é segredo de
## tela: quem lê o peso, o risco na pedra, o ímã e a luz consegue chegar na resposta, e o valor sai de conta (peso x grama + pedra + feitio).

const MATERIAIS := {
	"ouro": {"cor": "#F2B632", "dens": 15.5, "grama": 58.0, "carimbo": "750", "toque": "ouro"},
	"prata": {"cor": "#DCE2EA", "dens": 10.4, "grama": 7.0, "carimbo": "925", "toque": "prata"},
	"banhado": {"cor": "#F0BE4A", "dens": 8.5, "grama": 0.6, "carimbo": "750", "toque": "verde"},  # latão com uma pele de ouro
	"aco": {"cor": "#D3D9E0", "dens": 7.7, "grama": 0.4, "carimbo": "925", "toque": "nada"}}
const PEDRAS := {
	"diamante": {"cor": "#EAF6FF", "vale": 640.0, "medidor": "alto", "luz": "branca", "lupa": "limpa"},
	"zirconia": {"cor": "#F3F6FF", "vale": 20.0, "medidor": "nada", "luz": "arcoiris", "lupa": "limpa"},
	"vidro": {"cor": "#DDEBF2", "vale": 4.0, "medidor": "nada", "luz": "fosca", "lupa": "bolhas"},
	"rubi": {"cor": "#D0103A", "vale": 460.0, "medidor": "baixo", "luz": "acende", "lupa": "fiapos"},
	"vidro_vermelho": {"cor": "#C9304A", "vale": 4.0, "medidor": "nada", "luz": "fosca", "lupa": "bolhas"},
	"esmeralda": {"cor": "#12935A", "vale": 420.0, "medidor": "baixo", "luz": "acende", "lupa": "fiapos"},
	"vidro_verde": {"cor": "#3BA06C", "vale": 4.0, "medidor": "nada", "luz": "fosca", "lupa": "bolhas"},
	"mecanico": {"vale": 560.0, "lupa": "desliza"}, "quartzo": {"vale": 45.0, "lupa": "pula"}}
const PARECE := {"diamante": ["zirconia", "vidro"], "rubi": ["vidro_vermelho"], "esmeralda": ["vidro_verde"], "mecanico": ["quartzo"]}
## vol em cm³; feitio: o trabalho do ourives; pontos: onde a lupa encontra o carimbo, a beirada que gasta e a pedra (m, na peça)
const TIPOS := {
	"anel": {"vol": 0.42, "feitio": 70.0, "pedras": ["diamante", "rubi", "esmeralda"], "pontos": {"carimbo": [-0.062, -0.022], "beira": [0.064, 0.012], "pedra": [0.0, 0.064]}},
	"alianca": {"vol": 0.34, "feitio": 40.0, "pedras": [], "pontos": {"carimbo": [-0.064, -0.016], "beira": [0.064, 0.018]}},
	"colar": {"vol": 0.85, "feitio": 110.0, "pedras": ["diamante", "rubi", "esmeralda"], "pontos": {"carimbo": [0.0, -0.086], "beira": [0.088, -0.012], "pedra": [0.0, 0.094]}},
	"brincos": {"vol": 0.30, "feitio": 60.0, "pedras": ["diamante", "rubi", "esmeralda"], "pontos": {"carimbo": [-0.045, -0.052], "beira": [0.045, -0.052], "pedra": [0.045, 0.034]}},
	"relogio": {"vol": 2.6, "feitio": 90.0, "pedras": ["mecanico"], "pontos": {"carimbo": [-0.0, -0.088], "beira": [0.0, 0.088], "pedra": [0.0, 0.0]}}}
const EXAMES := ["lupa", "balanca", "toque", "ima", "luz", "medidor"]
const LICOES := 2  # depois de duas vezes a explicação some da tela e fica no caderno


# --- A peça ---------------------------------------------------------------------------------------

## {tipo, diz_material, diz_pedra, material, pedra, peso, carimbo ("bom", "tremido", "sem"), gasto, risco}
static func sortear(rng: RandomNumberGenerator, dif := 0.0, tipo := "") -> Dictionary:
	var t: String = tipo if tipo != "" else str(TIPOS.keys()[rng.randi() % TIPOS.size()])
	var d: Dictionary = TIPOS[t]
	var diz: String = "ouro" if rng.randf() < 0.62 else "prata"
	var diz_p: String = d["pedras"][rng.randi() % (d["pedras"] as Array).size()] if not (d["pedras"] as Array).is_empty() else ""
	var j := {"tipo": t, "diz_material": diz, "diz_pedra": diz_p, "material": diz, "pedra": diz_p, "risco": rng.randf() < 0.3}
	if rng.randf() < lerpf(0.42, 0.55, dif):  # a mentira pode estar no metal, na pedra ou nos dois
		var onde := rng.randi() % 3
		if onde != 1 or diz_p == "":
			j["material"] = "banhado" if diz == "ouro" and rng.randf() < 0.75 else "aco"
		if onde != 0 and diz_p != "":
			j["pedra"] = PARECE[diz_p][rng.randi() % (PARECE[diz_p] as Array).size()]
	var m: Dictionary = MATERIAIS[j["material"]]
	j["peso"] = snappedf(float(d["vol"]) * float(m["dens"]) * rng.randf_range(0.97, 1.03), 0.1)
	var falso: bool = j["material"] != diz
	j["carimbo"] = "bom" if not falso else ("tremido" if rng.randf() < 0.6 else "sem")
	j["gasto"] = j["material"] == "banhado" and rng.randf() < 0.75
	return j


static func falsa(j: Dictionary) -> bool:
	return j["material"] != j["diz_material"] or j["pedra"] != j["diz_pedra"]


static func feitio(tipo: String, material: String) -> float:
	return float(TIPOS[tipo]["feitio"]) * (1.0 if material in ["ouro", "prata"] else 0.35)


static func valor(j: Dictionary, material := "", pedra := "") -> float:
	var m := material if material != "" else str(j["material"])
	var p := pedra if pedra != "" else str(j["pedra"])
	var v := float(j["peso"]) * float(MATERIAIS[m]["grama"]) + (float(PEDRAS[p]["vale"]) if p != "" else 0.0) + feitio(j["tipo"], m)
	return roundf(v * (0.9 if j.get("risco", false) else 1.0) / 5.0) * 5.0


## O peso que uma peça deste tamanho teria em cada metal: [mínimo, máximo].
static func peso_de(tipo: String, material: String) -> Array:
	var p := float(TIPOS[tipo]["vol"]) * float(MATERIAIS[material]["dens"])
	return [p * 0.96, p * 1.04]


# --- O que cada exame mostra ----------------------------------------------------------------------

## O resultado do exame `qual`: o fim das chaves jo_r_<exame>_<resultado> e jo_licao_<exame>_<resultado>. "" = não serve pra esta peça.
static func exame(j: Dictionary, qual: String, ponto := "") -> String:
	var tem_pedra: bool = str(j["pedra"]) != "" and j["tipo"] != "relogio"
	match qual:
		"lupa":
			match ponto:
				"carimbo": return str(j["carimbo"])
				"beira": return "gasto" if j["gasto"] else ("risco" if j["risco"] else "lisa")
				"pedra": return str(PEDRAS[j["pedra"]]["lupa"])
		"balanca": return "peso"
		"toque": return str(MATERIAIS[j["material"]]["toque"])
		"ima": return "gruda" if j["material"] == "aco" else "nada"
		"luz": return str(PEDRAS[j["pedra"]]["luz"]) if tem_pedra else ""
		"medidor": return str(PEDRAS[j["pedra"]]["medidor"]) if tem_pedra else ""
	return ""


## As respostas possíveis pra pedra, pela cor que se vê.
static func opcoes_pedra(j: Dictionary) -> Array:
	for p: String in PARECE:
		if j["pedra"] == p or (PARECE[p] as Array).has(j["pedra"]):
			return [p] + PARECE[p]
	return []


# --- O caderno: o que já se aprendeu ---------------------------------------------------------------

static func caderno_guardado() -> Dictionary:
	var e := Jogo.extra("joias")
	e.merge({"licoes": {}, "avaliadas": 0, "falsas": 0})
	return e


## Conta que viu esta lição. Devolve se ainda vale explicar na tela.
static func aprender(licao: String) -> bool:
	var l: Dictionary = caderno_guardado()["licoes"]
	l[licao] = int(l.get(licao, 0)) + 1
	return int(l[licao]) <= LICOES


static func caderno(pai: Control) -> void:
	var l: Dictionary = caderno_guardado()["licoes"]
	var c := AppKit.cartao(pai, Color("#FFF1C9"))
	c.name = "Caderno"
	c.add_child(AppKit.rot("📒 " + Dados.t("jo_caderno", {"n": l.size()}), 21, Tema.DESTAQUE))
	if l.is_empty():
		c.add_child(AppKit.paragrafo(Dados.t("jo_caderno_vazio"), 17, Tema.fraco(0.8)))
	for k: String in l:
		c.add_child(AppKit.paragrafo("• " + Dados.t("jo_licao_" + k), 16, Tema.fraco(0.9)))


# --- Comprar e vender -----------------------------------------------------------------------------

## O dono acredita (ou finge acreditar) no que disse; quem compra usa o laudo que fez.
static func pechincha(cfg: Dictionary, nota: String, rng: RandomNumberGenerator) -> PechinchaUsado:
	var j: Dictionary = cfg["joia"]
	var dito := valor(j, j["diz_material"], j["diz_pedra"])
	var n := PechinchaUsado.nova(dito, 1.0, int(cfg.get("viu_risco", false)) + int(cfg.get("viu_gasto", false)), rng, PechinchaUsado.CONHECE[nota], false)
	n.vale = valor(j)
	var laudo: Dictionary = cfg.get("laudo", {})
	n.desconfia = laudo.get("material", "") != j["diz_material"] or laudo.get("pedra", "") != j["diz_pedra"]
	n.falso = falsa(j)
	return n


static func por_laudo(a: Control, cfg: Dictionary) -> void:
	var j: Dictionary = cfg["joia"]
	var l: Dictionary = cfg.get("laudo", {})
	AppKit.par(a, Dados.t("jo_ele_diz"), descreve(j["tipo"], j["diz_material"], j["diz_pedra"]), Tema.TEXTO, 17)
	AppKit.par(a, Dados.t("jo_seu_laudo"), descreve(j["tipo"], str(l.get("material", "")), str(l.get("pedra", ""))), Tema.DESTAQUE, 17)
	AppKit.par(a, Dados.t("of_neg_vale"), "R$ " + Dados.reais(float(l.get("valor", 0.0))), AppKit.VERDE, 19)


static func descreve(tipo: String, material: String, pedra: String) -> String:
	var r := Dados.t("jo_tipo_" + tipo) + ", " + Dados.t("jo_m_" + material)
	return r if pedra == "" else r + ", " + Dados.t("jo_p_" + pedra)


## Comprou: a peça entra nos usados da loja e a verdade aparece na hora de limpar.
static func guardar(cfg: Dictionary, pagou: float) -> void:
	var j: Dictionary = cfg["joia"]
	var v := valor(j)
	Servicos.guardar_usado("jo_item_" + str(j["tipo"]), v)
	(Servicos.usados()[-1] as Dictionary).merge({"onde": "est_joias", "joia": j.duplicate()})
	if v < pagou:
		Eventos.avisar(Dados.t("jo_revela_ruim", {"o_que": descreve(j["tipo"], j["material"], j["pedra"]), "v": Dados.reais(v)}), "ruim")
	else:
		Eventos.avisar(Dados.t("jo_revela_bom", {"v": Dados.reais(v)}), "bom")


# --- Desenho --------------------------------------------------------------------------------------

static func peca(j: Dictionary) -> Node3D:
	var n := Visuais.modelo("oficina", "joia_" + str(j["tipo"]), "", Vector3(0.1, 0.02, 0.1), {"cru": true})
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(str(MATERIAIS[j["material"]]["cor"]) if j["material"] != "aco" or j["diz_material"] == "prata" else "#EDBB48")
	metal.metallic = 0.55
	metal.metallic_specular = 0.9
	metal.roughness = 0.22
	metal.emission_enabled = true
	metal.emission = metal.albedo_color
	metal.emission_energy_multiplier = 0.12
	var cristal := StandardMaterial3D.new()
	cristal.albedo_color = Color(str(PEDRAS.get(j["pedra"], {}).get("cor", "#FFFFFF")))
	cristal.roughness = 0.04
	cristal.metallic_specular = 1.0
	cristal.emission_enabled = true
	cristal.emission = cristal.albedo_color
	cristal.emission_energy_multiplier = 0.25
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var comp := Visuais.componente_do_material(mi.mesh.surface_get_material(s))
			if comp == "pintura":
				mi.set_surface_override_material(s, metal)
			elif comp == "detalhe":
				mi.set_surface_override_material(s, cristal)
	return n
