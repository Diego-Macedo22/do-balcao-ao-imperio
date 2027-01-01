class_name Participante
extends ClienteVarejo
## Quem veio pro encontro: entra, acha a mesa, joga sentado, torce em pé quando sai da chave e, no fim, vira freguês comum.

var vivo: EncontroVivo
var apelido := ""
var habil := 0.5
var traje: Dictionary = {}
var trocas := 0
var desfila := false
var _vira := Vector3.INF


func convidar(p_vivo: EncontroVivo, p_nome: String, p_f: Dictionary) -> void:
	vivo = p_vivo
	apelido = p_nome
	comecar(p_f)


## No desfile vem quem consegue vestir o acervo do provador; nos outros encontros, qualquer um.
func _sortear_modelo(rng: RandomNumberGenerator) -> String:
	var m := super(rng)
	if not desfila or TrajeEncontro.serve(m):
		return m
	var la_dentro := (loja as Loja).clientes.map(func(x): return x.modelo_id() if is_instance_valid(x) and x != self else "")
	var ops := TrajeEncontro.modelos().filter(func(x): return not la_dentro.has(x))
	return ops[rng.randi() % ops.size()] if not ops.is_empty() else m


func vestir(t: Dictionary) -> void:
	traje = t
	Encontro.vestir(_corpo, t)


func _mostrar_sentado(sim: bool) -> bool:
	var novo := _corpo_sentado == null
	var deu := super(sim)
	if novo and _corpo_sentado != null:
		Encontro.vestir(_corpo_sentado, traje)
	return deu


func proximo() -> void:
	if vivo == null or not is_instance_valid(vivo):
		super()
		return
	estado = "encontro"
	if not assento.is_empty():  # chegou atrasado e a mesa já chamou
		ir_sentar()
	else:
		vivo.chegou(self)


## Vai pro lugar e fica olhando pra `olhar`.
func ficar_em(p: Vector3, olhar: Vector3) -> void:
	_soltar_mesa()
	_vira = olhar
	ir_para(loja.ponto_livre_perto(p))


func sentar_na(m: MesaEncontro, lado: int) -> void:
	_soltar_mesa()
	assento = {"pos": m.lugar(lado), "mesa": m, "altura": MesaEncontro.ALTURA_BANCO, "fundo": 1.0, "tampo": MesaEncontro.TAMPO}
	ir_sentar()


func _soltar_mesa() -> void:
	if sentado:
		_levantar()
	assento = {}
	_indo_sentar = false
	_rota.clear()


## Acabou (ou desistiu): passeia pela loja como qualquer um. Gente animada compra.
func liberar() -> void:
	_soltar_mesa()
	vivo = null
	proximo()


func _andar(delta: float) -> void:
	if estado == "encontro" and not assento.is_empty() and _perto_do_lugar():
		_sentar()
		return
	super(delta)


func _angulo_parado() -> float:
	if estado != "encontro" or not _vira.is_finite():
		return super()
	var d := _vira - global_position
	return atan2(-d.x, -d.z) if Vector2(d.x, d.z).length() > 0.05 else rotation.y


func _atualizar_textos(delta: float) -> void:
	super(delta)
	if estado == "encontro" and _tempo_fala <= 0.0:
		_balao.text = apelido


## Pulinho de alegria (ou de susto), sentado ou em pé.
func pular(vezes := 1) -> void:
	var c := _corpo_sentado if sentado and _corpo_sentado != null else _corpo
	if c == null:
		return
	var y := c.position.y
	var tw := create_tween()
	for k in vezes:
		tw.tween_property(c, "position:y", y + 0.14, 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_property(c, "position:y", y, 0.14).set_ease(Tween.EASE_IN)


func rodopiar(segundos: float) -> void:
	create_tween().tween_property(self, "rotation:y", rotation.y + TAU, segundos).set_trans(Tween.TRANS_SINE)
