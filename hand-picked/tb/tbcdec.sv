module tb; logic clk=0, rst_n=1; logic [31:0] i, o; logic c, ill; integer n=0;
 `DUT dut(`ifdef HASCLK .clk_i(clk), .rst_ni(rst_n), .valid_i(1'b1), `endif .instr_i(i), .instr_o(o), .is_compressed_o(c), .illegal_instr_o(ill));
 initial begin for (int k=0;k<65536;k++) if (k[1:0]!=3) begin i=k; #1; if (ill) begin n++; if ($test$plusargs("dump")) $display("%04x",k[15:0]); end end
  i=32'h8002; #1; $display("reserved c.jr x0 (0x8002): %s ; expands to %08x ; encodings refused: %0d", ill?"refused (QUIET)":"ACCEPTED (FIRES)", o, n); $finish; end endmodule
