class_name Arrependido
extends Intruso
## A câmera gravou, o vídeo rodou o bairro e a mãe dele viu: volta no dia seguinte, deixa no balcão o que ainda tem e sai sem olhar pra ninguém.

var dados := {}


static func entrar(p_loja: Loja, g: Dictionary) -> Arrependido:
	var a := Arrependido.new()
	a.name = "Arrependido"
	a.dados = g
	var c: Dictionary = Seguranca.cfg()["ladroes"].get(str(g["persona"]), Seguranca.cfg()["ladroes"].values()[0])
	p_loja.add_child(a)
	a.montar(p_loja, str(c["modelo"]))  # sem gorro: hoje ele veio de cara limpa
	a.anda = 1.1
	a.global_position = p_loja.nascer + Vector3([-5.0, 5.0].pick_random(), 0, 0)
	a.ir(p_loja.ponto_livre_perto(p_loja.ponto_pedido + p_loja.frente_balcao * 0.5))
	return a


func pensar(_delta: float) -> void:
	if estado == "entrando" and chegou():
		mudar("devolvendo")
		falar(Dados.t("seg_fala_devolve_%d" % (1 + randi() % 2), {"coisa": dados.get("coisa", "")}), 4.0)
	elif estado == "devolvendo" and _t > 2.4:
		_pagar()
		sair(false)


func _pagar() -> void:
	var v := float(dados.get("valor", 0.0))
	if v <= 0.0:
		return
	dados["valor"] = 0.0
	Saque.largar(loja, {"tipo": "dinheiro", "v": v, "g": 0.0}, global_position + Vector3(0, 0, 0))
	Acontecimentos.registrar("ladrao_devolveu", {"persona": dados.get("persona", ""), "valor": v})


func desfazer() -> void:
	_pagar()
	_acabou = true
	queue_free()
