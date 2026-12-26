# Basic FPGA Projects (Digilent Basys 3)

This repository contains fundamental digital design and FPGA implementations written in Verilog, mostly targeted and tested on the Digilent Basys 3 (Xilinx Artix-7 XC7A35T) development board.

## Projects Directory

| # | Project Name | Description | Target Board | Verification |
| :-: | :--- | :--- | :-: | :---: |
| 01 | [5-to-32 Decoder](./01_decoder_5to32) | 5-to-32 decoder with 16-LED bank selection | Basys 3 | Behavioral TB & Hardware |
| 02 | [PWM Generator](./02_pwm_generator) | Variable duty-cycle PWM controller (~1 kHz, 8-bit resolution) with debounced edge-detected push-buttons | Basys 3 | Behavioral TB & Hardware |
| 03 | [2-Bit Magnitude Comparator](./03_magnitude_comparator) | 2-bit unsigned magnitude comparator with LED indicator outputs | Basys 3 | Behavioral TB & Hardware |
| 04 | [Fixed-Point Matrix Mult](./04_fixed_point_matrix_mult) | Q8.8 fixed-point 4×4 matrix multiplication module | Basys 3 | Behavioral TB |
| 05 | [FIR Filter](./05_fir_filter) | Digital finite impulse response (FIR) filter implementation  | - | Behavioral TB | 
