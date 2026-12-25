"""Lado de fora da loja de artigos esportivos: o módulo de parede da rua (mesma malha do parede_fachada.glb, textura
própria) e o prédio da filial visto de longe na cidade.
Uso: python fontes_blender/esportes/fachada_predio.py [fachada] [predio]"""
import io, json, struct, sys
from PIL import Image
from acessorios import np, linear, recorte, move, PASTA, ACO
from base import Modelo, RAIZ

AZUL, AMARELO, CONCRETO, RODAPE = "#2F7FD6", "#F7C531", "#D8D6CF", "#3B4048"
OBRA = RAIZ / "assets/modelos/construcao"
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


# --- módulo de 1 m x 3 m -------------------------------------------------------------------------
def ruido(r, h, w, tam):
    """Mancha suave que emenda nas bordas (filtro no espectro)."""
    f = np.hypot(np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None]) * tam
    x = np.fft.ifft2(np.fft.fft2(r.standard_normal((h, w))) * np.exp(-f ** 2 * 6)).real
    return x / x.std()


def textura(y0=.98, y1=1.86, rod=.40, junta=2.30, furos=(2.48, 2.82, 2.12, .58)):
    """Concreto com a faixa de velocidade entre as alturas y0 e y1 (m) e rodapé de altura rod."""
    W, H, K = 512, 1536, 2
    r = np.random.default_rng(12)
    w, h = W * K, H * K
    y, x = np.mgrid[0:h, 0:w] + .5
    x, alt = x / w, (h - y) / w  # metros
    cor = rgb(CONCRETO) * (1 + (.016 * ruido(r, h, w, 260) + .010 * ruido(r, h, w, 40) + .008 * ruido(r, h, w, 5))[..., None])
    poro = ruido(r, h, w, 9) > 3.3
    cor[poro] *= .90
    perto = lambda v, l: np.exp(-(v / l) ** 2)
    linha = lambda v, l: (np.abs(v) < l)[..., None]
    # placas: junta deitada a 2,30 m e em pé na emenda dos módulos, com os furos da forma
    for d in (alt - junta, np.where(alt > rod + .02, np.minimum(x, 1 - x), 9)):
        cor *= (1 - .30 * perto(d, .0045) + .07 * perto(d - .010, .004))[..., None]
    for fx in (.18, .82):
        for fy in furos:
            d = np.hypot(x - fx, alt - fy)
            cor *= (1 - .32 * (d < .013) - .10 * perto(d - .016, .005))[..., None]

    def pinta(mascara, c):  # máscara 0..1 já com a borda lisa
        nonlocal cor
        cor = cor * (1 - mascara[..., None]) + rgb(c) * (1 + .010 * ruido(r, h, w, 60)[..., None]) * mascara[..., None]
    # faixa de velocidade: barras inclinadas a 45 graus, com passo de 1 m (o corte de um módulo continua no outro)
    dentro = np.clip((alt - y0) * w, 0, 1) * np.clip((y1 - alt) * w, 0, 1)
    u = (x - (alt - y0)) % 1.0
    barra = lambda a, b: np.clip(np.minimum((u - a) % 1.0, (b - u) % 1.0) * w * .7, 0, 1) * (((u - a) % 1.0) < (b - a)) * dentro
    pinta(barra(.02, .56), AZUL)
    pinta(barra(.62, .80), AMARELO)
    pinta(barra(.86, .92), AZUL)
    # frisos de metal, com luz em cima e sombra na parede
    for yc, l in ((y0 - .035, .016), (y1 + .035, .016), (rod + .02, .020)):
        d = alt - yc
        t = np.clip(d / l, -1, 1)
        metal = rgb("#B4BCC3") * (1 + .20 * np.sin(t * 2.2) + .22 * perto(t - .45, .22))[..., None]
        cor *= (1 - .30 * perto(np.minimum(d + l, 0), .022) * (d < -l))[..., None]
        cor = np.where(linha(d, l), metal, cor)
    # rodapé grafite, com sulco e pingo de luz na quina
    grafite = rgb(RODAPE) * (1 + .05 * ruido(r, h, w, 24) * .5 + .04 * ruido(r, h, w, 3) * .5 - .35 * perto(alt - .20, .005) + .15 * perto(alt - .192, .004))[..., None]
    cor = np.where((alt < rod)[..., None], grafite, cor)
    cor *= (1 - .30 * np.exp(-alt / .10))[..., None] * (1 - .10 * np.exp(-(3 - alt) / .12))[..., None]
    return Image.fromarray(np.clip(cor, 0, 255).astype("uint8")).resize((W, H), Image.LANCZOS)


