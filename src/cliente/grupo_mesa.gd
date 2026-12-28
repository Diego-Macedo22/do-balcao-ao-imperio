class_name GrupoMesa
extends Turma
## Grupo (família, amigos, trabalho, aniversário ou VIP) que chega querendo MESA: espera na entrada, você leva até uma com
## lugar pra todo mundo e anota o pedido lá. Quem cuida das fases é a Recepcao; a comanda e o brinde são os da Turma.

const TODOS_ANTES := ["chegando", "esperando", "seguindo", "sentando", "pedir"]  # ainda não pediu

var fase := "chegando"  # chegando → esperando → seguindo → sentando → pedir → pediu | foi
var tipo := ""  # familia, amigos, trabalho, niver
var vip := ""  # perfil em grupos.json (vip.perfis); "" = grupo comum
var pessoas: Array = []  # [{modelo, chapeu, cor, oculos}], na ordem em que entram
var grande_demais := false  # nenhuma mesa da casa aguenta esse tanto de gente
var mesa: ObjetoLoja = null
var lugar_da_fila := 0
var na_fase := 0.0  # segundos nesta fase


static func regra(chave: String, padrao: Variant = 0) -> Variant:
	return Recepcao.regras().get(chave, padrao)


static func regra_vip(chave: String, padrao: Variant = 0) -> Variant:
	return (Recepcao.regras().get("vip", {}) as Dictionary).get(chave, padrao)


static func montar(p_tipo: String, n: int, rng: RandomNumberGenerator) -> GrupoMesa:
	var g := GrupoMesa.new()
	g.tipo = p_tipo
	var d: Dictionary = (regra("tipos", {}) as Dictionary).get(p_tipo, {})
	var k := 1
	while Dados.textos.has("gr_%s_%d" % [p_tipo, k + 1]):
		k += 1
	g.nome = Dados.t("gr_%s_%d" % [p_tipo, rng.randi_range(1, k)])
	var baixinhos: Array = regra("criancas", [])
	var adultos := Cliente.modelos_do_tipo("normal").filter(func(m): return not baixinhos.has(m))
	var miudos := mini(int(d.get("criancas", 0)), maxi(n - 2, 0))  # sempre com dois adultos
	miudos = rng.randi_range(mini(1, miudos), miudos)
	for i in n:
		var de: Array = baixinhos if i >= n - miudos else adultos
		var m := str(de[rng.randi() % de.size()])
		for volta in 6:  # sem gêmeos na mesma mesa, se der
			if not g.pessoas.any(func(p): return p["modelo"] == m):
				break
			m = str(de[rng.randi() % de.size()])
		g.pessoas.append({"modelo": m})
	if d.has("chapeu"):
		var cores := ["#E4572E", "#F2B33D", "#3E9A78", "#2F7FD6", "#D9698A"]
		for i in n:
			g.pessoas[i]["chapeu"] = str(d["chapeu"])
			g.pessoas[i]["cor"] = cores[i % cores.size()]
	return g


static func montar_vip(perfil: String) -> GrupoMesa:
	var g := GrupoMesa.new()
	g.vip = perfil
	g.nome = Dados.t("gr_vip_" + perfil)
	g.pessoas = ((regra_vip("perfis", {}) as Dictionary)[perfil] as Array).duplicate(true)
	return g


func mudar(p_fase: String) -> void:
	fase = p_fase
	na_fase = 0.0


func vivos() -> Array:
	return membros.filter(func(c): return is_instance_valid(c) and c.estado != "saindo")


func antes_de_pedir() -> bool:
	return fase in TODOS_ANTES


## Quem é o próximo a entrar (Cliente._sortear_modelo e a roupa).
func visual(i: int) -> Dictionary:
	return pessoas[i] if i >= 0 and i < pessoas.size() else {}


## "Pra mesa: 2 X-Burger, X-Salada e X-Frango." Com muita gente, conta em vez de listar um por um.
func fala() -> String:
	var conta := {}
	for c in vivos():
		var r := Dados.nome_receita((c as Cliente).pedido.receita)
		conta[r] = int(conta.get(r, 0)) + 1
	var partes: Array = conta.keys().map(func(r): return r if conta[r] == 1 else "%d %s" % [conta[r], r])
	return Dados.t("gr_fala_pedido", {"pedidos": ", ".join(partes)})


## Servir seis leva mais que servir dois: o prazo do brinde é por pessoa.
func janela() -> float:
	return float(regra("janela", 60.0)) * maxi(notas.size(), 2) * Ritmo.esticar()
