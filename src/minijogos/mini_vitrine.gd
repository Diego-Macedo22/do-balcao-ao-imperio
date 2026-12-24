class_name MiniVitrine
extends MiniJogo
## Não é jogo: a câmera olha a estação enquanto o jogador escolhe o prato ou pega o que ficou pronto.

var pronto := false


func plano() -> float:
	return 0.8


func vista() -> Array:
	return [EstacaoChef.PRATO + Vector3(0, 0.55, 0.5), EstacaoChef.PRATO + Vector3(0, 0.03, 0), 40.0] if pronto \
		else [Vector3(0, 1.75, 1.0), Vector3(0, 0.72, 0.06), 48.0]


func titulo() -> String:
	return Dados.t("chef_pronto") if pronto else Dados.t("chef_escolha")


func dica() -> String:
	return Dados.nome_receita(movel.preparo["receita"]) if pronto and not movel.preparo.is_empty() else Dados.t("chef_escolha_dica")
