#!/usr/bin/env python3
"""Pinta las tomas del reel de Fighters (1080x1920, franja visible y=269-1566) con sus rótulos, y los efectos de sonido."""
import os, subprocess, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
os.chdir(os.path.dirname(os.path.abspath(__file__)))
os.makedirs("material/tomas", exist_ok=True); os.makedirs("material/capas", exist_ok=True)
DIN = "/System/Library/Fonts/Supplemental/DIN Condensed Bold.ttf"
MENLO = "/System/Library/Fonts/Menlo.ttc"
HEL = "/System/Library/Fonts/Helvetica.ttc"
RTS = os.path.expanduser("~/Downloads/_Projects/filosofo-animado/clips/juego/reel2_titan_hoyo_vertical.avi")
M = "material/"
NARANJA, CREMA, AMAR = (255, 92, 31), (235, 229, 217), (247, 197, 72)
vacio = lambda: Image.new("RGBA", (1080, 1920), (0, 0, 0, 0))

def sombra(im, r=22, a=200):
    s = Image.new("RGBA", im.size, (0, 0, 0, 0)); s.paste((0, 0, 0, a), (0, 10), im.split()[3])
    return Image.alpha_composite(s.filter(ImageFilter.GaussianBlur(r)), im)

def capa(nombre, im):
    r = f"material/capas/{nombre}.png"; sombra(im).save(r); return r

def texto(im, t, y, tam, color, borde=10):
    f = ImageFont.truetype(DIN, tam); d = ImageDraw.Draw(im); c = f.getbbox(t)
    d.text(((1080 - c[2] + c[0]) / 2 - c[0], y - c[1]), t, font=f, fill=color, stroke_width=borde, stroke_fill=(8, 10, 24))
    return c[3] - c[1]

def toma(nombre, fuente, ini, seg, capas=(), oscuro=0.0):
    """capas: (png, t0, t1) — entran con un golpe desde arriba; t0=0 ya está puesta en el primer cuadro"""
    cmd = ["ffmpeg", "-v", "error", "-y", "-ss", str(ini), "-t", str(seg), "-i", fuente]
    f = "[0:v]fps=30,scale=1080:-1" + (",pad=1080:1920:0:269" if "reel2" not in fuente else "") + (f",colorchannelmixer=rr={1-oscuro}:gg={1-oscuro}:bb={1-oscuro}" if oscuro else "") + "[b0]"
    for k, (p, a, b) in enumerate(capas):
        cmd += ["-loop", "1", "-t", str(seg), "-i", p]
        mov = "0" if a == 0 else f"-90*exp(-14*(t-{a}))"
        f += f";[b{k}][{k+1}:v]overlay=0:'{mov}':enable='gte(t,{a})*lt(t,{b})'[b{k+1}]"
    cmd += ["-filter_complex", f, "-map", f"[b{len(capas)}]", "-map", "0:a?", "-t", str(seg), "-c:v", "libx264", "-crf", "14", "-preset", "fast", "-pix_fmt", "yuv420p", "-af", "volume=0.55", "-c:a", "pcm_s16le", f"material/tomas/{nombre}.mov"]
    subprocess.run(cmd, check=True)

