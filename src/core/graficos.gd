extends Node
## Qualidade gráfica: "desempenho" (Baixa, pra celular fraco), "normal" (Média), "ultra" (Alta) e "maxima".
## Os ids antigos ficaram por causa do save; o nome na tela vem de graficos_<id>.
## Fica salva em user://graficos.cfg. Primeira vez: celular começa no desempenho (no navegador, no normal), computador no ultra.
##
## O que cada uma mexe:
## - resolução do 3D (a interface continua nítida), antisserrilhado (MSAA) e limite de FPS;
## - sombra do sol (tamanho e alcance; desligada no desempenho);
## - luzes das luminárias (só no ultra; nos outros a luz ambiente sobe e PocasDeLuz desenha o claro das lâmpadas);
## - brilho em volta do que é claro (glow): são várias passadas na tela inteira, fica fora do desempenho;
## - nível de detalhe das malhas (LOD) e quantidade de partículas;
## - a cidade: até onde ela vem inteira ("cidade_detalhe"), casa por casa ("cidade_perto") e a miudeza
##   (placa, banco, floreira: "cidade_miudo" metros de distância por metro de tamanho);
## - nitidez da textura vista de lado (anisotropia);
## - matéria ("materia": 0 cor lisa com brilho e metal, 1 veio/grão/uso, 2 relevo e tecido aveludado: materia.gdshaderinc);
## - sombra de canto ("ssao": 0 não tem, 1 a 3 quantas amostras): vai na mesma passada do brilho e das cores, que já existia;
## - física a 30 Hz no desempenho (metade do trabalho da CPU).
## Luzes, sombras e partículas são ajustadas sozinhas quando entram na árvore (node_added),
## então ninguém precisa lembrar de chamar nada ao criar um nó novo.
## Pra acender/apagar uma luz no jogo use `ligar_luz` (nunca `luz.visible`): senão a lâmpada acende por cima do
## perfil (era o que derrubava o FPS do celular ao apertar o interruptor) ou fica apagada pra sempre ao trocar de perfil.

## Em todos os perfis o DetalheAdaptativo mede o tempo de quadro e encolhe/estica as distâncias da cidade
## ("adapta": de quanto a quanto): a máxima numa máquina fraca vira uma alta, em vez de engasgar.

signal mudou(qualidade: String)
signal vida_mudou  # a densidade da cidade (VidaCidade)
signal detalhe_mudou(fator: float)  # o DetalheAdaptativo mexeu nas distâncias

const QUALIDADES := ["desempenho", "normal", "ultra", "maxima"]
# Os quatro perfis base continuam sendo as chaves dos sistemas de roupa, praia e cidade.
const MODOS := ["auto", "minima", "desempenho", "normal", "ultra", "maxima"]
const AJUSTES := {
	"fps": [0, 30, 60], "escala": [0, 60, 75, 90, 100],
	"anisotropia": [-1, 0, 1, 2, 3], "distancia": [0, 60, 80, 100, 120],
	"sombra": [-1, 0, 1024, 2048, 4096], "luzes": [-1, 0, 1],
	"particulas": [-1, 25, 50, 100], "lod": [0, 0.5, 1, 2, 3],
	"msaa": [-1, 0, 1, 2],
}
var modo := "auto"
var ajustes := {}

const CAMINHO := "user://graficos.cfg"

