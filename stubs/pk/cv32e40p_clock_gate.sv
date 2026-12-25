module cv32e40p_clock_gate(input logic clk_i, input logic en_i, input logic scan_cg_en_i=0, input logic test_en_i=0, output logic clk_o);
  logic en; always_latch if(!clk_i) en = en_i|scan_cg_en_i|test_en_i; assign clk_o = clk_i & en; endmodule