def le_glb(arq):
    """(dicionário do glTF, bloco de dados) de um .glb."""
    b = arq.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def troca_imagem(origem, nome, img, cores=None, bruto=None):
    """Copia uma peça da construção trocando só a imagem e os nomes: malha, pivô e UV ficam idênticos.
    cores: cor das partes sem textura."""
    g, dados = le_glb(OBRA / f"{origem}.glb")
    v = g["bufferViews"][g["images"][0]["bufferView"]]
    assert v is g["bufferViews"][-1]
    f = io.BytesIO()
    img.save(f, "PNG", optimize=True)
    dados = dados[:v["byteOffset"]] + f.getvalue()
    v["byteLength"] = len(f.getvalue())
    dados += b"\0" * (-len(dados) % 4)
    g["buffers"][0]["byteLength"] = len(dados)
    imagem = g["images"][0]["name"] = nome.replace("_porta", "")
    for m in g["materials"]:
        if "baseColorTexture" in m["pbrMetallicRoughness"]:
            m["name"] = imagem
            m["pbrMetallicRoughness"]["roughnessFactor"] = bruto or m["pbrMetallicRoughness"]["roughnessFactor"]
        elif cores:
            m["pbrMetallicRoughness"]["baseColorFactor"] = [*linear(cores).tolist(), 1]
    for n in g["nodes"]:
        n["name"] = n["name"].replace(origem, nome) if len(g["nodes"]) > 1 else nome
    grava(OBRA / f"{nome}.glb", g, dados)
    print(f"{nome}: ok, {len(dados) // 1024} KB")


def grava(arq, g, dados):
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    arq.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(dados)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(dados), 0x004E4942) + dados)


def fachada():
    troca_imagem("parede_fachada", "parede_fachada_esportes", textura())


# --- prédio da cidade ----------------------------------------------------------------------------
def enfeite(m, id, cores, esc, pos, gira):
    """Um produto da loja em tamanho de letreiro, com as cores já fixas (o prédio não é tingido pelo jogo)."""
    g, d = le_glb(RAIZ / PASTA / f"{id}.glb")
    ini = len(m.pecas)

    def dado(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        t = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        x = np.frombuffer(d, t, a["count"] * {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]], v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], -1)
        return x / np.iinfo(t).max if a.get("normalized") else x
    for p in (p for me in g["meshes"] for p in me["primitives"]):
        P, C = dado(p["attributes"]["POSITION"]).astype(float), dado(p["attributes"]["COLOR_0"])[:, :3]
        _, um, volta = np.unique(P.round(5), axis=0, return_index=True, return_inverse=True)
        C = np.where(C <= .04045, C / 12.92, ((C + .055) / 1.055) ** 2.4)[um]
        F = volta.reshape(-1)[dado(p["indices"]).reshape(-1, 3).astype(int)]
        cor = linear(cores.get(g["materials"][p["material"]]["name"].rsplit("_", 1)[1], "#FFFFFF"))
        m.malha("atlas", P[um], [tuple(map(int, f)) for f in F if len(set(f)) == 3], cor=lambda L, c=C * cor: c, lim=50, faz_sombra=False)
    move(m, ini, pos, gira, esc)


