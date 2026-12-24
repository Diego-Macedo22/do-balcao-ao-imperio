#!/usr/bin/env python3
"""Modelo da economia de "Do Balcão ao Império" (Agente 6). Lê os JSONs do repo; não altera nada.
  python3 economia.py              tabela dos 3 perfis, compras e cenários
  python3 economia.py --validar    compara as fórmulas daqui com economia_codigo.json (saída do jogo rodando)
  python3 economia.py --ajustes    antes x depois com o pacote proposto em 06_economia.md
  python3 economia.py --compras | --cenarios   payback das compras | preço, reputação, equipe e sensibilidade (1 min cada)
Os testes das cartas da lousa, fiado e faixas estão em economia_testes/ (rodar de dentro da pasta com PYTHONPATH=..).
Tudo que é número do jogo vem de data/*.json. O que é HIPÓTESE (segundos de mão por perfil, erros) está em PERFIS."""
import json, math, os, random, sys
from statistics import mean
AQUI = os.path.dirname(os.path.abspath(__file__))
REPO = "/home/user/do-balcao-ao-imperio"
J = lambda n: json.load(open(f"{REPO}/data/{n}.json", encoding="utf-8"))
CFG, RAMO, PROG, PROD = J("config"), J("ramos")["lanchonete"], J("progressao"), J("produtos")
FUNC, CLI, CONS, LAY = J("funcionarios"), J("clientes"), J("construcao"), J("layouts/lanchonete")
CARD, PECAS = RAMO["cardapio"], CONS["pecas"]
snap = lambda v, p=0.5: math.floor(v / p + 0.5) * p

# --- Fórmulas do código (arquivo:linha do repo) ------------------------------------------------
def preco_receita(r, mult, extra=None): return snap((extra or CARD[r]["preco"]) * mult)            # jogo.gd:199
def nota_final(n, e): return max(0.0, min(5.0, n * 0.75 + 1.25 * max(0, min(1, e))))              # pedido.gd:232
def pagamento(preco, nota, e, gm):                                                                # pedido.gd:238
    if nota < 1.5: return False, 0.0, 0.0
    f = nota_final(nota, e)
    g = preco * 0.25 * ((f - 3) / 2) * gm * (0.5 + 0.5 * max(0, min(1, e))) if f > 3.5 else 0.0
    return True, preco, snap(g)
def intervalo(rep, mult, dia, ex=1.6):                                                            # jogo.gd:312
    c = CFG["calma_primeiros_dias"]
    return CFG["intervalo_cliente_segundos"] * mult ** ex / (0.55 + rep / 5 * 0.9) * (c[dia - 1] if dia <= len(c) else 1.0)
def max_clientes(dia):                                                                            # jogo.gd:326
    l = CFG["max_clientes_primeiros_dias"]; return l[dia - 1] if dia <= len(l) else CFG["max_clientes_na_loja"]
def nivel_de(xp): return max(i + 1 for i, n in enumerate(PROG["niveis"]) if xp >= n)              # jogo.gd:388
def meta(nv): m = PROG["meta_atendidos"]; return min(m["base"] + m["por_nivel"] * (nv - 1), m["maximo"])  # jogo.gd:586
def estrelas(p): return 5 * (1 - math.exp(-p / CONS["charme"]["escala"]))                         # charme.gd:45
def charme_pontos(ids, pint=0, piso=0):                                                           # charme.gd:25
    t, v = 0.0, {}
    for i in ids:
        c = PECAS[i]; p = c.get("charme", math.sqrt(c["preco"]) if c.get("grupo") == "decoracao" and "preco" in c else 0)
        if p: t += p * 0.5 ** v.get(i, 0); v[i] = v.get(i, 0) + 1
    return t + pint + piso
def custo_un(i): return PROD[i]["custo_caixa"] / PROD[i]["unidades_caixa"]
def custo_receita(ings):  # balde: 1 unidade de asinha = porção de 4 (fritadeira.gd:525)
    return sum(custo_un(i) for i in ings if i != "asinha") + (custo_un("asinha") if "asinha" in ings else 0)
def chances_entrega(faixa, nv):                                                                   # delivery.gd:300
    d = CFG["delivery"]; a, p, t = d["chances"][faixa]
    x = min(d["melhora_nivel"] * (nv - 1) * d["fator_distancia"][faixa], max(t - d["atraso_min"], 0)); return a + x / 2, p + x / 2, t - x

# --- HIPÓTESES: segundos de mão por pedido e erros. Base: distâncias da loja inicial (chapa-bancada 1,9 m,
# bancada-balcão ~5 m, jogador 3,6 m/s), corte do pão 1,15 s, câmera da bancada 0,45 s ---------
PERFIS = {
 "iniciante": dict(anotar=8, fogo=11, entregar=9, caixa=6, louca=6, limpar=3, ing=3.8, corte=4, fritas=14, bebida=7, extra=5, pizza=30,
    paralelo=0.50, p_erro=0.30, p_queima=0.14, p_torto=0.35, perda=0.12, suj=1.6, prato=1.5, piso=0.72, taxa=0.025),
 "bom": dict(anotar=4, fogo=6.5, entregar=5, caixa=3, louca=4, limpar=1.5, ing=2.0, corte=2, fritas=9, bebida=4.5, extra=3, pizza=18,
    paralelo=0.85, p_erro=0.08, p_queima=0.04, p_torto=0.12, perda=0.05, suj=0.4, prato=0.3, piso=0.85, taxa=0.015),
 "excelente": dict(anotar=2.5, fogo=4, entregar=3, caixa=2, louca=2.5, limpar=1, ing=1.2, corte=1.5, fritas=6, bebida=3, extra=2, pizza=12,
    paralelo=1.0, p_erro=0.01, p_queima=0.01, p_torto=0.03, perda=0.02, suj=0, prato=0, piso=0.90, taxa=0.01)}
