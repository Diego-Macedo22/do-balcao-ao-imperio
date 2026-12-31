class_name Carro
extends RefCounted
## Um veículo na rua. Quem anda com ele é o Transito (e, dentro do pátio da loja, o PatioCarros).

var modelo := "popular"
var cor := 0
var comp := 3.4
var larg := 1.55
var animo := 1.0  # pé mais leve ou mais pesado

var cam := -1  # caminho em Vias (-1 = numa rota avulsa)
var s := 0.0  # metros andados no caminho, no eixo da frente
var v := 0.0
var acel := 0.0
var prox := -1  # a conversão escolhida
var reserva := -1  # a conversão que é dele agora
var atras := -1  # a conversão que ele ainda está desocupando

# rota avulsa (pátio): pontos próprios
var pts := PackedVector2Array()
var ac := PackedFloat32Array()
var m := 0.0
var teto_v := 3.0  # velocidade máxima na rota avulsa
var parar_em := INF  # metros: não passa daqui (fila, totem, janela)
var re := false  # andando de ré
var destino := -1  # a faixa da rua pra onde foi chamado
var chamado_por: Object = null  # quem chamou (a Visita do pátio ou o DriveThru): assume o volante em `s_alvo`
var s_alvo := 0.0
var dono: Object = null  # quem manda (PatioCarros); null = trânsito

var frente := Vector2.ZERO  # o eixo da frente
var tras := Vector2.ZERO
var giro := 0.0  # rotação em Y
var y := 0.0
var roda := 0.0
var esterco := 0.0
var freio := false
var seta := 0  # -1 esquerda, 1 direita
var parado_t := 0.0
var travado_t := 0.0  # parado por causa de alguém na frente (jogador, moto largada)
var buzinou := 0.0
var desvio := 0.0
var desvio_alvo := 0.0
var devendo := 0.0  # tempo que ainda não andou (quem está longe anda de 3 em 3 quadros)
var dist := 0.0  # até o jogador
var cambalhota: Cambalhota = null  # levou uma vassourada


func meio() -> Vector2:
	return (frente + tras) * 0.5


func entre_eixos() -> float:
	return comp * 0.62


## O carro no espaço da cidade: a origem do modelo é o meio dele, no chão, com a frente em -Z.
func transform(calma := false, no_chao := false) -> Transform3D:
	var b := Basis(Vector3.UP, giro)
	if not calma:
		b = b * Basis(Vector3.RIGHT, clampf(acel * 0.006, -0.03, 0.02))
	var c := meio()
	var onde := Transform3D(b, Vector3(c.x, y, c.y))
	return onde if cambalhota == null or no_chao else cambalhota.aplicar(onde)


func dados(noite: bool) -> Color:
	return Color(roda, esterco, float(cor), float((1 if freio else 0) + (2 if seta < 0 else 0) + (4 if seta > 0 else 0) + (8 if noite else 0)))


func na_linha(q: PackedVector2Array, a: PackedFloat32Array, onde: float) -> void:
	pts = q
	ac = a
	m = a[-1]
	s = onde


## Põe o carro já alinhado com o caminho, no ponto `s`.
func assentar() -> void:
	frente = Vias.ponto(pts, ac, s)
	var d := Vias.rumo(pts, ac, s)
	tras = frente - d * entre_eixos()
	giro = atan2(-d.x, -d.y)


## Leva os eixos pro lugar novo: a frente vai pela linha, a traseira vem atrás dela (é o que faz a curva parecer curva).
func puxar(dt: float) -> void:
	var antes := frente
	var alvo := Vias.ponto(pts, ac, s)
	var d := Vias.rumo(pts, ac, s)
	if desvio != desvio_alvo:
		desvio = move_toward(desvio, desvio_alvo, dt * minf(1.2, v * 0.6))
	if desvio != 0.0:
		alvo += Vector2(-d.y, d.x) * desvio
	if re:  # de ré quem vai pela linha é a traseira
		tras = alvo
		var f := frente - tras
		frente = tras + f.normalized() * entre_eixos()
	else:
		frente = alvo
		var f := frente - tras
		tras = frente - f.normalized() * entre_eixos()
	var h := (frente - tras).normalized()
	giro = atan2(-h.x, -h.y)
	var andou := antes.distance_to(frente)
	roda = fposmod(roda + andou / 0.31 * (-1.0 if re else 1.0), TAU)
	var e := h.angle_to(d if not re else -d) * -1.0
	esterco = lerpf(esterco, clampf(e * 1.6, -0.6, 0.6), minf(1.0, dt * 8.0))
