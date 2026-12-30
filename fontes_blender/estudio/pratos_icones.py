#!/usr/bin/env python3
"""Fotos de pratos_icones.gd -> assets/ui/icones/prato_<id>.png: recorta, centraliza em 256 px e põe a borda creme.
Uso: python3 pratos_icones.py <pasta das fotos>"""
import glob, os, sys
from PIL import Image, ImageFilter
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
for f in sorted(glob.glob(sys.argv[1] + '/*.png')):
    im = Image.open(f).convert('RGBA')
    im = im.crop(im.getchannel('A').point(lambda a: 255 if a > 20 else 0).getbbox())
    k = 460 / max(im.size)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    tela = Image.new('RGBA', (512, 512))
    tela.paste(im, ((512 - im.width) // 2, (512 - im.height) // 2))
    borda = tela.getchannel('A').filter(ImageFilter.MaxFilter(17)).filter(ImageFilter.GaussianBlur(1.5))
    fundo = Image.new('RGBA', (512, 512), (255, 246, 226, 0)); fundo.putalpha(borda)
    fundo.alpha_composite(tela)
    fundo.resize((256, 256), Image.LANCZOS).save(os.path.join(RAIZ, 'assets/ui/icones/%s%s.png' % ('' if 'solto' in sys.argv else 'prato_', os.path.basename(f)[:-4])))
