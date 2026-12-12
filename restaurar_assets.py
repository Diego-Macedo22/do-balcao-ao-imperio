"""Restaura os assets binarios (.glb/.wav) a partir dos .b64 em assets_binarios/.
Motivo: a ferramenta de envio da Marin ao GitHub so aceita texto.
Uso: python3 restaurar_assets.py  (na raiz do projeto)"""
import base64, pathlib
root=pathlib.Path(__file__).parent
for p in sorted((root/"assets_binarios").rglob("*.b64")):
    rel=p.relative_to(root/"assets_binarios")
    dest=root/str(rel)[:-4]
    dest.parent.mkdir(parents=True,exist_ok=True)
    dest.write_bytes(base64.decodebytes(p.read_bytes()))
    print("restaurado",dest.relative_to(root))
print("assets prontos")