COZINHEIRO_S = 35.0   # medido no jogo rodando (11 pedidos em ~383 s; no nível 10, ~362 s): um pedido por vez
SABORES_REFRI = 4

class Loja:
    def __init__(s, aj):
        s.aj = aj; s.dia = 1; s.din = float(CFG["dinheiro_inicial"]); s.rep = CFG["reputacao_inicial"]; s.xp = 0
        s.lib = [i for i in RAMO["ingredientes"] if PROG["ingredientes"][i]["nivel"] <= 1 and PROG["ingredientes"][i]["preco_liberar"] == 0]
        s.eq, s.mov, s.dec, s.equipe, s.lugares = {"cubas_p"}, set(), [], {}, 4
        s.est = {i: 0 for i in PROD}
        for k in ("estoque_inicial_estacao", "estoque_inicial_reserva"):
            for i, n in RAMO[k].items(): s.est[i] += n * (PROD[i]["unidades_caixa"] if "reserva" in k else 1)
        s.ampl = 0; s.viradas = {}; s.gasto_mel = 0.0
    @property
    def nv(s): return nivel_de(s.xp)
    def ef(s, k, p):
        v = [PROG["equipamentos"][e]["efeito"][k] for e in s.eq if k in PROG["equipamentos"][e]["efeito"]]; return max(v) if v else p
    def em_uso(s):                                                                                # jogo.gd:536-570
        fora, mol, piz = PROG["fora_das_cubas"], PROG["molhos"], PROG["da_pizza"]
        cub = [i for i in s.lib if i not in fora and i not in mol and i not in piz][: int(s.ef("cubas", 6))]
        return {i for i in s.lib if i in fora or i in mol or i in piz or i in cub}
    def receitas(s):
        u = s.em_uso(); piz = {"forno_cupula", "bancada_massa"} <= s.mov
        fogo = any(m.startswith("fogao") for m in s.mov)
        return {r: c for r, c in CARD.items() if (not s.aj.get("menu") or r in s.aj["menu"]) and all(i in u for i in c["ingredientes"]) and (piz or c.get("prato") != "pizza")
                and (fogo or not {"frango", "linguica", "salsicha"} & set(c["ingredientes"]))}
    def aluguel(s):
        base = RAMO["aluguel_dia"] + RAMO["luz_dia"]
        if s.aj.get("aluguel"): base += s.aj["aluguel"][s.ampl] + s.aj["luz_nivel"] * max(0, s.nv - 3)
        return base
    def salarios(s): return sum(s.equipe.values())

def base_int(L):
    """segundos-base entre clientes: hoje 13 fixo; proposta: (começo, quanto cai por nível)"""
    b = L.aj.get("base", CFG["intervalo_cliente_segundos"])
    return b[0] - b[1] * (L.nv - 1) if isinstance(b, tuple) else b
def comprar(L, i, reg):
    c = PROD[i]["custo_caixa"]
    if L.din < c: return False
    L.din -= c; reg["compras"] += c; L.est[i] += PROD[i]["unidades_caixa"]; return True

