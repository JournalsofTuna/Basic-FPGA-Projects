# FIR Filtre – Python referans modeli, Verilog RTL ve bit-exact doğrulama

Sabit nokta (Q1.15) 31 tap'lı alçak geçiren bir FIR filtrenin **iki mimarisi** (doğrudan form ve transpoze form) Verilog ile yazıldı. Tasarım, Python'daki bit-exact referans modele karşı otomatik testbench ile doğrulandı, ardından iki mimari Vivado sentezinde karşılaştırıldı.

```
Python (scipy)                       Verilog simülasyonu (Vivado xsim / Icarus)
firwin ─► Q1.15 katsayılar ─► rtl/fir_coeffs.vh ─┐
referans model (np.convolve, >>15, clip)         ├─► fir_direct ───┐
   ├─► data/input.hex ───────────────────────────┤                 ├─► tb_fir ─► PASS / FAIL
   └─► data/expected.hex (altın referans) ───────┴─► fir_transposed┘     (bit bit karşılaştırma)
```

## Filtre özellikleri

| | |
|---|---|
| Tür | Alçak geçiren, lineer faz FIR |
| Örnekleme / kesim | 48 kHz / 4 kHz (−6 dB noktası) |
| Tap sayısı, pencere | 31, Hamming |
| Giriş / çıkış / katsayı | 16 bit işaretli, Q1.15 |
| Akümülatör | 32 bit (en kötü durum hesabından, aşağıya bakın) |
| Taşma davranışı | Doyurma (saturation) |
| Gecikme | (31 − 1) / 2 = 15 örnek (simetrik katsayılar) |

![Frekans cevabı](docs/freq_response.png)

Katsayıların Q1.15'e nicemlenmesinden kaynaklanan en büyük katsayı hatası 1.38·10⁻⁵ (yarım LSB sınırı 1.53·10⁻⁵). Eğriler kıyaslamada ancak −90 dB altındaki çukurlarda ayrışıyor.

## Doğrulama

- Testbench (`tb/tb_fir.v`) iki mimariyi aynı girişle sürer ve çıkışları `expected.hex` ile bit bit karşılaştırır. Beklenen çıktı:
  ```
  Direct     : 2048 cikis, 0 hata
  Transposed : 2048 cikis, 0 hata
  SONUC: PASS
  ```
- Test girişi, filtreden geçince tam ölçeği aşan sert kırpılmış bir 1 kHz sinüstür; 2048 örneğin **1017**'sinde çıkış 16 bite sığmaz.
  Doğrudan formdaki doyurma satırı devre dışı bırakılırsa tam olarak **1017 hata** çıkar, yani yalnızca taşan örnekler bozulur. Python'daki taşan örnek sayısı ile aynıdır.

![Doyurma testi](docs/saturation_test.png)

Hem Vivado 2025.1 xsim ile hem Icarus Verilog ile çalıştırıldı.

## Sentez karşılaştırması

Hedef parça xc7a35tcpg236-1, saat kısıtı 100 MHz (`constraints/fir.xdc`), Vivado 2025.1, **yalnızca sentez** (implementation yapılmadı).

| | LUT | FF | DSP | WNS (ns) |
|---|---:|---:|---:|---:|
| `fir_direct` | 17 | 465 | 27 | −41.026 |
| `fir_transposed` | 10 | 17 | 27 | +3.546 |

- İki mimari aynı sayıda DSP kullanıyor (27). Bu sayı, 31 katsayıdan sıfır olan 4'ünün elenmesiyle uyumlu.
- Doğrudan formda 27 çarpımın toplanma zincirinde hiç yazmaç yok. En uzun yol yaklaşık 51 ns (≈ 20 MHz). Transpozede her halkada yazmaç var, en uzun yol yaklaşık 6.5 ns (≈ 150 MHz). Bunlar sentez sonrası tahminlerdir; yönlendirme gecikmelerini içermez.

## Tasarım kararları

### Neden doyurma (saturation) var?

- Filtre çıkışı 16 bit olduğu için −32768 ile 32767 arasında kalmak zorunda.
- Test girişi bilerek zorlayıcı seçildi: tepeleri tam ölçekte düzleştirilmiş (kırpılmış) bir sinüs. Keskin köşeli bir sinyal filtreden geçince köşelerde kısa süreli bir aşım oluşuyor. Ham çıkış en çok 35052'ye ulaşıyor, yani tam ölçeğin yaklaşık %7 üstüne.
- 2048 örneğin 1017'sinde ham değer 32767'yi aşıyor.
- Doyurma yoksa taşan sayı 16 bite sığmıyor ve "sarıyor": 33528 (0x82f8), 16 bit işaretli okununca −32008 oluyor (beklenen 32767). Doyurma ile çıkış sınırda (32767 ya da −32768) tutuluyor.
- Doyurmasız tasarımda tam 1017 hata çıkıyor. Bu, hataların yalnızca taşan örneklerden geldiğini gösteriyor; diğer örneklerde donanım doğru hesaplıyor. Python modeli de aynı hesabı yapıp taşanları sınıra çektiği için sayılar birebir eşleşiyor.
- Taşma `overflow = acc[31] ^ acc[30]` ile yakalanıyor: kaydırılmış değer 16 bite sığmıyorsa bu iki üst bit birbirinden farklı oluyor.

