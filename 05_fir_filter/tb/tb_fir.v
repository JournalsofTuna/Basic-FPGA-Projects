`timescale 1ns/1ps
// Her iki FIR mimarisini (direct, transposed) ayni girisle surer ve
// cikislari expected.hex (Python referans modeli) ile bit bit karsilastirir.
module tb_fir;
    localparam NS = 2048;                 // ornek sayisi (Python'daki N)

    reg clk = 0, rst = 1, in_valid = 0;
    reg signed [15:0] din = 0;

    wire ov_d, ov_t;
    wire signed [15:0] y_d, y_t;

    reg [15:0] xin  [0:NS-1];             // input.hex icerigi
    reg [15:0] yexp [0:NS-1];             // expected.hex icerigi

    fir_direct     dut_d (.clk(clk), .rst(rst), .in_valid(in_valid), .din(din),
                          .out_valid(ov_d), .dout(y_d));
    fir_transposed dut_t (.clk(clk), .rst(rst), .in_valid(in_valid), .din(din),
                          .out_valid(ov_t), .dout(y_t));

    always #5 clk = ~clk;                 // 100 MHz: periyot 10 ns

    integer i;
    integer n_d = 0, n_t = 0, err_d = 0, err_t = 0;

    initial begin
        $readmemh("input.hex",    xin);
        $readmemh("expected.hex", yexp);

        repeat (4) @(negedge clk);        // 4 saat boyunca reset
        rst = 0;

        for (i = 0; i < NS; i = i + 1) begin
            @(negedge clk);
            in_valid = 1;
            din      = xin[i];
        end
        @(negedge clk);
        in_valid = 0;
        repeat (4) @(negedge clk);        // son cikislarin gelmesini bekle

        $display("Direct     : %0d cikis, %0d hata", n_d, err_d);
        $display("Transposed : %0d cikis, %0d hata", n_t, err_t);
        if (err_d == 0 && err_t == 0 && n_d == NS && n_t == NS) $display("SONUC: PASS");
        else                                                    $display("SONUC: FAIL");
        $finish;
    end

    always @(posedge clk) if (ov_d) begin
        if (y_d !== yexp[n_d]) begin
            err_d = err_d + 1;
            if (err_d <= 5) $display("DIRECT hata #%0d: beklenen %h, gelen %h", n_d, yexp[n_d], y_d);
        end
        n_d = n_d + 1;
    end

    always @(posedge clk) if (ov_t) begin
        if (y_t !== yexp[n_t]) begin
            err_t = err_t + 1;
            if (err_t <= 5) $display("TRANSP hata #%0d: beklenen %h, gelen %h", n_t, yexp[n_t], y_t);
        end
        n_t = n_t + 1;
    end
endmodule
