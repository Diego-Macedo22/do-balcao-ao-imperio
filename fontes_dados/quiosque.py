"""Gera data/quiosque.json: cozinha de praia, bar (com e sem álcool), móveis e preços do quiosque. Rodar: python3 fontes_dados/quiosque.py"""
import copy, json, os

FOGO, OLEO, BRASA, BAR = "fogareiro_praia", "tacho_praia", "brasa_praia", "bar_praia"


def ing(est, nivel, custo, un, cor, modelo, tam, **k):
    return dict(estacoes=est, nivel=nivel, preco_liberar=k.pop("liberar", 0), custo_caixa=custo, unidades_caixa=un, cor=cor, modelo=modelo, tam=tam, **k)


ingredientes = {
    "camarao_casca": ing([FOGO], 1, 66, 10, "#F0A07E", "camarao_casca", [0.13, 0.03, 0.05]),
    "alho": ing([FOGO], 1, 9, 20, "#F6F0DC", "alho_monte", [0.05, 0.02, 0.04]),
    "linguica_fina": ing([FOGO], 1, 40, 12, "#A8432E", "linguica", [0.14, 0.03, 0.03]),
    "farinha_mandioca": ing([FOGO], 1, 12, 20, "#EBCB7A", "farofa_monte", [0.08, 0.03, 0.07]),
    "carne_sol": ing([FOGO], 3, 72, 10, "#8E3A2B", "carne_sol_bloco", [0.19, 0.045, 0.07]),
    "mandioca": ing([FOGO, OLEO], 2, 14, 14, "#F3E2A9", "mandioca_frita_monte", [0.09, 0.035, 0.07]),
    "file_peixe": ing([FOGO, OLEO], 2, 60, 10, "#F3E3D3", "peixe_branco_bloco", [0.19, 0.045, 0.07], pescado=True),
    "peixe_inteiro": ing([OLEO], 3, 78, 8, "#9DB4BD", "peixe_inteiro", [0.22, 0.05, 0.08], pescado=True),
    "queijo_espeto": ing([BRASA], 2, 34, 12, "#F6E3A6", "queijo_espeto_cru", [0.2, 0.03, 0.03]),
    "camarao_espeto": ing([BRASA], 4, 74, 9, "#F0A07E", "camarao_espeto_cru", [0.2, 0.03, 0.04]),
    "coco_verde": ing([BAR], 1, 32, 12, "#6DA544", "coco_verde", [0.13, 0.14, 0.13]),
    "gelo": ing([BAR], 1, 8, 30, "#DDF2FA", "gelo_cubo", [0.028, 0.028, 0.028]),
    "hortela": ing([BAR], 1, 8, 20, "#4F9A3F", "hortela_ramo", [0.05, 0.03, 0.05]),
    "maracuja": ing([BAR], 1, 20, 14, "#F2B632", "maracuja_metade", [0.07, 0.035, 0.07]),
    "leite_coco_praia": ing([BAR], 2, 24, 12, "#FBF6EA", "leite_coco_garrafinha", [0.045, 0.13, 0.045]),
    "xarope_acerola": ing([BAR], 2, 18, 20, "#D8322F", "garrafa_acerola", [0.045, 0.14, 0.045]),
    "agua_gas": ing([BAR], 1, 14, 20, "#CFEAF5", "garrafa_agua_gas", [0.045, 0.14, 0.045]),
    "cachaca": ing([BAR], 1, 40, 20, "#F4E9BE", "garrafa_cachaca", [0.045, 0.15, 0.045], alcool=True),
    "barril_chope": ing([BAR], 2, 96, 24, "#E3A72B", "barril_chope", [0.12, 0.14, 0.12], alcool=True),
    "barril_mate": ing([BAR], 2, 58, 24, "#7A3E16", "barril_mate", [0.12, 0.14, 0.12]),
    "milho_espeto": ing([BRASA], 2, 26, 14, "#F0B92F", "milho_espeto_cru", [0.2, 0.04, 0.04]),
    "caranguejo": ing([FOGO], 3, 72, 9, "#D9472B", "caranguejo", [0.17, 0.06, 0.15], pescado=True),
}

TRAV = {"m": "travessa_praia", "p": [0, 0, 0]}


def sobre(*l):
    return [{"m": m, "p": p, **({"g": g} if g else {}), **({"e": e} if e != 1 else {})} for m, p, g, e in l]


def petisco(est, ings, preco, peso, passos, mao, visual, cfg, tirar=(), lugares=None, base=None, **k):
    r = dict(ramo="quiosque", estacao=est, cozinha="praia", ingredientes=ings, preco=preco, peso=peso, passos=passos, louca="travessa_praia",
             base=base if base is not None else [i for i in ings if i not in tirar][:1], mao=mao, tirar=list(tirar), lugares=lugares or {}, visual=visual, cfg=cfg, **k)
    if "empratar" in passos and "empratar" not in cfg:
        cfg["empratar"] = {"cena": [TRAV] + visual, "ings": [i for i in tirar if i in r["lugares"]]}
    return r


