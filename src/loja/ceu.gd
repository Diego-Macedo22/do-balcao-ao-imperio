class_name Ceu
extends Node3D
## Céu, sol, lua e luz do dia. Uma tabela de horas (HORAS) manda em tudo: cor do céu, das nuvens e da névoa,
## cor e força do sol, luz ambiente, lâmpadas e exposição. Entre uma linha e outra, mistura suave.
## O sol nasce no leste (+X) às 6h, passa alto (puxado pro lado da rua, +Z) e se põe no oeste às 18h; depois
## quem ilumina é a lua, azulada e fraca, e as lâmpadas da loja mandam.
##
## Quatro luzes, sempre: o sol/lua (com sombra), a "rebatida" (sem sombra, quente, vem da rua e de lado: dá
## volume aos móveis até onde o sol não entra), a que o piso devolve pra cima e a ambiente (levemente fria de dia: é o contraste que tira
## a cara de tudo-bege).

const NASCE := 6.0
const POE := 18.0

## Dentro de casa os olhos se acostumam: com a câmera na loja, a ambiente puxa pra esta cor quente.
const AMBIENTE_DENTRO_DIA := Color("#FBF0E2")
const AMBIENTE_DENTRO_NOITE := Color("#FFDDB4")

## [hora, {topo, meio, horiz: céu; nuvem, sombra: nuvens; sol: cor da luz direta; brilho: halo do sol;
##  forca: luz direta; amb/amb_f: ambiente de fora; dentro: ambiente de dentro; lamp: lâmpadas;
##  rebate: rebatida; noite: estrelas e lua; cob: cobertura de nuvem (menor = mais nuvem)}]
const HORAS := [
	[5.0, {"topo": "#182449", "meio": "#2F3F6E", "horiz": "#5E6390", "nuvem": "#5A628C", "sombra": "#343C66", "sol": "#A9BEFF", "brilho": "#C98A7A",
		"forca": 0.12, "amb": "#8FA2DA", "amb_f": 0.33, "dentro": 0.40, "lamp": 1.0, "rebate": 0.08, "noite": 0.75, "cob": 0.56}],
	[6.3, {"topo": "#4A6FB0", "meio": "#9FA9CF", "horiz": "#FFC79A", "nuvem": "#FFD3B4", "sombra": "#A48FB4", "sol": "#FFAE73", "brilho": "#FF9E5E",
		"forca": 0.32, "amb": "#C3C4E8", "amb_f": 0.34, "dentro": 0.42, "lamp": 0.8, "rebate": 0.16, "noite": 0.05, "cob": 0.54}],
	[8.0, {"topo": "#3E86CC", "meio": "#86BFE6", "horiz": "#F6E4CC", "nuvem": "#FFF6EA", "sombra": "#A9BBD6", "sol": "#FFDDAA", "brilho": "#FFD9A0",
		"forca": 0.68, "amb": "#CFDCF4", "amb_f": 0.36, "dentro": 0.42, "lamp": 0.5, "rebate": 0.26, "noite": 0.0, "cob": 0.52}],
	[12.0, {"topo": "#2F7CCB", "meio": "#74B8E8", "horiz": "#D9ECF3", "nuvem": "#FFFDF8", "sombra": "#A7BEDB", "sol": "#FFF0D2", "brilho": "#FFF0CC",
		"forca": 0.81, "amb": "#D2E2F8", "amb_f": 0.39, "dentro": 0.43, "lamp": 0.4, "rebate": 0.27, "noite": 0.0, "cob": 0.54}],
	[15.5, {"topo": "#3A80C6", "meio": "#8CC0E0", "horiz": "#F7E3C2", "nuvem": "#FFF4E2", "sombra": "#B3B4CC", "sol": "#FFDDA0", "brilho": "#FFD488",
		"forca": 0.76, "amb": "#D2DAF0", "amb_f": 0.37, "dentro": 0.42, "lamp": 0.55, "rebate": 0.27, "noite": 0.0, "cob": 0.52}],
	[17.3, {"topo": "#4D74B4", "meio": "#E0A98C", "horiz": "#FFB56B", "nuvem": "#FFC896", "sombra": "#A87A94", "sol": "#FFA557", "brilho": "#FF8F3E",
		"forca": 0.61, "amb": "#CDB8D6", "amb_f": 0.34, "dentro": 0.40, "lamp": 0.85, "rebate": 0.22, "noite": 0.0, "cob": 0.50}],
	[18.2, {"topo": "#34427F", "meio": "#96719E", "horiz": "#F28C64", "nuvem": "#C98294", "sombra": "#5F5486", "sol": "#FF8F5C", "brilho": "#F2703E",
		"forca": 0.07, "amb": "#A79CD0", "amb_f": 0.34, "dentro": 0.40, "lamp": 1.05, "rebate": 0.13, "noite": 0.25, "cob": 0.52}],
	[19.2, {"topo": "#1B2752", "meio": "#35457C", "horiz": "#6D6A98", "nuvem": "#59618E", "sombra": "#333C68", "sol": "#A9BEFF", "brilho": "#9A6A80",
		"forca": 0.19, "amb": "#8C9EDB", "amb_f": 0.33, "dentro": 0.40, "lamp": 1.2, "rebate": 0.08, "noite": 0.85, "cob": 0.55}],
	[20.5, {"topo": "#131D42", "meio": "#263463", "horiz": "#4A5484", "nuvem": "#444E7C", "sombra": "#29325A", "sol": "#A9BEFF", "brilho": "#5A5A88",
		"forca": 0.22, "amb": "#8698DA", "amb_f": 0.33, "dentro": 0.40, "lamp": 1.25, "rebate": 0.08, "noite": 1.0, "cob": 0.56}],
	[29.0, {"topo": "#182449", "meio": "#2F3F6E", "horiz": "#5E6390", "nuvem": "#5A628C", "sombra": "#343C66", "sol": "#A9BEFF", "brilho": "#C98A7A",
		"forca": 0.12, "amb": "#8FA2DA", "amb_f": 0.33, "dentro": 0.40, "lamp": 1.0, "rebate": 0.08, "noite": 0.75, "cob": 0.56}],
]
const COR_CHAO := Color("#8FB06E")