# 1) el comentario real de Facebook
src = Image.open(M + "comentario.png").convert("RGB")
def tarjeta(y0, ancho, y, giro):
    c = src.crop((8, y0, 450, y0 + 88)); c = c.resize((ancho, round(88 * ancho / 442)), Image.LANCZOS)
    t = Image.new("RGBA", (c.width + 60, c.height + 60), (0, 0, 0, 0))
    ImageDraw.Draw(t).rounded_rectangle([0, 0, t.width - 1, t.height - 1], 44, fill=(255, 255, 255, 255))
    t.paste(c, (30, 30)); t = t.rotate(giro, expand=True, resample=Image.BICUBIC)
    im = vacio(); im.paste(t, ((1080 - t.width) // 2, y), t); return im
c1 = capa("com1", tarjeta(4, 900, 420, 2)); c2 = capa("com2", tarjeta(139, 700, 730, -3))
toma("gancho", RTS, 5.2, 2.5, [(c1, 0, 9), (c2, 1.1, 9)], 0.45)
toma("rts", RTS, 9.6, 1.5)
im = vacio(); texto(im, "FALTAN SEMANAS", 360, 190, CREMA); toma("faltan", RTS, 18.6, 3.0, [(capa("faltan", im), 1.0, 9)])
im = vacio(); texto(im, "HICE OTRO", 560, 260, AMAR); toma("otro", M + "tronco_n2.avi", 22.4, 1.75, [(capa("otro", im), 0.3, 9)])

# 2) el historial real del repo
def terminal():
    im = vacio(); d = ImageDraw.Draw(im)
    d.rounded_rectangle([50, 400, 1030, 900], 30, fill=(10, 14, 34, 245), outline=(90, 120, 220, 255), width=3)
    f = ImageFont.truetype(MENLO, 38); g = ImageFont.truetype(MENLO, 34)
    d.text((90, 436), "$ git log", font=f, fill=(150, 220, 150))
    y = 520
    for h, t, c in [("LUN 22:32", "primer commit", CREMA), ("LUN 22:43", "versión de prueba 1", CREMA), ("MAR 09:57", "efectos nuevos", AMAR), ("MAR 10:04", "selección de naves", AMAR)]:
        d.text((90, y), h, font=f, fill=NARANJA); d.text((330, y + 2), t, font=g, fill=c); y += 86
    return im
toma("lunes", M + "coop.avi", 11, 1.77, [(capa("git", terminal()), 0, 9)], 0.6)
toma("martes", M + "catedral_n4.avi", 23.0, 2.43)

# 3) título
im = vacio(); lg = Image.open(M + "logo.png").convert("RGBA").resize((700, round(700 * 997 / 1542)), Image.LANCZOS)
im.paste(lg, (190, 330), lg)
im2 = im.copy(); texto(im2, "FIGHTERS", 800, 270, AMAR, 12)
toma("titulo", M + "osario_jefe.avi", 13.1, 1.95, [(capa("logo", im), 0, 0.85), (capa("logo2", im2), 0.85, 9)], 0.15)
toma("pilotea", M + "tronco_n2.avi", 10.0, 3.0)

# 4) los números, un corte por frase
for n, p, clip, ini, seg in [("3", "FACCIONES", "coop", 19.5, 0.87), ("6", "NAVES", "catedral_n4", 26.0, 0.88), ("12", "NIVELES", "tronco_n2", 27.0, 0.93)]:
    im = vacio(); texto(im, n, 340, 460, AMAR, 14); texto(im, p, 720, 210, CREMA, 12)
    toma("n" + n, M + clip + ".avi", ini, seg, [(capa("n" + n, im), 0, 9)])
toma("jefe", M + "titan_n4.avi", 13.6, 3.3)
im = vacio(); texto(im, "1 A 3 JUGADORES", 380, 190, CREMA); toma("panas", M + "coop.avi", 23.0, 1.7, [(capa("panas", im), 0.2, 9)])
im = vacio(); texto(im, "SALE LA", 380, 170, CREMA); texto(im, "PRÓXIMA SEMANA", 560, 172, AMAR, 12)
toma("sale", M + "osario_jefe.avi", 21.2, 1.15, [(capa("sale", im), 0, 9)], 0.2)
toma("quieres", M + "titan_n4.avi", 10.2, 0.9)

# 5) llamado a la acción: la caja de comentario se escribe sola
def cta(t, final):
    im = vacio(); texto(im, "ESCRIBE ABAJO", 350, 180, CREMA, 12); d = ImageDraw.Draw(im)
    d.rounded_rectangle([70, 560, 1010, 800], 120, fill=(255, 255, 255, 255), outline=NARANJA + (255,), width=10)
    f = ImageFont.truetype(DIN, 230); c = f.getbbox("GALAXY")
    d.text((150, 680 - (c[3] + c[1]) / 2), t, font=f, fill=(20, 22, 40))
    d.ellipse([845, 595, 985, 765], fill=NARANJA); d.polygon([(885, 640), (960, 680), (885, 720)], fill=(255, 255, 255))
    if final: texto(im, "Y TE ENVÍO EL LINK", 850, 150, AMAR, 12)
    return im
pasos = [""] + ["GALAXY"[:k] for k in range(1, 7)]
t = [0, .55, .65, .75, .85, .95, 1.05, 2.0, 99]
caps = [(capa(f"cta{k}", cta(p, False)), 0 if k == 0 else t[k], t[k + 1]) for k, p in enumerate(pasos)] + [(capa("cta7", cta("GALAXY", True)), t[7], 99)]
cmdseg = 4.0
def toma_fija():
    # sin golpe de entrada entre letras: se superponen fijas
    cmd = ["ffmpeg", "-v", "error", "-y", "-ss", "13.5", "-t", str(cmdseg), "-i", M + "tronco_n2.avi"]
    f = "[0:v]fps=30,pad=1080:1920:0:269,colorchannelmixer=rr=.6:gg=.6:bb=.6[b0]"
    for k, (p, a, b) in enumerate(caps):
        cmd += ["-loop", "1", "-t", str(cmdseg), "-i", p]; f += f";[b{k}][{k+1}:v]overlay=0:0:enable='gte(t,{a})*lt(t,{b})'[b{k+1}]"
    subprocess.run(cmd + ["-filter_complex", f, "-map", f"[b{len(caps)}]", "-map", "0:a?", "-t", str(cmdseg), "-c:v", "libx264", "-crf", "14", "-pix_fmt", "yuv420p", "-af", "volume=0.55", "-c:a", "pcm_s16le", "material/tomas/cta.mov"], check=True)
toma_fija()

# 6) efectos de sonido propios (sintetizados)
SR = 48000; total = 31.43; s = np.zeros(int(total * SR) + SR); rng = np.random.default_rng(3)
def pon(x, t0, v):
    i = int(t0 * SR); s[i:i + len(x)] += v * x[:max(0, len(s) - i)]
T = lambda d: np.arange(int(d * SR)) / SR
def ding(): x = T(.35); return (np.sin(2*np.pi*1320*x) * np.exp(-14*x) + .7 * np.where(x > .09, np.sin(2*np.pi*1760*x) * np.exp(-12*np.maximum(x-.09, 0)), 0))
def soplo(d=.28):
    x = T(d); r = rng.standard_normal(len(x)); r = np.convolve(r, np.ones(24) / 24, "same") * 4; return r * np.sin(np.pi * x / d) ** 2
def golpe(): x = T(.7); return np.sin(2*np.pi*(48*x + 60*(1-np.exp(-9*x))/9)) * np.exp(-5*x)
def tecla(): x = T(.04); return rng.standard_normal(len(x)) * np.exp(-130*x)
pon(ding(), 0.03, .30); pon(ding(), 1.1, .22)
for c in (3.9, 6.9, 8.65, 10.42, 14.8, 23.85, 25.45, 26.6): pon(soplo(), c - .14, .08)
for c in (12.85, 13.7, 17.8, 18.67, 19.55, 20.48): pon(golpe(), c, .20)
for k in range(1, 7): pon(tecla(), 27.5 + t[k], .30)
pon(ding(), 29.5, .28)
w = wave.open("audio/efectos.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
w.writeframes((np.clip(s[:int(total * SR)], -1, 1) * 32767).astype("<i2").tobytes()); w.close()
