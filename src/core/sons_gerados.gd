class_name SonsGerados
extends RefCounted
## Sons feitos no código, enquanto não chegam os de verdade (assets/sfx/). Se o arquivo existir, ele ganha.
## Tudo mono 16 bits, 22 kHz, gerado uma vez e guardado.

const TAXA := 22050

static var _cache: Dictionary = {}


## O som do arquivo, se existir; senão o gerado.
static func som(id: String) -> AudioStream:
	var c := Visuais.caminho("sfx", id)
	if ResourceLoader.exists(c):
		return load(c)
	Visuais._marcar_faltando(c, "sfx")  # aparece na lista de "Visuais faltando" pra Marin
	if not _cache.has(id):
		match id:
			"caixa_batendo": _cache[id] = _caixa_batendo()
			"buzina": _cache[id] = _buzina()
			"motor": _cache[id] = _motor()
			"puf": _cache[id] = _puf()
			_: return null
	return _cache[id]


## Baque de papelão: pancada grave curta + chiado de papelão que some rápido.
static func _caixa_batendo() -> AudioStreamWAV:
	var n := int(TAXA * 0.28)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var amostras := PackedFloat32Array()
	amostras.resize(n)
	var ruido_filtrado := 0.0
	for i in n:
		var t := float(i) / TAXA
		var grave := sin(TAU * (95.0 - 40.0 * t / 0.28) * t) * exp(-t * 22.0)
		ruido_filtrado = lerpf(ruido_filtrado, rng.randf_range(-1, 1), 0.35)
		var papelao := ruido_filtrado * exp(-t * 38.0) * 0.8
		amostras[i] = (grave * 0.9 + papelao) * 0.8
	return _wav(amostras)


## "Bi-biii" de caminhãozinho: duas notas quadradas, meio desafinadas (é de brinquedo).
static func _buzina() -> AudioStreamWAV:
	var notas := [[0.0, 0.12], [0.18, 0.38]]
	var dur := 0.4
	var n := int(TAXA * dur)
	var amostras := PackedFloat32Array()
	amostras.resize(n)
	for i in n:
		var t := float(i) / TAXA
		var v := 0.0
		for nota in notas:
			if t >= nota[0] and t < nota[1]:
				var local: float = t - nota[0]
				var env := minf(1.0, local * 80.0) * minf(1.0, (nota[1] - t) * 60.0)
				for f in [392.0, 494.0]:  # sol + si: buzina de duas cornetas
					v += (1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.18 * env
		amostras[i] = v
	return _wav(amostras)


## Ronco de motor em loop (serra grave com tremidinha).
static func _motor() -> AudioStreamWAV:
	var dur := 1.0
	var n := int(TAXA * dur)
	var amostras := PackedFloat32Array()
	amostras.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var f := 58.0 + 6.0 * sin(TAU * 4.0 * t)  # 4 e 58 cabem inteiros em 1 s: o loop fecha sem estalo
		fase += f / TAXA
		var serra := fmod(fase, 1.0) * 2.0 - 1.0
		amostras[i] = serra * 0.22 * (0.8 + 0.2 * sin(TAU * 8.0 * t))
	var w := _wav(amostras)
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	return w


## "Puf" de abrir a caixa: sopro de ruído que sobe e some.
static func _puf() -> AudioStreamWAV:
	var n := int(TAXA * 0.22)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var amostras := PackedFloat32Array()
	amostras.resize(n)
	var filtrado := 0.0
	for i in n:
		var t := float(i) / TAXA
		filtrado = lerpf(filtrado, rng.randf_range(-1, 1), 0.08 + t * 2.0)
		amostras[i] = filtrado * minf(1.0, t * 40.0) * exp(-t * 14.0) * 1.6
	return _wav(amostras)


static func _wav(amostras: PackedFloat32Array) -> AudioStreamWAV:
	var dados := PackedByteArray()
	dados.resize(amostras.size() * 2)
	for i in amostras.size():
		dados.encode_s16(i * 2, int(clampf(amostras[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = TAXA
	w.stereo = false
	w.data = dados
	return w
