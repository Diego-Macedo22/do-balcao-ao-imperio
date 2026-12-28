class_name GuiaDiaZero
extends Node3D
## O próximo passo do Dia 0, com uma seta até ele: acender a luz, pegar a ferramenta, limpar o que ela limpa, montar os móveis,
## abrir a porta. Sai do estado da loja, então dá pra fazer em qualquer ordem: com a ferramenta na mão a seta vai pro que ela
## limpa, e quem mira numa sujeira sem a ferramenta certa vê onde ela está. A frase aparece no alto do cartão do Dia 0.

const GANCHO := {"vassoura": "vassoura", "esfregao": "balde_esfregao"}
const PEDIDO_S := 9.0  # por quanto tempo vale o "é esta ferramenta" de quem mirou sem ela

var dia: DiaZero
var _seta: Sprite3D
var _borda: Apontador
var _realce: RealceObjeto
var _perto: Node3D = null  # a sujeira da vez: só troca quando outra está bem mais perto
var _pedida := ""
var _pedida_ha := 0.0
var _t := 0.0


func _ready() -> void:
	name = "GuiaDiaZero"
	_seta = Sprite3D.new()
	_seta.texture = Visuais.icone("seta_baixo")
	_seta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_seta.no_depth_test = true
	_seta.render_priority = 10
	_seta.pixel_size = 0.0013
	add_child(_seta)
	_borda = Apontador.new()
	dia.loja.ui.add_child(_borda)
	_realce = RealceObjeto.new()
	dia.loja.add_child(_realce)
	_realce.name = "RealceDiaZero"


func _exit_tree() -> void:
	for n in [_borda, _realce]:
		if is_instance_valid(n):
			n.queue_free()


## A ferramenta que limpa isto ("" = não é sujeira).
static func ferramenta_de(o: Variant) -> String:
	if o is Sujeira:
		return "esfregao" if o.eh_mancha() else "vassoura"
	if o is Abandono:
		return {"teia": "vassoura", "mofo": "esfregao"}.get(o.tipo, "")
	return ""


## {id, alvo}: id é a chave da frase (dz_<id>).
func passo() -> Dictionary:
	var loja := dia.loja
	var j := loja.jogador
	if not dia.luz_acesa:
		return {"id": "luz", "alvo": dia._luz}
	if loja.construcao != null and loja.construcao.carregando():
		return {"id": "colocar", "alvo": null}
	var falta := {"vassoura": loja.sujeiras.filter(func(s): return not s.eh_mancha()) + dia.teias,
		"esfregao": loja.sujeiras.filter(func(s): return s.eh_mancha()) + dia.mofos}
	if _pedida != "" and (falta[_pedida].is_empty() or j.segura(_pedida)):
		_pedida = ""
	for f: String in falta:
		if j.segura(f) and not falta[f].is_empty() and _pedida == "":
			var o := _mais_perto(falta[f])
			return {"id": {"vassoura": "teia" if o is Abandono else "varrer", "esfregao": "mofo" if o is Abandono else "mancha"}[f], "alvo": o}
	var quer := _pedida
	for f: String in falta:
		if quer == "" and not falta[f].is_empty():
			quer = f
	if not j.mao_vazia():
		return {"id": "guardar", "alvo": loja.suporte_vassoura}
	if quer != "":
		var g = loja.suporte_vassoura._ganchos.get(GANCHO[quer]) if is_instance_valid(loja.suporte_vassoura) else null
		return {"id": "pegar_" + quer, "alvo": g if is_instance_valid(g) else loja.suporte_vassoura}
	var caixas := loja.entregas.caixas.filter(func(c): return is_instance_valid(c) and not c.is_queued_for_deletion())
	if not caixas.is_empty():
		return {"id": "caixa", "alvo": _mais_perto(caixas)}
	return {"id": "porta", "alvo": loja.porta} if dia.pronto() else {"id": ""}


func _mais_perto(lista: Array) -> Node3D:
	var aqui := dia.loja.jogador.global_position
	var melhor: Node3D = null
	for o: Node3D in lista:
		if melhor == null or _longe(o, aqui) < _longe(melhor, aqui):
			melhor = o
	if is_instance_valid(_perto) and lista.has(_perto) and _longe(_perto, aqui) < _longe(melhor, aqui) + 0.8:
		return _perto
	_perto = melhor
	return melhor


func _longe(o: Node3D, de: Vector3) -> float:
	return Vector2(o.global_position.x - de.x, o.global_position.z - de.z).length()


func _process(delta: float) -> void:
	_t += delta
	var j := dia.loja.jogador
	_pedida_ha += delta
	if _pedida_ha > PEDIDO_S:
		_pedida = ""
	var mira = j.alvo if is_instance_valid(j.alvo) else null
	var f := ferramenta_de(mira) if dia.luz_acesa else ""
	if f != "" and not j.segura(f):
		_pedida = f
		_pedida_ha = 0.0
	elif f != "":
		_pedida = ""
	var p := passo()
	var id := str(p["id"])
	dia.dizer(Dados.t("dz_agora") + ": " + Dados.t("dz_" + id) if id != "" else "")
	var alvo = p.get("alvo")
	var livre := alvo is Node3D and is_instance_valid(alvo) and not dia.loja.tem_tela_aberta() and dia.loja.modo_obra == null
	_seta.visible = livre
	# a sujeira já pulsa sozinha (VisualSujeira.destacar): o realce fica pros objetos
	_realce.alvo = alvo if livre and ferramenta_de(alvo) == "" and alvo != dia._luz else null
	if not livre:
		_borda.alvo = null
		return
	var onde: Vector3 = (alvo as Node3D).global_position + Vector3.UP * _altura(alvo)
	_borda.alvo = onde
	_seta.global_position = onde + Vector3.UP * (0.0 if Acesso.calma else 0.12 * absf(sin(_t * 4.0)))


func _altura(o: Node3D) -> float:
	if o is ObjetoLoja:
		return (o as ObjetoLoja).tamanho.y + 0.5
	if o is Abandono:
		return 0.3 if (o as Abandono).tipo == "teia" else 0.6
	return 0.75 if o is Sujeira else 0.85
