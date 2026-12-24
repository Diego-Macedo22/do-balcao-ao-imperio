class_name SonsGerados
extends RefCounted
## Som pra quem tem o próprio player (caminhão, caixa caindo). Antes eram feitos aqui no código; agora todos
## saem de fontes_audio/ e este nome ficou só pra não quebrar quem chama.


static func som(id: String) -> AudioStream:
	var s := Som.som(id)
	if s == null:
		Visuais._marcar_faltando(Visuais.caminho("sfx", id), "sfx")
	return s
