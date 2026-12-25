module prim_clock_gating #(parameter bit NoFpgaGate=0, parameter bit FpgaBufGlobal=1)(input clk_i, input en_i, input test_en_i, output logic clk_o);
  logic en_latch; always_latch if(!clk_i) en_latch = en_i|test_en_i; assign clk_o = en_latch & clk_i; endmodule