def dose(cor="#F4E9BE", marcas=(0.62,), copo="copo_alto", cor2=None):
    """Dose medida no dosador: a linha é a mesma pra cachaça e pra água com gás."""
    return {"ing": "cachaca", "cor": cor, "cor2": cor2 or cor, "marcas": list(marcas), "copo": copo, "txt": "cachaca"}


def par(id_com, id_sem, troca, peso_sem=1, desconto=2, **k):
    """Um drink com álcool e o par dele sem: mesmo copo, mesmos gestos, outro ingrediente. Quem liga ou desliga a opção
    'bebidas com álcool' troca um pelo outro (Bebidas.aplicar); criança no balcão pede sempre o par."""
    com = drink(**copy.deepcopy(k))
    com.update(alcool=True, par=id_sem)
    texto = json.dumps(drink(**copy.deepcopy(k)))
    for a, b in troca.items():
        texto = texto.replace(json.dumps(a), json.dumps(b))
    sem = json.loads(texto)
    sem.update(par_de=id_com, peso_so=k["peso"], peso=peso_sem, preco=k["preco"] - desconto)
    return {id_com: com, id_sem: sem}


def drink(ings, preco, peso, passos, cor, cor2, cfg, enfeites, copo="copo_alto", nivel=1, **k):
    r = dict(ramo="quiosque", estacao=BAR, cozinha="bar", drink=True, alcool=False, ingredientes=ings, preco=preco, peso=peso, nivel=nivel, passos=passos, louca=copo,
             base=[ings[0]], mao=["@colher", cor], tirar=[], lugares={}, cor=cor, cor2=cor2, enfeites=enfeites,
             visual=k.pop("visual", None) or [{"m": "liq:%s:%s%s" % (cor, cor2, ":t" if copo == "copo_tropical" else ""), "p": [0, 0.012, 0]}] + enfeites, cfg=cfg, esconde=1, **k)
    if "decorar" in passos:
        cfg["decorar"] = {"copo": copo, "cor": cor, "cor2": cor2, "enfeites": enfeites}
    return r


LIMAO, HORT = [0.105, 0.02, 0.03, 30], None
e_limao = {"m": "rodela_limao", "p": [0.034, 0.142, 0], "g": 90}
e_laranja = {"m": "rodela_laranja", "p": [0.034, 0.142, 0], "g": 90}
e_abacaxi = {"m": "cunha_abacaxi", "p": [0.034, 0.138, 0]}
e_hort = {"m": "hortela_ramo", "p": [-0.012, 0.132, 0.010]}
e_guarda = {"m": "guarda_chuvinha", "p": [-0.020, 0.120, -0.014], "g": 25}
e_canudo_t = {"m": "canudo_papel", "p": [0.004, 0.052, -0.006], "g": 9}  # na taça, acima da haste
e_canudo = {"m": "canudo_papel", "p": [0.006, 0.02, -0.018], "g": 10}

