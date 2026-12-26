class_name TelaRetro
extends Control
## A televisão do canto de testes: o Fliper 64K ligando (faixas, tijolinhos que montam o nome, três notas) e um joguinho rodando.
## tipo: "perfeito", "chiado" (imagem quebrada), "trava" (congela no meio) ou "nao_liga".

const T := Vector2(160, 120)
const COR := [Color("#E8413A"), Color("#F2B33D"), Color("#4CC38A"), Color("#3E8BE0"), Color("#A05BD6")]
## "FLIPER 64K" em pontos, 5 de altura
const LETRAS := {"F": ["111", "100", "110", "100", "100"], "L": ["100", "100", "100", "100", "111"], "I": ["111", "010", "010", "010", "111"],
	"P": ["111", "101", "111", "100", "100"], "E": ["111", "100", "110", "100", "111"], "R": ["110", "101", "110", "101", "101"],
	"6": ["111", "100", "111", "101", "111"], "4": ["101", "101", "111", "001", "001"], "K": ["101", "110", "100", "110", "101"], " ": ["0", "0", "0", "0", "0"]}

var tipo := "perfeito"
var t := -1.0  # negativo: desligada
var _sons := 0


func ligar(p_tipo: String) -> void:
	tipo = p_tipo
	t = 0.0
	_sons = 0
	Visuais.tocar("interruptor", -4.0)


func _process(delta: float) -> void:
	if t < 0.0:
		return
	if not (tipo == "trava" and t > 4.4):
		t += delta
	var notas := [[0.9, 0.8], [1.2, 1.0], [1.5, 1.25], [2.0, 1.6]]
	if tipo != "nao_liga" and _sons < notas.size() and t >= notas[_sons][0]:
		Visuais.tocar("sino_bancada", -10.0, notas[_sons][1])
		_sons += 1
	elif tipo == "nao_liga" and _sons == 0 and t > 1.2:
		_sons = 1
		Visuais.tocar("encaixe_torto", -6.0, 0.7)
	queue_redraw()


## Já dá pra saber? (o defeito aparece depois da abertura)
func viu() -> bool:
	return t > (2.2 if tipo == "nao_liga" else 5.0) or (tipo == "trava" and t > 4.4)


func _bloco(p: Vector2, tam: Vector2, c: Color) -> void:
	draw_rect(Rect2(p.floor(), tam), c)


func _draw() -> void:
	if t < 0.0:
		draw_rect(Rect2(Vector2.ZERO, T), Color("#0E1412"))
		draw_rect(Rect2(14, 10, 40, 3), Color(1, 1, 1, 0.06))
		return
	if t < 0.35:  # o risco da TV de tubo acendendo
		draw_rect(Rect2(Vector2.ZERO, T), Color("#0E1412"))
		var h := lerpf(1.0, T.y, clampf((t - 0.15) / 0.2, 0.0, 1.0))
		draw_rect(Rect2(0, (T.y - h) / 2.0, T.x, h), Color(1, 1, 1, 0.8))
		return
	if tipo == "nao_liga" and t > 1.0:
		draw_rect(Rect2(Vector2.ZERO, T), Color("#1B2E8C"))
		_texto("FRIPE", Vector2(38, 38), 4.0, Color.WHITE)
		if fmod(t, 0.8) < 0.5:
			for k in 5:
				_bloco(Vector2(60 + k * 9, 84), Vector2(6, 3), Color("#F2B33D"))
		return
	if t < 3.2:
		_abertura()
	else:
		_jogo()
	if tipo == "chiado" and t > 2.4:
		var r := RandomNumberGenerator.new()
		r.seed = int(t * 9.0)
		for k in 14:
			_bloco(Vector2(r.randf() * T.x, r.randf() * T.y), Vector2(r.randf_range(8, 34), r.randf_range(2, 8)), COR[r.randi() % 5])
		for k in 4:
			draw_rect(Rect2(0, r.randf() * T.y, T.x, 2), Color(1, 1, 1, 0.5))
	for y in range(0, int(T.y), 3):  # linhas do tubo
		draw_rect(Rect2(0, y, T.x, 1), Color(0, 0, 0, 0.13))


