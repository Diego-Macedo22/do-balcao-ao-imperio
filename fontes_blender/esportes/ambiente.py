"""O ambiente da loja de esportes: parede, porta, piso, a frente envidraçada, a luminária do teto e o caixa.
Parede e piso copiam a malha das peças da reforma e trocam a textura; a vitrine é um módulo de 1 m próprio.
Uso: python3 fontes_blender/esportes/ambiente.py [parede|piso|vitrine|luminaria_teto|caixa_registradora]..."""
import io, sys
from fachada_predio import np, linear, rgb, ruido, textura, troca_imagem, le_glb, grava, Image, OBRA, AZUL, AMARELO, RODAPE
from moveis import Modelo, ACAB, LOJA, contorno, curva, giro, cx, cano, chapa, velocidade
from balcao import _digitos

GELO, BARRA, GRAFITE = "#F2F1EC", "#B9BABA", "#3E434B"


# --- interior: parede, porta e piso ----------------------------------------------------------------
def tex_parede():
    """Branco-gelo liso, barra cinza-concreto e um friso fino azul e amarelo cortado na diagonal."""
    W, H, K = 512, 1536, 2
    r = np.random.default_rng(31)
    w, h = W * K, H * K
    y, x = np.mgrid[0:h, 0:w] + .5
    x, alt = x / w, (h - y) / w
    perto = lambda v, l: np.exp(-(v / l) ** 2)
    alisa = lambda a, b: np.clip((alt - a) * w, 0, 1) * np.clip((b - alt) * w, 0, 1)
    cor = rgb(GELO) * (1 + .004 * ruido(r, h, w, 14) + .004 * ruido(r, h, w, 200))[..., None]

    def pinta(m, c):
        nonlocal cor
        cor = cor * (1 - m[..., None]) + c * m[..., None]
    pinta(alisa(-1, .86), rgb(BARRA) * (1 + .009 * ruido(r, h, w, 240) + .006 * ruido(r, h, w, 36) + .006 * ruido(r, h, w, 5))[..., None])
    # friso: dois pares de barras inclinadas por metro, com a emenda no mesmo passo
    u = ((x - (alt - .90)) * 2) % 1.0
    d = np.minimum((u - .03) % 1.0, (.66 - u) % 1.0) * w / 2
    pinta(alisa(.90, .94) * np.clip(d * .7, 0, 1) * (((u - .03) % 1) < .63), rgb(AZUL))
    d = np.minimum((u - .72) % 1.0, (.97 - u) % 1.0) * w / 2
    pinta(alisa(.90, .94) * np.clip(d * .7, 0, 1) * (((u - .72) % 1) < .25), rgb(AMARELO))
    # perfil fino de alumínio entre a barra e o branco
    t = np.clip((alt - .868) / .008, -1, 1)
    pinta(alisa(.86, .876), rgb("#C3C9CE") * (1 + .14 * np.sin(t * 2))[..., None])
    cor *= (1 - .13 * perto(np.minimum(alt - .86, 0), .020) * (alt < .86))[..., None]
    # rodapé grafite
    pinta(alisa(-1, .10), rgb(RODAPE) * (1.04 + .06 * perto(alt - .094, .004))[..., None])
    cor *= (1 - .10 * perto(np.maximum(alt - .10, 0), .018) * (alt > .10))[..., None]
    cor *= ((1 - .18 * np.exp(-alt / .10)) * (1 - .14 * np.exp(-(3 - alt) / .22)))[..., None]
    return Image.fromarray(np.clip(cor, 0, 255).astype("uint8")).resize((W, H), Image.LANCZOS)


def parede():
    im = tex_parede()
    troca_imagem("parede_ceu", "parede_esportes", im)
    troca_imagem("parede_porta_ceu", "parede_porta_esportes", im, cores=GRAFITE)


