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
var galope := 0.0  # 0 = passo e trote, 1 = galope
var vel := 0.0  # m/s do último passo: arranca e para com peso
var inclina := 0.0  # rad, deita pra dentro da curva
var _giro_antes := NAN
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
	v = minf(v, vel + (9.0 if especie == "cachorro" else 16.0) * dt)  # ninguém sai do zero já correndo
	if l > 0.02:
		var rumo := atan2(-d.x, -d.y)
		v *= maxf(0.3, cos(angle_difference(giro, rumo)))  # vira primeiro, depois dispara
		giro = lerp_angle(giro, rumo, minf(1.0, dt * 9.0))
	var anda := minf(l, v * dt)
	if l > 0.02:
		pos += d / l * anda
	return anda


func animar(dt: float, andou: float) -> void:
	vel = andou / maxf(dt, 0.001)
	var virou := 0.0 if is_nan(_giro_antes) else angle_difference(_giro_antes, giro)
	_giro_antes = giro
	galope = move_toward(galope, clampf((vel - 2.2) / 1.2, 0.0, 1.0) if forca >= 1.0 else 0.0, dt * 5.0)
	inclina = lerpf(inclina, clampf(virou / maxf(dt, 0.001) * vel * 0.03, -0.3, 0.3), 1.0 - exp(-8.0 * dt))
	if pose == EM_PE:  # virar no lugar também é dar passinho
		andou += absf(virou) * 0.16 * escala
	fase = fposmod(fase + andou / (passo_m() * (1.0 + 0.7 * galope)) * TAU, TAU)
	if galope <= 0.0:  # do galope se cai pro trote antes de parar
		forca = move_toward(forca, clampf(andou / maxf(dt, 0.001) / 0.9, 0.0, 1.0), dt * 6.0)
	var alvo := pose_alvo if forca < 0.35 or pose_alvo == EM_PE else EM_PE
	if pose != alvo:
		peso = move_toward(peso, 0.0, dt * 4.5)
		if peso <= 0.0:
			pose = alvo
	elif pose != EM_PE:
		peso = move_toward(peso, 1.0, dt * 3.5)


func transform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, giro) * jeito(), Vector3(pos.x, y, pos.y))


## Tamanho e a deitadinha na curva, sem o giro.
func jeito() -> Basis:
	return Basis(Vector3.BACK, inclina).scaled(Vector3.ONE * escala)


func dados() -> Color:
	return Color(fase, forca + galope, float(pose) + clampf(peso, 0.0, 0.98), float(cor))
