// Transpoze form FIR filtre, 31 tap, Q1.15.
// Giris tum carpanlara ayni anda verilir; carpim sonuclari yazmac zinciri
// icinde toplanir. Her halkada bir yazmac oldugu icin kritik yol kisadir.
// Cikis fir_direct ile bit-exact aynidir.
// Katsayilar fir_coeffs.vh dosyasindan gelir (python/gen_fir.py uretir).
`timescale 1ns/1ps
module fir_transposed (
    input  wire               clk,
    input  wire               rst,
    input  wire               in_valid,
    input  wire signed [15:0] din,
    output reg                out_valid,
    output reg  signed [15:0] dout
);
`include "fir_coeffs.vh"

    // p[k] = h[k] * anlik giris  (31 carpan, hepsi ayni din'i gorur)
    wire signed [ACC_W-1:0] p [0:N_TAPS-1];
    genvar g;
    generate
        for (g = 0; g < N_TAPS; g = g + 1) begin : g_mul
            assign p[g] = din * $signed(COEFS[g*COEF_W +: COEF_W]);
        end
    endgenerate

    // s[k]: kismi toplam yazmaclari (ACC_W bit genisliginde)
    reg signed [ACC_W-1:0] s [0:N_TAPS-2];
    integer k;
    always @(posedge clk) begin
        if (rst) begin
            for (k = 0; k < N_TAPS-1; k = k + 1) s[k] <= 0;
        end else if (in_valid) begin
            for (k = 0; k < N_TAPS-2; k = k + 1) s[k] <= s[k+1] + p[k+1];
            s[N_TAPS-2] <= p[N_TAPS-1];
        end
    end

    wire signed [ACC_W-1:0] acc = s[0] + p[0];

    // --- Cikis: Q2.30 -> Q1.15 ve doyurma (saturation) ---
    // Not: asagidaki indeksler ACC_W = 32 ve FRAC = 15 icin yazilmistir.
    wire overflow = acc[31] ^ acc[30];
    always @(posedge clk) begin
        out_valid <= in_valid;
        dout      <= overflow ? (acc[31] ? 16'sh8000 : 16'sh7fff) : acc[30:15];
    end

endmodule
