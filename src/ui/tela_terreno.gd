class_name TelaTerreno
extends TelaBase
## A corretora na placa do lote: a mesma ficha do aplicativo de imóveis, aberta no próprio terreno.

var id := ""
var _corpo: VBoxContainer


static func abrir(p_loja: Loja, p_id: String) -> void:
	var t := TelaTerreno.new()
	t.id = p_id
	p_loja.abrir_tela(t)


func montar() -> void:
	titulo.text = Dados.t("imovel_corretora")
	_corpo = AppKit.coluna(conteudo, 8)
	_corpo.custom_minimum_size.x = 560
	refazer()


func refazer() -> void:
	for f in _corpo.get_children():
		_corpo.remove_child(f)
		f.queue_free()
	var saldo := AppKit.rot(Dados.t("imovel_saldo", {"v": Dados.reais(Banco.disponivel())}), 18, Tema.fraco(0.75))
	_corpo.add_child(saldo)
	PainelImovel.montar(_corpo, id, loja, refazer)
