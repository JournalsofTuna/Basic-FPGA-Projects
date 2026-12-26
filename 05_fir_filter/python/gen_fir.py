"""FIR filtre projesi: katsayilar, bit-exact referans model, Verilog dosyalari.

Uretilen dosyalar:
  rtl/fir_coeffs.vh   : Verilog'un `include edecegi katsayi dosyasi
  data/input.hex      : testbench girisi (16 bit, ikiye tumleyen, hex)
  data/expected.hex   : Python referans modelinin cikisi (altin referans)
  docs/*.png          : frekans cevabi ve doyurma testi grafikleri

Spyder'da '# %%' satirlari hucre ayiricidir; dosya tek seferde de calisir.
"""
# %% Kutuphaneler ve parametreler
import os
import numpy as np
import matplotlib.pyplot as plt
from scipy import signal

fs, fc, n_taps = 48000, 4000, 31     # ornekleme frekansi, kesim frekansi (Hz), tap sayisi
frac    = 15                         # kesirli bit sayisi (Q1.15)
dw      = 16                         # giris/cikis genisligi
cw      = 16                         # katsayi genisligi
N       = 2048                       # test ornek sayisi
STIM    = "sat"                      # "tones": 1 kHz + 12 kHz (filtre demosu)
                                     # "sat"  : kirpilmis sinus (doyurma testi)
SAVE_FIGS = True                     # grafikleri docs/ klasorune de kaydet

try:                                 # repo koku = bu dosyanin bir ust klasoru
    BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
except NameError:                    # Spyder'da hucre calistirirken __file__ olmayabilir
    BASE = os.path.abspath("..")
DATA_DIR = os.path.join(BASE, "data")
RTL_DIR  = os.path.join(BASE, "rtl")
DOCS_DIR = os.path.join(BASE, "docs")
for d in (DATA_DIR, RTL_DIR, DOCS_DIR):
    os.makedirs(d, exist_ok=True)

# %% Adim 1: float katsayilar ve frekans cevabi
h = signal.firwin(n_taps, fc, window="hamming", fs=fs)
f, H = signal.freqz(h, worN=1000, fs=fs)

# %% Adim 2: Q1.15 nicemleme
h_q = np.round(h * 2**frac).astype(np.int64)
assert np.all(np.abs(h_q) < 2**(cw - 1)), "Katsayi 16 bite sigmiyor!"

h_back = h_q / 2**frac
f, Hq = signal.freqz(h_back, worN=1000, fs=fs)

print("Katsayilar:", h_q.tolist())
print("Maks. katsayi hatasi:", np.max(np.abs(h - h_back)), "(sinir: yarim LSB =", 0.5 / 2**frac, ")")

plt.figure()
plt.plot(f/1000, 20*np.log10(np.abs(H)  + 1e-12), label="float")
plt.plot(f/1000, 20*np.log10(np.abs(Hq) + 1e-12), label="Q1.15")
plt.xlabel("kHz"); plt.ylabel("dB"); plt.ylim(-100, 5); plt.legend(); plt.grid(True)
plt.title("Frekans cevabı (31 tap, Hamming, fc = 4 kHz)")
if SAVE_FIGS:
    plt.savefig(os.path.join(DOCS_DIR, "freq_response.png"), dpi=130, bbox_inches="tight")
plt.show()

# %% Adim 3: akumulator bit genisligi (en kotu durum)
x_max   = 2**(dw - 1)                          # girisin en buyuk genligi
acc_max = x_max * int(np.abs(h_q).sum())       # akumulatorun ulasabilecegi en buyuk deger
acc_w   = int(np.ceil(np.log2(acc_max))) + 1   # +1 isaret biti
print("acc_max =", acc_max, " -> akumulator genisligi =", acc_w, "bit")

# %% Adim 4: test girisi ve bit-exact referans model
n = np.arange(N)
if STIM == "tones":
    x = 0.5*np.sin(2*np.pi*1000*n/fs) + 0.25*np.sin(2*np.pi*12000*n/fs)
elif STIM == "sat":
    x = np.clip(3*np.sin(2*np.pi*1000*n/fs), -1, 1)       # sert kirpilmis 1 kHz sinus
else:
    raise ValueError("STIM 'tones' ya da 'sat' olmali")

x_q = np.clip(np.round(x * 2**frac), -2**(dw-1), 2**(dw-1) - 1).astype(np.int64)

acc   = np.convolve(x_q, h_q)[:N]            # carpim-toplam, tam hassasiyet
y_raw = acc >> frac                          # Q2.30 -> Q1.15 (aritmetik kaydirma)
y_q   = np.clip(y_raw, -2**(dw-1), 2**(dw-1) - 1)    # doyurma

n_sat = int(((y_raw > 2**(dw-1) - 1) | (y_raw < -2**(dw-1))).sum())
print(f"Giris   : {x_q.min()} ... {x_q.max()}")
print(f"Akumulator: {acc.min()} ... {acc.max()}  (32 bit sinirinin icinde mi? {np.abs(acc).max() < 2**(acc_w-1)})")
print(f"Doyuran ornek sayisi: {n_sat}  (doyurmasiz tasarimda bu kadar hata beklenir)")

plt.figure()
m = 120
plt.plot(x_q[:m],     label="giriş")
plt.plot(y_raw[:m],   "--", label="çıkış (doyurmasız, 17 bit)")
plt.plot(y_q[:m],     label="çıkış (doyurmalı, Q1.15)")
plt.axhline( 2**(dw-1) - 1, color="gray", lw=0.8)
plt.axhline(-2**(dw-1),     color="gray", lw=0.8)
plt.xlabel("örnek"); plt.legend(); plt.grid(True)
plt.title("Doyurma testi" if STIM == "sat" else "1 kHz + 12 kHz girişi")
if SAVE_FIGS:
    plt.savefig(os.path.join(DOCS_DIR, "saturation_test.png" if STIM == "sat" else "tones_test.png"),
                dpi=130, bbox_inches="tight")
plt.show()

# %% Adim 5: hex dosyalari (Verilog $readmemh icin)
def to_hex(a):
    return "\n".join(f"{int(v) & 0xFFFF:04x}" for v in a) + "\n"

assert to_hex([-1, 1, -32768, 32767]) == "ffff\n0001\n8000\n7fff\n"   # maske kontrolu

with open(os.path.join(DATA_DIR, "input.hex"),    "w") as fh: fh.write(to_hex(x_q))
with open(os.path.join(DATA_DIR, "expected.hex"), "w") as fh: fh.write(to_hex(y_q))

# %% Adim 6: Verilog icin katsayi dosyasi
words = [f"{cw}'h{int(v) & 0xFFFF:04x}" for v in h_q]
assert len(words) == n_taps

with open(os.path.join(RTL_DIR, "fir_coeffs.vh"), "w") as fh:
    fh.write("// Otomatik uretildi (python/gen_fir.py) - elle duzenlemeyin\n")
    fh.write(f"localparam N_TAPS = {n_taps};\n")
    fh.write(f"localparam COEF_W = {cw};\n")
    fh.write(f"localparam FRAC   = {frac};\n")
    fh.write(f"localparam ACC_W  = {acc_w};\n")
    fh.write("localparam [N_TAPS*COEF_W-1:0] COEFS = {\n  ")
    fh.write(",\n  ".join(words[::-1]))          # h[0] en sagda olsun diye ters sirada
    fh.write("\n};\n")

print("Yazildi:", BASE)
