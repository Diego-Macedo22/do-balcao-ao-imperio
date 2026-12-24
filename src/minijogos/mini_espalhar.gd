class_name MiniEspalhar
extends MiniMundo
## Espalhar por igual: arroz no nori, goma de tapioca e massa de crepe na chapa. Passa por cima de tudo sem parar num
## lugar só (vira grumo). Na chapa quente a massa firma: dá pra ver o tempo no anel.

var _q: Array = []
var _onde: Array = []  # centro de cada célula, relativo ao centro da ação
var _vale: Array = []  # índices que contam
var _folha: MultiMeshInstance3D
var _disco: MeshInstance3D
var _anel: MeshInstance3D
var _mao: Node3D
var _antes := Vector3.INF
var _sujou := false
var _tempo := 0.0  # desde o primeiro toque
var _cobriu := 0.0
var _som := 0.0


func _eh_folha() -> bool:
	return str(cfg.get("forma", "disco")) == "folha"


func plano() -> float:
	return centro().y + (0.016 if _eh_folha() else 0.006)


func largura() -> float:
	return 0.44


func vista() -> Array:
	return [centro() + Vector3(0, 0.52, 0.22), centro() + Vector3(0, 0.0, 0.005), 40.0]


func limites() -> Rect2:
	var c := centro()
	var r := 0.12 if _eh_folha() else float(cfg["raio"]) + 0.01
	return Rect2(c.x - r, c.z - r, r * 2, r * 2)


func progresso() -> float:
	return _cobriu


func texto_confirmar() -> String:
	return Dados.t("chef_ok")


func pode_confirmar() -> bool:
	return not terminou and _cobriu >= 0.5


func acima_do_dedo() -> float:
	return 40.0


func comecar() -> void:
	cena()
	var c := centro()
	if _eh_folha():
		_q.resize(ArteComida.FOLHA_NX * ArteComida.FOLHA_NZ)
		_folha = ArteComida.folha_nova()
		_folha.position = c + Vector3(0, 0.0105, 0)
		add_child(_folha)
		for k in _q.size():
			_onde.append(ArteComida.centro_folha(k))
			if not cfg.get("meia", 0) or _onde[k].x < 0.0:
				_vale.append(k)
		var f := ArteComida.FOLHA  # a moldura tracejada de onde o arroz vai
		if cfg.get("meia", 0):
			f.size.x /= 2.0
		_moldura(f, c + Vector3(0, 0.013, 0))
	else:
		_q.resize(ArteComida.DISCO_N * ArteComida.DISCO_N)
		for k in _q.size():
			_onde.append(ArteComida.celula(k, float(cfg["raio"])))
		_vale = ArteComida.disco_dentro()
		_q.fill(0.0)
		_disco = ArteComida.disco(float(cfg["raio"]), ArteComida.disco_textura(_q, _cor()))
		_disco.position = c + Vector3(0, 0.003, 0)
		add_child(_disco)
		_anel = anel(float(cfg["raio"]) + 0.006, 0.006, Color(1, 1, 1, 0.8), 4)
		_anel.position = c + Vector3(0, 0.005, 0)
		add_child(_anel)
	_q.fill(0.0)
	if _folha != null:
		ArteComida.folha_por(_folha, _q)
	_mao = Node3D.new()
	var v := PratosMundo.peca(str(cfg.get("mao", "arroz_sushi_bolinho" if _eh_folha() else "goma_monte")))
	if not cfg.has("mao") and not _eh_folha():
		v.scale *= 0.5
	_mao.add_child(v)
	add_child(_mao)


func _cor() -> Callable:
	return ArteComida.cor_crepe if str(cfg.get("estilo", "")) == "crepe" else ArteComida.cor_goma