def piso():
    """Quadra: 9 tábuas finas de maple por placa de 0,5 m, tom quase igual, junta fina e verniz."""
    N, n, K = 1024, 9, 2
    m = N * K
    r = np.random.default_rng(44)
    cor = np.empty((m, m, 3))
    borda = np.round(np.linspace(0, m, n + 1)).astype(int)
    f = np.hypot(np.fft.fftfreq(m)[:, None] * 26, np.fft.fftfreq(m)[None] * 900)  # veio esticado que emenda nos lados
    veio = np.fft.ifft2(np.fft.fft2(r.standard_normal((m, m))) * np.exp(-f ** 2)).real
    veio /= veio.std()
    ordem = np.tile(np.linspace(-1, 1, n)[r.permutation(n)], 2)
    for i, (a, b) in enumerate(zip(borda, borda[1:])):
        faixa = np.roll(veio, r.integers(m), 1)[a:b]
        y, x = np.mgrid[0:b - a, 0:m]
        corte = int((i * .381966 % 1) * m)
        dx = np.abs((x - corte + m / 2) % m - m / 2)
        tom = 1 + .030 * ordem[i] + .010 * faixa
        junta = .20 * np.exp(-np.minimum(y, b - a - 1 - y) / 2.2) + .20 * np.exp(-dx / 2.2) * (i % 3 != 1)
        cor[a:b] = rgb("#DBBA8F") * (tom * (1 - junta))[..., None] * (1 + faixa[..., None] * [0, .004, .012])
    im = Image.fromarray(np.clip(cor, 0, 255).astype("uint8")).resize((N, N), Image.LANCZOS)
    troca_imagem("piso_madeira_clara", "piso_esportes", im, bruto=.36)


