#!/usr/bin/env python3
"""ring_400m.png -> src/shared/Nature/GraffitiData/*.txt (Rojo 가 StringValue 로 만든다).

위쪽(10..82 m)은 10.24 px/m 네 장, 눈높이(-2..10 m)는 20.48 px/m 여덟 장.
한 장 = 색 번호 1바이트/픽셀 -> zstd -> base64, 190,000 자마다 나눈다.
"""

import base64
from pathlib import Path

import numpy as np
import zstandard
from PIL import Image, ImageFilter

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[3] / "src" / "shared" / "Nature" / "GraffitiData"
SPLIT = 1475
COLORS = 96
CHUNK = 190_000


def main():
    src = Image.open(HERE / "strips" / "ring_400m.png").convert("RGB")
    w, h = src.size
    upper = src.crop((0, 0, w, SPLIT)).resize((w // 2, 737), Image.Resampling.LANCZOS)
    lower = src.crop((0, SPLIT, w, h)).filter(ImageFilter.MedianFilter(3))
    pal_img = src.resize((2048, 430), Image.Resampling.BOX).quantize(COLORS, method=Image.Quantize.MEDIANCUT)
    pal = pal_img.getpalette()[: COLORS * 3]
    OUT.mkdir(parents=True, exist_ok=True)
    for old in OUT.glob("*.txt"):
        old.unlink()
    total = 0
    packer = zstandard.ZstdCompressor(level=19)
    for zone, img in (("Upper", upper), ("Lower", lower)):
        idx = np.asarray(img.quantize(palette=pal_img, dither=Image.Dither.NONE), dtype=np.uint8)
        for t in range(img.width // 1024):
            raw = idx[:, t * 1024 : (t + 1) * 1024].tobytes()
            text = base64.b64encode(packer.compress(raw)).decode()
            parts = [text[i : i + CHUNK] for i in range(0, len(text), CHUNK)]
            for p, chunk in enumerate(parts):
                (OUT / f"{zone}{t + 1}_{p + 1}.txt").write_text(chunk, encoding="ascii", newline="")
            total += len(text)
            print(zone, t + 1, len(text), "chars", len(parts), "parts")
    (OUT / "Palette.txt").write_text(",".join(map(str, pal)), encoding="ascii", newline="")
    print("total", total)


if __name__ == "__main__":
    main()
