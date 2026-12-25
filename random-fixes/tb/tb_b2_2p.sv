// Shared test bench: one memory, one log port, one finish port. Same program for every core.
module tb;
  logic clk=0, rst_n=1; always #5 clk=~clk;
  logic [31:0] mem [0:65535];            // 256 KiB at address 0
  logic dbg_req=0; integer cyc=0; string prog;
  logic soft_r=0, irq_arm=0; integer irq_at=0; logic [31:0] rdcnt=0; wire soft_irq = soft_r | (irq_arm && cyc>=irq_at);
  initial begin
    if (!$value$plusargs("prog=%s",prog)) $fatal(1,"no prog");
    for (int i=0;i<65536;i++) mem[i]=32'h0000_0013;
    $readmemh(prog,mem); #2 rst_n=0; repeat(10) @(posedge clk); #1 rst_n=1;
  end
  always @(posedge clk) begin cyc<=cyc+1; if (cyc>20000) begin $display("RESULT TIMEOUT"); for(int k=0;k<4;k++) $display("DUMP %08x %08x",32'h8000+64*k,mem[(32'h8000+64*k)>>2]); for(int k=0;k<48;k++) $display("DUMP %08x %08x",32'h9000+4*k,mem[(32'h9000+4*k)>>2]);  $finish; end end
  // --- shared store handling
  task automatic do_store(input logic [31:0] a, input logic [3:0] be, input logic [31:0] d);
    if (a[31:18]==0) begin for (int b=0;b<4;b++) if (be[b]) mem[a[17:2]][8*b+:8] <= d[8*b+:8]; end
    else case (a[7:0])
      8'h00: $display("LOG %08x",d);
      8'h04: begin case(d) 0:$display("RESULT QUIET (rule holds)"); 1:$display("RESULT FIRES (rule broken)"); 2:$display("RESULT NOTEST (feature missing)"); default:$display("RESULT CODE %0d",d); endcase $finish; end
      8'h08: begin soft_r <= #1 d[0]; irq_arm <= #1 1'b0; end
      8'h10: begin irq_at <= #1 cyc+d; irq_arm <= #1 1'b1; end
      8'h0c: dbg_req <= #1 d[0];
      default: ;
    endcase
  endtask
  function automatic logic [31:0] do_load(input logic [31:0] a); return a[31:18]==0 ? mem[a[17:2]] : a[7:0]==8'h40 ? 32'h5ead0000 : a[7:0]==8'h48 ? rdcnt : 32'h0; endfunction
`ifdef H3
  // AHB-lite single port
  wire [31:0] haddr, hwdata; wire hwrite; wire [1:0] htrans; wire [2:0] hsize; reg [31:0] hrdata;
  reg dp_v=0, dp_w; reg [31:0] dp_a; reg [2:0] dp_s;
  wire [3:0] be = dp_s==0 ? 4'b1<<dp_a[1:0] : dp_s==1 ? 4'b11<<dp_a[1:0] : 4'hf;
  // exclusive monitor: a store-conditional is accepted only if it matches the last load-reserved that really reached the bus
  wire hexcl; reg dp_x=0, rsv=0; reg [31:0] rsv_a=0; wire hexok = dp_x && (dp_w ? rsv && rsv_a==dp_a : 1'b1);
  always @(posedge clk) begin
    dp_x<=hexcl; if (dp_v && dp_x) begin rsv<=!dp_w; rsv_a<=dp_a; end
    if (dp_v && !dp_w && dp_a==32'h40040) rdcnt<=rdcnt+1;
    if (dp_v && dp_w && !(dp_x && !hexok)) do_store(dp_a,be,hwdata);
    dp_v<=htrans[1]&rst_n; dp_w<=hwrite; dp_a<=haddr; dp_s<=hsize;
  end
  always_comb hrdata = do_load(dp_a);
  wire [31:0] i_haddr; wire [1:0] i_htrans; reg [31:0] i_a=0; wire [31:0] i_hrdata = do_load(i_a);
  always @(posedge clk) if (i_htrans[1]) i_a<=i_haddr;
  // debug: feed the words at 0x10800 one by one, 'dret' becomes a resume request
  wire halted, running, irdy; reg [31:0] dpc=32'h10800; wire [31:0] di=mem[dpc[17:2]]; wire is_dret = di==32'h7b200073;
  always @(posedge clk) if (!halted) dpc<=32'h10800; else if (irdy && !is_dret) dpc<=dpc+4;
  `include "inst.svh"
`else
  // OBI style split instruction and data ports, one cycle latency
  logic ireq,irv=0; logic [31:0] iaddr,ird; logic dreq,dwe,drv=0; logic [3:0] dbe; logic [31:0] daddr,dwd,drd;
  always @(posedge clk) begin
    irv<=#1 ireq&rst_n; ird<=#1 do_load(iaddr);
    drv<=#1 dreq&rst_n; drd<=#1 do_load(daddr); if (dreq&&dwe&&rst_n) do_store(daddr,dbe,dwd); if (dreq&&!dwe&&rst_n&&daddr==32'h40040) rdcnt<=#1 rdcnt+1;
  end
  `include "inst.svh"
`endif
endmodule
