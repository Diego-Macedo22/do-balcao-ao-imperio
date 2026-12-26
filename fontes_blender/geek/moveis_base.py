"""Ferramentas de móvel de prateleira que valem pra qualquer ramo: as mesmas de esportes/moveis.py (caixa por limites, chapa,
etiqueta, prateleira), com o acabamento e a pasta de cada loja. Usado por geek/moveis_geek.py e roupas/moveis.py."""
import importlib.util, pathlib, sys
import numpy as np
AQUI = pathlib.Path(__file__).resolve().parents[1]
sys.path[:0] = [str(AQUI / "estudio"), str(AQUI / "esportes")]
from base import Modelo  # noqa: E402
_s = importlib.util.spec_from_file_location("moveis_esportes", AQUI / "esportes/moveis.py")  # o nome "moveis" já é do ramo
_e = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_e)
cx, placa, chapa, disco, etiqueta, cano, prateleira, ret2, dupla = _e.cx, _e.placa, _e.chapa, _e.disco, _e.etiqueta, _e.cano, _e.prateleira, _e.ret, _e.dupla


def movel_de(pasta, pecas, acab, feitos):
    """Decorador `movel(teto)`: monta, confere a medida do catálogo e o teto de triângulos."""
    def movel(teto, **op):
        def marca(f):
            def faz():
                m = Modelo(f.__name__, pasta + f.__name__ + ".glb", acab, sombra=op.get("sombra", .5), alcance=op.get("alcance", .22))
                m.alfa["vidro"] = .3
                f(m)
                tri = m.exportar(False)
                P = np.concatenate([p["P"] for p in m.pecas])
                a, b, t = P.min(0), P.max(0), pecas[f.__name__]["tamanho"]
                fora = [round(float(x), 3) for x in (b[0] - t[0] / 2, -t[0] / 2 - a[0], b[1] - t[1], -a[1], b[2] - t[2] / 2, -t[2] / 2 - a[2])]
                aviso = " !!! passa da medida %s: %s" % (t, fora) if max(fora) > .004 else ""
                print(f"{f.__name__}: {tri} triângulos" + (f" (teto {teto})" if tri > teto else "") + aviso)
            feitos[f.__name__] = faz
            return f
        return marca
    return movel
