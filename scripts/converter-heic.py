"""Converte fotos HEIC/HEIF em TIFF LZW sem perdas, para que a libvips do Windows possa recortá-las.

A libvips distribuída para Windows não lê HEIC (falta o decodificador libde265).
Este script decodifica cada foto em RGB de 8 bits com pillow-heif, incorpora o perfil ICC
da foto, quando existe, e grava um TIFF LZW com o mesmo nome. As fotos de entrada
nunca são alteradas, e o programa recusa sobrescrever um TIFF que já exista.

Uso:
    python -m pip install -r scripts/requirements-heic.txt
    python scripts/converter-heic.py --entrada C:/oPovo/originais_para_recortar --saida C:/oPovo/originais_para_recortar
"""

import argparse
import sys
from pathlib import Path

import numpy as np
import pillow_heif
from PIL import Image

pillow_heif.register_heif_opener()


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--entrada", required=True, type=Path)
    p.add_argument("--saida", required=True, type=Path)
    a = p.parse_args()

    a.saida.mkdir(parents=True, exist_ok=True)
    fotos = sorted(f for f in a.entrada.iterdir() if f.suffix.lower() in (".heic", ".heif"))
    erros = []
    for i, foto in enumerate(fotos, 1):
        destino = a.saida / (foto.stem + ".tif")
        if destino.exists():
            erros.append(f"{foto.name}: {destino.name} já existe, não foi sobrescrito")
            continue
        with Image.open(foto) as img:
            rgb = img.convert("RGB")
            icc = img.info.get("icc_profile")
        extra = {"icc_profile": icc} if icc else {}
        rgb.save(destino, compression="tiff_lzw", **extra)
        # Confere: reabre o TIFF e compara os pixels com a foto decodificada.
        with Image.open(destino) as t:
            iguais = np.array_equal(np.asarray(t.convert("RGB")), np.asarray(rgb))
        if not iguais:
            erros.append(f"{foto.name}: pixels do TIFF diferentes da foto")
            destino.unlink()
            continue
        print(f"[{i}/{len(fotos)}] {foto.name} -> {destino.name} {rgb.size[0]}x{rgb.size[1]}"
              f"{' com ICC' if icc else ''}")

    print(f"\nConvertidas: {len(fotos) - len(erros)} de {len(fotos)}.")
    for e in erros:
        print(" -", e)
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main())
