"""Bichos e objetos das missões e dos eventos da cidade (src/mundo). Y pra cima, frente em +Z, metros, adulto = 1,40 m.
Uso: /opt/bpyenv/bin/python fontes_blender/mundo/coisas.py [ids...]"""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "estudio"))
from base import Modelo, contorno, elipse, giro  # noqa: E402
import bmesh  # noqa: E402

PASTA = "assets/modelos/mundo/"
FEITOS = {}


def modelo(**op):
    def deco(f):
        def faz():
            m = Modelo(f.__name__, PASTA + f.__name__ + ".glb", **op)
            f(m)
            m.exportar()
        FEITOS[f.__name__] = faz
        return f
    return deco


def ovo(m, r, pos, cor, rot=None, u=14, v=9, no=None, corta=None):
    """Elipsoide. corta: só o que fica acima dessa altura (mancha, tampa)."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1)
    for q in bm.verts:
        q.co = (q.co.x * r[0], q.co.z * r[1], q.co.y * r[2])
    bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    if corta is not None:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, corta, 0), plane_no=(0, 1, 0), clear_inner=True)
    return m._bm("atlas", bm, pos, rot=rot, cor=cor, lim=70, no=no)


def cara(m, y, z, olho, abre, cor_nariz, focinho, cor_focinho, no="cabeca"):
    """Olhos grandes com brilho, focinho claro e nariz."""
    for s in (-1, 1):
        ovo(m, (olho * .85, olho, olho * .5), (s * abre, y, z), "#2B2326", u=12, v=8, no=no)
        ovo(m, (olho * .28, olho * .28, olho * .2), (s * abre + olho * .25, y + olho * .4, z + olho * .45), "#FFFFFF", u=8, v=5, no=no)
    ovo(m, focinho, (0, y - olho * 1.55, z - .002), cor_focinho, no=no)
    ovo(m, (focinho[0] * .36, focinho[1] * .34, .012), (0, y - olho * 1.55 + focinho[1] * .62, z + focinho[2] * .82), cor_nariz, u=10, v=6, no=no)


@modelo()
def gato(m):
    """Gatinho laranja sentado, com listras, coleira e rabo enrolado."""
    L, E, C = "#F2A24B", "#D97C2B", "#FFF1DC"
    ovo(m, (.115, .15, .13), (0, .14, -.02), L)                      # corpo sentado
    ovo(m, (.075, .11, .06), (0, .15, .07), C)                       # peito
    for s in (-1, 1):
        ovo(m, (.045, .06, .085), (s * .085, .05, .02), L, u=12, v=7)  # coxa
        ovo(m, (.032, .026, .045), (s * .05, .026, .115), C, u=10, v=6)  # patinha
    for k, (y, w) in enumerate(((.20, .118), (.15, .128), (.10, .122))):  # listras nas costas
        m.tubo("atlas", [(w * np.sin(a) * .92, y + .015 * np.cos(a * 2), -.02 - (w + .012) * np.cos(a)) for a in np.linspace(-.8, .8, 7)], .011, lados=5, cor=E)
    m.pivo("cabeca", (0, .27, .02))
    ovo(m, (.135, .115, .115), (0, .36, .03), L, u=18, v=11, no="cabeca")
    for s in (-1, 1):
        m.prisma("atlas", [(-.055, .03), (.055, .03), (.012, -.105), (-.012, -.105)], .034, (s * .080, .435, .018), ch=.010, eixo="z", cor=L, no="cabeca")
        m.prisma("atlas", [(-.028, 0), (.028, 0), (.004, -.066), (-.004, -.066)], .008, (s * .080, .448, .047), ch=.002, eixo="z", cor="#F7B9A8", no="cabeca")
        for d in (-.012, .012):
            m.tubo("atlas", [(s * .05, .325 + d * .4, .138), (s * .15, .325 + d * 2.0, .115)], .0028, lados=4, cor="#FFFFFF", no="cabeca")
    for x in (-.035, 0, .035):
        m.tubo("atlas", [(x, .465 - abs(x) * .5, .075), (x * .9, .425, .128)], .008, lados=5, cor=E, no="cabeca")
    cara(m, .375, .132, .024, .052, "#E8798A", (.045, .030, .028), C)
    m.torno("atlas", [(.082, 0), (.092, .008), (.092, .020), (.082, .028)], (0, .255, .015), lados=18, cor="#2F7FD6")
    ovo(m, (.017, .017, .017), (0, .248, .108), "#F6C945", u=10, v=7)
    m.pivo("rabo", (0, .06, -.13))
    a = np.linspace(0, 1, 9)
    m.tubo("atlas", [(.12 * np.sin(t * 2.6), .05 + .20 * t, -.13 - .09 * np.sin(t * 2.0)) for t in a], [.026 - .006 * t for t in a], lados=8, cor=L, no="rabo")
    ovo(m, (.026, .030, .026), (.12 * np.sin(2.6), .255, -.13 - .09 * np.sin(2.0)), C, u=10, v=7, no="rabo")


@modelo()
def cachorro(m):
    """Vira-lata caramelo em pé, orelha caída, mancha no olho e coleira vermelha."""
    L, E, C = "#D99A55", "#8A5630", "#FFF0DA"
    ovo(m, (.13, .125, .20), (0, .27, -.03), L, u=16)
    ovo(m, (.095, .10, .10), (0, .245, .09), C)
    ovo(m, (.10, .06, .10), (.03, .345, -.09), E)
    for s in (-1, 1):
        for z in (.09, -.15):
            m.cilindro("atlas", .040, .18, (s * .075, .015, z), lados=10, ch=.010, r2=.050, cor=L)
            ovo(m, (.047, .030, .058), (s * .075, .028, z + .014), C, u=10, v=6)
    m.pivo("cabeca", (0, .36, .12))
    ovo(m, (.145, .130, .125), (0, .47, .15), L, u=18, v=11, no="cabeca")
    ovo(m, (.060, .062, .030), (-.062, .50, .243), E, no="cabeca")
    for s in (-1, 1):
        ovo(m, (.030, .095, .060), (s * .150, .455, .13), E, rot=(0, 0, s * 14), no="cabeca")
    cara(m, .495, .265, .026, .060, "#33272A", (.070, .046, .062), C)
    ovo(m, (.026, .008, .040), (0, .408, .315), "#EE7C86", rot=(28, 0, 0), u=10, v=6, no="cabeca")   # língua
    m.torno("atlas", [(.098, 0), (.108, .010), (.108, .026), (.098, .036)], (0, .345, .10), lados=18, rot=(28, 0, 0), cor="#D8433A")
    ovo(m, (.020, .022, .010), (0, .325, .213), "#F6C945", u=10, v=7)
    m.pivo("rabo", (0, .33, -.20))
    a = np.linspace(0, 1, 7)
    m.tubo("atlas", [(0, .32 + .16 * t, -.20 - .10 * np.sin(t * 2.4)) for t in a], [.030 - .014 * t for t in a], lados=8, cor=L, no="rabo")


@modelo(alcance=.06)
def carteira(m):
    """Carteira de couro entreaberta, com notas saindo."""
    K = "#A65A33"
    m.caixa("atlas", (.26, .016, .19), base=(0, 0, 0), ch=.007, cor=K)
    m.caixa("atlas", (.26, .016, .19), pos=(0, .052, -.012), ch=.007, rot=(-14, 0, 0), cor="#B96A3F")
    m.caixa("atlas", (.262, .050, .018), base=(0, .002, -.094), ch=.008, cor="#8C4826")
    for x, c, r in ((-.035, "#7DBB6E", 7), (.035, "#8FCB80", -6)):
        m.caixa("atlas", (.15, .006, .13), pos=(x, .027 + x * .1, .045), ch=.002, seg=1, rot=(-6, r, 0), cor=c)
        ovo(m, (.028, .003, .020), (x, .033 + x * .1, .085), "#E6F4D8", rot=(-6, 0, 0), u=12, v=5)
    m.caixa("atlas", (.050, .034, .012), base=(0, .012, .097), ch=.005, cor="#8C4826")
    ovo(m, (.013, .013, .008), (0, .030, .106), "#F6C945", u=12, v=6)
    m.caixa("atlas", (.085, .004, .055), pos=(-.07, .066, .01), ch=.002, seg=1, rot=(-14, 0, 0), cor="#C98055")


@modelo()
def cofrinho(m):
    """Porquinho gorducho com a moeda entrando nas costas. A `tampa` some quando ele se abre."""
    R, E = "#F59AAE", "#E37690"
    ovo(m, (.21, .185, .25), (0, .25, 0), R, u=22, v=13)
    for s in (-1, 1):
        for z in (.11, -.12):
            m.cilindro("atlas", .048, .10, (s * .105, 0, z), lados=12, ch=.012, r2=.058, cor=E)
        m.prisma("atlas", [(-.045, 0), (.045, 0), (.02, .085), (-.012, .090)], .028, (s * .105, .395, .125), ch=.009, rot=(80, 0, -s * 22), cor=E)
        ovo(m, (.022, .026, .012), (s * .085, .305, .222), "#2B2326", u=12, v=8)
        ovo(m, (.007, .008, .005), (s * .085 + .007, .316, .233), "#FFFFFF", u=8, v=5)
        ovo(m, (.030, .018, .010), (s * .125, .250, .205), "#FF7F97", u=10, v=6)
    m.cilindro("atlas", .068, .055, (0, .25, .225), eixo="z", lados=18, ch=.014, cor=E)
    for s in (-1, 1):
        ovo(m, (.012, .019, .006), (s * .025, .25, .281), "#B4506B", u=10, v=6)
    m.caixa("atlas", (.022, .012, .13), pos=(0, .432, -.02), ch=.004, cor="#8C3A52")
    m.cilindro("atlas", .066, .016, (-.008, .475, -.02), eixo="x", lados=22, ch=.005, cor="#F6C945")
    m.cilindro("atlas", .046, .020, (-.010, .475, -.02), eixo="x", lados=18, ch=.003, cor="#E0A72C")
    a = np.linspace(0, 2 * np.pi * 1.4, 16)
    m.tubo("atlas", [(.026 * np.cos(t), .30 + .026 * np.sin(t), -.245 - .006 * i) for i, t in enumerate(a)], .010, lados=6, cor=E)


@modelo(chao=False)
def disjuntor(m):
    """Quadro de luz de parede (encosta em z = 0): tampa aberta, quatro chaves e o raio amarelo. Chaves: `chave1..4`, giram em X."""
    m.caixa("atlas", (.44, .58, .10), pos=(0, 0, .05), ch=.014, cor="#C9CED1")
    m.caixa("atlas", (.37, .51, .012), pos=(0, 0, .101), ch=.004, cor="#3A3D45")
    m.caixa("atlas", (.33, .10, .012), pos=(0, .185, .110), ch=.004, cor="#F2B33D")
    m.prisma("atlas", [(.012, .042), (-.026, -.006), (-.004, -.006), (-.012, -.042), (.026, .008), (.004, .008)], .008, (0, .185, .114), ch=.001, seg=1, eixo="z", cor="#2B2326")
    for i in range(4):
        x = -.123 + i * .082
        m.caixa("atlas", (.066, .20, .022), pos=(x, .02, .112), ch=.005, cor="#F4EBDC")
        m.caixa("atlas", (.040, .110, .008), pos=(x, .02, .124), ch=.003, cor="#8C9095")
        n = f"chave{i + 1}"
        m.pivo(n, (x, .02, .122))
        m.caixa("atlas", (.030, .040, .046), pos=(x, .036, .140), ch=.006, cor="#D8433A", no=n)
        ovo(m, (.012, .012, .006), (x, -.115, .108), "#6FC27A", u=10, v=6)
    m.caixa("atlas", (.24, .07, .010), pos=(0, -.195, .109), ch=.003, cor="#F4EBDC")
    m.caixa("atlas", (.018, .58, .40), pos=(-.232, 0, .245), ch=.007, cor="#DDE1E3")
    m.cilindro("atlas", .030, .30, (0, .285, .05), lados=12, ch=.004, cor="#8C9095")


@modelo()
def barraca(m):
    """Barraca de feira: bancada com caixotes de fruta e toldo listrado. A loja fica atrás (-Z)."""
    M, V, B = "#C98E5B", "#E4572E", "#FFF3DC"
    for x in (-.92, .92):
        for z in (-.42, .42):
            m.caixa("atlas", (.055, 1.95 if z < 0 else 1.70, .055), base=(x, 0, z), ch=.010, cor="#8A5836")
    m.caixa("atlas", (1.92, .05, .90), base=(0, .68, 0), ch=.012, seg=1, cor=M)
    n = 9
    for i in range(n):                                                    # saia de pano listrada
        x = -.90 + (i + .5) * 1.8 / n
        m.caixa("atlas", (1.8 / n + .002, .56, .022), base=(x, .11, .43 + .012 * (i % 2)), ch=0, cor=V if i % 2 == 0 else B)
    for i in range(n):                                                    # toldo com a aba
        x = -1.06 + (i + .5) * 2.12 / n
        c = V if i % 2 == 0 else B
        m.perfil("atlas", [(-.62, 1.99), (.70, 1.66), (.70, 1.63), (-.62, 1.96)], 2.12 / n + .001, x, ch=.004, seg=1, cor=c)
        pts = [(-.5, 0), (.5, 0), (.5, -.6)] + [(.5 * np.cos(t), -.6 - .4 * np.sin(t)) for t in np.linspace(.4, np.pi - .4, 5)] + [(-.5, -.6)]
        m.prisma("atlas", [(q * 2.12 / n, -w * .19) for q, w in pts], .020, (x, 1.665, .69), ch=.003, seg=1, eixo="z", cor=c)
    rng = np.random.default_rng(4)
    for k, (x, cor, r, f) in enumerate(((-.62, "#E8392B", .062, "#4E8F3A"), (-.02, "#F39A25", .066, "#4E8F3A"), (.60, "#7DB843", .064, "#6B4A2A"))):
        m.caixa("atlas", (.54, .035, .60), base=(x, .73, .05), ch=.006, rot=(9, 0, 0), cor="#B47B46")
        for z, y in ((.35, .74), (-.25, .82)):
            m.caixa("atlas", (.54, .13, .025), base=(x, y - .02, z), ch=.006, cor="#D8A268")
        for s in (-1, 1):
            m.caixa("atlas", (.025, .12, .60), base=(x + s * .258, .755, .05), ch=.006, rot=(9, 0, 0), cor="#D8A268")
        for i in range(4):
            for j in range(4):
                q = r * rng.uniform(.94, 1.06)
                ovo(m, (q, q * .94, q), (x - .18 + i * .12 + rng.uniform(-.01, .01), .845 + (.03 if (i + j) % 2 else 0) - (j - 1.5) * .022, -.14 + j * .125), cor, u=7, v=5)
                if (i + j) % 3 == 0:
                    ovo(m, (.016, .012, .016), (x - .18 + i * .12, .845 + r * .95 - (j - 1.5) * .022 + (.03 if (i + j) % 2 else 0), -.14 + j * .125), f, u=5, v=3)


@modelo()
def camera_tripe(m):
    """Celular filmando num tripé com anel de luz."""
    K = "#33363D"
    for a in (90, 210, 330):
        t = np.radians(a)
        m.tubo("atlas", [(0, .52, 0), (.30 * np.cos(t), .015, -.30 * np.sin(t))], .015, lados=8, cor=K)
        ovo(m, (.025, .018, .025), (.30 * np.cos(t), .018, -.30 * np.sin(t)), "#6B7078", u=10, v=6)
    m.cilindro("atlas", .020, .58, (0, .46, 0), lados=12, cor="#6B7078")
    m.cilindro("atlas", .032, .07, (0, .49, 0), lados=12, ch=.008, cor=K)
    c = np.linspace(0, 2 * np.pi, 25)[:-1]
    m.tubo("atlas", [(.21 * np.cos(t), 1.22 + .21 * np.sin(t), 0) for t in c], .030, lados=8, fechado=True, cor=K)
    m.tubo("atlas", [(.21 * np.cos(t), 1.22 + .21 * np.sin(t), .013) for t in c], .025, lados=8, fechado=True, cor="#FFF6DC")
    m.caixa("atlas", (.13, .25, .020), pos=(0, 1.215, .010), ch=.010, cor=K)
    m.caixa("atlas", (.112, .222, .004), pos=(0, 1.215, -.002), ch=.002, seg=1, cor="#8FD3E8")
    m.cilindro("atlas", .014, .008, (.036, 1.30, .018), eixo="z", lados=12, ch=.002, cor="#1C1E22")
    m.cilindro("atlas", .007, .010, (.036, 1.30, .020), eixo="z", lados=10, ch=.001, cor="#7FB6E8")
    m.cilindro("atlas", .010, .008, (-.036, 1.31, .018), eixo="z", lados=10, ch=.002, cor="#E4372E")


@modelo(alcance=.06)
def caderno(m):
    """Caderno de anotações de capa azul com espiral e lápis."""
    m.caixa("atlas", (.22, .012, .29), base=(0, 0, 0), ch=.004, cor="#1F5FA8")
    m.caixa("atlas", (.205, .024, .275), base=(.004, .011, 0), ch=.003, cor="#FFF8E8")
    m.caixa("atlas", (.22, .012, .29), base=(0, .034, 0), ch=.004, cor="#2F7FD6")
    m.caixa("atlas", (.13, .004, .075), base=(.012, .0445, -.055), ch=.002, seg=1, cor="#FFF3DC")
    for i in range(3):
        m.caixa("atlas", (.09, .002, .006), base=(.012, .0482, -.077 + i * .022), ch=0, cor="#B9A68A")
    for i in range(9):
        z = -.12 + i * .03
        m.tubo("atlas", [(-.110 + .024 * np.cos(t), .024 + .027 * np.sin(t), z) for t in np.linspace(0, 2 * np.pi, 11)[:-1]], .0035, lados=5, fechado=True, cor="#C9CED1")
    m.cilindro("atlas", .010, .17, (-.055, .056, .075), eixo="x", lados=6, ch=0, cor="#F2B33D")
    m.cilindro("atlas", .010, .028, (.115, .056, .075), eixo="x", lados=6, ch=0, r2=.002, cor="#F6DDB8")
    m.cilindro("atlas", .0105, .022, (-.077, .056, .075), eixo="x", lados=8, ch=.003, cor="#EE7C86")


if __name__ == "__main__":
    for id in sys.argv[1:] or FEITOS:
        FEITOS[id]()
