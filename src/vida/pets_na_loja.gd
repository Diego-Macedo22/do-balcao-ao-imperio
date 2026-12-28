class_name PetsNaLoja
extends RefCounted
## Cantinho pet: com um pote de água na loja, o cachorro do freguês entra junto e bebe. Sem ele, o cachorro espera do lado
## da porta; não é obrigatório nem dá bônus à toa: quem espera melhor é só o dono do cachorro que bebeu água de verdade.

const POTE := "bebedouro_pet"
const ALIVIO := 0.12  # da paciência, uma vez por visita


static func pote(loja: Loja) -> ObjetoLoja:
	for o in loja.pecas:
		if is_instance_valid(o) and (o as ObjetoLoja).id_peca == POTE and (o as ObjetoLoja).global_position.y < 1.0:
			return o
	return null


static func aceita(loja: Loja) -> bool:
	return pote(loja) != null


static func bebeu(loja: Loja, c: Cliente) -> void:
	c.paciencia = minf(c.paciencia + c.paciencia_max * ALIVIO, c.paciencia_max)
	c.falar(Dados.t("vida_pet_bebeu_%d" % (1 + absi(c.numero) % 2)), 2.5)
