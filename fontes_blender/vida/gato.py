"""O gato da rua em pé. O modelo da missão (mundo/gato.glb) já nasce sentado, e andando ele escorregava sentado: aqui
a cabeça dele ganha um corpo de quatro patas, no mesmo molde do cachorro (UV = membro e pelo, UV2 = eixo do membro),
e quem senta, deita e anda é o shader. Não precisa do Blender: python3 fontes_blender/vida/gato.py troca só o "gato" em
gente.glb (rodou gente.py de novo? rode este depois)."""
import numpy as np
from comum import Glb, SAIDA, gravar

PELO, PATA, COLEIRA = np.array([.86] * 3), np.array([.97, .94, .88]), np.array([.16, .45, .80])
PERNA = .165  # altura do quadril


def casca(aneis, membro, eixo, lados):
    """Um tubo de anéis [(centro, raio x, raio do outro lado, eixo u, eixo v, cor, tinta)], fechado nas pontas."""
    V, C, T = [], [], []
    for c, rx, ry, u, v, cor, tinta in aneis:
        for k in range(lados):
            a = 2 * np.pi * (k + .5) / lados
            V.append(np.array(c) + np.array(u) * np.cos(a) * rx + np.array(v) * np.sin(a) * ry)
            C.append(cor(V[-1]) if callable(cor) else cor)
            T.append(tinta(V[-1]) if callable(tinta) else tinta)
    F = []
    for i in range(len(aneis) - 1):
        for k in range(lados):
            a, b = i * lados + k, i * lados + (k + 1) % lados
            F += [(a, b, b + lados), (a, b + lados, a + lados)]
    for i in (0, len(aneis) - 1):
        V.append(np.array(aneis[i][0], float)); C.append(C[i * lados]); T.append(T[i * lados])
        F += [(i * lados + k, i * lados + (k + 1) % lados, len(V) - 1) for k in range(lados)]
    V, C, T, F = np.array(V, float), np.array(C, float), np.array(T, float), np.array(F)
    meio = np.array([a[0] for a in aneis], float)
    N = np.zeros_like(V)
    certo = []
    for f in F:
        n = np.cross(V[f[1]] - V[f[0]], V[f[2]] - V[f[0]])
        p = V[f].mean(0)
        fora = p - meio[np.argmin(np.linalg.norm(meio - p, axis=1))]
        if n @ fora < 0:
            n, f = -n, f[[0, 2, 1]]
        certo.append(f[[0, 2, 1]])  # a frente da face no Godot é no sentido do relógio; o importador do glTF vira
        N[f] += n
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    I = np.array(certo)[:, [0, 2, 1]].reshape(-1)
    return dict(P=V[I], N=N[I], C=C[I], UV=np.c_[np.full(len(V), membro), T][I], UV2=np.tile(eixo, (len(V), 1)).astype(float)[I])


def corpo():
    def cor(p):
        barriga = np.clip((.165 - p[1]) / .05, 0, 1)
        peito = np.clip((-.085 - p[2]) / .04, 0, 1) * np.clip((.245 - p[1]) / .04, 0, 1)
        risca = .80 if p[1] > .2 and int(np.floor((p[2] + .2) / .034)) % 2 == 0 else 1.0
        k = max(barriga, peito)
        return PELO * risca * (1 - k) + PATA * k

    def tinta(p):
        return 1 - max(np.clip((.165 - p[1]) / .05, 0, 1), np.clip((-.085 - p[2]) / .04, 0, 1) * np.clip((.245 - p[1]) / .04, 0, 1))

    perfil = [(-.172, .030, .030, .225), (-.150, .062, .062, .215), (-.105, .080, .078, .200), (-.05, .080, .074, .198), (.01, .078, .070, .200),
              (.07, .084, .076, .201), (.12, .082, .077, .203), (.158, .058, .056, .208), (.176, .024, .024, .212)]
    return casca([((0, y, z), rx, ry, (1, 0, 0), (0, 1, 0), cor, tinta) for z, rx, ry, y in perfil], 0, (0, 0), 12)


def perna(x, z, membro):
    frente = z < 0
    grosso = .030 if frente else .036
    an = [((x, .205, z), grosso * 1.05, grosso * 1.25, PELO, 1), ((x, .13, z + (0 if frente else .008)), grosso, grosso * 1.1, PELO, 1),
          ((x, .065, z + (0 if frente else .012)), .024, .025, PELO, 1), ((x, .045, z), .024, .026, PATA, 0),
          ((x, .020, z - .010), .029, .036, PATA, 0), ((x, .001, z - .010), .026, .033, PATA * .92, 0)]
    return casca([(c, rx, rz, (1, 0, 0), (0, 0, 1), cor, t) for c, rx, rz, cor, t in an], membro, (PERNA, z), 7)


def rabo():
    pts = np.array([(0, .225, .150), (0, .240, .195), (0, .275, .232), (0, .325, .248), (0, .375, .240), (0, .415, .222), (0, .440, .205)])
    an = []
    for i, p in enumerate(pts):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        r = [.022, .022, .021, .020, .020, .018, .008][i]
        ponta = i >= 5
        an.append((p, r, r, (1, 0, 0), np.cross(t, (1, 0, 0)), PATA if ponta else PELO * (.8 if i % 2 else 1), 0 if ponta else 1))
    return casca(an, 6, (.225, .150), 6)


def coleira():
    an = []
    u, v = np.array([1, 0, 0]), np.array([0, .80, .60])
    eixo = np.cross(u, v)
    for d, r in ((-.014, .060), (-.008, .074), (.008, .074), (.014, .060)):
        an.append((np.array([0, .262, -.142]) + eixo * d, r, r, u, v, COLEIRA, 0))
    return casca(an, 0, (0, 0), 12)


def cabeca(m):
    de = np.round(m["UV"][:, 0]) == 5
    eixo = m["UV2"][de][0]
    novo = np.array([.285, -.150])
    return dict(P=m["P"][de] + [0, novo[0] - eixo[0], novo[1] - eixo[1]], N=m["N"][de], C=m["C"][de], UV=m["UV"][de], UV2=np.tile(novo, (de.sum(), 1)))


if __name__ == "__main__":
    g = Glb(SAIDA / "gente.glb")
    malhas = {}
    for n in g.j["nodes"]:
        p = g.j["meshes"][n["mesh"]]["primitives"][0]
        at, I = p["attributes"], g.ler(p["indices"]).reshape(-1)
        malhas[n["name"]] = dict(P=g.ler(at["POSITION"])[I], N=g.ler(at["NORMAL"])[I], C=g.ler(at["COLOR_0"])[I][:, :3], UV=g.ler(at["TEXCOORD_0"])[I], UV2=g.ler(at["TEXCOORD_1"])[I])
    partes = [cabeca(malhas["gato"]), corpo(), coleira(), rabo()]
    for x, z, m in ((.046, -.105, 2), (-.046, -.105, 1), (.046, .120, 1), (-.046, .120, 2)):  # diagonais juntas
        partes.append(perna(x, z, m))
    malhas["gato"] = {k: np.concatenate([q[k] for q in partes]) for k in partes[0]}
    gravar(SAIDA / "gente.glb", malhas)
