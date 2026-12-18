class_name FluxoCozinha
extends RefCounted
## Layout da cozinha como estratégia (decisão do Diego, estilo PlateUp): onde fica cada móvel muda o
## tempo do pedido. Mede os caminhos que todo lanche faz (geladeira → bancada, chapa → bancada,
## fritadeira → bancada, bancada → janela/caixa) e dá uma nota de 1 a 5 pro fluxo:
## - pra você, é andar menos (o tempo é o seu);
## - pro cozinheiro, o tempo de montar muda de ×1,25 (cozinha espalhada) a ×0,8 (tudo colado);
## - a nota aparece quando você muda um móvel, com a dica do caminho mais longo.
## Números em config.json ("fluxo_cozinha").

const LIGACOES := [["chapa", "bancada", 1.0], ["fritadeira", "bancada", 0.6], ["geladeira", "bancada", 0.5],
	["bancada", "saida", 0.6]]


static func cfg() -> Dictionary:
	return Dados.cfg("fluxo_cozinha", {})


static func _pecas(loja: Loja) -> Dictionary:
	var r := {"chapa": loja.chapa, "bancada": loja.bancada, "fritadeira": loja.fritadeira}
	for o in loja.pecas:
		if is_instance_valid(o) and o is Geladeira and not r.has("geladeira"):
			r["geladeira"] = o
	var janela := loja.janela_entrega()
	r["saida"] = janela if janela != null else loja.caixa
	return r


## {nota (1 a 5), mult (tempo do cozinheiro), pior: [de, ate, metros], ligacoes: [[de, ate, metros]]}
static func avaliar(loja: Loja) -> Dictionary:
	var pecas := _pecas(loja)
	var bom := float(cfg().get("bom_metros", 1.5))
	var ruim := float(cfg().get("ruim_metros", 5.5))
	var soma := 0.0
	var pesos := 0.0
	var pior: Array = []
	var pior_valor := -1.0
	var lista: Array = []
	for lig in LIGACOES:
		var a = pecas.get(lig[0])
		var b = pecas.get(lig[1])
		if a == null or b == null or not is_instance_valid(a) or not is_instance_valid(b):
			continue
		# distância de borda a borda (não de centro a centro): móveis encostados valem 0 m
		var d := maxf(0.0, Vector2((a as Node3D).global_position.x - (b as Node3D).global_position.x,
			(a as Node3D).global_position.z - (b as Node3D).global_position.z).length() - _meia(a) - _meia(b))
		var nota := clampf(1.0 - (d - bom) / (ruim - bom), 0.0, 1.0)
		soma += nota * float(lig[2])
		pesos += float(lig[2])
		lista.append([lig[0], lig[1], snappedf(d, 0.1)])
		if (1.0 - nota) * float(lig[2]) > pior_valor:
			pior_valor = (1.0 - nota) * float(lig[2])
			pior = [lig[0], lig[1], snappedf(d, 0.1)]
	var media := soma / pesos if pesos > 0.0 else 0.5
	return {"nota": snappedf(1.0 + 4.0 * media, 0.5), "mult": lerpf(float(cfg().get("mult_ruim", 1.25)), float(cfg().get("mult_bom", 0.8)), media),
		"pior": pior, "ligacoes": lista}


## Meio lado menor do móvel (o quanto o centro fica longe da borda).
static func _meia(o: Object) -> float:
	var t = o.get("tamanho")
	return minf(t.x, t.z) / 2.0 if t is Vector3 else 0.3


## Texto curto pro aviso: "Fluxo da cozinha: ★★★★☆ — a chapa está a 4,2 m da bancada".
static func texto(av: Dictionary) -> String:
	var t := Dados.t("fluxo_nota", {"estrelas": Pedido.estrelas(float(av["nota"]))})
	var pior: Array = av.get("pior", [])
	if not pior.is_empty() and float(av["nota"]) < 4.5:
		t += " · " + Dados.t("fluxo_dica", {"de": Dados.t("fluxo_de_" + str(pior[0])), "ate": Dados.t("fluxo_ate_" + str(pior[1])),
			"m": ("%.1f" % float(pior[2])).replace(".", ",")})
	return t
