"""Genera el icono de GymFit Manager y las imágenes del asistente de Inno Setup.

Uso (desde la raíz del repositorio):  python empaquetado/icono/generar_iconos.py
Necesita Pillow (pip install pillow). Usa los colores de la paleta del rediseño (T6-7).
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

AZUL = (28, 93, 153)        # #1C5D99, color primario de la app
AZUL_OSCURO = (18, 62, 104)
BLANCO = (255, 255, 255)
ROJO = (179, 38, 30)        # #B3261E, color de acento

RAIZ = Path(__file__).resolve().parents[2]
DESTINO_ICONO = RAIZ / "empaquetado" / "icono"
DESTINO_APP = RAIZ / "src" / "main" / "resources" / "es" / "medac" / "lordo0174" / "gymfit" / "icono"
DESTINO_INNO = RAIZ / "empaquetado" / "innosetup" / "imagenes"


def dibujar_mancuerna(d: ImageDraw.ImageDraw, cx: float, cy: float, escala: float, color) -> None:
    """Mancuerna centrada en (cx, cy); escala = ancho total en píxeles / 1000."""
    def rect(x0, y0, x1, y1, r):
        d.rounded_rectangle(
            (cx + x0 * escala, cy + y0 * escala, cx + x1 * escala, cy + y1 * escala),
            radius=r * escala, fill=color)

    rect(-330, -40, 330, 40, 18)          # barra
    # discos grandes (interiores) y pequeños (exteriores)
    rect(-260, -215, -160, 215, 34)
    rect(160, -215, 260, 215, 34)
    rect(-365, -140, -270, 140, 30)
    rect(270, -140, 365, 140, 30)
    rect(-430, -40, -355, 40, 16)         # extremos de la barra
    rect(355, -40, 430, 40, 16)


def icono_maestro(tam: int = 1024) -> Image.Image:
    img = Image.new("RGBA", (tam, tam), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    m = tam * 0.04
    d.rounded_rectangle((m, m, tam - m, tam - m), radius=tam * 0.2, fill=AZUL)
    # franja de acento abajo, como la barra de estado de la app
    d.rounded_rectangle((tam * 0.30, tam * 0.80, tam * 0.70, tam * 0.85), radius=tam * 0.025, fill=ROJO)
    dibujar_mancuerna(d, tam / 2, tam * 0.47, tam / 1000 * 0.95, BLANCO)
    return img


def main() -> None:
    for carpeta in (DESTINO_ICONO, DESTINO_APP, DESTINO_INNO):
        carpeta.mkdir(parents=True, exist_ok=True)

    maestro = icono_maestro()

    # .ico para Launch4j e Inno Setup (varias resoluciones dentro del mismo fichero)
    tamanos = [16, 20, 24, 32, 40, 48, 64, 128, 256]
    maestro.save(DESTINO_ICONO / "gymfit.ico", sizes=[(t, t) for t in tamanos])
    # PNG para el paquete de Linux (.desktop) y para el README
    maestro.resize((256, 256), Image.LANCZOS).save(DESTINO_ICONO / "gymfit.png")
    # iconos de la ventana JavaFX (stage.getIcons())
    for t in (16, 32, 48, 64, 128, 256):
        maestro.resize((t, t), Image.LANCZOS).save(DESTINO_APP / f"gymfit-{t}.png")

    # Imágenes del asistente de Inno Setup (100 %, 150 % y 200 % de escala de Windows)
    ruta_fuente = "C:/Windows/Fonts/segoeuib.ttf"
    if not Path(ruta_fuente).exists():
        ruta_fuente = None

    for factor, sufijo in ((1, "100"), (1.5, "150"), (2, "200")):
        ancho, alto = round(164 * factor), round(314 * factor)
        grande = Image.new("RGB", (ancho, alto), AZUL)
        d = ImageDraw.Draw(grande)
        for y in range(alto):                       # degradado vertical
            t = y / alto
            color = tuple(round(a + (b - a) * t) for a, b in zip(AZUL, AZUL_OSCURO))
            d.line((0, y, ancho, y), fill=color)
        dibujar_mancuerna(d, ancho / 2, alto * 0.36, ancho / 1000 * 0.78, BLANCO)
        if ruta_fuente:
            f1 = ImageFont.truetype(ruta_fuente, round(22 * factor))
            f2 = ImageFont.truetype(ruta_fuente.replace("segoeuib", "segoeui"), round(12 * factor))
            d.text((ancho / 2, alto * 0.58), "GymFit", font=f1, fill=BLANCO, anchor="mm")
            d.text((ancho / 2, alto * 0.66), "Manager 3.0", font=f2, fill=(214, 228, 242), anchor="mm")
        d.rectangle((ancho * 0.3, alto * 0.74, ancho * 0.7, alto * 0.74 + 4 * factor), fill=ROJO)
        grande.save(DESTINO_INNO / f"asistente-{sufijo}.bmp")

        lado = round(55 * factor), round(58 * factor)
        pequena = Image.new("RGB", lado, BLANCO)
        ic = maestro.resize((min(lado),) * 2, Image.LANCZOS)
        pequena.paste(ic, ((lado[0] - ic.width) // 2, (lado[1] - ic.height) // 2), ic)
        pequena.save(DESTINO_INNO / f"asistente-pequena-{sufijo}.bmp")

    print("Iconos generados en", DESTINO_ICONO, DESTINO_APP, DESTINO_INNO, sep="\n  ")


if __name__ == "__main__":
    main()