receitas = {
    # --- petiscos: cada um tem o gesto dele
    "camarao_alho": petisco(FOGO, ["camarao_casca", "alho", "manteiga", "limao"], 38, 5, ["descascar", "saltear", "empratar"], ["@garfo", "camarao_alho_monte"],
        sobre(("camarao_alho_monte", [-0.01, 0.014, 0], 0, 1)),
        {"descascar": {"n": 3, "modelo": "camarao_casca", "txt": "camarao"},
         "saltear": {"modo": "wok", "itens": ["manteiga", "alho", "camarao_casca"], "saltos": 5, "vaso": "loja:wok", "comida": ["camarao_alho_monte", "camarao_alho_monte"], "txt": "camarao"}},
        ["limao"], {"limao": LIMAO}, modelos={"camarao_casca": "camarao_cru", "limao": "limao_metade"}),
    "linguica_acebolada": petisco(FOGO, ["linguica_fina", "cebola_roxa", "farinha_mandioca"], 28, 5, ["fatiar", "saltear", "empratar"], ["@garfo", "linguica_acebolada_monte"],
        sobre(("linguica_acebolada_monte", [-0.04, 0.014, 0], 0, 1)),
        {"fatiar": {"pecas": 7, "alvo": "linguica", "bloco": "linguica", "cena": [], "txt": "linguica"},
         "saltear": {"modo": "wok", "itens": ["linguica_fina", "cebola_roxa"], "saltos": 5, "vaso": "loja:wok", "comida": ["linguica_acebolada_monte", "linguica_acebolada_monte"], "txt": "linguica"}},
        ["farinha_mandioca"], {"farinha_mandioca": [0.085, 0.0, 0.014, 0]}),
    "farofa_vinagrete": petisco(FOGO, ["farinha_mandioca", "manteiga", "vinagrete"], 18, 3, ["mexer", "empratar"], ["@garfo", "farofa_monte"],
        sobre(("farofa_monte", [-0.035, 0.014, 0], 0, 1.35)),
        {"mexer": {"vaso": "loja:frigideira_grande", "raio": 0.118, "liquido": ["#F6E2A6", "#E2B24E"], "alto": 0.014, "junto": 1, "pedacos": "farofa_monte", "segundos": 5.0, "lento": 1.4, "rapido": 4.8, "txt": "farofa"}},
        ["vinagrete"], {"vinagrete": [0.08, 0.0, 0.014, 0]}, base=["farinha_mandioca", "manteiga"]),
    "farofa_peixe": petisco(FOGO, ["file_peixe", "farinha_mandioca", "cebola_roxa", "limao"], 32, 3, ["fatiar", "mexer", "empratar"], ["@garfo", "farofa_peixe_monte"],
        sobre(("farofa_peixe_monte", [-0.01, 0.014, 0], 0, 1.1)),
        {"fatiar": {"pecas": 5, "alvo": "peixe", "bloco": "peixe_branco_bloco", "cena": [], "txt": "peixe"},
         "mexer": {"vaso": "loja:frigideira_grande", "raio": 0.118, "liquido": ["#F6E2A6", "#E2B24E"], "alto": 0.014, "junto": 1, "pedacos": "farofa_peixe_monte", "segundos": 6.0, "lento": 1.0, "rapido": 3.4, "txt": "farofa_peixe"}},
        ["limao"], {"limao": LIMAO}, base=["file_peixe", "farinha_mandioca", "cebola_roxa"], modelos={"limao": "limao_metade"}),
    "carne_sol_mandioca": petisco(FOGO, ["carne_sol", "manteiga", "cebola_roxa", "mandioca"], 44, 4, ["fatiar", "saltear", "empratar"], ["@garfo", "carne_sol_monte"],
        sobre(("carne_sol_monte", [-0.05, 0.014, 0], 0, 1)),
        {"fatiar": {"pecas": 6, "alvo": "carne", "bloco": "carne_sol_bloco", "cena": [], "txt": "carne_sol"},
         "saltear": {"modo": "wok", "itens": ["manteiga", "carne_sol", "cebola_roxa"], "saltos": 6, "vaso": "loja:wok", "comida": ["carne_sol_monte", "carne_sol_monte"], "txt": "carne_sol"}},
        ["mandioca"], {"mandioca": [0.075, 0.0, 0.014, 0]}),
    "queijo_brasa": petisco(BRASA, ["queijo_espeto", "mel"], 22, 5, ["brasa", "regar"], ["queijo_espeto_pronto", 0.8],
        sobre(("queijo_espeto~", [0, 0.016, -0.03], 6, 1), ("queijo_espeto~", [0, 0.016, 0.03], -5, 1)),
        {"brasa": {"n": 2, "modelo": "queijo_espeto", "tempo": 3.4, "txt": "queijo"},
         "regar": {"ing": "mel", "cor": "#E8A21D", "raio": 0.05, "y": 0.045, "cena": ["@prato"], "modelo": "mel_pote", "txt": "mel_queijo"}}, ["mel"]),
    "camarao_brasa": petisco(BRASA, ["camarao_espeto", "limao"], 42, 3, ["brasa", "empratar"], ["camarao_espeto_pronto", 0.8],
        sobre(("camarao_espeto~", [-0.01, 0.016, -0.035], 5, 1), ("camarao_espeto~", [-0.01, 0.016, 0], -4, 1), ("camarao_espeto~", [-0.01, 0.016, 0.035], 5, 1)),
        {"brasa": {"n": 3, "modelo": "camarao_espeto", "tempo": 2.8, "txt": "camarao"}}, ["limao"], {"limao": [0.12, 0.0, 0.03, 30]}, modelos={"limao": "limao_metade"}),
    "isca_peixe": petisco(OLEO, ["file_peixe", "farinha_rosca", "limao"], 34, 5, ["fatiar", "empanar", "fritar", "empratar"], ["isca_peixe_pronto", 1.0],
        sobre(*[("isca_peixe~", [-0.05 + 0.05 * (k % 3), 0.014 + 0.012 * (k // 3), -0.02 + 0.03 * (k // 3)], 20 - 18 * k, 1) for k in range(4)]),
        {"fatiar": {"pecas": 5, "alvo": "peixe", "bloco": "peixe_branco_bloco", "cena": [], "txt": "peixe"},
         "empanar": {"n": 4, "tigelas": ["tigela_rosca"], "de": "isca_peixe_cru", "ate": ["isca_peixe_cru"], "txt": "isca"},
         "fritar": {"n": 4, "modelo": "isca_peixe", "tempo": 3.6, "margem": 2.2, "vira": 0, "raio": 0.065, "oleo": "#E3B24A", "txt": "isca"}},
        ["limao"], {"limao": LIMAO}, base=["file_peixe", "farinha_rosca"], modelos={"limao": "limao_metade"}),
    "peixe_frito": petisco(OLEO, ["peixe_inteiro", "farinha_mandioca", "vinagrete", "limao"], 52, 4, ["polvilhar", "fritar", "empratar"], ["@garfo", "peixe_frito_pronto"],
        sobre(("peixe_frito~", [0, 0.014, -0.03], 0, 1)),
        {"polvilhar": {"ing": "farinha_mandioca", "cor": "#EBCB7A", "grao": 0.003, "raio": 0.07, "y": 0.05, "cena": [{"m": "peixe_inteiro", "p": [0, 0, 0]}], "modelo": "tigela_farinha", "txt": "peixe"},
         "fritar": {"n": 1, "modelo": "peixe_frito", "tempo": 5.2, "margem": 2.6, "vira": 1, "raio": 0, "oleo": "#D9A03A", "txt": "peixe"}},
        ["vinagrete", "limao"], {"vinagrete": [-0.06, 0.055, 0.014, 0], "limao": [0.07, 0.055, 0.03, 20]}, modelos={"limao": "limao_metade"}),
    "caldinho_peixe": petisco(FOGO, ["file_peixe", "mandioca", "cheiro_verde"], 24, 4, ["fatiar", "mexer", "polvilhar"], ["@colher", "#E9A24B"],
        [{"m": "caldinho_cheio", "p": [0, 0, 0]}, "@pitadas"],
        {"fatiar": {"pecas": 6, "alvo": "peixe", "bloco": "peixe_branco_bloco", "cena": [], "txt": "peixe"},
         "mexer": {"vaso": "loja:panela_doce", "raio": 0.095, "liquido": ["#F3E2A9", "#E9A24B"], "alto": 0.055, "junto": 1, "segundos": 6.5, "lento": 1.6, "rapido": 4.4, "txt": "caldinho"},
         "polvilhar": {"ing": "cheiro_verde", "cor": "#4F9A3F", "grao": 0.0035, "raio": 0.03, "y": 0.074, "cena": [{"m": "caldinho_cheio", "p": [0, 0, 0]}], "modelo": "cheiro_verde", "txt": "caldinho"}},
        base=["file_peixe", "mandioca"]),
    "caranguejo_toc": petisco(FOGO, ["caranguejo", "vinagrete", "limao"], 48, 3, ["abafar", "martelar", "empratar"], ["@garfo", "caranguejo_pronto"],
        sobre(("caranguejo_pronto", [-0.02, 0.014, 0], 12, 0.92)),
        {"abafar": {"panela": 1, "abre": [{"m": "caranguejo_pronto", "p": [0, 0.115, 0], "e": 1.25}], "tempo": 4.6, "margem": 1.8, "alto": 0.15, "e": 1.1, "raio": 0.175, "txt": "caranguejo"},
         "martelar": {"modelo": "caranguejo_pronto", "lento": 1.35, "rapido": 0.8, "txt": "caranguejo"}},
        ["vinagrete", "limao"], {"vinagrete": [0.09, -0.03, 0.014, 0], "limao": [0.095, 0.04, 0.03, 20]}, modelos={"limao": "limao_metade"}, caldo="#E9A24B"),
    "milho_manteiga": petisco(BRASA, ["milho_espeto", "manteiga"], 16, 5, ["brasa", "pincelar"], ["milho_espeto_pronto", 0.8],
        sobre(("milho_espeto~", [-0.01, 0.016, -0.035], 8, 1), ("milho_espeto~", [-0.01, 0.016, 0.03], -6, 1)),
        {"brasa": {"n": 2, "modelo": "milho_espeto", "tempo": 3.0, "txt": "milho"}, "pincelar": {"ing": "manteiga", "modelo": "milho_espeto_pronto", "txt": "milho"}}),
    "peixe_brasa": petisco(BRASA, ["peixe_inteiro", "farinha_mandioca", "limao"], 58, 4, ["abanar", "empratar"], ["@garfo", "peixe_frito_pronto"],
        sobre(("peixe_frito~", [0, 0.014, -0.03], 0, 1.08), ("marcas_brasa", [0, 0.014, -0.03], 0, 1.08)),
        {"abanar": {"modelos": {"cru": "peixe_inteiro", "pronto": "peixe_frito_pronto", "queimado": "peixe_frito_queimado"}, "escala": 1.0, "tempo": 4.4, "txt": "peixe"}},
        ["farinha_mandioca", "limao"], {"farinha_mandioca": [-0.06, 0.055, 0.014, 0], "limao": [0.07, 0.055, 0.03, 20]}, modelos={"limao": "limao_metade", "farinha_mandioca": "farofa_monte"}),
    # --- bar: cada drink é uma combinação própria. Os que levam álcool nascem em par com o sem álcool (par() e BEBIDAS.md)
    "agua_de_coco": drink(["coco_verde"], 12, 5, ["coco"], "#EAF5E4", "#EAF5E4", {"coco": {"txt": "gelado"}}, [], copo="coco_aberto"),
    "limonada_hortela": drink(["limao", "hortela", "gelo", "agua_gas"], 14, 5, ["macerar", "decorar"], "#CFE39A", "#EEF6D2",
        {"macerar": {"itens": ["limao", "hortela"], "cor": "#A9C96B", "batidas": 6, "txt": "limao"}}, [e_limao, e_hort, e_canudo]),
    "refresco_maracuja": drink(["maracuja", "laranja", "gelo"], 15, 4, ["bater", "decorar"], "#F2B632", "#F9D36B",
        {"bater": {"itens": ["maracuja", "laranja", "gelo"], "cor": "#F2B632", "segundos": 5.0, "ritmo": 2.2, "txt": "maracuja"}}, [e_laranja, e_canudo]),
    "abacaxi_hortela": drink(["abacaxi", "hortela", "gelo", "agua_gas"], 16, 4, ["macerar", "bater", "decorar"], "#F4D85C", "#CFE08A",
        {"macerar": {"itens": ["abacaxi", "hortela"], "cor": "#E9CF55", "batidas": 7, "txt": "abacaxi"}, "bater": {"itens": ["gelo"], "cor": "#F4D85C", "segundos": 4.0, "ritmo": 2.6, "txt": "abacaxi"}}, [e_abacaxi, e_hort]),
    "por_do_sol": drink(["laranja", "xarope_acerola", "gelo", "agua_gas"], 20, 4, ["bater", "camadas_copo", "decorar"], "#E2453A", "#F7A823",
        {"bater": {"itens": ["laranja", "gelo"], "cor": "#F7A823", "segundos": 4.0, "ritmo": 2.0, "txt": "laranja"}, "camadas_copo": {"ing": "xarope_acerola", "copo": "copo_tropical", "cor": "#E2453A", "cor2": "#F7A823", "txt": "sol"}},
        [e_laranja, e_guarda], copo="copo_tropical", nivel=2),
    "brisa_maravela": drink(["leite_coco_praia", "abacaxi", "gelo"], 22, 4, ["bater", "decorar"], "#FBF3DC", "#FFE9A8",
        {"bater": {"itens": ["leite_coco_praia", "abacaxi", "gelo"], "cor": "#FBF3DC", "segundos": 6.0, "ritmo": 3.0, "txt": "brisa"}}, [e_abacaxi, e_guarda, e_canudo_t], copo="copo_tropical", nivel=3),
}
SEM = {"cachaca": "agua_gas", "#F4E9BE": "#DDF2FA"}
receitas.update(par("caipirinha", "caipirinha_sem", SEM, ings=["limao", "cachaca", "gelo"], preco=20, peso=4, passos=["macerar", "dosar", "decorar"], cor="#E3EDB4", cor2="#F1F6D6",
    cfg={"macerar": {"itens": ["limao"], "cor": "#C5DD7B", "batidas": 5, "txt": "caipirinha"}, "dosar": dose()}, enfeites=[e_limao, e_canudo]))
receitas.update(par("caipifruta", "caipifruta_sem", SEM, ings=["maracuja", "cachaca", "hortela", "gelo"], preco=22, peso=2, passos=["macerar", "dosar", "decorar"], cor="#F2C24A", cor2="#F8DE8A", nivel=2,
    cfg={"macerar": {"itens": ["maracuja", "hortela"], "cor": "#F2B632", "batidas": 6, "txt": "maracuja"}, "dosar": dose()}, enfeites=[e_hort, e_canudo]))
receitas.update(par("batida_coco", "batida_sem", SEM, ings=["leite_coco_praia", "cachaca", "gelo"], preco=24, peso=2, passos=["dosar", "bater", "decorar"], cor="#FFFDF4", cor2="#F6EEDC", nivel=2, copo="copo_tropical",
    cfg={"dosar": dose(marcas=(0.5, 0.72), copo="copo_tropical"), "bater": {"itens": ["leite_coco_praia", "gelo"], "cor": "#FFFDF4", "segundos": 5.5, "ritmo": 2.8, "txt": "coco"}}, enfeites=[e_guarda, e_canudo_t]))
receitas.update(par("chope", "mate_pressao", {"barril_chope": "barril_mate", "#E8A21D": "#7A3E16", "#F2B940": "#A85E22", "chope_pronto": "mate_pronto", "chope": "mate"}, ings=["barril_chope"], preco=14, peso=4, passos=["chope"],
    cor="#E8A21D", cor2="#F2B940", nivel=2, copo="tulipa", peso_sem=2, visual=[{"m": "chope_pronto", "p": [0, 0, 0]}], cfg={"chope": {"ing": "barril_chope", "cor": "#E8A21D", "txt": "chope"}}, enfeites=[]))
receitas["mate_pressao"]["passos"] = ["chope"]
receitas["mate_pressao"]["cfg"] = {"chope": {"ing": "barril_mate", "cor": "#7A3E16", "txt": "mate"}}
receitas.update(par("siri_smoking", "siri_sunga", SEM, ings=["limao", "cachaca", "xarope_acerola", "gelo"], preco=26, peso=2, passos=["dosar", "bater", "camadas_copo", "decorar"], cor="#D8322F", cor2="#F4F1DC", nivel=3, copo="copo_tropical",
    cfg={"dosar": dose(marcas=(0.45,), copo="copo_tropical"), "bater": {"itens": ["limao", "gelo"], "cor": "#F4F1DC", "segundos": 4.0, "ritmo": 2.4, "txt": "siri"},
         "camadas_copo": {"ing": "xarope_acerola", "copo": "copo_tropical", "cor": "#D8322F", "cor2": "#F4F1DC", "txt": "siri"}}, enfeites=[e_limao, e_guarda]))
receitas.update(par("chinelo_perdido", "chinelo_no_pe", SEM, ings=["abacaxi", "hortela", "cachaca", "gelo"], preco=28, peso=2, passos=["macerar", "dosar", "bater", "decorar"], cor="#F7DF7A", cor2="#BFE0C0", nivel=4,
    cfg={"macerar": {"itens": ["abacaxi", "hortela"], "cor": "#E9CF55", "batidas": 5, "txt": "abacaxi"}, "dosar": dose(marcas=(0.7,)),
         "bater": {"itens": ["gelo"], "cor": "#F7DF7A", "segundos": 3.5, "ritmo": 2.6, "txt": "abacaxi"}}, enfeites=[e_abacaxi, e_hort, e_canudo]))

R = {"ramos": ["quiosque"]}


def peca(cat, tam, grupo, preco, caixa, **k):
    return {"categoria": cat, "tamanho": tam, "grupo": grupo, "movel": True, "bloqueia": k.pop("bloqueia", True), "preco": preco, "caixa": caixa, **R, **k}


def estacao(id, preco):
    return peca("cozinha", [1.2, 0.9, 0.735], "cozinha", preco, "g", interagivel=True, script="estacao_chef", rotulo="obj_" + id, papel="estacao_" + id, pontos={"ponto_uso": [0, 0, 0.75]})


pecas = {
    FOGO: estacao(FOGO, 520), BAR: {**estacao(BAR, 480), "esconder": ["vidro_copo"]}, BRASA: estacao(BRASA, 700), OLEO: estacao(OLEO, 850),
    "balcao_bambu": peca("loja", [2.1, 0.7, 0.8], "salao", 260, "g", cor="#C9A46A", interagivel=False, papel="balcao", superficie=True,
                         pontos={"ponto_pedido": [0, 0, 1.1], "ponto_cliente": [0, 0, 0.9], "ponto_uso": [0, 0, -0.8]}),
    "placa_quiosque": peca("loja", [0.62, 1.15, 0.45], "salao", 0, "p", cor="#E9C98F", interagivel=True, script="placa_quiosque", rotulo="obj_placa_quiosque", papel="porta",
                           pontos={"porta_entrada": [-1.9, 0, 0]}),
    "mesa_praia": peca("loja", [0.9, 0.7, 0.9], "salao", 90, "tv", cor="#D8B27A", interagivel=False, superficie=True),
    "cadeira_praia": peca("loja", [0.52, 0.86, 0.55], "salao", 45, "p", cor="#2BA6A0", interagivel=False, assento={"altura": 0.42}, de_praia=True),
    "guarda_sol_palha": peca("loja", [2.3, 2.3, 2.3], "salao", 110, "alta", cor="#D9B36A", interagivel=False, pe=0.25, de_praia=True),
    "espreguicadeira": peca("loja", [0.66, 0.8, 1.75], "salao", 140, "g", cor="#FF7A59", interagivel=False, de_praia=True),
    "lixeira_praia": peca("loja", [0.62, 0.8, 0.62], "salao", 60, "p", cor="#2BA6A0", interagivel=True, script="lixeira_praia", rotulo="obj_lixeira_praia", papel="lixeira_praia", pontos={"ponto_uso": [0, 0, 0.7]}),
    "prancha_placa": peca("loja", [0.5, 1.9, 0.2], "decoracao", 80, "alta", cor="#FFC24B", interagivel=False),
    "varal_praia": peca("loja", [4.0, 0.3, 0.12], "decoracao", 95, "p", cor="#FFE1A0", interagivel=False, bloqueia=False),
    "mesa_peixe": peca("cozinha", [1.2, 0.9, 0.7], "cozinha", 380, "g", cor="#B9C7C9", interagivel=True, script="mesa_peixe", rotulo="obj_mesa_peixe", papel="mesa_peixe", pontos={"ponto_uso": [0, 0, 0.75]}),
    "caixa_gelo_praia": peca("cozinha", [0.9, 0.62, 0.55], "cozinha", 220, "m", cor="#2BA6A0", interagivel=True, script="caixa_gelo", rotulo="obj_caixa_gelo", papel="caixa_gelo", pontos={"ponto_uso": [0, 0, 0.7]}),
}

dados = {
    "_doc": "Quiosque de praia (fontes_dados/quiosque.py gera este arquivo). ingredientes, estacoes e receitas têm a forma de data/pratos_mundo.json e entram no mesmo lugar (Dados._juntar_praia), com ramo = quiosque. "
            "drink = feito no bar, pelo bartender. alcool = leva álcool e tem `par` (a versão sem, com `par_de` e `peso_so`): quem manda é Bebidas.alcool_liberado (BEBIDAS.md).",
    "estacoes": {FOGO: {"nivel": 1, "cor": "#2BA6A0"}, BAR: {"nivel": 1, "cor": "#FFC24B"}, BRASA: {"nivel": 2, "cor": "#FF7A59"}, OLEO: {"nivel": 2, "cor": "#2F6F7E"}},
    "ingredientes": ingredientes, "receitas": receitas, "pecas": pecas,
    "niveis": {"mesa_peixe": 1, "caixa_gelo_praia": 1, "espreguicadeira": 2, "varal_praia": 2},
    # areia limpa (PraiaLimpa) e bancada limpa (EstacaoChef.suja)
    "atividades": {"catar_lixo": {"cat": "limpeza", "xp": 3, "cheio": 20}, "cesta_praia": {"cat": "limpeza", "xp": 3, "cheio": 10}, "cesta_longe": {"cat": "limpeza", "xp": 5, "cheio": 6},
                   "praia_limpa": {"cat": "limpeza", "xp": 10, "cheio": 3}, "limpar_bancada": {"cat": "limpeza", "xp": 7, "cheio": 6}},
    "do_mundo": ["limao", "laranja", "abacaxi", "manteiga", "cebola_roxa", "farinha_rosca", "vinagrete", "mel", "cheiro_verde"],
    "serve": ["caixa_registradora", "mesa_computador", "geladeira", "lixeira", "suporte_vassoura", "pia_simples", "maquina_refrigerante", "refresqueira", "congelador", "estacao_embalagem", "placa_funcionamento"],
    "serve_grupos": ["decoracao", "plantas", "jardim"],
    "imperio": {
        "sistemas": {"praia": 4},
        "bairros": {"praia": {"fluxo": 1.3, "renda": 1.05, "m2": 10.0}},
        "portes": {"quiosque_simples": {"ramo": "quiosque", "nivel": 4, "ampliacao": 0, "preco": 0, "dias": 0, "lugares": 30, "manutencao": 9, "luz": 6, "capital": 350, "pecas": []}},
        "praias": {"praia00": {"pos": [84.0, 0.11, -73.0], "giro": 3.14159265, "preco": 2800, "area": 121, "largura": 11.0, "fundo": 11.5, "porte": "quiosque_simples"}},
    },
    "negocio": {"motor": "quiosque", "so_na_praia": True, "cor": "#2BA6A0", "nivel": 4, "icone": "prato_agua_de_coco", "cargos": ["cozinheiro", "auxiliar", "bartender", "atendente", "garcom", "gerente"],
                "compra_por_tamanho": [1.0, 1.0], "essenciais": ["cozinheiro", "atendente"], "portes": ["quiosque_simples"], "fora_grupos": ["varejo"]},
    "funcionarios": {
        "funcoes": {"bartender": {"salario_base": 27, "tempo_montar": 3.0, "tempo_passo_chef": 2.2, "tempo_anotar": 1.5}, "auxiliar": {"salario_base": 20, "tempo_repor": 1.6, "tempo_varrer": 1.7, "tempo_limpar_peixe": 4.0}},
        "atributos": {"bartender": {"preparo": 3, "precisao": 2, "velocidade": 2, "atendimento": 1}, "auxiliar": {"organizacao": 3, "velocidade": 2, "administracao": 1, "preparo": 1}},
        "rotina": {"bartender": {"prato_chef": 0.6, "lanche": 0.4}, "auxiliar": {"repor": 0.5, "varrer": 0.3, "recolher": 0.2}},
    },
    "config": {"vagas_cargo": {"bartender": [1, 2, 2], "auxiliar": [1, 1, 2]}, "nivel_funcao": {"bartender": 1, "auxiliar": 2}},
    "ramo": {
        "custo_abrir": 0, "aluguel_dia": 12, "luz_dia": 6, "estacao": FOGO, "ingredientes": [], "ingredientes_fixos": [], "cortar": [], "fritar": [],
        "fritadeira": {"tempo": 12.0, "margem": 8.0}, "acompanhamentos": {"fritas": {"preco": 0, "chance": 0.0}, "bebida": {"preco": 6, "precos": {}, "chance": 0.45}, "combo": {"desconto": 0.0, "gorjeta": 1.0}},
        "capacidade_estacao": 20, "estoque_inicial_estacao": {"camarao_casca": 8, "alho": 10, "manteiga": 10, "limao": 12, "linguica_fina": 8, "cebola_roxa": 10, "farinha_mandioca": 12, "vinagrete": 10,
                                                           "coco_verde": 10, "gelo": 16, "hortela": 10, "maracuja": 8, "laranja": 10, "agua_gas": 14, "abacaxi": 8, "cachaca": 12},
        "estoque_inicial_reserva": {"camarao_casca": 1, "linguica_fina": 1, "coco_verde": 1}, "chapa": {"lado": 15.0, "margem": 14.0}, "fogao": {"lado": 12.0, "margem": 9.0},
        "cardapio": {}, "extras": {"chance": 0.0, "itens": {}}, "chef": {"passos": {}, "lugares": {}}},
}
aqui = os.path.join(os.path.dirname(__file__), "..", "data", "quiosque.json")
json.dump(dados, open(aqui, "w", encoding="utf-8"), ensure_ascii=False, indent=1)

P = lambda id, x, z, **k: {"id": id, "pos": [x, k.pop("y", 0), z], **k}
mesas = [(-3.7, 3.1), (3.7, 3.1), (-3.7, 5.7)]


def conjuntos(lista):
    return [p for x, z in lista for p in (P("guarda_sol_palha", x + 0.75, z - 0.1), P("mesa_praia", x, z), P("cadeira_praia", x - 0.32, z - 0.78), P("cadeira_praia", x + 0.32, z - 0.78))]


ampliacoes = [
    {"lote": {"x": [-5.5, 5.5], "z": [-4.5, 7.0]}},
    {"lote": {"x": [-8.6, 5.5], "z": [-4.5, 7.0]}, "nivel": 6, "preco": 2600, "texto": "quiosque_ampliar_deck", "aviso": "quiosque_ampliou_deck",
     "pecas": conjuntos([(-7.2, 1.2), (-7.2, 3.6), (-7.2, 6.0)])},
    {"lote": {"x": [-8.6, 9.0], "z": [-4.5, 7.0]}, "nivel": 9, "preco": 5200, "texto": "quiosque_ampliar_bar", "aviso": "quiosque_ampliou_bar",
     "pecas": [P(BAR, 7.0, -3.4), P("balcao_bambu", 7.0, 0)] + conjuntos([(6.6, 3.1), (6.6, 5.7)])},
]
layout = {
    "_doc": "Quiosque na areia (LojaQuiosque): sem paredes nem teto de alvenaria. Cadeira com giro 0 olha pra +Z, que é o MAR.",
    "versao": 1, "lote": {"x": [-5.5, 5.5], "z": [-4.5, 7.0]}, "rua": {"x": [-10.0, 10.0], "z": [7.0, 13.0], "nascer": [0, 0, 11.0]}, "aberta": True, "frente_viva": 1, "cozinha_completa": True,
    "pecas": [P("placa_quiosque", 1.9, 6.7), P("balcao_bambu", -2.1, 0), P("balcao_bambu", 0, 0), P("balcao_bambu", 2.1, 0), P("caixa_registradora", 2.4, 0, y=0.7),
              P("mesa_computador", 3.95, -3.65), P("geladeira", -4.2, -3.6), P(FOGO, -2.6, -3.6), P(BAR, -1.0, -3.6), P("pia_simples", 0.6, -3.6), P("lixeira", 1.8, -3.7), P("suporte_vassoura", 2.7, -3.7)]
    + conjuntos(mesas)
    + [P("prancha_placa", 4.9, 0.9), P("lixeira_praia", 1.6, 4.2)],
    "ampliacoes": ampliacoes,
}
json.dump(layout, open(os.path.join(os.path.dirname(aqui), "layouts", "quiosque.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)

