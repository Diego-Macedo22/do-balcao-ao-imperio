class_name Bicho
extends RefCounted
## Cachorro ou gato da cidade. Cada espécie tem o seu jeito (BichosDaCidade): o cachorro passeia, fareja, brinca e
## acompanha o dono; o gato fica no canto dele, se lambe, dorme no capô e some quando chega cachorro.

enum { SEGUE, PASSEIA, PARADO, ROTA, FORA, COM_JOGADOR }
## Poses do shader: em pé, cheirando, sentado, deitado, lambendo/dando a pata, convite pra brincar.
enum { EM_PE, CHEIRA, SENTADO, DEITADO, PATA, BRINCA }

var especie := "cachorro"
var cor := 0
var escala := 1.0
var dono: Pessoa = null
var cliente: Node3D = null  # um freguês da loja (Cliente) com o bicho junto
var estado := PARADO
var t := 0.0
var pas := -1
var dir := 1
var s := 0.0
var casa := Vector2.ZERO  # o canto do gato
var toca := Vector2.ZERO  # a porta por onde ele some
var rota := PackedVector2Array()
var ri := 0
var corre := false
var no_alto := 0.0  # em cima do capô

var pos := Vector2.ZERO
var y := 0.0
var giro := 0.0
var fase := 0.0
var forca := 0.0
var pose := EM_PE
var pose_alvo := EM_PE
var peso := 0.0
var carinho := 0.0  # o jogador acabou de fazer
var amigo := false
var devendo := 0.0
var dist := 0.0
var sumir := false


func passo_m() -> float:
	return (0.52 if especie == "cachorro" else 0.40) * escala


func ir(alvo: Vector2, v: float, dt: float) -> float:
	var d := alvo - pos
	var l := d.length()
	var anda := minf(l, v * dt)
	if l > 0.02:
		pos += d / l * anda
		giro = lerp_angle(giro, atan2(-d.x, -d.y), minf(1.0, dt * 9.0))
	return anda


func animar(dt: float, andou: float) -> void:
	fase = fposmod(fase + andou / passo_m() * TAU, TAU)
	forca = move_toward(forca, clampf(andou / maxf(dt, 0.001) / 0.9, 0.0, 1.0), dt * 6.0)
	var alvo := pose_alvo if forca < 0.35 or pose_alvo == EM_PE else EM_PE
	if pose != alvo:
		peso = move_toward(peso, 0.0, dt * 4.5)
		if peso <= 0.0:
			pose = alvo
	elif pose != EM_PE:
		peso = move_toward(peso, 1.0, dt * 3.5)


func transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro).scaled(Vector3.ONE * escala), Vector3(pos.x, y, pos.y))


func dados() -> Color:
	return Color(fase, forca, float(pose) + clampf(peso, 0.0, 0.98), float(cor))