# --- a frente da loja: módulo de 1 m com vidro -----------------------------------------------------
def vitrine(ramo="esportes", fora=None, dentro=None):
    """Rodapé, vidro de 0,35 a 2,35 m e testeira; +Z é a rua. O material não pode ter "vitrine" no nome:
    o Visuais deixaria transparente. A textura vai de V 0 (3 m) a 1 (chão), como o jogo espera na parede em pé. fora e dentro: texturas de outro ramo."""
    fora, dentro = fora or textura(2.47, 2.88, .35, junta=2.0, furos=()), dentro or tex_parede()
    S = {k: dict(P=[], N=[], U=[], I=[]) for k in ("frente", "fundo", "metal", "vidro")}

    def face(s, P, n):
        """Quadrado visto do lado da normal n; UV pela altura e pela largura."""
        b, P = S[s], np.array(P, float)
        if np.dot(np.cross(P[1] - P[0], P[2] - P[0]), n) < 0:
            P = P[::-1]
        k = len(b["P"])
        for p in P:
            u = .5 + p[0] * n[2] if n[2] else .5 + (p[0] if n[1] else p[2])
            b["P"].append(p), b["N"].append(n), b["U"].append((u, 1 - p[1] / 3))
        b["I"] += [k, k + 1, k + 2, k, k + 2, k + 3]

    def caixa(x, y, z, frente, fundo=None, lados=None, topo=None, base=None):
        (a, b), (c, d), (e, f) = x, y, z
        for s, P, n in ((frente, [(a, c, f), (b, c, f), (b, d, f), (a, d, f)], (0, 0, 1)), (fundo, [(a, c, e), (b, c, e), (b, d, e), (a, d, e)], (0, 0, -1)),
                        (lados, [(a, c, e), (a, c, f), (a, d, f), (a, d, e)], (-1, 0, 0)), (lados, [(b, c, e), (b, c, f), (b, d, f), (b, d, e)], (1, 0, 0)),
                        (topo, [(a, d, e), (b, d, e), (b, d, f), (a, d, f)], (0, 1, 0)), (base, [(a, c, e), (b, c, e), (b, c, f), (a, c, f)], (0, -1, 0))):
            if s:
                face(s, P, n)
    X, Z = (-.5, .5), (-.075, .075)
    caixa(X, (0, .35), Z, "frente", "fundo", "frente", "metal")
    caixa(X, (2.35, 3), Z, "frente", "fundo", "frente", "frente", "metal")
    caixa(X, (.35, .39), (-.03, .03), "metal", "metal", "metal", "metal")
    caixa(X, (2.31, 2.35), (-.03, .03), "metal", "metal", "metal", None, "metal")
    caixa((-.5, -.46), (.39, 2.31), (-.03, .03), "metal", "metal", "metal")
    caixa((-.46, .5), (.39, 2.31), (-.004, .004), "vidro", "vidro")
    dados, vistas, aces, prims = bytearray(), [], [], []

    def poe(b, alvo=None):
        dados.extend(b"\0" * (-len(dados) % 4))
        vistas.append(dict(buffer=0, byteOffset=len(dados), byteLength=len(b), **({"target": alvo} if alvo else {})))
        dados.extend(b)
        return len(vistas) - 1
    for i, b in enumerate(S.values()):
        ids = []
        for k, t in (("P", "VEC3"), ("N", "VEC3"), ("U", "VEC2")):
            a = np.array(b[k], "<f4")
            aces.append(dict(bufferView=poe(a.tobytes(), 34962), componentType=5126, count=len(a), type=t, **(dict(min=a.min(0).tolist(), max=a.max(0).tolist()) if k == "P" else {})))
            ids.append(len(aces) - 1)
        aces.append(dict(bufferView=poe(np.array(b["I"], "<u2").tobytes(), 34963), componentType=5123, count=len(b["I"]), type="SCALAR"))
        prims.append(dict(attributes=dict(POSITION=ids[0], NORMAL=ids[1], TEXCOORD_0=ids[2]), indices=len(aces) - 1, material=i))
    imgs = []
    for nome, im in ((f"frente_{ramo}", fora), (f"parede_{ramo}", dentro)):
        f = io.BytesIO()
        im.save(f, "PNG", optimize=True)
        imgs.append(dict(name=nome, mimeType="image/png", bufferView=poe(f.getvalue())))
    dados.extend(b"\0" * (-len(dados) % 4))
    mat = lambda nome, rug, **kw: dict(name=nome, pbrMetallicRoughness=dict(metallicFactor=0, roughnessFactor=rug, **kw))
    g = dict(asset=dict(version="2.0", generator="ambiente.py"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=f"frente_{ramo}")],
             meshes=[dict(name=f"frente_{ramo}", primitives=prims)],
             materials=[mat(f"frente_{ramo}", .8, baseColorTexture=dict(index=0)), mat(f"parede_{ramo}", .85, baseColorTexture=dict(index=1)),
                        mat("frente_metal", .4, baseColorFactor=[*linear("#565D66").tolist(), 1]),
                        {**mat(f"vidro_loja_{ramo}", .08, baseColorFactor=[*linear("#CFE3EA").tolist(), .18]), "alphaMode": "BLEND"}],
             textures=[dict(sampler=0, source=0), dict(sampler=0, source=1)], samplers=[dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)],
             images=imgs, accessors=aces, bufferViews=vistas, buffers=[dict(byteLength=len(dados))])
    grava(OBRA / f"parede_vitrine_{ramo}.glb", g, bytes(dados))
    print(f"parede_vitrine_{ramo}:", sum(len(b["I"]) // 3 for b in S.values()), "triângulos,", len(dados) // 1024, "KB")


# --- teto e caixa ----------------------------------------------------------------------------------
def luminaria_teto():
    """Trilho grafite com dois spots. y = 0 é o miolo da luz e y = 0,70 o forro, como na pendente da lanchonete."""
    m = Modelo("luminaria_teto", LOJA + "luminaria_teto.glb", {**ACAB, "luz": ("#FFF1D2", 0.0, .5, None)}, sombra=.25, alcance=.05, chao=False)
    m.torno("metal", [(0, .668), (.058, .670), (.062, .678), (.062, .705), (0, .705)], lados=16, lim=40)
    for x in (-.012, .012):
        cano(m, "metal", [(x, .30, 0), (x, .675, 0)], .005, 6)
    cx(m, "metal", (-.33, .33), (.262, .304), (-.022, .022), ch=.006)
    cx(m, "pintura", (-.325, .325), (.276, .290), (-.0228, .0228), ch=0, fora=("x+", "x-", "y+", "y-"))
    for s in (-1, 1):
        ini = len(m.pecas)
        m.torno("estrutura", [(0, .070), (.030, .070), (.042, .058), (.045, .040), (.052, -.075), (.056, -.080), (.056, -.090), (.049, -.092), (.046, -.070)], lados=18, lim=40)
        m.torno("luz", [(.0475, -.074), (.036, -.080), (0, -.083)], lados=18, vira=True, lim=80, faz_sombra=False)
        G = giro(-14, 0, s * 26)
        for p in m.pecas[ini:]:
            p["P"] = p["P"] @ G.T + [s * .19, .115, 0]
        for z in (-.050, .050):  # garfo que segura o spot
            cano(m, "metal", [(s * .19, .118, z), (s * .19, .200, z), (s * .19, .222, z * .4)], .0055, 5)
        m.cilindro("metal", .017, .050, (s * .19, .214, 0), lados=10, ch=0)
    m.exportar()
    g, d = le_glb(m.caminho)
    luz = next(x for x in g["materials"] if x["name"].endswith("_luz"))  # lâmpada acesa
    luz.update(emissiveFactor=linear("#FFE2AE").tolist(), extensions=dict(KHR_materials_emissive_strength=dict(emissiveStrength=3)))
    g["extensionsUsed"] = ["KHR_materials_emissive_strength"]
    grava(m.caminho, g, d)


def caixa(id, aberta):
    """Mesma pegada do caixa da lanchonete: gaveta pro +Z (quem atende), costas pro -Z (freguês)."""
    m = Modelo(id, LOJA + id + ".glb", {**ACAB, "puxador": ("#C9CED1", .6, .25, None)}, alcance=.14, sombra=.55)
    sai = .235 if aberta else 0
    for x in (-.25, .25):
        for z in (-.21, .20):
            m.cilindro("atlas", .02, .014, (x, 0, z), lados=8, ch=0, cor="#26282C", tampas=(False, False))
    # cofre da gaveta
    cx(m, "estrutura", (-.30, .30), (.012, .030), (-.26, .245), ch=.004)
    for s in (-1, 1):
        cx(m, "estrutura", sorted((s * .276, s * .30)), (.024, .142), (-.26, .245), ch=.004)
    cx(m, "estrutura", (-.29, .29), (.024, .142), (-.26, -.236), ch=.004)
    cx(m, "estrutura", (-.30, .30), (.134, .156), (-.26, .26), ch=.007, seg=2)
    zf = .245 + sai
    cx(m, "metal", (-.270, .270), (.034, .130), (zf - .012, zf + .012), ch=.005)
    velocidade(m, -.262, -.08, .040, .124, zf + .0125, incl=.6, fino=.018)
    cx(m, "puxador", (.02, .20), (.106, .116), (zf + .010, zf + .028), ch=.003)
    m.cilindro("puxador", .011, .005, (.236, .080, zf + .012), eixo="z", lados=12, ch=0, tampas=(False, True))
    m.caixa("atlas", (.003, .010, .002), (.236, .080, zf + .0175), ch=0, cor="#26282C")
    if aberta:
        m.cuba("atlas", (.51, .065, .43), (0, .062, zf - .225), ch=0, cor="#4A5058")
        m.moldura("estrutura", (.53, .45), (.505, .425), .066, (0, .060, zf - .225), ch=.002, seg=1)
        for x in (-.125, 0, .125):
            m.caixa("estrutura", (.008, .05, .425), (x, .095, zf - .225), ch=0, fora=("y-",))
        m.caixa("estrutura", (.505, .05, .008), (0, .095, zf - .12), ch=0, fora=("y-",))
        r = np.random.default_rng(3)
        for k, (x, c) in enumerate(((-.188, "#7FB2A0"), (-.063, "#E6B35A"), (.063, "#D98A7A"), (.188, "#9FB6D6"))):
            for q in range(2):
                m.caixa("atlas", (.098, .010, .165), (x, .088 + q * .012, zf - .235 + .003 * q), ch=0, cor=c, tom=1 - .09 * q, rot=(0, (q - 1) * 3, 0), fora=("y-",))
            for q in range(4):
                m.cilindro("atlas", .017, .005, (x + r.uniform(-.026, .026), .066 + q * .005, zf - .063 + r.uniform(-.024, .024)), lados=8, ch=0,
                           cor="#D9A845" if q % 2 else "#C9CED1", tampas=(False, True))
    # tela de toque no pé articulado
    Y, R = .156, (-14, 0, 0)
    G, c = giro(*R), np.array([-.045, .560, -.030])
    m.prisma("metal", [(x - .045, z - .05) for x, z in contorno(.23, .20, .03, 3)], .014, (0, Y, 0), ch=.004, seg=1)
    m.caixa("metal", (.062, .30, .030), (-.045, .305, -.085), ch=.008, seg=1, rot=(6, 0, 0))
    m.caixa("metal", (.385, .275, .030), c, ch=.012, seg=2, rot=R)

    def tela(comp, x, y, e, lado=1, **kw):
        P = [c + G @ np.array([a, b, e * lado]) for a, b in ((x[0], y[0]), (x[1], y[0]), (x[1], y[1]), (x[0], y[1]))]
        m.malha(comp, P, [(0, 1, 2, 3)[::lado]], faz_sombra=False, **kw)
    tela("atlas", (-.178, .178), (-.122, .122), .0155, cor="#1F2A38")
    tela("pintura", (-.178, .178), (.088, .122), .0160)
    for k in range(3):  # lista da compra
        tela("atlas", (-.166, .020), (.050 - k * .032, .074 - k * .032), .0160, cor="#E9EEF3" if k % 2 == 0 else "#C9D4DF")
        tela("atlas", (-.160, -.140), (.053 - k * .032, .071 - k * .032), .0164, cor=(AZUL, "#E4572E", AMARELO)[k])
    tela("atlas", (-.166, .020), (-.110, -.058), .0160, cor="#31445C")
    for i in range(3):  # botões
        for j in range(3):
            tela("atlas", (.036 + i * .046, .076 + i * .046), (.038 - j * .042, .074 - j * .042), .0160, cor="#5B7085")
    tela("atlas", (.036, .168), (-.110, -.058), .0160, cor="#4FB573")
    # visor do freguês nas costas da tela
    d = c + G @ np.array([0, .02, -.030])
    m.caixa("estrutura", (.21, .085, .030), d, ch=.006, rot=R)
    ini = len(m.pecas)
    chapa(m, "atlas", [(-.095, -.034), (.095, -.034), (.095, .034), (-.095, .034)], -.0156, -1, cor="#16202B")
    _digitos(m, "89,90" if aberta else "0,00", (0, 0, -.0166), .040, -1, cor="#8FE3B4")
    for p in m.pecas[ini:]:
        p["P"] = p["P"] @ G.T + d
    # impressora com o cupom saindo
    m.caixa("estrutura", (.135, .105, .150), (.215, Y + .0525, .105), ch=.014, seg=2)
    cx(m, "atlas", (.165, .265), (Y + .1052, Y + .1062), (.112, .124), ch=0, cor="#16181B")
    m.grade("atlas", lambda u, v: (.215 + (u - .5) * .078, Y + .104 + .075 * np.sin(v * 1.7), .118 - .055 * (1 - np.cos(v * 1.7))), 1, 6, esp=.0015, cor="#FFFDF6")
    m.caixa("pintura", (.05, .006, .004), (.215, Y + .040, .181), ch=0)
    # maquininha de cartão, virada pro freguês
    cano(m, "metal", [(.215, Y, -.115), (.215, Y + .075, -.115)], .013, 8)
    m.cilindro("metal", .042, .010, (.215, Y, -.115), lados=14, ch=.002, seg=1)
    H, q = giro(32, 0, 0), np.array([.215, Y + .125, -.130])
    m.caixa("estrutura", (.092, .165, .032), q, ch=.010, seg=2, rot=(32, 0, 0))

    def visor(x, y, cor, e=-.0166):
        P = [q + H @ np.array([a, b, e]) for a, b in ((x[1], y[0]), (x[0], y[0]), (x[0], y[1]), (x[1], y[1]))]
        m.malha("atlas", P, [(0, 1, 2, 3)], cor=cor, faz_sombra=False)
    visor((-.034, .034), (.018, .066), "#BFE3D0")
    for j in range(3):
        for i in range(3):
            visor((-.033 + i * .024, -.015 + i * .024), (-.018 - j * .017, -.006 - j * .017), "#D9DDE0")
    for i, k in enumerate(("#E4572E", "#F2B33D", "#4FB573")):
        visor((-.033 + i * .024, -.015 + i * .024), (-.069, -.057), k)
    # leitor de código no bercinho
    m.prisma("metal", [(x - .235, z + .10) for x, z in contorno(.10, .13, .03, 3)], .014, (0, Y, 0), ch=.004, seg=1)
    cano(m, "metal", curva([(-.235, Y + .01, .070), (-.235, Y + .10, .070), (-.235, Y + .135, .085)], .03, 3), .010, 7)
    J, k = giro(24, 0, 0), np.array([-.235, Y + .185, .115])
    m.caixa("estrutura", (.066, .050, .115), k, ch=.016, seg=2, rot=(24, 0, 0))
    m.caixa("estrutura", (.040, .130, .040), k + J @ np.array([0, -.062, -.040]), ch=.012, seg=2, rot=(8, 0, 0))
    m.caixa("pintura", (.030, .006, .060), k + J @ np.array([0, .0255, -.006]), ch=.002, rot=(24, 0, 0))
    m.malha("atlas", [k + J @ np.array(p) for p in ((-.023, -.014, .0582), (.023, -.014, .0582), (.023, .012, .0582), (-.023, .012, .0582))], [(0, 1, 2, 3)], cor="#D8332B", faz_sombra=False)
    m.exportar()


def caixa_registradora():
    caixa("caixa_registradora", False), caixa("caixa_registradora_aberta", True)


if __name__ == "__main__":
    for q in sys.argv[1:] or ("parede", "piso", "vitrine", "luminaria_teto", "caixa_registradora"):
        globals()[q]()