### Neden 32 bit akümülatör?

- En kötü durumda her giriş örneği, karşılık gelen katsayının işaretine uyan tam ölçekte olur. Bu durumda çıkış = 32768 × (katsayıların mutlak değerleri toplamı) = 32768 × 40124 ≈ 1.315 milyar.
- Bu sayı 2³⁰'u (1.07 milyar) aşıyor, 2³¹'in (2.15 milyar) altında kalıyor. Büyüklük için 31 bit, işaret için 1 bit gerekiyor → 32 bit.
- Testteki gerçek en büyük değer (1.149 milyar) de 2³⁰'u aştığı için 31 bit bu test için bile yetmezdi.
- Ders kitabı formülü (16 + 16 + ⌈log₂ 31⌉ = 37 bit) her filtre için güvenlidir, ama bu filtrenin katsayıları küçük olduğu için (en büyüğü 5444) 5 bit fazla olurdu.

### Diğer kararlar

- **Katsayı sırası:** `COEFS` vektöründe h[0] en sağdadır (`COEFS[k*16 +: 16]` = h[k]). Bu filtre simetrik olduğu için sıra yanlış olsa fark edilmezdi; simetrik olmayan bir filtrede sessizce yanlış çıkış verirdi. `gen_fir.py` listeyi ters çevirerek yazar.
- **Altın referans:** Python modeli (`np.convolve`, aritmetik kaydırma, `clip`) donanımın yaptığı işlemin tamsayı karşılığıdır. Beklenen çıktı donanımdan değil modelden üretilir.

## Depo yapısı

```
python/gen_fir.py          katsayılar, referans model, hex ve .vh üretimi, grafikler
rtl/fir_direct.v           doğrudan form
rtl/fir_transposed.v       transpoze form
rtl/fir_coeffs.vh          katsayılar (gen_fir.py üretir, depoda hazır durur)
tb/tb_fir.v                kendi kendini kontrol eden testbench (iki tasarım birlikte)
data/input.hex             test girişi
data/expected.hex          altın referans çıkış
constraints/fir.xdc        saat ve giriş/çıkış gecikme kısıtları
sim/run_iverilog.sh        Vivado'suz simülasyon
docs/                      grafikler
```

## Çalıştırma

**Dosyaları yeniden üretmek** (isteğe bağlı, hazırları depoda var; numpy, scipy ve matplotlib gerekir):
```
cd python
python gen_fir.py
```
`STIM = "tones"` yapılırsa 1 kHz + 12 kHz karışımı üretilir (filtrenin 12 kHz'i bastırmasını göstermek için).

**Icarus Verilog ile:**
```
./sim/run_iverilog.sh
```

**Vivado ile:**
1. RTL projesi açın, parça olarak `xc7a35tcpg236-1`.
2. Design sources: `rtl/fir_direct.v`, `rtl/fir_transposed.v`, `rtl/fir_coeffs.vh` (dosya türünü **Verilog Header** yapın). Constraints: `constraints/fir.xdc`.
3. Simulation sources: `tb/tb_fir.v`, `data/input.hex`, `data/expected.hex`. Simülasyon üst modülü `tb_fir`.
4. **Run Behavioral Simulation**, ardından Tcl Console'da `run all` (varsayılan 1000 ns testbench'in sonuna yetmez).

## Sınırlamalar ve açık sorular

- Sentez sonuçları **sentez sonrası** tahminlerdir. Implementation yapılmadı; gerçek yönlendirme gecikmeleri ve maksimum frekans farklı çıkabilir.
- **Hold:** Sentez raporunda iki tasarımda da aynı en kötü hold slack'i (−1.095 ns) görüldü. Kaynağı incelenmedi; sentez aşamasında saat ideal kabul edildiği için implementation sonrası yeniden bakılmalı.
- Transpoze formda yalnızca 17 FF görünmesinin nedeni büyük olasılıkla kısmi toplamların DSP bloklarının iç yazmaçlarına yerleşmesi; bu **doğrulanmadı** (DSP48E1 hücrelerinde `PREG` özelliğine bakılmadı).
- Çıkış aşamasındaki bit indeksleri (`acc[31]`, `acc[30:15]`) ve `16'sh8000/7fff` değerleri `ACC_W = 32` ve `FRAC = 15` için yazıldı. `gen_fir.py`'de `frac`, `dw` ya da tap sayısı değişir ve `ACC_W` 32'den farklı çıkarsa RTL elle uyarlanmalı.
- `out_valid` ve `dout` reset'e bağlı değil; simülasyonda sorun çıkarmıyor ama gerçek bir tasarımda reset eklenmeli.
- Katsayı simetrisinden yararlanılmadı. Simetrik katlama çarpan sayısını yaklaşık yarıya indirebilir.
- Gerçek bir FPGA kartında çalıştırılmadı, yalnızca simülasyon ve sentez.

## Lisans

MIT, bkz. `LICENSE`.