func _abertura() -> void:
	draw_rect(Rect2(Vector2.ZERO, T), Color("#FBF3DC"))
	for k in 5:
		var x := lerpf(-T.x, 0.0, clampf((t - 0.35 - k * 0.09) / 0.35, 0.0, 1.0))
		draw_rect(Rect2(x, 78 + k * 6, T.x, 6), COR[k])
	_texto("FLIPER", Vector2(20, 24), 5.0, Color("#2A2440"), clampf((t - 0.8) / 0.9, 0.0, 1.0))
	_texto("64K", Vector2(56, 55), 4.0, COR[0], clampf((t - 1.6) / 0.4, 0.0, 1.0))


## Letras de tijolinho que caem no lugar.
func _texto(s: String, p: Vector2, e: float, c: Color, f := 1.0) -> void:
	var x := p.x
	var i := 0
	for l in s:
		var m: Array = LETRAS.get(l, LETRAS[" "])
		for y in 5:
			for k in (m[y] as String).length():
				if m[y][k] == "1":
					i += 1
					var g := clampf(f * 2.0 - fmod(i * 0.37, 1.0), 0.0, 1.0)
					if g > 0.0:
						_bloco(Vector2(x + k * e, p.y + y * e - (1.0 - g) * 50.0), Vector2(e, e), c)
		x += ((m[0] as String).length() + 1) * e


func _jogo() -> void:
	var u := t - 3.2
	draw_rect(Rect2(Vector2.ZERO, T), Color("#7CC6F2"))
	for k in 4:
		_bloco(Vector2(fposmod(k * 52.0 - u * 12.0, 200.0) - 30.0, 18 + (k % 2) * 14), Vector2(24, 7), Color.WHITE)
	for k in 7:
		var x := fposmod(k * 32.0 - u * 26.0, 224.0) - 32.0
		draw_colored_polygon([Vector2(x, 100), Vector2(x + 20, 64 + (k % 3) * 8), Vector2(x + 40, 100)], Color("#4F9E6B"))
	draw_rect(Rect2(0, 98, T.x, 22), Color("#8C5FB8"))
	draw_rect(Rect2(0, 98, T.x, 4), Color("#F2B33D"))
	for k in 5:
		var x := fposmod(k * 48.0 - u * 60.0, 240.0) - 20.0
		if k % 2 == 0:
			_bloco(Vector2(x, 86), Vector2(12, 12), Color("#E8413A"))
		else:
			_bloco(Vector2(x, 60 + 3 * sin(u * 6.0)), Vector2(7, 5), Color("#5A2E1C"))
	var y := 82.0 - maxf(sin(u * 4.4), 0.0) * 30.0
	# o herói é uma xícara de café que saiu do balcão correndo
	for k in 3:
		_bloco(Vector2(45 + k * 4 - fmod(u * 9.0 + k, 3.0), y - 4.0 - k % 2 * 2), Vector2(2, 2), Color(1, 1, 1, 0.8))
	_bloco(Vector2(43, y), Vector2(14, 10), Color("#FBF3DC"))
	_bloco(Vector2(43, y), Vector2(14, 2), Color("#5A2E1C"))
	_bloco(Vector2(39, y + 2), Vector2(4, 5), Color("#E6D8B4"))
	_bloco(Vector2(50, y + 4), Vector2(2, 2), Color("#2A2440"))
	_bloco(Vector2(54, y + 4), Vector2(2, 2), Color("#2A2440"))
	var passo := 2.0 * float(int(u * 10.0) % 2)
	_bloco(Vector2(45, y + 10), Vector2(3, 6 - passo), COR[4])
	_bloco(Vector2(52, y + 10), Vector2(3, 4 + passo), COR[4])
	_texto("64", Vector2(6, 6), 2.0, Color.WHITE)
