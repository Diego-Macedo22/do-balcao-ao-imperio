class_name TutorialCorreios
extends TutorialVarejo
## Os primeiros passos na agência: receber no balcão, embalar na mesa, guardar na gaiola e despachar.

const TRABALHO := ["c_receber", "c_embalar", "c_gaiola", "c_despachar", "v_computador", "fim"]


func _init() -> void:
	super()
	passos = (["v_moveis", "v_comprar", "v_abrir"] if abrindo() else ["andar", "v_abrir"]) + TRABALHO
	icones.merge({"c_receber": "pacote_correio", "c_embalar": "setor_embalagens", "c_gaiola": "ramo_correios", "c_despachar": "app_correio"}, true)


func _process(delta: float) -> void:
	if id_passo() == "c_receber" and Correio.hoje("recebidos") == 0 and loja.clientes.is_empty():
		(loja as LojaCorreios).proximo_motivo = "enviar"
	super(delta)


func _feito(id: String) -> bool:
	match id:
		"c_receber": return Correio.hoje("recebidos") > 0
		"c_embalar": return Correio.hoje("embalados") > 0
		"c_gaiola": return not Correio.em("gaiola").is_empty() or Correio.na_van() > 0 or Correio.hoje("despachados") > 0
		"c_despachar": return Correio.hoje("despachados") + Correio.hoje("entregas") > 0
	return super(id)


func _alvo(id: String) -> Variant:
	var l := loja as LojaCorreios
	match id:
		"c_receber":
			var b := l.balcao_de(null)
			return _em_cima(b, 0.7) if b != null else null
		"c_embalar":
			if l.jogador.segura("pacote") and not l.com_papel("embalar").is_empty():
				return _em_cima(l.com_papel("embalar")[0], 0.4)
			for p: Dictionary in Correio.soltos():
				if p["etapa"] == "recebido":
					return Correio.pos_de(p) + Vector3(0, 0.75, 0)
			return null
		"c_gaiola":
			if l.jogador.segura("pacote"):
				var g := l.gaiola_de(str(Correio.pacote(l.jogador.segurando["id"]).get("selo", "")))
				return _em_cima(g, 0.4) if g != null else null
			return null
		"c_despachar":
			if l.jogador.mao_vazia() and Correio.na_van() == 0:
				for g: GaiolaDestino in l.com_papel("gaiola"):
					if not Correio.em("gaiola", g.destino()).is_empty():
						return _em_cima(g, 0.4)
			return l.van.global_position + Vector3(0, 2.3, 0)
	return super(id)


func _comemorar() -> void:
	if passos[0] == "v_moveis" and passo >= 2 and abrindo():
		Jogo.extra("preparo")["abrindo"] = false
	super()
