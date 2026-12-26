class_name Perspectiva
extends Node
## Tamanho de cada coisa em cada vista (pedido do Diego): nos olhos tudo no tamanho de verdade; nas vistas de cima,
## pratos, lanches, carnes, ingredientes e utensílios ficam maiores pra dar pra ler de longe, e gente fica menor (GENTE).
## Regra pra nunca acumular: a escala original fica guardada na peça e o tamanho é sempre original x fator, nunca
## "a de agora x fator". Só o visual cresce: colisão, mira e pontos de uso são de outros nós.
## Quem tem animação de escala não é marcado: marca-se o nó de fora.

const GRUPO := "perspectiva"
const TEMPO := 0.25
## Gente é o contrário: cabeçuda, vista de cima ficava maior que o vão da porta (0,9 m). Nos olhos não muda: lá o que
## manda é olhar o cliente de frente por cima do balcão.
const GENTE := 0.86

static var k := 0.0  # 0 nos olhos, 1 de cima; no meio enquanto a câmera troca

var loja: Loja


## Guarda a escala que a peça tem agora como a original e aplica a da vista.
static func marcar(no: Node3D, fator: float) -> void:
	if no == null:
		return
	if not no.has_meta("persp_base"):
		no.set_meta("persp_base", no.scale)
	no.set_meta("persp_fator", fator)
	no.add_to_group(GRUPO)
	aplicar(no)


## `novo` entra no lugar de `velho` (que já estava marcado e pode estar grande agora): herda a original dele.
static func herdar(velho: Node3D, novo: Node3D) -> void:
	if velho.has_meta("persp_base"):
		novo.set_meta("persp_base", velho.get_meta("persp_base"))
		marcar(novo, float(velho.get_meta("persp_fator", 1.0)))


static func aplicar(no: Node3D) -> void:
	var f := lerpf(1.0, float(no.get_meta("persp_fator", 1.0)), k)
	no.scale = (no.get_meta("persp_base") as Vector3) * f
	if no.has_meta("persp_ancora"):
		var a: Array = no.get_meta("persp_ancora")
		no.position = (a[0] as Vector3) + ((a[1] as Vector3) - (a[0] as Vector3)) * f


## Cresce e encolhe em volta de `ponto` (no espaço do pai), não da própria origem: quem está sentado não sai do assento.
static func ancorar(no: Node3D, ponto: Vector3) -> void:
	no.set_meta("persp_ancora", [ponto, no.position])
	aplicar(no)


func _process(delta: float) -> void:
	# com a câmera em cima da bancada a comida está perto: tamanho de verdade, como nos olhos
	var quer := 1.0 if loja.camera_jogo != null and loja.camera_jogo.de_cima() and not loja.montagem_aberta() else 0.0
	if is_equal_approx(k, quer):
		return
	k = move_toward(k, quer, delta / TEMPO)
	for no in get_tree().get_nodes_in_group(GRUPO):
		aplicar(no)


func _exit_tree() -> void:
	k = 0.0
