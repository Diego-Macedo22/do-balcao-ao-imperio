"""Restaura os assets binarios (.glb/.wav) a partir dos .b64 em assets_binarios/.
Motivo: a ferramenta de envio da Marin ao GitHub so aceita texto.
Uso: python3 restaurar_assets.py  (na raiz do projeto)
Som que ja existe em assets/ nao e sobrescrito: os atuais saem de fontes_audio/gerar.py (ver AUDIO.md)."""
import base64, pathlib
root=pathlib.Path(__file__).parent
for p in sorted((root/"assets_binarios").rglob("*.b64")):
    rel=p.relative_to(root/"assets_binarios")
    dest=root/str(rel)[:-4]
    if dest.suffix in (".wav", ".ogg", ".mp3") and dest.exists():
        continue
    dest.parent.mkdir(parents=True,exist_ok=True)
    dest.write_bytes(base64.decodebytes(p.read_bytes()))
    print("restaurado",dest.relative_to(root))
print("assets prontos")