const PERFIS := {
	"maxima": {
		"escala_3d": 1.0, "msaa": Viewport.MSAA_8X, "fps": 60, "fisica": 60,
		"sombra": true, "sombra_atlas": 4096, "sombra_alcance": 24.0,
		"luzes": true, "brilho": true, "particulas": 1.0, "lod": 0.35, "ladrilho": 0.006, "ambiente": 1.0,
		"cidade_perto": 520.0, "cidade_detalhe": 320.0, "cidade_miudo": 85.0, "anisotropia": Viewport.ANISOTROPY_16X, "adapta": [0.45, 1.25],
		"materia": 2, "ssao": 3,
	},
	"ultra": {
		"escala_3d": 1.0, "msaa": Viewport.MSAA_4X, "fps": 60, "fisica": 60,
		"sombra": true, "sombra_atlas": 4096, "sombra_alcance": 18.0,
		"luzes": true, "brilho": true, "particulas": 1.0, "lod": 0.5, "ladrilho": 0.008, "ambiente": 1.0,
		"cidade_perto": 420.0, "cidade_detalhe": 220.0, "cidade_miudo": 60.0, "anisotropia": Viewport.ANISOTROPY_8X, "adapta": [0.5, 1.2],
		"materia": 2, "ssao": 2,
	},
	"normal": {
		"escala_3d": 0.9, "msaa": Viewport.MSAA_2X, "fps": 60, "fisica": 60,
		"sombra": true, "sombra_atlas": 2048, "sombra_alcance": 12.0,
		"luzes": false, "brilho": true, "particulas": 0.6, "lod": 1.0, "ladrilho": 0.016, "ambiente": 1.3,
		"cidade_perto": 340.0, "cidade_detalhe": 160.0, "cidade_miudo": 40.0, "anisotropia": Viewport.ANISOTROPY_4X, "adapta": [0.55, 1.15],
		"materia": 1, "ssao": 1,
	},
	"desempenho": {
		"escala_3d": 0.75, "msaa": Viewport.MSAA_DISABLED, "fps": 30, "fisica": 30,
		"sombra": false, "sombra_atlas": 1024, "sombra_alcance": 8.0,
		"luzes": false, "brilho": false, "particulas": 0.35, "lod": 2.0, "ladrilho": 0.032, "ambiente": 1.3,
		"cidade_perto": 260.0, "cidade_detalhe": 110.0, "cidade_miudo": 24.0, "anisotropia": Viewport.ANISOTROPY_DISABLED, "adapta": [0.6, 1.0],
		"materia": 0, "ssao": 0,
	},
}

## O que muda no celular (e no navegador do celular). A tela dele tem 3 milhões de pixels num painel de 15 cm: o que pesa é
## pixel, não triângulo. Cada perfil tem um orçamento de pixels pro 3D ("mpx", em milhões; a interface fica sempre nítida) e
## gasta a sobra no que se VÊ: sombra macia, lâmpadas de verdade, brilho, cidade mais longe, areia e mar mais ricos.
## MSAA 8× não existe no WebGL do iPhone (o motor pedia, o Safari dava 4× e cobrava caro).
const CELULAR := {
	"maxima": {"mpx": 2.6, "msaa": Viewport.MSAA_4X, "sombra_atlas": 4096, "sombra_filtro": 3, "sombra_alcance": 22.0, "res_minima": 0.6,
		"cidade_perto": 420.0, "cidade_detalhe": 200.0, "cidade_miudo": 60.0, "lod": 0.7, "anisotropia": Viewport.ANISOTROPY_8X, "ssao": 1},
	"ultra": {"mpx": 2.0, "msaa": Viewport.MSAA_2X, "sombra_atlas": 2048, "sombra_filtro": 2, "sombra_alcance": 16.0, "res_minima": 0.6,
		"cidade_perto": 360.0, "cidade_detalhe": 160.0, "cidade_miudo": 45.0, "lod": 1.0, "anisotropia": Viewport.ANISOTROPY_4X, "ssao": 0, "materia": 1},
	"normal": {"mpx": 1.5, "msaa": Viewport.MSAA_2X, "sombra_atlas": 2048, "sombra_filtro": 1, "sombra_alcance": 12.0, "res_minima": 0.65,
		"brilho": false, "cidade_perto": 300.0, "cidade_detalhe": 130.0, "cidade_miudo": 32.0, "lod": 1.5, "anisotropia": Viewport.ANISOTROPY_2X, "ssao": 0},
	"desempenho": {"mpx": 1.0, "res_minima": 0.7},
}

static var _celular := OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")
var _perfil: Dictionary = {}
var _perfil_de := ""

