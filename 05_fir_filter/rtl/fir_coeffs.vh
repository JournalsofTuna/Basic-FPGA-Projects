// Otomatik uretildi (python/gen_fir.py) - elle duzenlemeyin
localparam N_TAPS = 31;
localparam COEF_W = 16;
localparam FRAC   = 15;
localparam ACC_W  = 32;
localparam [N_TAPS*COEF_W-1:0] COEFS = {
  16'h0037,
  16'h003a,
  16'h0030,
  16'h0000,
  16'hff92,
  16'hfee9,
  16'hfe34,
  16'hfdd6,
  16'hfe4b,
  16'h0000,
  16'h0321,
  16'h0774,
  16'h0c59,
  16'h10e3,
  16'h141a,
  16'h1544,
  16'h141a,
  16'h10e3,
  16'h0c59,
  16'h0774,
  16'h0321,
  16'h0000,
  16'hfe4b,
  16'hfdd6,
  16'hfe34,
  16'hfee9,
  16'hff92,
  16'h0000,
  16'h0030,
  16'h003a,
  16'h0037
};