def predio():
    m = Modelo("predio_esportes", "assets/modelos/loja/esportes/predio_esportes.glb", sombra=.45, alcance=.7)
    A = lambda t, base, cor, ch=.03, **kw: m.caixa("atlas", t, base=base, ch=ch, seg=1, cor=cor, **kw)
    zf = 7.0
    # corpo, com a frente aberta nas vitrines
    m.malha("atlas", [(x, y, z) for x in (-5.5, 5.5) for y in (.45, 3.3) for z in (-5, zf)],
            [(0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4)], cor=CONCRETO)
    m.caixa("atlas", (11.04, .45, 11.7), base=(0, 0, .83), ch=0, fora=("y-",), cor=RODAPE)
    for s in (-1, 1):  # o rodapé da frente para na porta
        A((4.22, .45, .7), (s * 3.41, 0, zf - .33), RODAPE, .03, fora=("y-", "z-"))
    A((11.16, .30, 12.16), (0, 3.30, 1.0), RODAPE, .05, fora=())
    A((10.5, .02, 11.5), (0, 3.595, 1.0), "#8B9096", 0, fora=("y-", "x-", "x+", "z-", "z+"))
    for x, w in ((-5.2, .6), (-1.52, .44), (1.52, .44), (5.2, .6)):  # pilares
        A((w, 1.95, .5), (x, .45, zf - .25), CONCRETO, 0, fora=("y-", "y+", "z-"))
    # vitrines: caixa rasa iluminada, com mostruário
    for s in (-1, 1):
        cx = s * 3.32
        m.malha("atlas", [(cx + a * 1.6, y, z) for a in (-1, 1) for y in (.45, 2.42) for z in (5.9, zf)],
                [(0, 4, 6, 2), (0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3)], cor=lambda L: np.where(L[:, 2:3] < 6, linear("#FFE9BE"), linear("#E8C892")), lim=20)
        for a in (-1.6, 0, 1.6):  # caixilho
            m.caixa("atlas", (.09, 1.95, .09), (cx + a, 1.43, zf - .06), ch=0, cor=RODAPE)
        m.caixa("atlas", (3.2, .10, .12), (cx, .50, zf - .05), ch=0, cor=RODAPE, fora=("y-", "z-", "x-", "x+"))
        A((3.0, .30, .6), (cx, .45, 6.4), "#F5F1E8", 0, fora=("y-", "z-"))
        for k, (dx, c) in enumerate(((-1.17, AZUL), (-.45, "#E4572E"), (.45, AMARELO), (1.17, "#1F7A4D"))):  # camisetas no fundo da vitrine
            cam = [(-.13, 0), (.13, 0), (.14, .34), (.21, .27), (.29, .36), (.15, .52), (.06, .55), (0, .50), (-.06, .55), (-.15, .52), (-.29, .36), (-.21, .27), (-.14, .34)]
            recorte(m, "atlas", [(cx + dx + x * 1.15, 1.28 + y * 1.25) for x, y in cam], 0, 6.1, 0, fundo=False, cor=c)
            if (k + (s > 0)) % 2:  # bola ou caixa de tênis no praticável
                p = m.torno("atlas", [(0, -1), (.75, -.66), (1, 0), (.75, .66), (0, 1)], lados=6, cor="#F3EFE6", lim=70)
                p["P"] = p["L"] * .17 + [cx + dx, .92, 6.45]
            else:
                m.caixa("atlas", (.42, .20, .28), (cx + dx, .85, 6.45), ch=0, fora=("y-", "z-"), cor=c)
    # porta dupla de vidro
    m.caixa("atlas", (2.6, 1.95 + .45, .06), (0, 1.22, zf - .22), ch=0, fora=("x-", "x+", "y-", "y+", "z-"), cor="#33566A")
    for x in (-.62, .62):
        m.moldura("atlas", (1.24, 2.34), (1.04, 2.10), .08, (x, 1.20, zf - .20), ch=0, eixo="z", cor=ACO)
        m.caixa("atlas", (.05, .70, .06), (x * .22, 1.15, zf - .09), ch=0, cor=AMARELO)
        m.malha("atlas", [(x - .38, .55, zf - .185), (x - .16, .55, zf - .185), (x + .34, 1.95, zf - .185), (x + .12, 1.95, zf - .185)], [(0, 1, 2, 3)], cor="#6F9CB3")
    A((2.7, .10, .9), (0, 0, zf + .2), "#A9A9A4", 0, fora=("y-",))
    # marquise fina e testeira de miolo liso
    A((10.9, .10, .95), (0, 2.38, zf + .30), RODAPE, .02)
    m.caixa("atlas", (10.92, .045, .03), (0, 2.43, zf + .78), ch=0, cor=AMARELO)
    for x in (-4.4, -2.2, 0, 2.2, 4.4):
        m.caixa("atlas", (.5, .02, .22), (x, 2.372, zf + .52), ch=0, fora=("y+",), cor="#FFF2CC")
    A((11.1, .82, .36), (0, 2.46, zf + .12), "#20507F", .04)
    face = zf + .3012

    def barras(lados, z0, y0, y1, incl=.8, esp=None):
        """Barras inclinadas da faixa de velocidade na frente: [(x embaixo, largura, cor)]."""
        for x, w, c in lados:
            d = (y1 - y0) * incl
            m.malha("atlas", [(x, y0, z0), (x + w, y0, z0), (x + w + d, y1, z0), (x + d, y1, z0)], [(0, 1, 2, 3)], cor=c)
    barras([(-5.45, .62, AZUL), (-4.70, .26, AMARELO), (-4.32, .10, AZUL), (3.58, .10, AZUL), (3.82, .26, AMARELO), (4.22, .62, AZUL)], face, 2.51, 3.23)
    for s in (-1, 1):  # a mesma faixa, grande, nas laterais
        ini = len(m.pecas)
        barras([(-3.2, 3.4, AZUL), (.55, 1.0, AMARELO), (1.9, .34, AZUL)], 0, .85, 2.75, 1.0)
        move(m, ini, (s * 5.512, 0, 1.0), (0, 90 * s, 0))
        for y in (.80, 2.80):
            m.caixa("atlas", (.05, .06, 11.9), (s * 5.52, y, 1.0), ch=0, cor=ACO)
    m.caixa("atlas", (1.1, 2.0, .06), (-3.6, 1.0, -5.02), ch=0, cor="#7C838B")  # porta de serviço
    for x, z in ((2.6, -2.6), (-2.2, -1.8)):  # ar-condicionado
        A((1.3, .62, 1.0), (x, 3.6, z), "#C9CED1", 0, fora=("y-",))
    # em cima da testeira: bola e tênis grandes, os mesmos modelos da loja
    A((1.0, .16, .8), (-3.4, 3.58, 6.3), RODAPE, 0, fora=("y-",))
    A((2.5, .16, 1.0), (3.1, 3.58, 6.3), RODAPE, 0, fora=("y-",))
    enfeite(m, "bola_futsal", dict(pintura="#F8F5EC", detalhe=AZUL), 7.4, (-3.4, 3.70, 6.3), (10, 25, 0))
    enfeite(m, "tenis_corrida", dict(pintura=AZUL, detalhe=AMARELO), 8.4, (3.1, 3.74, 6.3), (0, -78, 0))
    return m.exportar()


if __name__ == "__main__":
    for q in sys.argv[1:] or ("fachada", "predio"):
        globals()[q]()
