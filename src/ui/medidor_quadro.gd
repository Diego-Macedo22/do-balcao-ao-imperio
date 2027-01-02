extends RefCounted
## Janela móvel de tempo real. Nenhuma consulta à árvore ou leitura da GPU por quadro.
const N := 300
var amostras := PackedInt64Array()
var pos := 0
var n := 0
var ultimo := 0
var proximo := 0


func _init() -> void:
	amostras.resize(N)


func medir(rotulo: Label, loja: Loja) -> void:
	var agora := Time.get_ticks_usec()
	var dt := agora - ultimo
	ultimo = agora
	if dt <= 0 or proximo == 0:
		proximo = agora + 500000
		return
	amostras[pos] = dt
	pos = (pos + 1) % N
	n = mini(n + 1, N)
	if agora < proximo:
		return
	proximo = agora + 500000
	rotulo.text = resumo(dt) + sistemas(loja)


func resumo(dt: int) -> String:
	var ordenados := amostras.slice(0, n)
	ordenados.sort()
	var total := 0
	var lentos := 0
	var cauda := ceili(n * 0.01)
	for i in n:
		total += ordenados[i]
		if i >= n - cauda:
			lentos += ordenados[i]
	var grafico := ""
	for i in range(mini(n, 48), 0, -1):
		var tempo := amostras[posmod(pos - i, N)]
		grafico += "▁▂▃▄▅▆▇█"[clampi(int(tempo / 8333.0), 0, 7)]
	return "FPS %.1f  Ø %.1f  min %.1f  1%% low %.1f  %.1f ms\n%s\n" % [
		1e6 / dt, 1e6 * n / total, 1e6 / ordenados[-1], 1e6 * cauda / lentos, dt / 1e3, grafico]


func sistemas(loja: Loja) -> String:
	var rs := RenderingServer
	var desenho := "DC / prim / obj / VRAM / tex MB   N/D"
	if DisplayServer.get_name() != "headless":
		var video := rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED)
		var tex := rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED)
		desenho = "DC %d  prim %d  obj %d  VRAM %s  tex %s MB" % [
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			str(roundi(video / 1048576.0)) if video else "N/D", str(roundi(tex / 1048576.0)) if tex else "N/D"]
	var rua := ""
	if is_instance_valid(loja.vida) and loja.vida.ativa() and loja.vida.montada():
		var v := loja.vida
		rua = "  %s %.2f ms\n%s · cull %d  pool %d/%d" % [Dados.t("perf_rua"), v.custo_us / 1000.0,
			Dados.t("perf_rua"), v.descartados, v.multidao.desenhados, v.multidao.capacidade]
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var fis := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var ram := OS.get_static_memory_usage()
	return desenho + "\nNPC %d  RAM %s MB  3D %d%%  FPS cap %d\nprocess %.2f ms  physics %.2f ms%s\nGPU ms / vertices / mat / tex #   N/D" % [
		loja.clientes.size() + loja.funcionarios_nos.size(), str(roundi(ram / 1048576.0)) if ram else "N/D",
		roundi(loja.get_viewport().scaling_3d_scale * 100), Engine.max_fps, proc, fis, rua]
