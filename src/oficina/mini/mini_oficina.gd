class_name MiniOficina
extends MiniJogo
## Base dos minijogos da bancada de serviço (lojas de prateleira). Os textos são mini_<passo> e mini_<passo>_dica (ou com o
## `txt` do serviço no meio). cfg["dif"] vai de 0 a 1 conforme a prática do jogador naquele serviço: mais rápido, mais peças, menos ajuda.

const CENTRO := Vector3(0, 0.765, 0.06)

var erros := 0
var tempo := 0.0
var _rng := RandomNumberGenerator.new()


func centro() -> Vector3:
	return CENTRO


func dif() -> float:
	return clampf(float(cfg.get("dif", 0.0)), 0.0, 1.0)


func titulo() -> String:
	return texto()


func dica() -> String:
	return texto_dica()


func plano() -> float:
	return CENTRO.y + 0.012


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.80, 0.46), CENTRO + Vector3(0, 0.0, 0.0), 42.0]


func limites() -> Rect2:
	return Rect2(-0.44, -0.24, 0.88, 0.58)


func largura() -> float:
	return 0.86


## O tapete de corte por baixo do serviço: separa o que se mexe da madeira do tampo.
func tapete() -> void:
	add_child(Forma.caixa(Vector3(1.0, 0.003, 0.64), Color("#3F6F6B"), CENTRO + Vector3(0, -0.0065, 0.02), 0.1))
	add_child(Forma.caixa(Vector3(0.975, 0.003, 0.615), Color("#4E8580"), CENTRO + Vector3(0, -0.0055, 0.02), 0.1))
	for k in 9:
		add_child(Forma.caixa(Vector3(0.0015, 0.003, 0.60), Color("#5F9893"), CENTRO + Vector3((k - 4) * 0.108, -0.0052, 0.02), 0.1))
	for k in 5:
		add_child(Forma.caixa(Vector3(0.96, 0.003, 0.0015), Color("#5F9893"), CENTRO + Vector3(0, -0.0052, 0.02 + (k - 2) * 0.108), 0.1))


## Botões de resposta embaixo da tela: [[texto, ícone], ...]. A TelaOficina desenha e chama escolher(i).
func opcoes() -> Array:
	return []


func escolher(_i: int) -> void:
	pass


## O próximo gesto certo, pro robô dos testes: ["tocar", p], ["passar", [p...]], ["arrastar", de, até], ["segurar", p, até quando],
## ["na_hora", p, quando], ["manter", p, segura agora?], ["opcao", i], ["confirmar"] ou ["esperar"].
func jogada() -> Array:
	return []


func cores() -> Array:
	var c: Array = cfg.get("cores", ["#E8E2D6", "#3A3D45"])
	return [Color(str(c[0])), Color(str(c[1]))]


func perto(p: Vector3, r: float) -> bool:
	return Vector2(ponta.x - p.x, ponta.z - p.z).length() < r


func errou(onde: Vector3, chave := "of_errou") -> void:
	erros += 1
	Visuais.tocar("encaixe_torto", -4.0)
	recado(Dados.t(chave), onde + Vector3(0, 0.08, 0), cor_nota("torto"), 32)


## Nota pelos erros e pelo tempo (folga: segundos que não descontam nada).
func nota_por(folga: float, por_erro := 0.18) -> String:
	return nota_de(1.0 - erros * por_erro - maxf(tempo - folga, 0.0) / maxf(folga, 1.0) * 0.35)


func _process(delta: float) -> void:
	if not terminou:
		tempo += delta
