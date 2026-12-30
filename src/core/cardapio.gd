class_name Cardapio
extends RefCounted
## O cardápio como decisão do jogador (app Cardápio do computador):
## - tirar e pôr pratos (Jogo.cardapio_fora): ninguém pede o que está fora;
## - maestria: cada prato bem servido (nota 4+) conta; 5, 15 e 30 dão uma estrela, e cada estrela sobe o preço dele;
## - passaporte: pratos bem servidos de cada cozinha do mundo carimbam o selo dela (XP e dinheiro);
## - dia temático: paga hoje, e amanhã a loja vira a casa daquela cozinha (mais gente, mais pedidos dela, gorjeta
##   melhor e um prêmio pela meta).
## Números em config.json ("cardapio").

const MINIMO := 3  # pratos que ficam no cardápio de qualquer jeito
const CORES := {"brasil": ["#2E9E5B", "#F5C93B"], "portugal": ["#2F7F4F", "#C9402F"], "franca": ["#3D6FB5", "#E2574C"], "italia": ["#3C9A5F", "#D8483C"],
	"japao": ["#D43D45", "#FFF4E6"], "mexico": ["#1F8A70", "#F08A3C"], "arabe": ["#2F9C95", "#E8B84A"], "espanha": ["#D9473A", "#F3BE3A"],
	"china": ["#C9302C", "#F3C64B"], "coreia": ["#3B5FA8", "#E05563"], "india": ["#F08A32", "#3C8F6B"], "lanchonete": ["#FF7A3D", "#FFD23F"],
	"eua": ["#3F63A8", "#D9473A"], "argentina": ["#6FB3DE", "#FFF4E6"], "peru": ["#C8322F", "#FFF4E6"], "grecia": ["#2F6FB5", "#FFF4E6"],
	"tailandia": ["#7A4FA3", "#F3BE3A"], "vietna": ["#C9302C", "#8FBF5A"], "africa_ocidental": ["#E08A2E", "#2E8F57"]}


static func cfg(chave: String, padrao = null) -> Variant:
	return Dados.cfg("cardapio", {}).get(chave, padrao)


static func cozinha(id: String) -> String:
	if PratosMundo.tem(id):
		return PratosMundo.cozinha(id)
	return "italia" if PizzaVisual.eh_receita(id) else "lanchonete"


# --- Tirar e pôr ----------------------------------------------------------------------------------

static func ativo(id: String) -> bool:
	return not Jogo.cardapio_fora.has(id)


## Liga ou desliga o prato. false = não deu (o cardápio precisa de MINIMO pratos).
static func alternar(id: String, possiveis: Array) -> bool:
	if Jogo.cardapio_fora.has(id):
		Jogo.cardapio_fora.erase(id)
		return true
	if possiveis.filter(ativo).size() <= MINIMO:
		return false
	Jogo.cardapio_fora.append(id)
	return true


## O que sobra pros clientes pedirem. Vendeu uma estação e ficou quase nada ligado: vale tudo o que a loja faz.
static func filtrar(possiveis: Array) -> Array:
	var ligados := possiveis.filter(ativo)
	return ligados if ligados.size() >= mini(MINIMO, possiveis.size()) else possiveis


# --- Maestria e passaporte ------------------------------------------------------------------------

static func estrelas(id: String) -> int:
	var n := int(Jogo.maestria.get(id, 0))
	var e := 0
	for meta in cfg("maestria", [5, 15, 30]):
		if n >= int(meta):
			e += 1
	return e


## Bem servidos até a próxima estrela: [quantos, meta]; meta 0 = já tem as três.
static func andamento(id: String) -> Array:
	var n := int(Jogo.maestria.get(id, 0))
	for meta in cfg("maestria", [5, 15, 30]):
		if n < int(meta):
			return [n, int(meta)]
	return [n, 0]


static func mult_preco(id: String) -> float:
	return 1.0 + float(cfg("preco_por_estrela", 0.05)) * estrelas(id)


static func meta_selo() -> int:
	return int(cfg("selo_meta", 6))


static func tem_selo(coz: String) -> bool:
	return int(Jogo.selos.get(coz, 0)) >= meta_selo()


## Cozinhas do passaporte, na ordem do mapa-múndi dos dados.
static func cozinhas() -> Array:
	var lista: Array = []
	for r in Dados.receitas_do_ramo("lanchonete").values():
		if not lista.has(str(r["cozinha"])):
			lista.append(str(r["cozinha"]))
	return lista


static func pratos_da(coz: String) -> Array:
	return Dados.ramo(Jogo.ramo).get("cardapio", {}).keys().filter(func(i): return cozinha(i) == coz)


