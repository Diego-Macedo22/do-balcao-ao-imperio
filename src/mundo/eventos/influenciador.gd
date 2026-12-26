extends EventoVivo
## Alguém grava um vídeo no salão: atender bem, limpar e fazer pose rendem curtidas.

const CURTIDAS := {"bom": 35, "ok": 15, "limpeza": 15, "pose": 12}
var _pessoa: Node3D
var _descanso := 0.0


func comecar() -> void:
	var l := pontos_do_salao(1)
	var p := l[0] if not l.is_empty() else ponto_da_calcada(1.0, 1.0)
	_pessoa = Node3D.new()
	add_child(_pessoa)
	_pessoa.position = p
	var corpo := CoisaMissao.gente("mel")
	_pessoa.add_child(corpo)
	Visuais.animar(corpo, "parado")
	var tripe := Visuais._instanciar("res://assets/modelos/mundo/camera_tripe.glb")
	tripe.position = Vector3(0.62, 0, 0.35)
	_pessoa.add_child(tripe)
	_pessoa.rotation.y = atan2(-p.x, loja.retangulo_lote().get_center().y - p.z)  # filma o meio da loja
	PontoToque.criar(_pessoa, Vector3(1.5, 1.8, 1.1), Vector3(0.2, 0.9, 0.1), func(): return Dados.t("mv_ev_influenciador_pose" if _descanso <= 0.0 else "mv_ev_influenciador_calma"), _pose)
	pino("evento_influenciador", Vector3(0, 2.3, 0), _pessoa).pixel_size = 0.0022


func alvo() -> Variant:
	return _pessoa.global_position


func passo(dt: float) -> void:
	_descanso -= dt


func _pose(_j: Jogador) -> void:
	if _descanso > 0.0:
		return
	_descanso = 7.0
	Visuais.animar(_pessoa.get_child(0), "feliz", "parado")
	_curtir(CURTIDAS["pose"])


func contou(tipo: String, d: Dictionary) -> void:
	if tipo == "atender":
		_curtir(CURTIDAS["bom"] if float(d.get("nota", 0.0)) >= 4.0 else CURTIDAS["ok"])
	elif tipo == "limpeza":
		_curtir(CURTIDAS["limpeza"])


func _curtir(k: int) -> void:
	Efeitos.coracoes(mundo, _pessoa.global_position + Vector3(0, 1.8, 0))
	Visuais.tocar("pop_ui")
	somar(k)
