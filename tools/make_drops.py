"""Dibuja las gotas de veneno de Venom: drops_glow.tga y drops_core.tga.

16 fotogramas (4x4 de 64x256), como el viento de make_procs.py, pero bajando: gotas que caen con una
estela corta por encima. En una vuelta cada gota baja una o dos alturas enteras, así que la animación
FlipBook se repite sin corte. El brillo y el núcleo van aparte para teñir el brillo con tu color y
dejar el núcleo más claro. Todo en blanco: el color lo pone el juego (SetVertexColor).

Uso: python -I make_drops.py <carpeta media del addon>
Necesita: pip install pillow
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_procs import COLS, FRAMES, ROWS, SS, WFH, WFW, fade_ends, stretch, white  # noqa: E402


def drops(seed):
    """Las gotas de una columna: dónde, lo grandes y lo rápidas que caen"""
    rng = random.Random(seed)
    out = []
    for i in range(6):
        out.append(dict(
            x=rng.uniform(-14, 14),
            size=rng.uniform(3.2, 5.2),
            trail=rng.uniform(18, 46),
            laps=1 if i % 3 else 2,  # alturas enteras por vuelta: la animación empalma
            phase=rng.uniform(0, 1),
            power=rng.uniform(0.6, 1.0),
        ))
    return out


def drop_layer(ds, t, scale, power=1.0):
    """Las gotas en el momento t (0 a 1 de la vuelta): bajan, la y crece con el tiempo"""
    w, h = WFW * SS, WFH * SS
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    for g in ds:
        y0 = ((g["phase"] + g["laps"] * t) % 1.0) * h
        r = g["size"] * scale * SS
        trail = g["trail"] * SS
        x = w / 2 + g["x"] * SS
        fill = int(255 * g["power"] * power)
        for shift in (-h, 0, h):  # la que sale por abajo entra por arriba
            y = y0 + shift
            if y - trail - r > h or y + r < 0:
                continue
            # La estela: se afila hacia arriba y se apaga
            n = 40
            for k in range(n):
                s = k / n
                ty = y - r - s * trail
                tr = r * 0.55 * (1 - s)
                if tr < 0.3:
                    continue
                d.ellipse((x - tr, ty - tr, x + tr, ty + tr), fill=int(fill * (1 - s) * 0.6))
            # La gota: redonda abajo, en punta arriba
            d.ellipse((x - r, y - r, x + r, y + r), fill=fill)
            d.polygon([(x - r * 0.92, y - r * 0.35), (x + r * 0.92, y - r * 0.35), (x, y - r * 2.3)], fill=fill)
    return img


def drop_frame(ds, t):
    glow = stretch(drop_layer(ds, t, 2.2).filter(ImageFilter.GaussianBlur(3.5 * SS)), 2.2)
    core = drop_layer(ds, t, 1.0).filter(ImageFilter.GaussianBlur(0.4 * SS))
    return [fade_ends(layer, WFH).resize((WFW, WFH), Image.LANCZOS) for layer in (glow, core)]


def drop_sheets():
    ds = drops(7)
    sheets = [Image.new("L", (WFW * COLS, WFH * ROWS), 0) for _ in range(2)]
    for f in range(FRAMES):
        for sheet, layer in zip(sheets, drop_frame(ds, f / FRAMES)):
            sheet.paste(layer, ((f % COLS) * WFW, (f // COLS) * WFH))
    return [white(sheet) for sheet in sheets]


if __name__ == "__main__":
    media = Path(sys.argv[1])
    glow, core = drop_sheets()
    glow.save(media / "drops_glow.tga")
    core.save(media / "drops_core.tga")
    print("drops_glow, drops_core")