func _moldura(f: Rect2, c: Vector3) -> void:
	for k in 28:
		var t := k / 28.0 * 4.0
		var p := [Vector2(f.position.x + f.size.x * fposmod(t, 1.0), f.position.y), Vector2(f.end.x, f.position.y + f.size.y * fposmod(t, 1.0)),
			Vector2(f.end.x - f.size.x * fposmod(t, 1.0), f.end.y), Vector2(f.position.x, f.end.y - f.size.y * fposmod(t, 1.0))][int(t)] as Vector2
		var b := BoxMesh.new()
		b.size = Vector3(0.008, 0.0006, 0.002) if int(t) % 2 == 0 else Vector3(0.002, 0.0006, 0.008)
		var m := marca(b, Color(1, 1, 1, 0.8), 3)
		m.position = c + Vector3(p.x, 0, p.y)
		add_child(m)


func andar(delta: float) -> void:
	var anda := 0.0 if _antes == Vector3.INF else ponta.distance_to(_antes)
	var veio := ponta if _antes == Vector3.INF else _antes
	_antes = ponta
	_mao.visible = not terminou
	_mao.position = _mao.position.lerp(ponta + Vector3(0, 0.004 if apertado else 0.03, 0), 1.0 - exp(-26.0 * delta))
	if terminou:
		return
	if _tempo > 0.0 and cfg.has("tempo"):
		_tempo += delta
		var f := clampf(_tempo / float(cfg["tempo"]), 0.0, 1.0)
		pintar(_anel, Color.WHITE.lerp(Mira.COR_LONGE, maxf(f - 0.4, 0.0) / 0.6))
		if f >= 1.0:
			recado(texto("_firmou"), centro() + Vector3(0, 0.05, 0), Mira.COR_BOM, 34)
			confirmar()
			return
	if apertado:
		_tempo = maxf(_tempo, 0.001)
		var raio := float(cfg.get("pincel", 0.034))
		var passos := maxi(1, ceili(anda / (raio * 0.5)))  # rápido demais não deixa buraco
		var quanto := (delta * 2.0 + minf(anda, 0.08) * 26.0) / passos * pow(0.034 / raio, 1.6)  # rodinho largo põe menos por passada
		var c := centro()
		for s in passos:
			var p := veio.lerp(ponta, (s + 1.0) / passos) - c
			for k in _vale:
				var d := Vector2(p.x, p.z).distance_to(_onde[k])
				if d < raio:
					_q[k] += quanto * (1.0 - 0.6 * d / raio)
					_sujou = true
		_som -= delta + anda * 2.0
		if _som <= 0.0:
			_som = 0.3
			Visuais.tocar("espalha_%s" % cfg.get("estilo", "arroz"), -9.0)
	if _sujou:
		_sujou = false
		_cobriu = float(_vale.filter(func(k): return _q[k] >= 0.55).size()) / _vale.size()
		if _folha != null:
			ArteComida.folha_por(_folha, _q)
		else:
			(_disco.material_override as StandardMaterial3D).albedo_texture = ArteComida.disco_textura(_q, _cor())
		if _cobriu >= 0.985:
			confirmar()


## Quanto virou grumo (0..1).
func grumos() -> float:
	return float(_vale.filter(func(k): return _q[k] > 3.4).size()) / _vale.size()


func confirmar() -> void:
	if terminou:
		return
	arte()["folha" if _eh_folha() else "disco"] = _q.map(func(q): return snappedf(minf(q, 3.0), 0.01))
	nota_final(nota_de(clampf((_cobriu - 0.5) / 0.42, 0.0, 1.0) - grumos() * 1.2))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	if _eh_folha():
		return demo_passar([Vector3(-0.07, 0, -0.04), Vector3(0.07, 0, -0.04), Vector3(0.07, 0, 0.0), Vector3(-0.07, 0, 0.0), Vector3(-0.07, 0, 0.04), Vector3(0.07, 0, 0.04)].map(func(p): return centro() + p))
	return demo_passar(range(25).map(func(k): return centro() + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * float(cfg["raio"]) * k / 26.0), 3.0)