def simula_dia(L, P, rng, mult, reg):
    d, dur = L.dia, CFG["duracao_dia_segundos"]
    aprende = max(P["piso"], 1 - P["taxa"] * (d - 1))
    ev, fr = "", CFG["eventos"]; recs = L.receitas()
    if L.aj.get("evento") is not None: ev = L.aj["evento"]
    elif d >= fr["dia"] and rng.random() < fr["chance"]: ev = rng.choice(["critico", "rush", "chuva", "festival"])
    festa = rng.choice(list(recs)) if ev == "festival" else ""
    jog = rng.choice(["promocao", "boato", "fechado", "normal"]) if d > CFG["rival"]["dia"] else ""
    miv = CFG["rival"]["intervalo"].get(jog, 1.0) * (fr["chuva_intervalo"] if ev == "chuva" else 1.0)
    e_ch = estrelas(charme_pontos(L.dec)); loc = 1 + min(charme_pontos(L.dec) / 4 / 30, 1) * 0.2
    pac_m = (1 + 0.04 * e_ch) * (fr["chuva_paciencia"] if ev == "chuva" else 1) * CFG["rival"]["paciencia"].get(jog, 1) / mult ** 1.2
    beb = "maquina_refrigerante" in L.mov or "maquina_cafe" in L.mov
    precos_b = [6] * SABORES_REFRI * ("maquina_refrigerante" in L.mov) + [5] * ("maquina_cafe" in L.mov) + [10] * ("liquidificador" in L.mov)
    itens = RAMO["extras"]["itens"]; ext = [v["preco"] for v in itens.values() if v["estacao"] in L.mov]
    n_ext = len({v["estacao"] for v in itens.values() if v["estacao"] in L.mov}); n_beb = len(L.mov & {"maquina_refrigerante", "maquina_cafe", "liquidificador"})
    ch_ext = L.aj["extras"][n_ext] if L.aj.get("extras") else RAMO["extras"]["chance"]; ch_beb = L.aj["bebidas"][n_beb] if L.aj.get("bebidas") else RAMO["acompanhamentos"]["bebida"]["chance"]
    leva = L.aj.get("leva", 1.0); ch_ext *= leva; ch_beb *= leva; ch_fri = RAMO["acompanhamentos"]["fritas"]["chance"] * leva
    tipos = CLI["tipos"]; tw = [t["peso"] * L.aj.get("pesos", {}).get(k, 1) for k, t in tipos.items()]
    cook, eq = "cozinheiro" in L.equipe, L.equipe
    aj = L.aj; ex = aj.get("exp_preco", 1.6); miv *= aj.get("boca", 1.0) * (base_int(L) / 13 if d > 3 else 1); cab = max_clientes(d) + (aj["lugares"][L.ampl] if aj.get("lugares") and d > 3 else 0); S_coz = aj.get("coz", COZINHEIRO_S)
    justo = 0.95 + 0.05 * L.rep
    pedidos, t = [], 2.0                       # (chegada, delivery?)
    while t < dur:
        pedidos.append((t, False))
        rush = ev == "rush" and fr["rush_janela"][0] <= t / dur <= fr["rush_janela"][1]
        t += intervalo(L.rep, mult, d, ex) * miv * (0.5 if rush else 1) * rng.uniform(0.8, 1.2)
    if "entregador" in eq:
        t = CFG["delivery"]["primeiro"]
        while t < dur: pedidos.append((t, True)); t += rng.uniform(*CFG["delivery"]["intervalo"]) * (fr["chuva_delivery"] if ev == "chuva" else 1)
    pedidos.sort(); livre, livre_c, moto = 0.0, 0.0, 0.0; saidas, senta, espera_del = [], [], []
    for (ch, deliv) in pedidos:
        na_janela = ev == "rush" and fr["rush_janela"][0] <= ch / dur <= fr["rush_janela"][1]
        if not deliv and sum(1 for x in saidas if x > ch) >= cab + (aj.get("rush_lugar", 0) if na_janela else 0): reg["cheio"] += 1; continue
        if deliv and sum(1 for x in espera_del if x > ch) >= CFG["delivery"]["max_ativos"]: continue
        tipo = rng.choices(list(tipos.values()), tw)[0]; exig = tipo["gorjeta_mult"] == 1.8
        r = festa if festa and rng.random() < fr["festival_chance"] and not deliv else rng.choices(list(recs), [c["peso"] for c in recs.values()])[0]
        c = recs[r]; ings = list(c["ingredientes"]); piz = c.get("prato") == "pizza"
        rem = [i for i in ings if i not in RAMO["ingredientes_fixos"]]
        if rem and rng.random() < CLI["chance_modificacao"]: ings.remove(rng.choice(rem))
        A = RAMO["acompanhamentos"]
        fri = not piz and not deliv and rng.random() < ch_fri
        b = rng.choice(precos_b) if beb and not deliv and rng.random() < ch_beb else 0
        x = rng.choice(ext) if ext and not piz and not deliv and rng.random() < ch_ext else 0
        if fri: ings.append("batata")
        chega = ch if deliv else ch + 5
        # quem faz: o cozinheiro (não faz pizza) se estiver livre antes do jogador
        do_cook = cook and not piz and max(chega, livre_c) <= max(chega, livre) + 4
        erros, nota = 0, 5.0
        usa = dict()
        for i in ings: usa[i] = 1 if i == "asinha" and not do_cook else usa.get(i, 0) + 1    # o cozinheiro gasta 4 asinhas (funcionario.gd:486)
        queimou = not do_cook and rng.random() < P["p_queima"]
        if queimou:
            for i in usa:
                if i in ("carne", "frango", "linguica", "salsicha", "peixe", "massa"): usa[i] += 1; break
        for i, n in usa.items():
            if rng.random() < P["perda"]: n += 1
            while L.est[i] < n:
                if not comprar(L, i, reg): break
            if L.est[i] >= n: L.est[i] -= n
            else: erros += 1
            reg["consumo"] += n * custo_un(i)
        if do_cook: erros += rng.random() < 0.05
        else:
            erros += rng.random() < P["p_erro"] * aprende
            nota -= 0.3 * sum(rng.random() < P["p_torto"] for _ in range(3))
        nota = max(0.0, nota - erros * (2.0 if exig else 1.5))
        # tempo de mão
        cuida = (0 if "atendente" in eq or deliv else P["anotar"]) + (P["limpar"] if "zelador" not in eq else 0) + (0 if eq else P["caixa"]) \
            + (0 if deliv else (0 if "garcom" in eq else P["louca"]) + (0 if "garcom" in eq and do_cook else P["entregar"])) \
            + (0 if "garcom" in eq and do_cook else bool(b) * P["bebida"] + bool(x) * P["extra"])
        if do_cook:
            ini = max(chega + 2, livre_c); pronto = ini + S_coz + 12 * fri; livre_c = pronto
            livre = max(livre, chega) + cuida * aprende; pronto = max(pronto + 6, livre if cuida else 0)
        else:
            H = (cuida + P["fogo"] * (1 + queimou) + P["corte"] * (not piz) + P["ing"] * len(ings) + fri * P["fritas"] + piz * P["pizza"]) * aprende
            fogo = 20 if piz else 33
            ini = max(chega + 2, livre); livre = ini + H + (1 - P["paralelo"]) * max(0, fogo - H * 0.4)
            pronto = max(livre, ini + fogo + P["entregar"])
        reg["mao"] += livre
        if deliv:
            d_ = CFG["delivery"]; fx = rng.choice(["perto", "medio", "longe"]); a, p_, at = chances_entrega(fx, 1 + min(4, L.dia // 8)); z = rng.random()
            ida = d_["viagem"][fx] / 2; res = 0.8 if z < a else (1.0 if z < a + p_ else 1.32); sai = max(pronto, moto); moto = sai + ida * res + ida
            tot = sai - ch + ida * res; prz = d_["tempo_cozinha"] + ida; esp = 1.0 if tot <= prz else max(0, 1 - (tot - prz) / (0.5 * prz))
            espera_del.append(pronto); gm = (d_["bonus_antes"] if res < 1 else 1) * L.ef("gorjeta_mult", 1.0)
        else:
            pac = tipo["paciencia"] * pac_m; W = (pronto - chega) - pac / 5
            esp = 1.0 if W <= pac else max(0.0, 1 - (W - pac) / tipo["queda"])
            gm = tipo["gorjeta_mult"] * L.ef("gorjeta_mult", 1.0) * (1 + 0.05 * e_ch) * loc * (1.3 if fri and b else 1) * (1.5 if r == festa else 1)
            if "bloquinho_pedido" in L.eq and "atendente" not in eq: gm *= 1.1
            ocup = sum(1 for s in senta if s > pronto); mesa = ocup < L.lugares
            sai = pronto + (3 + 14 + 6 if mesa else 6); saidas.append(sai)
            if mesa: senta.append(pronto + 17)
            if ev == "rush" and fr["rush_janela"][0] <= pronto / dur <= fr["rush_janela"][1]: gm *= aj.get("rush_gorj", fr["rush_gorjeta"])
        if nota_final(nota, esp) >= 4.5: gm *= aj.get("gorjeta_boa", 1.0)
        pr = preco_receita(r, mult) + 7 * fri + b + x
        if fri and b: pr = snap(pr * 0.9)
        ok, v, g = pagamento(pr, nota, esp, gm)
        nf = nota_final(nota, esp) if ok else nota
        if aj.get("nota_preco") and mult > justo:                       # proposta: preço acima do "justo" tira nota e gorjeta
            nf = max(0, nf - aj["nota_preco"] * (mult - justo)); g *= max(0, 1 - 2 * (mult - justo))
        # sistemas novos (faixas): fração de clientes e valor
        z = rng.random(); a_ = 0.0
        for nome, (ch_, val) in aj.get("novos", {}).items():
            if z < a_ + ch_ and z >= a_:
                dlt = val * v if abs(val) <= 1.5 else val
                v += dlt if val < 0 or nome != "gorjeta_fiel" else 0; g += dlt if nome == "gorjeta_fiel" else 0; reg["novos"] += dlt
            a_ += ch_
        L.din += v + g; reg["vendas"] += v; reg["gorjetas"] += g; reg["atendidos"] += 1; reg["notas"].append(nf)
        L.rep = max(0, min(5, L.rep * 0.88 + nf * 0.12)); L.xp += round(nf * PROG["xp_por_nota"])
        if not deliv: L.xp += 2
    if ev == "critico" and reg["notas"]:
        n = rng.choice(reg["notas"]); L.rep += 0.3 if n >= 4.5 else (-0.2 if n < 3 else 0); L.xp += 40 * (n >= 4.5); L.rep = max(0, min(5, L.rep))
    if d >= 3 and rng.random() < CFG["fiscal"]["chance"]:
        prob = 0 if "zelador" in eq else round(rng.random() * P["suj"] * 1.5); m = 25 * prob; L.din -= m; reg["multas"] += m
        L.rep = max(0, min(5, L.rep + (0.15 if not prob else -0.1)))

# Ordem de compras de um jogador sensato: (dia mínimo, nível, tipo, ids, preço, descrição)
def lista_compras():
    I, E, M = PROG["ingredientes"], PROG["equipamentos"], PROG["moveis"]
    def ing(*ids): return (max(I[i]["nivel"] for i in ids), "ing", ids, sum(I[i]["preco_liberar"] for i in ids))
    def eqp(i): return (E[i]["nivel"], "eq", (i,), E[i]["preco"])
    def mov(*ids): return (max(M.get(i, 1) for i in ids), "mov", ids, sum(PECAS[i]["preco"] for i in ids))
    def fun(i): return (CFG["nivel_funcao"][i], "func", (i,), 0)
    def dec(*ids): return (max(M.get(i, 1) for i in ids), "dec", ids, sum(PECAS[i]["preco"] for i in ids))
    mesa = (1, "mesa", ("mesa", "cadeira_madeira", "cadeira_madeira"), 200)
    amp = lambda k: (LAY["ampliacoes"][k]["nivel"], "amp", (k,), LAY["ampliacoes"][k]["preco"])
    return [mov("maquina_refrigerante"), ing("bacon"), eqp("jarrinha_gorjeta"), eqp("bloquinho_pedido"), dec("planta_vaso", "quadro_hamburguer", "tapete"),
        fun("cozinheiro"), mov("forno_cupula", "bancada_massa"), ing("calabresa"), ing("cebola"), mov("estufa_salgados"), mesa, fun("garcom"), amp(1),
        eqp("cubas_m"), ing("catupiry"), ing("milho"), ing("picles", "ketchup", "mostarda"), fun("atendente"), dec("quadro_menu", "luminaria_pendente", "planta_grande"), mesa,
        ing("frango_desfiado"), ing("bacon_cubo"), ing("ovo"), ing("maionese"), ing("azeitona", "champignon"), ing("manjericao"), mov("fogao_simples"), ing("frango"), mov("chapa_grande"),
        fun("zelador"), eqp("pa_lixo"), eqp("spray_limpeza"), eqp("faca_aco"), mov("liquidificador"), ing("asinha"), ing("salsicha"), ing("pimentao"), fun("entregador"),
        ing("recheio_queijo", "recheio_carne", "recheio_frango"), mov("estufa_carnes"), mov("vitrine_doces"), mov("freezer_sorvete"), mov("maquina_cafe"), mov("fritadeira_dupla"), eqp("taco_beisebol"), amp(2),
        ing("peixe"), ing("linguica"), ing("pimenta"), ing("barbecue"), eqp("cubas_refrigerada"), ing("presunto")]

GRATIS_JUNTO = {"salsicha": ["pao_hotdog"], "asinha": ["balde"], "recheio_queijo": ["massa_pastel"], "bancada_massa": ["massa", "molho_tomate"]}
def compras_noite(L, fila, equipe, reserva):
    while True:
        alvo = None
        for k, it in enumerate(fila):
            if it[1] == "func" and (not equipe or (equipe is not True and it[2][0] not in equipe) or L.dia < CFG["dia_libera_contratacao"]): continue
            if L.nv >= it[0]: alvo = k; break
        if alvo is None: return
        nv, tp, ids, pr = fila[alvo]
        if tp == "mov" and "forno_cupula" in ids: pr *= L.aj.get("kit_pizza", 1.0)
        caixa = reserva + L.salarios() + (FUNC["funcoes"][ids[0]]["salario_base"] * 3 if tp == "func" else 0)
        if L.din < pr + caixa:                      # juntando pro alvo: só leva junto o que custa até 25% dele
            baratos = [k for k, it in enumerate(fila) if it[1] != "func" and L.nv >= it[0] and it[3] <= 0.25 * pr and L.din >= it[3] + caixa]
            if not baratos: return
            alvo = baratos[0]; nv, tp, ids, pr = fila[alvo]
        fila.pop(alvo); L.din -= pr; L.gasto_mel += pr
        for i in ids:
            for g in GRATIS_JUNTO.get(i, []):
                if g not in L.lib: L.lib.append(g)
            if tp == "ing": L.lib.append(i)
            elif tp == "eq": L.eq.add(i)
            elif tp == "mov": L.mov.add(i)
            elif tp == "dec": L.dec.append(i)
            elif tp == "func": L.equipe[i] = FUNC["funcoes"][i]["salario_base"]
            elif tp == "amp": L.ampl = i
        if tp == "mesa": L.lugares += 2

def partida(perfil, semente, dias=30, mult=1.0, equipe=True, aj=None, compra=True, fila0=None, reserva=None):
    rng = random.Random(semente); P = PERFIS[perfil]; L = Loja(aj or {}); fila = list(fila0) if fila0 is not None else lista_compras(); hist = []; feitas = {}
    if not compra: fila = []
    media = 4
    for d in range(1, dias + 1):
        L.dia = d; reg = dict(vendas=0, gorjetas=0, compras=0, consumo=0, multas=0, atendidos=0, notas=[], mao=0, cheio=0, novos=0)
        # repõe de manhã o que o dia deve gastar (caixa inteira, no limite do dinheiro)
        recs = L.receitas(); tot = sum(c["peso"] for c in recs.values()); uso = {"batata": 0.35}
        for c in recs.values():
            for i in set(c["ingredientes"]): uso[i] = uso.get(i, 0) + c["peso"] / tot
        for i, u in sorted(uso.items(), key=lambda z: -z[1]):
            while L.est[i] < media * u * 1.25 + 1 and L.din > PROD[i]["custo_caixa"] + 5:
                if not comprar(L, i, reg): break
        r0 = L.rep; simula_dia(L, P, rng, mult(d) if callable(mult) else mult, reg)
        if "zelador" not in L.equipe: L.rep = max(0, L.rep - 0.08 * round(P["suj"] * rng.random() * 1.5) - 0.03 * round(P["prato"] * rng.random() * 2))
        contas = L.aluguel() + L.salarios(); L.din -= contas
        ult = [h["cli"] for h in hist[-3:]]
        alvo_m = max(5, min(30, math.floor(mean(ult) + 0.5) + L.aj["meta_ad"])) if L.aj.get("meta_ad") is not None and ult else L.aj.get("meta", meta)(L.nv)
        bateu = reg["atendidos"] >= alvo_m      # como no jogo: o nível já subiu durante o dia
        L.xp += PROG["xp_por_dia"] + PROG["xp_meta"] * bateu
        n = reg["atendidos"]; media = 0.5 * media + 0.5 * n * 1.1
        for m, x in ((1, 50 if perfil != "iniciante" else 0), (2, 80), (5, 90), (9, 200)): L.xp += x * (d == m)   # conquistas (aprox.)
        receita = reg["vendas"] + reg["gorjetas"]
        hist.append(dict(dia=d, cli=n, receita=receita, gorj=reg["gorjetas"], custos=reg["compras"] + contas + reg["multas"], contas=contas, consumo=reg["consumo"],
            lucro=receita - reg["compras"] - contas - reg["multas"], din=L.din, nv=L.nv, rep=L.rep, nota=mean(reg["notas"]) if n else 0, bateu=bateu, cheio=reg["cheio"], novos=reg["novos"], neg=float(L.din < 0)))
        antes = len(fila); compras_noite(L, fila, equipe, 60 + 6 * media if reserva is None else reserva)
        hist[-1]["gasto"] = L.gasto_mel; hist[-1]["din_fim"] = L.din; hist[-1]["falta"] = len(fila); hist[-1]["ganho"] = L.din + L.gasto_mel
    return hist

def media_partidas(perfil, n=40, **k):
    hs = [partida(perfil, 1000 + s, **k) for s in range(n)]
    out = [{c: mean(h[d][c] for h in hs) for c in hs[0][0]} for d in range(len(hs[0]))]
    out[0]["_hs"] = hs; return out

DIAS = [1, 2, 3, 5, 8, 12, 20, 30]
def tabela(**k):
    print("| Dia | Perfil | Clientes | Receita | Custos | Lucro | Em caixa | Já investido | Nível | Reput. |\n|---|---|---|---|---|---|---|---|---|---|")
    R = {p: media_partidas(p, **k) for p in PERFIS}
    for d in DIAS:
        for p in PERFIS:
            h = R[p][d - 1]
            print(f"| {d} | {p} | {h['cli']:.0f} | {h['receita']:.0f} | {h['custos']:.0f} | {h['lucro']:+.0f} | {h['din_fim']:.0f} | {h['gasto']:.0f} | {h['nv']:.1f} | {h['rep']:.1f} |")
    return R

def valor_medio(L, mult=1.0):
    """(preço médio, custo médio, margem, segundos de mão do 'bom') por cliente, só da receita e acompanhamentos."""
    recs = L.receitas(); tot = sum(c["peso"] for c in recs.values()); P = PERFIS["bom"]; pr = cu = h = 0
    for c in recs.values():
        w = c["peso"] / tot; piz = c.get("prato") == "pizza"; pr += w * snap(c["preco"] * mult); cu += w * custo_receita(c["ingredientes"])
        h += w * (24 + P["ing"] * len(c["ingredientes"]) + (P["pizza"] if piz else P["corte"]))
    return pr, cu, pr - cu, h

def loja_fixa(mov=(), ing=(), eq=(), dec=(), equipe=(), lugares=8, nivel=6, aj=None):
    L = Loja(aj or {}); L.mov |= set(mov); L.eq |= set(eq); L.dec = list(dec); L.lugares = lugares; L.xp = PROG["niveis"][nivel - 1]
    for i in list(ing) + (["massa", "molho_tomate"] if "bancada_massa" in mov else []):
        for g in GRATIS_JUNTO.get(i, []): L.lib.append(g)
        L.lib.append(i)
    L.equipe = {f: FUNC["funcoes"][f]["salario_base"] for f in equipe}
    return L
def rende(L, perfil="bom", mult=1.0, n=1500, dia=10, rep=4.6, semente=5):
    """lucro médio por dia de uma loja parada no tempo (consumo a custo unitário, sem estoque sobrando)"""
    rng = random.Random(semente); tot = cli = ga = cons = cheio = nota = 0
    for _ in range(n):
        L.dia = dia; L.rep = rep; L.din = 1e6; x = L.xp
        for i in L.est: L.est[i] = 500
        reg = dict(vendas=0, gorjetas=0, compras=0, consumo=0, multas=0, atendidos=0, notas=[], mao=0, cheio=0, novos=0)
        simula_dia(L, PERFIS[perfil], rng, mult, reg); L.xp = x
        tot += reg["vendas"] + reg["gorjetas"] - reg["consumo"] - reg["multas"] - L.aluguel() - L.salarios(); cli += reg["atendidos"]; cheio += reg["cheio"]
        ga += reg["gorjetas"]; nota += mean(reg["notas"]) if reg["notas"] else 0
    return dict(lucro=tot / n, cli=cli / n, gorj=ga / n, cheio=cheio / n, nota=nota / n)

MED = dict(mov=("maquina_refrigerante", "forno_cupula", "bancada_massa"), ing=("bacon", "calabresa", "cebola"), eq=("jarrinha_gorjeta",), nivel=5)
def analise_compras():
    base_ini = dict(nivel=1, lugares=4)
    print("== Receita: preço, custo, margem, margem por minuto de mão (bom)")
    P = PERFIS["bom"]
    for r, c in sorted(CARD.items(), key=lambda z: -(z[1]["preco"] - custo_receita(z[1]["ingredientes"]))):
        cu = custo_receita(c["ingredientes"]); piz = c.get("prato") == "pizza"; h = 24 + P["ing"] * len(c["ingredientes"]) + (P["pizza"] if piz else P["corte"])
        print(f"{r:24s} {c['preco']:5.0f} {cu:5.1f} {c['preco'] - cu:6.1f}  {(c['preco'] - cu) / h * 60:5.1f}/min")
    print("== Efeito de cada compra no lucro/dia (loja média: refri + pizza + bacon + calabresa + cebola + jarrinha, 'bom', dia 10, sem equipe)")
    for perfil in ("bom", "excelente"):
        b0 = rende(loja_fixa(**base_ini), perfil)["lucro"]; print(f"-- {perfil}: loja inicial {b0:.0f}/dia")
        for nome, kw in (("refri", dict(mov=("maquina_refrigerante",))), ("bacon", dict(ing=("bacon",))), ("jarrinha", dict(eq=("jarrinha_gorjeta",))), ("bloquinho", dict(eq=("bloquinho_pedido",))),
                         ("estufa_salgados", dict(mov=("estufa_salgados",))), ("kit pizza", dict(mov=("forno_cupula", "bancada_massa"))), ("kit pizza+calabresa+cebola", dict(mov=("forno_cupula", "bancada_massa"), ing=("calabresa", "cebola"))),
                         ("salsicha+fogao", dict(mov=("fogao_simples",), ing=("salsicha",))), ("2 mesas (8 lugares)", dict(lugares=8)), ("maquina_cafe sozinha", dict(mov=("maquina_cafe",)))):
            k = dict(base_ini); k.update(kw); v = rende(loja_fixa(**k), perfil)["lucro"]; print(f"   {nome:28s} {v - b0:+6.1f}/dia")
        m0 = rende(loja_fixa(**MED), perfil)["lucro"]; print(f"-- {perfil}: loja média {m0:.0f}/dia")
        def mais(**kw):
            k = {a: (tuple(MED[a]) + tuple(kw.pop(a, ())) if isinstance(MED[a], tuple) else MED[a]) for a in MED}; k.update(kw)
            return rende(loja_fixa(**k), perfil)
        for nome, kw in (("maquina_cafe", dict(mov=("maquina_cafe",))), ("liquidificador", dict(mov=("liquidificador",))), ("estufa_salgados", dict(mov=("estufa_salgados",))), ("estufa_salgados + vitrine_doces", dict(mov=("estufa_salgados", "vitrine_doces"))),
                         ("estufa + vitrine + sorvete", dict(mov=("estufa_salgados", "vitrine_doces", "freezer_sorvete"))), ("salsicha+fogao", dict(mov=("fogao_simples",), ing=("salsicha",))), ("salsicha+fogao+molhos", dict(mov=("fogao_simples",), ing=("salsicha", "ketchup", "mostarda", "maionese"))),
                         ("pastel (3 recheios)", dict(ing=("recheio_queijo", "recheio_carne", "recheio_frango"))), ("asinha", dict(ing=("asinha",))), ("cubas_m+picles+ketchup+mostarda", dict(eq=("cubas_m",), ing=("picles", "ketchup", "mostarda"))),
                         ("milho+catupiry", dict(ing=("milho", "catupiry"))), ("milho+catupiry+frango_desf", dict(ing=("milho", "catupiry", "frango_desfiado"))), ("bacon_cubo", dict(ing=("bacon_cubo",))), ("manjericao", dict(ing=("manjericao",))),
                         ("champignon+azeitona", dict(ing=("champignon", "azeitona"))), ("bloquinho", dict(eq=("bloquinho_pedido",))), ("12 lugares", dict(lugares=12)), ("decor 3 estrelas (~R$500)", dict(dec=("planta_vaso", "quadro_hamburguer", "tapete", "quadro_menu", "luminaria_pendente", "planta_grande"))),
                         ("cozinheiro (R$30)", dict(equipe=("cozinheiro",))), ("cozinheiro+garcom (52)", dict(equipe=("cozinheiro", "garcom"))), ("coz+gar+atend (74)", dict(equipe=("cozinheiro", "garcom", "atendente"))), ("4 funcionários (92)", dict(equipe=("cozinheiro", "garcom", "atendente", "zelador"))),
                         ("só atendente (22)", dict(equipe=("atendente",))), ("só garçom (22)", dict(equipe=("garcom",))), ("só zelador (18)", dict(equipe=("zelador",))), ("só entregador (26)", dict(equipe=("entregador",))), ("os 5 (118)", dict(equipe=("cozinheiro", "garcom", "atendente", "zelador", "entregador")))):
            r = mais(**kw); print(f"   {nome:34s} {r['lucro'] - m0:+6.1f}/dia  (clientes {r['cli']:.1f}, loja cheia recusou {r['cheio']:.1f})")
def cenarios():
    fim = lambda R: (R[-1]["ganho"], mean(x["lucro"] for x in R[9:]), mean(x["cli"] for x in R[9:]), R[-1]["rep"], R[-1]["nv"])
    def linha(nome, p, **k):
        g, l, c, r, n = fim(media_partidas(p, **k)); print(f"{nome:34s} {p:10s} acumulado {g:6.0f}  lucro/dia d10-30 {l:5.0f}  clientes {c:4.1f}  rep {r:.1f}  nível {n:.1f}")
    print("== Preço (fórmula atual)")
    for m in (0.7, 0.85, 1.0, 1.25, 1.6):
        for p in PERFIS: linha(f"preço {m}", p, mult=m)
    print("== Reputação travada, loja média: quanto vale")
    for p in PERFIS:
        print(p, {r: (round(rende(loja_fixa(**MED), p, rep=r)["lucro"]), round(rende(loja_fixa(**MED), p, rep=r)["cli"], 1)) for r in (1.0, 2.5, 3.5, 5.0)})
    print("== Sem equipe / equipe toda / sensibilidade do tempo de mão")
    for p in PERFIS:
        linha("sem equipe", p, equipe=False); linha("só cozinheiro+garçom", p, equipe=("cozinheiro", "garcom"))
    import copy
    global PERFIS_
    orig = copy.deepcopy(PERFIS)
    for f in (0.7, 1.3):
        for p in PERFIS:
            for k in ("anotar", "fogo", "entregar", "caixa", "louca", "limpar", "ing", "corte", "fritas", "bebida", "extra", "pizza"): PERFIS[p][k] = orig[p][k] * f
            linha(f"mãos x{f}", p); PERFIS[p] = copy.deepcopy(orig[p])

if __name__ == "__main__":
    if "--validar" in sys.argv:
        o = json.load(open(f"{AQUI}/economia_codigo.json")); n = 0; ruim = []
        def cmp(a, b, onde):
            global n; n += 1
            if abs(float(a) - float(b)) > 1e-3: ruim.append((onde, a, b))
        for m, dd in o["preco"].items():
            for r, v in dd.items(): cmp(preco_receita(r, float(m)), v, ("preco", m, r))
        for p, no, e, g, paga, v, gj, nf in o["pag"]:
            ok, a, b = pagamento(p, no, e, g); cmp(ok, paga, "paga"); cmp(a, v, "valor"); cmp(b, gj, ("gorjeta", p, no, e, g)); cmp(nota_final(no, e), nf, "nota")
        for d, rep, m, iv, mx in o["intervalo"]: cmp(intervalo(rep, m, d), iv, "intervalo"); cmp(max_clientes(d), mx, "max")
        for a, b in o["meta"]: cmp(meta(a), b, "meta")
        for a, b in o["nivel"]: cmp(nivel_de(a), b, "nivel")
        for ids, pt, es, g, p in o["charme"]: cmp(charme_pontos(ids, 8, 10), pt, "charme"); cmp(estrelas(pt), es, "estrelas")
        for f, nv, c in o["chances"]:
            for a, b in zip(chances_entrega(f, nv), c): cmp(a, b, "entrega")
        L = Loja({}); cmp(len(set(L.receitas()) ^ set(o["rec_ini"])), 0, "receitas iniciais")
        print(f"{n - len(ruim)}/{n} valores iguais aos do jogo rodando", ruim[:10]); sys.exit(bool(ruim))
    if "--ajustes" in sys.argv:
        PAC = dict(base=(22, 0.6), nota_preco=4, meta=lambda nv: min(5 + nv, 14))
        for nome, aj in (("ANTES", {}), ("DEPOIS", PAC)):
            for p in PERFIS:
                o = []
                for m in (0.85, 1.0, 1.15, 1.3, 1.6):
                    R = media_partidas(p, n=30, mult=m, aj=aj); hs = R[0]["_hs"]
                    o.append(f"{m}: {mean(x['lucro'] for x in R[9:]):.0f}/dia")
                    if m == 1.0: ex = f"acum d10 {R[9]['ganho']:.0f} d30 {R[-1]['ganho']:.0f}, meta batida d1-10/11-20/21-30 {[round(100 * mean(x['bateu'] for h in hs for x in h[a:a + 10])) for a in (0, 10, 20)]}%, recusados/dia {mean(x['cheio'] for x in R[9:]):.0f}, vermelho {100 * mean(any(x['neg'] for x in h) for h in hs):.0f}%"
                print(f"{nome:6s} {p:9s} lucro d10-30 por preço {' | '.join(o)} || preço 1,0: {ex}")
        sys.exit()
    if "--compras" in sys.argv: analise_compras(); sys.exit()
    if "--cenarios" in sys.argv: cenarios(); sys.exit()
    print("## Preço 1,0 com equipe\n"); R = tabela()
    for p in PERFIS:
        hs = R[p][0]["_hs"]
        prim = lambda f: mean(next((x["dia"] for x in h if f(x)), 31) for h in hs)
        print(p, "| dia do nível 3/5/7/10:", [round(prim(lambda x, n=n: x["nv"] >= n), 1) for n in (3, 5, 7, 10)], "| kit pizza (investido>=1100) dia", round(prim(lambda x: x["gasto"] >= 1100), 1),
              "| lista funcional acaba dia", round(prim(lambda x: x["falta"] == 0), 1), "| % dias com meta batida d1-10/11-20/21-30:", [round(100 * mean(x["bateu"] for h in hs for x in h[a:a + 10])) for a in (0, 10, 20)],
              "| clientes que acharam a loja cheia/dia d10-30:", round(mean(x["cheio"] for h in hs for x in h[9:]), 1), "| dias no vermelho %:", round(100 * mean(x["neg"] for h in hs for x in h), 1))