var qualidade := "ultra"
var vida := "auto"  # quanta gente e quantos carros na rua: VidaCidade.DENSIDADES ("auto" acompanha a qualidade)
var detalhe := DetalheAdaptativo.new()
var pode_medir := Callable()  # quem está na tela (a Cidade) diz se o jogo está rolando
var _relogio := 0  # µs do quadro anterior (0 = não estava medindo)


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CAMINHO) == OK:
		modo = str(cfg.get_value("graficos", "qualidade", "auto"))
		vida = str(cfg.get_value("graficos", "vida", "auto"))
		for k: String in AJUSTES:
			var valor: Variant = cfg.get_value("ajustes", k, AJUSTES[k][0])
			if valor in AJUSTES[k]:
				ajustes[k] = valor
	if modo not in MODOS:
		modo = "auto"
	if vida not in VidaCidade.DENSIDADES:
		vida = "auto"
	qualidade = _base(modo)
	get_tree().node_added.connect(_no_novo)
	detalhe.ligado = DisplayServer.get_name() != "headless"
	get_tree().root.size_changed.connect(_por_escala)
	_aplicar_global()


## O relógio de verdade (o delta do jogo muda com Engine.time_scale). Este nó para com o jogo pausado.
func _process(_delta: float) -> void:
	var agora := Time.get_ticks_usec()
	if not _medindo():
		_relogio = 0
		detalhe.esquecer()
		return
	var antes := _relogio
	_relogio = agora
	if antes > 0 and detalhe.medir((agora - antes) / 1000000.0):
		_por_escala()
		detalhe_mudou.emit(detalhe.fator)


## Só vale medir quando a cidade está na tela: nada de tela aberta (vitrine e minijogo desenham em SubViewport)
## nem janela em segundo plano (o sistema segura os quadros).
func _medindo() -> bool:
	return detalhe.ligado and pode_medir.is_valid() and DisplayServer.window_is_focused() and bool(pode_medir.call())


func _notification(oque: int) -> void:
	if oque == NOTIFICATION_PAUSED or oque == NOTIFICATION_UNPAUSED:
		_relogio = 0
		detalhe.esquecer()


## Distância da cidade no perfil de agora, já com o fator adaptativo: "cidade_detalhe", "cidade_perto" ou "cidade_miudo".
func distancia_cidade(qual: String) -> float:
	return float(perfil()[qual]) * detalhe.fator


static func padrao() -> String:
	if OS.has_feature("web_ios") or OS.has_feature("web_android"):  # o navegador do celular não diz "mobile": começava na Alta
		return "normal"
	return "desempenho" if OS.has_feature("mobile") else "ultra"


func _base(q: String) -> String:
	if q == "auto":
		return padrao()
	return "desempenho" if q == "minima" else q


func valor_de(k: String) -> Variant:
	return ajustes.get(k, AJUSTES[k][0])


func girar(k: String, salvar := true) -> void:
	var lista: Array = AJUSTES[k]
	ajustes[k] = lista[(lista.find(valor_de(k)) + 1) % lista.size()]
	if salvar:
		var cfg := ConfigFile.new()
		cfg.load(CAMINHO)
		cfg.set_value("ajustes", k, ajustes[k])
		cfg.save(CAMINHO)
	definir(modo, false)


func perfil() -> Dictionary:
	if _perfil_de != qualidade:
		_perfil_de = qualidade
		_perfil = (PERFIS[qualidade] as Dictionary).duplicate()
		if _celular:
			_perfil.merge(CELULAR[qualidade], true)
		if modo == "minima":
			_perfil.merge({"escala_3d": 0.6, "lod": 3.0, "particulas": 0.2, "cidade_perto": 180.0,
				"cidade_detalhe": 75.0, "cidade_miudo": 16.0}, true)
			if _celular:
				_perfil["mpx"] = 0.65
		for k: String in AJUSTES:
			var v: Variant = valor_de(k)
			if v == AJUSTES[k][0]:
				continue
			match k:
				"escala":
					_perfil.erase("mpx")
					_perfil["escala_3d"] = float(v) / 100.0
				"distancia":
					for campo in ["cidade_perto", "cidade_detalhe", "cidade_miudo"]:
						_perfil[campo] *= float(v) / 100.0
				"sombra":
					_perfil["sombra"] = v > 0
					if v > 0:
						_perfil["sombra_atlas"] = v
				"luzes":
					_perfil["luzes"] = bool(v)
					_perfil["ambiente"] = 1.0 if v else 1.3
				"particulas": _perfil[k] = float(v) / 100.0
				_: _perfil[k] = v
		if modo == "auto" and valor_de("fps") == 0:
			_perfil["fps"] = 60
	return _perfil


