# 100 MHz saat ve giris/cikis gecikmeleri (sentez sonrasi zamanlama karsilastirmasi icin)
create_clock -period 10.000 [get_ports clk]
set_input_delay  -clock clk 0.0 [get_ports {din[*] in_valid rst}]
set_output_delay -clock clk 0.0 [get_ports {dout[*] out_valid}]
