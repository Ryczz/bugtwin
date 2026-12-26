// CVA6 bench: same memory map, log port and finish port, over a simple one-at-a-time AXI memory
`include "rvfi_types.svh"
`ifndef OLD
`include "cvxif_types.svh"
`include "axi_types.svh"
`endif
module tb;
  localparam config_pkg::cva6_cfg_t C = build_config_pkg::build_config(cva6_config_pkg::cva6_cfg);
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
  logic clk=0, rst_n=1; always #5 clk=~clk;

  logic [31:0] mem [0:4194303]; logic soft_irq=0, dbg_req=0, tirq; longint cyc=0; string prog, dmf; logic [31:0] dm [0:1023]; logic [31:0] tohost; longint maxc=20000000;
  logic [63:0] mtime=0, mtimecmp='1; assign tirq = mtime>=mtimecmp;
  initial begin
    if (!$value$plusargs("prog=%s",prog)) $fatal(1,"no prog");
    if (!$value$plusargs("tohost=%h",tohost)) $fatal(1,"no tohost");
    void'($value$plusargs("max=%d",maxc));
    for (int i=0;i<4194304;i++) mem[i]=0; $readmemh(prog,mem); for (int i=0;i<1024;i++) dm[i]=32'h0000006f; if ($value$plusargs("dm=%s",dmf)) $readmemh(dmf,dm); #2 rst_n=0; repeat(10) @(posedge clk); #1 rst_n=1;
  end
  always @(posedge clk) begin cyc<=cyc+1; mtime<=mtime+1; if (cyc>maxc) begin $display("\nRESULT TIMEOUT"); $finish; end end
  task automatic do_store(input logic [31:0] a, input logic [3:0] be, input logic [31:0] d);
    if (be!=0) begin
    if (a==tohost && d!=0) begin if (d==1) $display("\nRESULT PASSED"); else $display("\nRESULT FAILED"); $finish; end
    if (a[31:24]==8'h80) begin for (int b=0;b<4;b++) if (be[b]) mem[a[23:2]][8*b+:8] <= d[8*b+:8]; end
    else if (a[31:12]==0) begin for (int b=0;b<4;b++) if (be[b]) dm[a[11:2]][8*b+:8] <= d[8*b+:8]; end
    else if (a==32'h10000020) dbg_req <= #1 d[0];
    else if (a==32'h10000000) $write("%c",d[7:0]);
    else if (a==32'h02000000) soft_irq <= #1 d[0];
    else if (a==32'h02004000) mtimecmp[31:0] <= #1 d;
    else if (a==32'h02004004) mtimecmp[63:32] <= #1 d;
    else if (a==32'h0200bff8) mtime[31:0] <= d;
    else if (a==32'h0200bffc) mtime[63:32] <= d;
    end
  endtask
  function automatic logic [31:0] do_load(input logic [31:0] a);
    if (a[31:24]==8'h80) return mem[a[23:2]];
    if (a[31:12]==0) return dm[a[11:2]];
    case (a) 32'h02000000: return 32'(soft_irq); 32'h02004000: return mtimecmp[31:0]; 32'h02004004: return mtimecmp[63:32]; 32'h0200bff8: return mtime[31:0]; 32'h0200bffc: return mtime[63:32]; default: return 0; endcase
  endfunction
  noc_req_t q; noc_resp_t p;
  // read channel
  axi_ar_chan_t ar; logic rbusy=0; logic [7:0] rcnt; logic [31:0] raddr;
  function automatic logic [31:0] nxt(input logic [31:0] a, input axi_ar_chan_t c);
    logic [31:0] n, sz, tot; sz = 32'd1<<c.size; tot = sz*(32'(c.len)+1); n = (a & ~(sz-1)) + sz;
    if (c.burst==2'b10) n = (a & ~(tot-1)) | (n & (tot-1)); return n; endfunction
  axi_aw_chan_t aw; logic wbusy=0, bpend=0; logic [31:0] waddr;
  always @(posedge clk) if (!rst_n) begin rbusy<=0; wbusy<=0; bpend<=0; end else begin
    if (!rbusy && q.ar_valid) begin rbusy<=#1 1; ar<=#1 q.ar; raddr<=#1 q.ar.addr[31:0]; rcnt<=#1 q.ar.len; end
    else if (rbusy && q.r_ready) begin if (rcnt==0) rbusy<=#1 0; rcnt<=#1 rcnt-1; raddr<=#1 nxt(raddr,ar); end
    if (!wbusy && !bpend && q.aw_valid) begin wbusy<=#1 1; aw<=#1 q.aw; waddr<=#1 q.aw.addr[31:0]; end
    else if (wbusy && q.w_valid) begin
      do_store({waddr[31:3],3'b0},q.w.strb[3:0],q.w.data[31:0]); do_store({waddr[31:3],3'b100},q.w.strb[7:4],q.w.data[63:32]);
      waddr<=#1 waddr+(1<<aw.size); if (q.w.last) begin wbusy<=#1 0; bpend<=#1 1; end end
    if (bpend && q.b_ready) bpend<=#1 0;
  end
  always_comb begin p='0; p.ar_ready=!rbusy; p.r_valid=rbusy; p.r.id=ar.id; p.r.last=(rcnt==0);
    p.r.data={do_load({raddr[31:3],3'b100}),do_load({raddr[31:3],3'b000})};
    p.aw_ready=!wbusy&&!bpend; p.w_ready=wbusy; p.b_valid=bpend; p.b.id=aw.id; end
  `include "inst.svh"
`ifdef TRACE
  always @(posedge clk) if (cyc<200&&rst_n) $display("%0d ar=%b %x len=%0d r=%b | aw=%b %x w=%b",cyc,q.ar_valid,q.ar.addr[31:0],q.ar.len,p.r_valid,q.aw_valid,q.aw.addr[31:0],q.w_valid);
`endif
endmodule
