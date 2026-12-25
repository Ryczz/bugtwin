// CVA6 bench: same memory map, log port and finish port, over a simple one-at-a-time AXI memory
`ifndef IFOLD
`include "rvfi_types.svh"
`endif
`ifndef OLD
`include "cvxif_types.svh"
`include "axi_types.svh"
`endif
module tb;
`ifdef IF22
  // end of 2022: types live in ariane_axi, settings in ArianeDefaultConfig. Only the debug address is moved, as for every other version
  function automatic ariane_pkg::ariane_cfg_t s5cfg(); s5cfg = ariane_pkg::ArianeDefaultConfig; s5cfg.DmBaseAddress = 64'h10000; endfunction
  localparam ariane_pkg::ariane_cfg_t C = s5cfg();
  typedef ariane_axi::ar_chan_t axi_ar_chan_t; typedef ariane_axi::aw_chan_t axi_aw_chan_t; typedef ariane_axi::req_t noc_req_t; typedef ariane_axi::resp_t noc_resp_t;
`else
`ifdef IF23
  localparam config_pkg::cva6_cfg_t C = cva6_config_pkg::cva6_cfg;
`else
  localparam config_pkg::cva6_cfg_t C = build_config_pkg::build_config(cva6_config_pkg::cva6_cfg);
`endif
`ifdef OLD
  typedef struct packed { logic [C.AxiIdWidth-1:0] id; logic [C.AxiAddrWidth-1:0] addr; axi_pkg::len_t len; axi_pkg::size_t size; axi_pkg::burst_t burst; logic lock; axi_pkg::cache_t cache; axi_pkg::prot_t prot; axi_pkg::qos_t qos; axi_pkg::region_t region; logic [C.AxiUserWidth-1:0] user; } axi_ar_chan_t;
  typedef struct packed { logic [C.AxiIdWidth-1:0] id; logic [C.AxiAddrWidth-1:0] addr; axi_pkg::len_t len; axi_pkg::size_t size; axi_pkg::burst_t burst; logic lock; axi_pkg::cache_t cache; axi_pkg::prot_t prot; axi_pkg::qos_t qos; axi_pkg::region_t region; axi_pkg::atop_t atop; logic [C.AxiUserWidth-1:0] user; } axi_aw_chan_t;
  typedef struct packed { logic [C.AxiDataWidth-1:0] data; logic [C.AxiDataWidth/8-1:0] strb; logic last; logic [C.AxiUserWidth-1:0] user; } axi_w_chan_t;
  typedef struct packed { logic [C.AxiIdWidth-1:0] id; axi_pkg::resp_t resp; logic [C.AxiUserWidth-1:0] user; } axi_b_chan_t;
  typedef struct packed { logic [C.AxiIdWidth-1:0] id; logic [C.AxiDataWidth-1:0] data; axi_pkg::resp_t resp; logic last; logic [C.AxiUserWidth-1:0] user; } axi_r_chan_t;
  typedef struct packed { axi_aw_chan_t aw; logic aw_valid; axi_w_chan_t w; logic w_valid; logic b_ready; axi_ar_chan_t ar; logic ar_valid; logic r_ready; } noc_req_t;
  typedef struct packed { logic aw_ready; logic ar_ready; logic w_ready; logic b_valid; axi_b_chan_t b; logic r_valid; axi_r_chan_t r; } noc_resp_t;
`else
  localparam type axi_ar_chan_t = `AXI_AR_CHAN_T(C); localparam type axi_aw_chan_t = `AXI_AW_CHAN_T(C);
  localparam type axi_w_chan_t = `AXI_W_CHAN_T(C); localparam type axi_b_chan_t = `AXI_B_CHAN_T(C); localparam type axi_r_chan_t = `AXI_R_CHAN_T(C);
  localparam type noc_req_t = `AXI_REQ_T(C); localparam type noc_resp_t = `AXI_RSP_T(C);
`endif
`endif
  logic clk=0, rst_n=1; always #5 clk=~clk;
  logic [31:0] mem [0:65535]; logic dbg_req=0; integer cyc=0; string prog;
  logic soft_r=0, irq_arm=0; integer irq_at=0; logic [31:0] rdcnt=0; wire soft_irq = soft_r | (irq_arm && cyc>=irq_at);
  initial begin
    if (!$value$plusargs("prog=%s",prog)) $fatal(1,"no prog");
    for (int i=0;i<65536;i++) mem[i]=32'h13; $readmemh(prog,mem); #2 rst_n=0; repeat(10) @(posedge clk); #1 rst_n=1;
  end
  always @(posedge clk) begin cyc<=cyc+1; if (cyc>60000) begin $display("RESULT TIMEOUT"); for(int k=0;k<4;k++) $display("DUMP %08x %08x",32'h8000+64*k,mem[(32'h8000+64*k)>>2]); for(int k=0;k<48;k++) $display("DUMP %08x %08x",32'h9000+4*k,mem[(32'h9000+4*k)>>2]);  $finish; end end
  task automatic do_store(input logic [31:0] a, input logic [3:0] be, input logic [31:0] d);
    if (be!=0) begin
    if (a[31:18]==0) begin for (int b=0;b<4;b++) if (be[b]) mem[a[17:2]][8*b+:8] <= d[8*b+:8]; end
    else case (a[7:0]&8'hfc)
      8'h00: $display("LOG %08x",d);
      8'h04: begin case(d) 0:$display("RESULT QUIET (rule holds)"); 1:$display("RESULT FIRES (rule broken)"); 2:$display("RESULT NOTEST (feature missing)"); default:$display("RESULT CODE %0d",d); endcase $finish; end
      8'h08: begin soft_r <= #1 d[0]; irq_arm <= #1 1'b0; end
      8'h10: begin irq_at <= #1 cyc+d; irq_arm <= #1 1'b1; end
      8'h0c: dbg_req <= #1 d[0];
      default: ;
    endcase end
  endtask
  function automatic logic [31:0] do_load(input logic [31:0] a); return a[31:18]==0 ? mem[a[17:2]] : a[7:0]==8'h40 ? 32'h5ead0000 : a[7:0]==8'h48 ? rdcnt : 32'h0; endfunction
  noc_req_t q; noc_resp_t p;
  // read channel
  axi_ar_chan_t ar; logic rbusy=0; logic [7:0] rcnt; logic [31:0] raddr;
  function automatic logic [31:0] nxt(input logic [31:0] a, input axi_ar_chan_t c);
    logic [31:0] n, sz, tot; sz = 32'd1<<c.size; tot = sz*(32'(c.len)+1); n = (a & ~(sz-1)) + sz;
    if (c.burst==2'b10) n = (a & ~(tot-1)) | (n & (tot-1)); return n; endfunction
  axi_aw_chan_t aw; logic wbusy=0, bpend=0, rsv=0, wok=0; logic [31:0] rsv_a=0; logic [31:0] waddr;
  always @(posedge clk) if (!rst_n) begin rbusy<=0; wbusy<=0; bpend<=0; end else begin
    if (!rbusy && q.ar_valid) begin rbusy<=#1 1; ar<=#1 q.ar; raddr<=#1 q.ar.addr[31:0]; rcnt<=#1 q.ar.len; if (q.ar.lock) begin rsv<=#1 1; rsv_a<=#1 q.ar.addr[31:0]; end end
    else if (rbusy && q.r_ready) begin if (raddr[31:3]==29'(32'h40040>>3)) rdcnt<=#1 rdcnt+1; if (rcnt==0) rbusy<=#1 0; rcnt<=#1 rcnt-1; raddr<=#1 nxt(raddr,ar); end
    if (!wbusy && !bpend && q.aw_valid) begin wbusy<=#1 1; aw<=#1 q.aw; waddr<=#1 q.aw.addr[31:0]; wok<=#1 !q.aw.lock || (rsv && rsv_a==q.aw.addr[31:0]); if (q.aw.lock) rsv<=#1 0; end
    else if (wbusy && q.w_valid) begin
      if (wok) begin do_store({waddr[31:3],3'b0},q.w.strb[3:0],q.w.data[31:0]); do_store({waddr[31:3],3'b100},q.w.strb[7:4],q.w.data[63:32]); end
      waddr<=#1 waddr+(1<<aw.size); if (q.w.last) begin wbusy<=#1 0; bpend<=#1 1; end end
    if (bpend && q.b_ready) bpend<=#1 0;
  end
  always_comb begin p='0; p.ar_ready=!rbusy; p.r_valid=rbusy; p.r.id=ar.id; p.r.last=(rcnt==0);
    p.r.data={do_load({raddr[31:3],3'b100}),do_load({raddr[31:3],3'b000})};
    p.aw_ready=!wbusy&&!bpend; p.w_ready=wbusy; p.b_valid=bpend; p.b.id=aw.id; p.r.resp = ar.lock ? 2'b01 : 2'b00; p.b.resp = (aw.lock && wok) ? 2'b01 : 2'b00; end
  `include "inst.svh"
`ifdef TRACE
  always @(posedge clk) if (cyc<200&&rst_n) $display("%0d ar=%b %x len=%0d r=%b | aw=%b %x w=%b",cyc,q.ar_valid,q.ar.addr[31:0],q.ar.len,p.r_valid,q.aw_valid,q.aw.addr[31:0],q.w_valid);
`endif
endmodule