var hora := 12.0
var escuro := 0.0  # 1 = loja com as luzes apagadas (Dia 0): a luz ambiente de dentro cai
var lampadas := 1.0  # força que as lâmpadas da loja devem ter agora (a Loja aplica)
var estado: Dictionary = {}  # a linha da tabela já misturada pra hora de agora
var olho := Vector3.INF  # câmera de cima acompanhando o jogador: a luz de dentro/fora é a de onde ele está
var area_dentro := Rect2()  # chão da loja (a Loja informa): câmera aqui = olhos acostumados com o interior

var _luz: DirectionalLight3D
var _rebatida: DirectionalLight3D
var _do_piso: DirectionalLight3D
var _ambiente: Environment
var _ceu_mat: ShaderMaterial
var _chao: MeshInstance3D  # chão até o horizonte (a cidade não acaba num vazio)
var _dentro := 1.0  # 0 na rua, 1 dentro da loja (suave)
var _tabela: Array = []


func montar(luz: DirectionalLight3D, ambiente: Environment) -> void:
	name = "Ceu"
	_luz = luz
	_ambiente = ambiente
	for linha in HORAS:
		var d := {}
		for k in linha[1]:
			d[k] = Color(str(linha[1][k])) if linha[1][k] is String else float(linha[1][k])
		_tabela.append([linha[0], d])
	_rebatida = DirectionalLight3D.new()
	_rebatida.name = "Rebatida"
	_rebatida.shadow_enabled = false
	_rebatida.light_specular = 0.25
	_rebatida.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_rebatida)
	_rebatida.look_at_from_position(Vector3.ZERO, Vector3(-0.55, -0.42, -0.72), Vector3.UP)  # vem da rua, pela direita
	# luz que o piso de madeira devolve pra cima: tira o cinza do forro e da parede contra a luz
	_do_piso = DirectionalLight3D.new()
	_do_piso.name = "DoPiso"
	_do_piso.shadow_enabled = false
	_do_piso.light_specular = 0.0
	_do_piso.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_do_piso.light_color = Color("#FFDDB0")
	add_child(_do_piso)
	_do_piso.look_at_from_position(Vector3.ZERO, Vector3(0.35, 0.75, 0.6), Vector3.FORWARD)
	Graficos.mudou.connect(func(_q):
		_ajustar_brilho()
		definir_hora(hora))
	_ceu_mat = ShaderMaterial.new()
	_ceu_mat.shader = load("res://src/loja/ceu.gdshader")
	_ajustar_brilho()
	_ceu_mat.set_shader_parameter("nuvens", load("res://assets/texturas/ceu/nuvens.png"))
	var sky := Sky.new()
	sky.sky_material = _ceu_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	ambiente.sky = sky
	ambiente.background_mode = Environment.BG_SKY
	# névoa leve com a cor do horizonte: a cidade some macio na distância, sem fim seco
	ambiente.fog_enabled = true
	ambiente.fog_mode = Environment.FOG_MODE_DEPTH
	ambiente.fog_depth_begin = 90.0
	ambiente.fog_depth_end = 1100.0
	ambiente.fog_depth_curve = 1.2
	ambiente.fog_density = 1.0
	ambiente.fog_sky_affect = 0.0
	_montar_chao()