## Testes e medidas: os perfis como o celular os vê (ou não).
func fingir_celular(sim: bool) -> void:
	_celular = sim
	_perfil_de = ""


## Quanto o 3D encolhe na tela de agora: o do perfil, ou o que couber no orçamento de pixels dele.
func escala_da_tela(tela: Vector2) -> float:
	var p := perfil()
	var pixels := maxf(tela.x * tela.y, 1.0)
	var e := float(p["escala_3d"]) if not p.has("mpx") else minf(1.0, sqrt(float(p["mpx"]) * 1000000.0 / pixels))
	return snappedf(clampf(e * detalhe.escala_3d(), 0.35, 1.0), 0.01)


## Depois de a tela de carregamento encolher o 3D pra preparar os materiais.
func voltar_escala() -> void:
	_por_escala()


func _por_escala() -> void:
	var vp := get_tree().root
	var e := escala_da_tela(Vector2(vp.size))
	if not is_equal_approx(vp.scaling_3d_scale, e):
		vp.scaling_3d_scale = e


func definir(q: String, salvar := true) -> void:
	if q not in MODOS:
		return
	modo = q
	qualidade = _base(q)
	_perfil_de = ""
	if salvar:
		var cfg := ConfigFile.new()
		cfg.load(CAMINHO)
		cfg.set_value("graficos", "qualidade", q)
		cfg.save(CAMINHO)
	_aplicar_global()
	for no in get_tree().get_nodes_in_group(&"graficos_ajustaveis"):
		_ajustar(no)
	mudou.emit(qualidade)


## A próxima da lista (o botão do menu vai girando: baixa, média, alta, máxima, baixa...).
## Quanta vida tem na rua (Opções): vale na hora e fica salvo no aparelho.
func definir_vida(d: String, salvar := true) -> void:
	if not d in VidaCidade.DENSIDADES:
		return
	vida = d
	if salvar:
		var cfg := ConfigFile.new()
		cfg.load(CAMINHO)
		cfg.set_value("graficos", "vida", d)
		cfg.save(CAMINHO)
	vida_mudou.emit()


func proxima() -> String:
	return MODOS[(MODOS.find(modo) + 1) % MODOS.size()]


func nome(q := "") -> String:
	return Dados.t("graficos_" + (q if q != "" else modo))


## Erro (m) do nível de detalhe travado nas paredes/pisos repetidos (MultiMesh).
func erro_ladrilho() -> float:
	return float(perfil()["ladrilho"])


## Multiplica a luz ambiente (sem as luminárias, a loja ficaria escura).
func fator_ambiente() -> float:
	return float(perfil()["ambiente"])


## As lâmpadas viram luz de verdade (calculada em cada pixel) neste perfil?
func tem_lampadas() -> bool:
	return bool(perfil()["luzes"])


## Sombra de canto no ambiente (onde o móvel encosta no chão, quina de parede, embaixo da prateleira).
func por_ssao(env: Environment) -> void:
	var n := int(perfil()["ssao"])
	env.ssao_enabled = n > 0 and DisplayServer.get_name() != "headless"
	if n > 0:
		env.ssao_radius = 1.3
		env.ssao_intensity = 2.0
		RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW,
			RenderingServer.ENV_SSAO_QUALITY_MEDIUM][n - 1], false, 0.5, 2, 50.0, 300.0)


func tem_brilho() -> bool:
	return bool(perfil()["brilho"])


