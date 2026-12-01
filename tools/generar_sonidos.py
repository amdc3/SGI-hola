# Genera los efectos de sonido del juego por síntesis (no se usa material de terceros).
#   python3 tools/generar_sonidos.py
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets/sonidos")
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def env(n, a=0.005, r=0.1):
    e = np.ones(n); na = max(1, int(a * SR)); nr = max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na); e[-nr:] *= np.linspace(1, 0, nr); return e
def tono(f0, f1, d, forma="sin", a=0.005, r=0.08):
    x = t(d); f = np.linspace(f0, f1, len(x)); fase = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(fase) if forma == "sin" else (np.sign(np.sin(fase)) * 0.6 if forma == "cuadrada" else 2 * (fase / (2*np.pi) % 1) - 1)
    return s * env(len(x), a, r)
def silencio(d): return np.zeros(int(SR * d))
def guardar(nombre, s, vol=0.8):
    s = s / (np.max(np.abs(s)) + 1e-9) * vol
    with wave.open(os.path.join(OUT, nombre + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((s * 32767).astype(np.int16).tobytes())

guardar("salto", tono(280, 620, 0.16, "cuadrada", r=0.06), 0.45)
guardar("moneda", np.concatenate([tono(988, 988, 0.07, "cuadrada", r=0.01), tono(1319, 1319, 0.3, "cuadrada", r=0.25)]), 0.4)
golpe = rng.normal(0, 1, int(SR * 0.12)) * np.exp(-t(0.12) * 35)
guardar("pisoton", golpe * 0.6 + tono(180, 60, 0.12, "sin", r=0.05), 0.8)
guardar("muerte", np.concatenate([tono(660, 640, 0.12, "cuadrada"), silencio(0.05), tono(520, 180, 0.7, "cuadrada", r=0.2)]), 0.45)
brillo = sum(tono(f, f * 1.01, 0.35, "sin", r=0.3) * (0.6 ** i) for i, f in enumerate([1568, 2093, 2637]))
guardar("luciernaga", brillo, 0.5)
arpegio = np.concatenate([tono(f, f, 0.09, "sin", r=0.06) for f in [784, 988, 1175, 1568, 1976]])
guardar("mariposa", np.concatenate([arpegio, tono(2349, 2349, 0.5, "sin", r=0.45)]), 0.5)
ruido = rng.normal(0, 1, int(SR * 0.9)); ruido = np.convolve(ruido, np.ones(30) / 30, "same")
guardar("hoguera", ruido * env(len(ruido), 0.3, 0.5) + tono(110, 220, 0.9, "sin", 0.3, 0.5) * 0.3, 0.7)
notas = [523, 659, 784, 1047, 784, 1047]
dur = [0.12, 0.12, 0.12, 0.3, 0.12, 0.6]
guardar("bandera", np.concatenate([tono(f, f, d, "cuadrada", r=0.05) for f, d in zip(notas, dur)]), 0.4)
guardar("aviso", np.concatenate([tono(220, 220, 0.12, "sin", r=0.05), silencio(0.08), tono(196, 196, 0.18, "sin", r=0.1)]), 0.6)
guardar("reaparecer", tono(300, 900, 0.5, "sin", 0.05, 0.3) + tono(600, 1800, 0.5, "sin", 0.05, 0.3) * 0.3, 0.5)
guardar("fin", np.concatenate([tono(f, f, 0.25, "cuadrada", r=0.1) for f in [392, 330, 262]] + [tono(196, 196, 0.6, "cuadrada", r=0.4)]), 0.4)
guardar("boton", tono(880, 880, 0.05, "cuadrada", r=0.02), 0.3)
# Ambiente: grillos (pulsos agudos modulados) en bucle de 4 s
x = t(4.0); grillos = np.zeros_like(x)
for inicio in np.arange(0, 4.0, 0.5):
    for k in range(3):
        c = inicio + k * 0.06 + rng.uniform(0, 0.03)
        m = (x >= c) & (x < c + 0.04)
        grillos[m] += np.sin(2 * np.pi * 4300 * x[m]) * np.sin(np.pi * (x[m] - c) / 0.04)
grillos += rng.normal(0, 0.02, len(x))
guardar("grillos", grillos, 0.35)
# Fuego: crepitar en bucle de 3 s (ruido grave + chasquidos)
x = t(3.0); fuego = np.convolve(rng.normal(0, 1, len(x)), np.ones(60) / 60, "same") * 2
for c in rng.uniform(0, 2.95, 40):
    i = int(c * SR); n = int(0.01 * SR); fuego[i:i+n] += rng.normal(0, 1, n) * np.exp(-np.arange(n) / 40)
guardar("fuego", fuego, 0.5)
print("sonidos:", sorted(os.listdir(OUT)))
