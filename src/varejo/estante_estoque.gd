class_name EstanteEstoque
extends ObjetoLoja
## Estante do depósito: as caixas nela mostram o quanto do estoque está ocupado. Aqui se guarda a caixa que chegou, se pega o
## produto que o freguês pediu e se enche o carrinho pra repor o salão.

const CARRINHO := 14  # unidades por viagem do jogador
const NIVEIS := [0.12, 0.70, 1.26]

var _caixas: MeshInstance3D
var _cheia := -1
var _t := 0.0


func preparar() -> void:
	_caixas = MeshInstance3D.new()
	_caixas.name = "Caixas"
	visual.add_child(_caixas)
	_t = randf()
	_refazer()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 1.0
		_refazer()


## Quantas caixas aparecem: a parte do estoque que cai nesta estante (elas enchem na ordem).
func _quantas() -> int:
	var minhas := 0
	var antes := 0
	for o in loja.pecas:
		if is_instance_valid(o) and o is EstanteEstoque:
			if o == self:
				minhas = antes
			antes += 1
	var por_uma := Mercadoria.num("por_estante", 90.0)
	return ceili(clampf((Mercadoria.ocupado() - minhas * por_uma) / por_uma, 0.0, 1.0) * 12.0)


func _refazer() -> void:
	var n := _quantas()
	if n == _cheia:
		return
	_cheia = n
	if n == 0:
		_caixas.mesh = null
		return
	var temp := Node3D.new()
	const CORES := [["#D9382E", "#F5F5F5"], ["#2F6FD6", "#F5F5F5"], ["#F08A24", "#2A2E3A"], ["#1F7A4D", "#F7E463"], ["#22283A", "#4BE0C4"]]
	for i in n:
		var par: Array = CORES[(i * 3) % CORES.size()]
		var m := ModeloMercadoria.malha_tipo("caixa_calcado", Color(par[0]), Color(par[1]))
		var t := m.get_aabb().size
		var col := i % 4
		for alto in 1 + (i * 7) % 3:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.position = Vector3((col - 1.5) * (tamanho.x - 0.12) / 4.0, float(NIVEIS[i / 4]) + alto * t.y, 0)
			mi.rotation.y = 0.06 * sin(i * 3.1 + alto)
			temp.add_child(mi)
	_caixas.mesh = Visuais._mesclar(temp)["mesh"]
	temp.free()


func acao(j: Jogador) -> String:
	if j.segura("caixa_mercadoria"):
		return Dados.t("vj_acao_guardar_caixa")
	if j.segura("reposicao") or j.segura("mercadoria"):
		return Dados.t("vj_acao_devolver")
	if not j.mao_vazia():
		return ""
	var c: ClienteVarejo = loja.busca_do_jogador()
	if c != null:
		return Dados.t("vj_acao_pegar", {"produto": Mercadoria.nome(c.op["p"]), "tam": Mercadoria.texto_tam(c.tam)})
	return Dados.t("vj_acao_carrinho") if loja.falta_expor() > 0 else Dados.t("vj_acao_ver_estoque")


func interagir(j: Jogador) -> void:
	if j.segura("caixa_mercadoria"):
		var id := str(j.esvaziar_mao().get("id", ""))
		if Fornecedores.guardar(id):
			Visuais.tocar("repor", -2.0)
			Progressao.ganhar("guardar_caixa")
			Eventos.avisar(Dados.t("vj_guardou_caixa", {"n": Mercadoria.ocupado(), "t": Mercadoria.capacidade()}), "bom")
		return
	if j.segura("mercadoria"):
		loja.largar_busca(j)
		return
	if j.segura("reposicao"):
		j.esvaziar_mao()
		return
	if not j.mao_vazia():
		return
	var c: ClienteVarejo = loja.busca_do_jogador()
	if c != null:
		var k := Mercadoria.chave(c.op["p"], c.op["c"], c.tam)
		if Mercadoria.tirar(k):
			Mercadoria.segurar(k)
			j.segurar({"tipo": "mercadoria", "chave": k, "numero": c.numero})
			Visuais.tocar("pegar")
		else:
			c.acabou()
		return
	if loja.falta_expor() > 0:
		j.segurar({"tipo": "reposicao", "n": CARRINHO})
		Visuais.tocar("pegar")
	else:
		loja.abrir_computador("mercadoria")
