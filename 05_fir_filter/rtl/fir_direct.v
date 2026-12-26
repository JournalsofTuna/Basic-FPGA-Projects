// Dogrudan form (direct form) FIR filtre, 31 tap, Q1.15.
// Giris bir gecikme hattindan (shift register) gecer, tum carpimlar ayni anda
// yapilip tek bir toplama zincirinde birlestirilir. Zincirde yazmac olmadigi
// icin kritik yol uzundur (bkz. README, sentez sonuclari).
// Katsayilar fir_coeffs.vh dosyasindan gelir (python/gen_fir.py uretir).
`timescale 1ns/1ps
module fir_direct (
    input  wire               clk,
    input  wire               rst,
    input  wire               in_valid,    // 1 ise din gecerli yeni bir ornek
    input  wire signed [15:0] din,
    output reg                out_valid,
    output reg  signed [15:0] dout
);
`include "fir_coeffs.vh"

    // --- Gecikme hatti ---
    // dly[0] = 1 ornek onceki giris, dly[1] = 2 ornek onceki, ...
    reg signed [15:0] dly [0:N_TAPS-2];

    integer k;
    always @(posedge clk) begin
        if (rst) begin
            for (k = 0; k < N_TAPS-1; k = k + 1) dly[k] <= 0;
        end else if (in_valid) begin
            dly[0] <= din;                                             // en yeni ornek buraya girer
            for (k = 1; k < N_TAPS-1; k = k + 1) dly[k] <= dly[k-1];   // her yazmac bir oncekini alir
        end
    end

    // --- tap[0] = anlik giris, tap[k] = k ornek onceki giris ---
    wire signed [15:0] tap [0:N_TAPS-1];
    assign tap[0] = din;
    genvar g;
    generate
        for (g = 1; g < N_TAPS; g = g + 1) begin : g_tap
            assign tap[g] = dly[g-1];
        end
    endgenerate

    // --- Carpim-toplam: zincirleme toplama ---
    wire signed [ACC_W-1:0] sum [0:N_TAPS];
    assign sum[0] = 0;
    generate
        for (g = 0; g < N_TAPS; g = g + 1) begin : g_mac
            assign sum[g+1] = sum[g] + tap[g] * $signed(COEFS[g*COEF_W +: COEF_W]);
        end
    endgenerate
    wire signed [ACC_W-1:0] acc = sum[N_TAPS];

    // --- Cikis: Q2.30 -> Q1.15 ve doyurma (saturation) ---
    // Not: asagidaki indeksler ACC_W = 32 ve FRAC = 15 icin yazilmistir.
    wire overflow = acc[31] ^ acc[30];     // iki ust bit farkliysa deger 16 bite sigmaz

    always @(posedge clk) begin
        out_valid <= in_valid;
        // dout   <= acc[30:15];           // DOYURMASIZ (deney icin: testbench'te hata verir)
        dout      <= overflow ? (acc[31] ? 16'sh8000 : 16'sh7fff) : acc[30:15];   // DOYURMALI
    end

endmodule