## Glow só nos perfis que pagam por ele; sem ele, o céu comprime sozinho o que passaria do branco.
func _ajustar_brilho() -> void:
	_ambiente.glow_enabled = Graficos.tem_brilho()
	Graficos.por_ssao(_ambiente)
	_ceu_mat.set_shader_parameter("sem_brilho", 0.0 if Graficos.tem_brilho() else 1.0)


## Chão liso até o horizonte, um pouco abaixo da cidade: olhando pra qualquer lado não sobra vazio.
func _montar_chao() -> void:
	_chao = MeshInstance3D.new()
	_chao.name = "ChaoHorizonte"
	var pm := PlaneMesh.new()
	pm.size = Vector2(9000, 9000)
	_chao.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = COR_CHAO
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_chao.material_override = m
	_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chao.position.y = -0.6
	_chao.layers = PortalCidade.LONGE_DA_LUZ
	add_child(_chao)


## Onde está o sol (vetor unitário, da loja pro sol) a uma hora do dia. Abaixo do horizonte à noite.
static func direcao_sol(h: float) -> Vector3:
	var a := (h - NASCE) / (POE - NASCE) * PI  # 0 nascendo, PI se pondo
	return Vector3(cos(a), sin(a) * 0.9, 0.42).normalized()


## A lua sobe do lado da rua quando o sol se põe (18h) e fica à vista de quem está na porta.
static func direcao_lua(h: float) -> Vector3:
	var t := fposmod(h - POE, 24.0) / 12.0
	return Vector3(lerpf(0.75, -0.75, t), 0.38 + 0.4 * sin(clampf(t, 0.0, 1.0) * PI), 0.62).normalized()


## Altura do sol de 0 (horizonte ou abaixo) a 1 (alto, meio-dia).
static func altura_sol(h: float) -> float:
	return clampf(direcao_sol(h).y / direcao_sol((NASCE + POE) / 2.0).y, 0.0, 1.0)


## A linha da tabela na hora `h`, misturando as duas vizinhas.
func cores_da_hora(h: float) -> Dictionary:
	var t := h if h >= float(_tabela[0][0]) else h + 24.0
	for i in range(1, _tabela.size()):
		if t <= float(_tabela[i][0]):
			var a: Dictionary = _tabela[i - 1][1]
			var b: Dictionary = _tabela[i][1]
			var k := smoothstep(0.0, 1.0, (t - float(_tabela[i - 1][0])) / (float(_tabela[i][0]) - float(_tabela[i - 1][0])))
			var r := {}
			for c in a:
				r[c] = (a[c] as Color).lerp(b[c], k) if a[c] is Color else lerpf(a[c], b[c], k)
			return r
	return _tabela[-1][1]


