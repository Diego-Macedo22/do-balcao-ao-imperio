class_name EspelhoLoja
extends ObjetoLoja
## Espelho de parede: tocar abre o guarda-roupa.


func acao(j: Jogador) -> String:
	return Dados.t("acao_guarda_roupa") if j.mao_vazia() else ""


func interagir(_j: Jogador) -> void:
	loja.abrir_guarda_roupa()