## Um prato foi entregue com essa nota (balcão, mesa ou delivery).
static func serviu(id: String, nota: float) -> void:
	if id == EspecialDaCasa.ID:
		EspecialDaCasa.vendeu()
	if id == "" or nota < float(cfg("nota_boa", 4.0)):
		return
	var antes := estrelas(id)
	Jogo.maestria[id] = int(Jogo.maestria.get(id, 0)) + 1
	var agora := estrelas(id)
	if agora > antes:
		Eventos.avisar(Dados.t("maestria_subiu", {"prato": Dados.nome_receita(id), "n": agora, "p": roundi((mult_preco(id) - 1.0) * 100.0)}), "bom")
		Visuais.tocar("brilho", -4.0)
		if agora == 1 and Jogo.tem_funcionario("cozinheiro") and PratosChef.eh_receita(id) and Funcionario.aprendeu(id):
			Eventos.avisar(Dados.t("aviso_cozinheiro_aprendeu", {"prato": Dados.nome_receita(id)}), "bom")
		if agora == 3:
			Jogo.contar("pratos_mestres")
			Progressao.ganhar("prato_mestre", 1, id)
	var coz := cozinha(id)
	if coz == tema():
		_serviu_do_tema(coz)
	if not PratosMundo.tem(id) and coz != "italia":
		return
	var tinha := tem_selo(coz)
	Jogo.selos[coz] = int(Jogo.selos.get(coz, 0)) + 1
	if tem_selo(coz) and not tinha:
		var premio := float(cfg("selo_dinheiro", 60))
		Jogo.receber(premio, "premios")
		Progressao.ganhar("selo", 1, coz)
		Jogo.contar("selos")
		Eventos.avisar_retrato(Dados.t("selo_ganhou", {"cozinha": Dados.t("cozinha_" + coz), "v": "%.0f" % premio}), Visuais.icone("selo_" + coz))
		Visuais.tocar("comemoracao", -4.0)


# --- Dia temático ---------------------------------------------------------------------------------

static func tema() -> String:
	return str(Jogo.evento_dia.get("tema", ""))


static func custo_tema() -> float:
	return float(cfg("tema_custo", 80))


static func meta_tema() -> int:
	return int(cfg("tema_meta", 6))


## Cozinhas com pelo menos dois pratos ligados na loja.
static func temas_possiveis(loja: Loja) -> Array:
	var conta := {}
	for id in loja.receitas_possiveis():
		var c := cozinha(id)
		if c != "lanchonete":
			conta[c] = int(conta.get(c, 0)) + 1
	return conta.keys().filter(func(c): return conta[c] >= int(cfg("tema_pratos", 2)))


static func motivo_tema(coz: String, loja: Loja) -> String:
	if Jogo.tema_amanha != "":
		return "tema_motivo_marcado"
	if not temas_possiveis(loja).has(coz):
		return "tema_motivo_pratos"
	if Jogo.dia - Jogo.tema_dia < int(cfg("tema_intervalo", 3)):
		return "tema_motivo_descanso"
	return "" if Jogo.dinheiro >= custo_tema() else "tema_motivo_dinheiro"


static func marcar_tema(coz: String, loja: Loja) -> bool:
	if motivo_tema(coz, loja) != "" or not Jogo.gastar(custo_tema(), "tema"):
		return false
	Jogo.tema_amanha = coz
	Jogo.salvar()
	return true


## Virou o dia: o tema marcado ontem vale hoje.
static func virou_o_dia() -> void:
	if Jogo.tema_amanha == "":
		return
	Jogo.evento_dia["tema"] = Jogo.tema_amanha
	Jogo.evento_dia["tema_servidos"] = 0
	Jogo.tema_dia = Jogo.dia
	Jogo.tema_amanha = ""


## O cliente que chega pede um prato do tema? ("" = pede o que ia pedir)
static func pedido_do_tema(rng: RandomNumberGenerator, possiveis: Array) -> String:
	if tema() == "" or rng.randf() >= float(cfg("tema_chance", 0.55)):
		return ""
	var lista := possiveis.filter(func(i): return cozinha(i) == tema())
	return str(lista[rng.randi() % lista.size()]) if not lista.is_empty() else ""


static func mult_gorjeta(receita: String) -> float:
	return float(cfg("tema_gorjeta", 1.4)) if tema() != "" and cozinha(receita) == tema() else 1.0


static func mult_intervalo() -> float:
	return float(cfg("tema_intervalo_clientes", 0.85)) if tema() != "" else 1.0


static func _serviu_do_tema(coz: String) -> void:
	var n := int(Jogo.evento_dia.get("tema_servidos", 0)) + 1
	Jogo.evento_dia["tema_servidos"] = n
	if n == meta_tema():
		var premio := float(cfg("tema_premio", 120))
		Jogo.receber(premio, "premios")
		Progressao.ganhar("tema")
		Jogo.contar("temas")
		Eventos.avisar(Dados.t("tema_meta_batida", {"cozinha": Dados.t("cozinha_" + coz), "v": "%.0f" % premio}), "bom")
		Visuais.tocar("comemoracao", -4.0)
