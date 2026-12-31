class_name Pessoa
extends RefCounted
## Alguém a pé na cidade. Quem anda com ele é o PovoDaCidade; quem desenha, a VidaCidade.

enum { ANDA, PARADA, ROTA, DENTRO, ZEBRA, SEGUE, CENA }
## Poses do shader (src/vida/multidao.gdshader).
enum { EM_PE, CONVERSA, SENTADA, CELULAR, ACENO, DEITADA, BRACOS, COMENDO, DANCA, RECLINADA }

var modelo := "cliente_normal"
var linha := 0  # na paleta de quem está longe
var crianca := false
var escala := 1.0
var banhista := false  # veio pra praia
var vel := 1.25

var estado := ANDA
var t := 0.0
var pas := -1  # passeio em Vias
var dir := 1
var s := 0.0
var lado := 0.35  # anda pela direita do passeio
var esquiva := 0.0
var parada_em := -1.0  # metros: onde vai parar neste passeio
var parada := {}  # o que vai fazer lá
var rota := PackedVector2Array()  # fora do passeio
var ri := 0
var depois := ""
var zebra := -1  # a travessia que está ocupando
var pede := false

var pos := Vector2.ZERO
var y := 0.0
var giro := 0.0
var giro_alvo := INF
var fase := 0.0
var forca := 0.0
var pose := EM_PE
var pose_alvo := EM_PE
var peso := 0.0
var deitar := 0.0  # radianos: deitada na areia
var sobe := 0.0  # metros acima (ou abaixo) do chão: sentada num banco ou na areia

var lider: Pessoa = null
var off := Vector2.ZERO  # lugar do lado do líder (direita, atrás)
var grupo: Array[Pessoa] = []
var pet: Bicho = null

var devendo := 0.0
var dist := 0.0
var falou := 0.0
var sumir := false  # o povo tira na próxima volta
var cambalhota: Cambalhota = null  # levou uma vassourada


func visivel() -> bool:
	return estado != DENTRO


func postura(p: int) -> void:
	pose_alvo = p


func transform() -> Transform3D:
	var b := Basis(Vector3.UP, giro)
	if deitar != 0.0:
		b = b * Basis(Vector3.RIGHT, deitar)
	var onde := Transform3D(b.scaled_local(Vector3.ONE * escala) if escala != 1.0 else b, Vector3(pos.x, y, pos.y))
	return onde if cambalhota == null else cambalhota.aplicar(onde)


func dados(longe: bool) -> Color:
	return Color(fase, forca, float(pose) + clampf(peso, 0.0, 0.98), float(linha) if longe else 0.0)


## Passo, pose e giro: o que todo mundo faz, esteja onde estiver.
func animar(dt: float, andou: float) -> void:
	var passo := 0.95 * escala
	fase = fposmod(fase + andou / passo * TAU, TAU)
	var f := clampf(andou / maxf(dt, 0.001) / 1.2, 0.0, 1.15)
	forca = move_toward(forca, f, dt * 5.0)
	if pose != pose_alvo:
		peso = move_toward(peso, 0.0, dt * 4.0)
		if peso <= 0.0:
			pose = pose_alvo
	elif pose != EM_PE:
		peso = move_toward(peso, 1.0, dt * 3.0)
	if giro_alvo != INF:
		giro = lerp_angle(giro, giro_alvo, minf(1.0, dt * 7.0))


func olhar(p: Vector2) -> void:
	var d := p - pos
	if d.length_squared() > 0.01:
		giro_alvo = atan2(-d.x, -d.y)
