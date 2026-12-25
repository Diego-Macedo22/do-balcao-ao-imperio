class_name TelaElevador
extends TelaBase
## O painel de botões da cabine: um por andar, do mais alto pro térreo.

var elevador: Elevador


func montar() -> void:
	titulo.text = Dados.t("peca_elevador")
	conteudo.custom_minimum_size.x = 320
	for k in range(elevador.paradas - 1, -1, -1):
		var b := AppKit.botao(conteudo, Dados.t("elevador_terreo") if k == 0 else Dados.t("elevador_andar", {"n": k + 1}), func():
			loja.fechar_tela()
			elevador.ir(k), Tema.DESTAQUE if k == elevador.andar else Tema.CREME, Vector2(300, 72), 26)
		b.name = "Andar%d" % k
		b.disabled = k == elevador.andar
