"""Equipamentos da manicure (lixadeira, coletor de pó) e os textos da cabine, do alongamento e do escalda-pés. Quem chama é o salao.py."""


def montar(R):
    R.enfeite("carrinho_lixadeira", [.5, .9, .42], 340, ("Lixadeira com brocas", "Electric nail drill", "Torno de uñas"), 6, nivel=12)
    R.enfeite("coletor_coluna", [.62, 1.1, .44], 260, ("Coletor de pó", "Dust collector", "Colector de polvo"), 4, nivel=13)

    def grupo(prefixo, d):
        for k, v in d.items():
            R.texto(prefixo + k, v)

    grupo("un_f_", {"lixadeira": ("Lixadeira", "Nail drill", "Torno")})
    grupo("un_broca_", {"cone": ("Cone: alisar", "Cone: smooth", "Cono: alisar"), "bola": ("Bolinha: cutícula", "Ball: cuticle", "Bolita: cutícula"),
                        "lixa": ("Cilindro: ponta", "Barrel: tip", "Cilindro: punta"), "feltro": ("Feltro: brilho", "Felt: shine", "Fieltro: brillo")})
    grupo("un_mat_", {"construtor": ("Gel construtor", "Builder gel", "Gel constructor"), "polygel": ("Polygel", "Polygel", "Polygel"), "fibra": ("Fibra", "Fiberglass", "Fibra")})
    grupo("un_tec_", {"molde": ("No molde", "Sculpted", "Con molde"), "tip": ("Com tip", "With tip", "Con tip")})
    grupo("un_uso_", {"construtor": ("Bem natural (gel)", "Natural look (gel)", "Bien natural (gel)"), "polygel": ("Leve (polygel)", "Light (polygel)", "Ligera (polygel)"), "fibra": ("Aguenta tudo (fibra)", "Tough (fiberglass)", "Aguanta todo (fibra)")})
    grupo("un_luz_", {"30": ("30 s · gel comum", "30 s · regular gel", "30 s · gel común"), "60": ("60 s · polygel", "60 s · polygel", "60 s · polygel"), "99": ("99 s · construtor e fibra", "99 s · builder, fiber", "99 s · constructor y fibra")})
    grupo("un_q_", {"material": ("Material certo", "Right material", "Material correcto"), "molho": ("Pés de molho", "Foot soak", "Pies en remojo")})
    grupo("un_essencia_", {"": ("Pés de molho", "Foot soak", "Pies en remojo"), "lavanda": ("Molho de lavanda", "Lavender soak", "Remojo de lavanda"), "menta": ("Molho de menta", "Mint soak", "Remojo de menta"), "camomila": ("Molho de camomila", "Chamomile soak", "Remojo de manzanilla")})
    grupo("un_passo_", {
        "alongar": ("{mat}: no molde, puxe a ponta até a linha; com tip, um toque cola.", "{mat}: on the form, pull the tip to the line; with a tip, one tap sticks it.", "{mat}: con molde, estira hasta la línea; con tip, basta un toque."),
        "alisar": ("Lixe o meio da unha até sumir a emenda e as ondas.", "File the middle of the nail until the seam and ripples are gone.", "Lima el medio de la uña hasta que no se vean la unión ni las ondas."),
        "limpar_po": ("Ficou pó de lixa: passe a esponja antes de pintar.", "File dust left behind: sponge it off before painting.", "Quedó polvo de lima: pasa la esponja antes de pintar."),
        "polir": ("Amarelou: o feltro devolve o brilho.", "It yellowed: the felt bit brings the shine back.", "Se puso amarilla: el fieltro devuelve el brillo."),
        "cabine": ("Mão na cabine. Esse material pede {seg} segundos.", "Hand under the lamp. This material needs {seg} seconds.", "Mano en la lámpara. Este material pide {seg} segundos."),
        "spa": ("Primeiro, os pés na água.", "First, feet in the water.", "Primero, los pies al agua.")})
    grupo("un_", {
        "tirar_ja": ("Tirar a mão já", "Take it out now", "Sacar la mano ya"),
        "grudando": ("Ainda está grudando! Faltou luz.", "Still sticky! It needed more light.", "¡Todavía está pegajosa! Le faltó luz."),
        "luz_quente": ("Ai, está esquentando!", "Ouch, it's getting hot!", "¡Ay, está quemando!"),
        "amarelou": ("Passou do tempo: o gel amarelou. Removedor e gel novo resolvem.", "Too long: the gel turned yellow. Remover and fresh gel will fix it.", "Se pasó de tiempo: el gel se puso amarillo. Quitaesmalte y gel nuevo lo arreglan."),
        "esquentando": ("Está esquentando... não pare no lugar!", "It's getting warm... keep moving!", "Se está calentando... ¡no te quedes quieto!"),
        "esquentou": ("Ai! Queimou!", "Ouch! That burned!", "¡Ay! ¡Quemó!")})
    grupo("spa_f_", {"quente": ("Água quente (segure)", "Hot water (hold)", "Agua caliente (mantén)"), "fria": ("Água fria (segure)", "Cold water (hold)", "Agua fría (mantén)"), "sais": ("Sais", "Salts", "Sales"), "pes": ("Pés na água", "Feet in the water", "Pies al agua"),
                     "hidro": ("Hidromassagem", "Jets", "Hidromasaje"), "toalha": ("Toalha", "Towel", "Toalla")})
    grupo("spa_sal_", {"lavanda": ("Lavanda", "Lavender", "Lavanda"), "menta": ("Menta", "Mint", "Menta"), "camomila": ("Camomila", "Chamomile", "Manzanilla")})
    grupo("spa_passo_", {
        "agua": ("Segure as torneiras: bacia cheia e ponteiro no verde.", "Hold the taps: full basin, pointer in the green.", "Mantén los grifos: la tina llena y la aguja en lo verde."),
        "sais": ("Sais de {sal}: pegue a colher e salpique na água.", "{sal} salts: take the spoon and sprinkle over the water.", "Sales de {sal}: toma la cuchara y espolvorea sobre el agua."),
        "pes": ("Água no ponto. Mergulhe os pés.", "The water is just right. Feet in!", "El agua está a punto. ¡Los pies adentro!"),
        "hidro": ("Ligue a hidromassagem: amolece mais depressa.", "Turn on the jets: the skin softens faster.", "Enciende el hidromasaje: ablanda más rápido."),
        "espera": ("A pele está amolecendo. Tire antes de enrugar.", "The skin is softening. Take them out before it wrinkles.", "La piel se está ablandando. Sácalos antes de que se arrugue."),
        "tirar": ("Pele macia! Tire os pés da água.", "Soft skin! Take the feet out.", "¡Piel suave! Saca los pies del agua."),
        "toalha": ("Enxugue com a toalha.", "Dry with the towel.", "Seca con la toalla."),
        "fim": ("Pés macios e secos. Agora, as unhas.", "Soft, dry feet. Now the nails.", "Pies suaves y secos. Ahora, las uñas."),
        "livre": ("O escalda-pés é seu: água, sais e tempo.", "The soak is yours: water, salts and timing.", "El baño de pies es tuyo: agua, sales y tiempo.")})
    grupo("spa_", {
        "bt_unhas": ("Ir pras unhas", "On to the nails", "Ir a las uñas"),
        "sem_agua": ("Falta água na bacia!", "The basin needs water!", "¡Falta agua en la tina!"),
        "ja_tem_sal": ("Já tem outro sal na água!", "There's another salt in already!", "¡Ya hay otra sal en el agua!"),
        "pelando": ("AI! Está pelando!", "OUCH! It's scalding!", "¡AY! ¡Está hirviendo!"),
        "gelada": ("Brrr... que água gelada!", "Brrr... that's freezing!", "Brrr... ¡qué agua helada!"),
        "que_delicia": ("Aaah... que delícia.", "Aaah... lovely.", "Aaah... qué delicia."),
        "macio": ("Até o calo relaxou.", "Even my calluses relaxed.", "Hasta los callos se relajaron."),
        "enrugou": ("Meu pé virou uva-passa!", "My feet turned into raisins!", "¡Mis pies parecen pasas!")})
