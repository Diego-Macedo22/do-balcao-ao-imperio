class_name JanelaEntrega
extends ObjetoLoja
## Janelinha entre a cozinha e o salão: peitoril, laterais e verga são sólidos, o vão é livre (a mira e o que você solta
## passam). É o atalho de quem cozinha pra quem atende: com o lanche na mão (ou na bandeja), dá pra pôr no balcãozinho de
## qualquer um dos lados, e o garçom ou a recepcionista leva. Pegar o que está nela é com o LanchePronto.

const VAO_BAIXO := 1.03  # tampo do balcãozinho (modelo × escala da peça)
const VAO_ALTO := 2.09
const VAO_LARGURA := 0.68
const BALCAOZINHO := Vector3(0.85, 0.075, 0.32)  # sai da parede pro lado do salão

var _toque: StaticBody3D  # o vão, só pra mira e só com comida na mão: vazio, a mira passa e pega o que está atrás


func preparar() -> void:
	for f in get_children():
		if f is CollisionShape3D:
			remove_child(f)
			f.queue_free()
	var lado := (tamanho.x - VAO_LARGURA) / 2.0
	_solido(self, Vector3(tamanho.x, VAO_BAIXO, tamanho.z), Vector3(0, VAO_BAIXO / 2.0, 0))
	_solido(self, Vector3(tamanho.x, tamanho.y - VAO_ALTO, tamanho.z), Vector3(0, (tamanho.y + VAO_ALTO) / 2.0, 0))
	for s in [-1.0, 1.0]:
		_solido(self, Vector3(lado, VAO_ALTO - VAO_BAIXO, tamanho.z), Vector3(s * (tamanho.x - lado) / 2.0, (VAO_ALTO + VAO_BAIXO) / 2.0, 0))
	_solido(self, BALCAOZINHO, Vector3(0, VAO_BAIXO - BALCAOZINHO.y / 2.0, BALCAOZINHO.z / 2.0))
	_toque = StaticBody3D.new()
	_toque.name = "Vao"
	_toque.collision_layer = 0
	_toque.collision_mask = 0
	add_child(_toque)
	_solido(_toque, Vector3(tamanho.x, VAO_ALTO - VAO_BAIXO + 0.2, 0.7), Vector3(0, (VAO_ALTO + VAO_BAIXO) / 2.0, 0.08))


func _solido(dono: Node3D, t: Vector3, onde: Vector3) -> void:
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = t
	forma.shape = caixa
	forma.position = onde
	dono.add_child(forma)


func _physics_process(_delta: float) -> void:
	if _toque != null and loja != null and is_instance_valid(loja.jogador):
		_toque.collision_layer = 2 if _na_mao(loja.jogador) else 0


static func _na_mao(j: Jogador) -> bool:
	return j.segura("lanche") or j.segura("bandeja") and _da_bandeja(j).size() > 0


static func _da_bandeja(j: Jogador) -> Array:
	return (j.segurando.get("itens", []) as Array).filter(func(i): return str(i.get("tipo", "lanche")) == "lanche")


## [lanche, de quem é] que dá pra deixar agora ([] = ninguém está esperando o que ele tem na mão).
func _o_que_deixar(j: Jogador) -> Array:
	for l: Dictionary in ([j.segurando] if j.segura("lanche") else _da_bandeja(j)):
		var c: Cliente = loja.dono_do_lanche(l)
		if c != null:
			return [l, c]
	return []


func acao(j: Jogador) -> String:
	if not _na_mao(j):
		return ""
	if loja.lanches_prontos.size() >= loja.VAGAS_JANELA.size():
		return "!" + Dados.t("aviso_janela_cheia")
	var o := _o_que_deixar(j)
	return Dados.t("acao_por_na_janela", {"n": (o[1] as Cliente).numero}) if not o.is_empty() else "!" + Dados.t("aviso_janela_ninguem")


func interagir(j: Jogador) -> void:
	var o := _o_que_deixar(j)
	if o.is_empty() or acao(j).begins_with("!"):
		return
	var c: Cliente = o[1]
	var lanche: Dictionary = j.esvaziar_mao() if j.segura("lanche") else j.lanche_da_bandeja(int(o[0].get("numero", 0)), true)
	lanche["numero"] = c.numero
	lanche["da_mao"] = true  # você passou de propósito: quem leva não fica esperando pra ver se você vai
	if c.pedido.responsavel != "funcionario":
		c.pedido.responsavel = "jogador"  # já está feito: o cozinheiro não começa outro
	loja.deixar_lanche_pronto(lanche)