## Acende/apaga uma lâmpada respeitando o perfil: guarda o que o jogo quer e mostra só se o perfil aguenta.
func ligar_luz(luz: Light3D, sim: bool) -> void:
	luz.set_meta("visivel_original", sim)
	luz.visible = sim and tem_lampadas()


## O jogo quer essa luz acesa? (mesmo que o perfil não a desenhe)
func luz_ligada(luz: Light3D) -> bool:
	return bool(luz.get_meta("visivel_original", luz.visible))


func msaa() -> Viewport.MSAA:
	return perfil()["msaa"]


func _aplicar_global() -> void:
	var p := perfil()
	var vp := get_tree().root
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.msaa_3d = p["msaa"]
	vp.anisotropic_filtering_level = p["anisotropia"]
	vp.mesh_lod_threshold = float(p["lod"])
	Materia.ajustar()
	_por_ritmo()
	var tela := DisplayServer.screen_get_refresh_rate()  # -1 quando o sistema não conta
	detalhe.comecar(p["adapta"][0], p["adapta"][1], minf(float(p["fps"]), tela) if tela > 20.0 else float(p["fps"]), float(p.get("res_minima", 0.8)))
	_por_escala()
	RenderingServer.directional_soft_shadow_filter_set_quality(int(p.get("sombra_filtro", 3 if qualidade == "maxima" else 2 if qualidade == "ultra" else 1)))
	Engine.physics_ticks_per_second = int(p["fisica"])
	Engine.max_physics_steps_per_frame = 8 if int(p["fisica"]) >= 60 else 4
	RenderingServer.directional_shadow_atlas_set_size(int(p["sombra_atlas"]), true)


var _solto := false


## Tela que se mexe com o dedo e tem pouco pra calcular (o modo Obra): até 60 quadros mesmo no perfil que joga a 30.
func soltar_ritmo(sim: bool) -> void:
	_solto = sim
	_por_ritmo()


func _por_ritmo() -> void:
	Engine.max_fps = maxi(int(perfil()["fps"]), 60 if _solto and valor_de("fps") == 0 else 0)


func _no_novo(no: Node) -> void:
	# quem cria o nó costuma acertar as propriedades logo depois do add_child: espera o fim do quadro
	if no is Light3D or no is CPUParticles3D or no is GPUParticles3D or no is SubViewport:
		no.add_to_group(&"graficos_ajustaveis")
		_ajustar.call_deferred(no)


func _ajustar(alvo: Variant) -> void:
	if not is_instance_valid(alvo) or not alvo is Node:
		return
	var no := alvo as Node
	var p := perfil()
	if no is DirectionalLight3D:
		var sol := no as DirectionalLight3D
		if not sol.has_meta("sombra_original"):
			sol.set_meta("sombra_original", sol.shadow_enabled)
		sol.shadow_enabled = bool(sol.get_meta("sombra_original")) and bool(p["sombra"])
		if sol.shadow_enabled:
			sol.directional_shadow_max_distance = float(p["sombra_alcance"])
	elif no is OmniLight3D or no is SpotLight3D:
		var luz := no as Light3D
		if not luz.has_meta("visivel_original"):
			luz.set_meta("visivel_original", luz.visible)
		luz.visible = bool(luz.get_meta("visivel_original")) and bool(p["luzes"])
	elif no is CPUParticles3D or no is GPUParticles3D:
		if not no.has_meta("quantidade_original"):
			no.set_meta("quantidade_original", no.amount)
		var nova := maxi(1, roundi(int(no.get_meta("quantidade_original")) * float(p["particulas"])))
		if no.amount != nova:
			no.amount = nova
	elif no is SubViewport:
		var sv := no as SubViewport
		if sv.msaa_3d != Viewport.MSAA_DISABLED or sv.has_meta("msaa_original"):
			if not sv.has_meta("msaa_original"):
				sv.set_meta("msaa_original", sv.msaa_3d)
			sv.msaa_3d = mini(int(sv.get_meta("msaa_original")), int(p["msaa"])) as Viewport.MSAA
