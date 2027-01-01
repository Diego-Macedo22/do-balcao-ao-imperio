class_name CmdEncontro
extends RefCounted
## Mod Menu: um encontro de cada jogo agora mesmo, com as mesas já montadas e a turma entrando (não precisa da arena).


static func comandos(loja: Loja) -> Array:
	return [{"id": "encontro", "cat": "eventos", "icone": "estrela", "nome": "lab_encontro", "fecha": true, "se": Jogo.ramo == "geek", "opcoes": func():
		return Encontro.TIPOS.keys().map(func(t): return [Encontro.nome(t), "estrela", func(): agora(loja, t)])}]


static func agora(loja: Loja, tipo: String, lugares := 8) -> EncontroVivo:
	var v := EncontroVivo.atual(loja)
	if v != null:
		v.cancelar()
	Encontro.estado()["marcado"] = {"tipo": tipo, "dia": Jogo.dia, "marcou": Jogo.dia - 1, "lugares": lugares, "inscricao": 10, "premio": "trofeu", "divulga": "som", "sorte": 2.0, "tema": "bichos"}
	if Jogo.fase != "aberta":
		loja.abrir_loja()
	loja.tempo_dia = minf(loja.tempo_dia, Ritmo.duracao_dia() * 0.3)
	v = EncontroVivo.abrir(loja)
	for x in v.mesas:
		x.montar()
	v.comecar()
	return v