func definir_hora(h: float) -> void:
	hora = h
	var c := cores_da_hora(h)
	estado = c
	var sol := direcao_sol(h)
	var lua := direcao_lua(h)
	# troca de sol pra lua com o sol já abaixo do horizonte, quando a luz direta está quase apagada
	var de_lua := sol.y < -0.06
	var fora := lerpf(lerpf(0.78, 1.0, float(c["noite"])), 1.0, _dentro)  # na rua clara a pupila fecha: a calçada não estoura
	if _luz != null:
		var dir := lua if de_lua else sol
		dir.y = maxf(dir.y, 0.10)
		_mirar_sol(dir.normalized())
		# apaga dos dois lados da troca, senão a sombra pula
		_luz.light_energy = float(c["forca"]) * smoothstep(0.0, 0.10, absf(sol.y + 0.06)) * fora
		_luz.light_color = c["sol"]
	if _rebatida != null:
		_rebatida.light_energy = float(c["rebate"]) * fora * lerpf(1.0, 0.25, escuro * _dentro)
		_rebatida.light_color = (c["sol"] as Color).lerp(Color("#FFE8CC"), lerpf(0.5, 0.95, _dentro))
		_do_piso.light_energy = lerpf(float(c["rebate"]) * 0.35, 0.20, _dentro) * lerpf(1.0, 0.25, escuro * _dentro)
	lampadas = float(c["lamp"])
	if _ambiente != null:
		var noite := float(c["noite"])
		var cor_dentro := AMBIENTE_DENTRO_DIA.lerp(AMBIENTE_DENTRO_NOITE, maxf(noite, smoothstep(16.0, 18.5, h) * 0.6))
		_ambiente.ambient_light_color = (c["amb"] as Color).lerp(cor_dentro, _dentro)
		_ambiente.ambient_light_energy = lerpf(float(c["amb_f"]), float(c["dentro"]) * Graficos.fator_ambiente() * (0.86 if Graficos.tem_lampadas() else 1.0), _dentro) * lerpf(1.0, 0.4, escuro)
	if _ceu_mat != null and absf(h - _hora_pintada) >= 0.07:
		_hora_pintada = h
		Praia.hora(c)
		_ambiente.fog_light_color = c["horiz"]  # a cor da névoa também refaz o reflexo
		for par in [["cor_topo", "topo"], ["cor_meio", "meio"], ["cor_horizonte", "horiz"], ["cor_nuvem", "nuvem"],
				["sombra_nuvem", "sombra"], ["brilho_sol", "brilho"], ["noite", "noite"], ["cobertura", "cob"]]:
			_ceu_mat.set_shader_parameter(par[0], c[par[1]])
		_ceu_mat.set_shader_parameter("cor_baixo", (c["horiz"] as Color).lerp(COR_CHAO, 0.35))
		_ceu_mat.set_shader_parameter("dir_sol", sol)
		_ceu_mat.set_shader_parameter("dir_lua", lua)


var _hora_pintada := -99.0  # cada pintada do céu refaz o cubo de reflexo: 4 min do jogo bastam
var _alvo_sol := Vector3.ZERO
var _dir_sol := Vector3.ZERO  # pra onde a luz direta aponta agora
var _andando := false
var _olhar_antes := Vector3.ZERO

const PULO_SOL := 0.075  # radianos (4,3°): o sol espera juntar isto e aí desliza até o lugar
const DESLIZA := 0.035  # radianos por segundo
const DESLIZA_ESCONDIDO := 0.25  # com a câmera girando ninguém vê a sombra andar


## A luz direta não muda de direção a cada minuto do jogo: a sombra inteira era redesenhada em outros pixels 1,5 vez por
## segundo e a beirada dela tremia. Agora fica parada e, de vez em quando, desliza (de preferência com a câmera girando).
func _mirar_sol(dir: Vector3) -> void:
	_alvo_sol = dir
	if _dir_sol == Vector3.ZERO or _dir_sol.angle_to(dir) > 0.4:  # primeira vez, hora pulada, troca de sol pra lua
		_por_sol(dir)


func _por_sol(dir: Vector3) -> void:
	_dir_sol = dir
	_luz.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP)


func _deslizar_sol(delta: float, cam: Camera3D) -> void:
	var olhar := -cam.global_basis.z
	var girando := delta > 0.0 and olhar.angle_to(_olhar_antes) / delta > 0.7
	_olhar_antes = olhar
	var falta := _dir_sol.angle_to(_alvo_sol)
	if falta < 0.0005:
		_andando = false
		return
	_andando = _andando or falta > PULO_SOL
	if girando or _andando:
		_por_sol(_dir_sol.slerp(_alvo_sol, minf((DESLIZA_ESCONDIDO if girando else DESLIZA) * delta / falta, 1.0)).normalized())


## O chão do horizonte anda com a câmera (nunca se chega na beirada). `_fator` ficou da cúpula antiga.
func aumentar(_fator: float) -> void:
	_segue_camera = true


var _segue_camera := false


func _process(delta: float) -> void:
	RenderingServer.global_shader_parameter_set("tempo_ceu", fmod(Time.get_ticks_msec() / 1000.0, 100000.0))
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if _luz != null and _luz.shadow_enabled:
		_deslizar_sol(delta, cam)
	elif _luz != null and _dir_sol != _alvo_sol and _alvo_sol != Vector3.ZERO:
		_por_sol(_alvo_sol)
	var p := cam.global_position
	if _segue_camera:
		global_position = Vector3(p.x, 0, p.z)
	if area_dentro.has_area():
		var o := olho if olho.is_finite() else p
		var alvo := 1.0 if area_dentro.has_point(Vector2(o.x, o.z)) and o.y < 8.0 else 0.0
		if not is_equal_approx(_dentro, alvo):
			_dentro = move_toward(_dentro, alvo, delta * 1.6)
			definir_hora(hora)
