`timescale 1ps/1fs
module pll_native(input refclk, rst, output reg outclk_0=0, output locked, input [63:0] reconfig_to_pll, output [63:0] reconfig_from_pll);
  // il modello di pll_cfg passa il periodo; qui il clock segue il tempo assoluto, senza derive
  real per, nxt; reg lk=0; assign locked=lk & ~rst; real p_old=0;
  initial begin nxt=0; forever begin per=$bitstoreal(reconfig_to_pll); if(per<1000.0) per=12500.0; nxt=(nxt<$realtime)?$realtime+per/2:nxt+per/2; #(nxt-$realtime) outclk_0=~outclk_0; end end
  always @(reconfig_to_pll) begin lk=0; #20000000 lk=1; end
  initial #10000000 lk=1;
endmodule
module pll_cfg(input mgmt_clk,mgmt_reset,mgmt_read, output [31:0] mgmt_readdata, output reg mgmt_waitrequest=0, input [5:0] mgmt_address, input mgmt_write, input [31:0] mgmt_writedata, output [63:0] reconfig_to_pll, input [63:0] reconfig_from_pll);
  reg [31:0] m,c,k; real p=12500.0; assign reconfig_to_pll=$realtobits(p); int mi,ci; real f;
  function int cnt(input [31:0] w); cnt=w[15:8]+w[7:0]; if(w[17]!=(w[15:8]!=w[7:0]) || (w[15:8]-w[7:0])>1) begin $display("PLL: contatore sbagliato %h",w); tb.errs++; end endfunction
  always @(posedge mgmt_clk) if(mgmt_write) case(mgmt_address) 4:m<=mgmt_writedata; 5:c<=mgmt_writedata; 7:k<=mgmt_writedata;
   2: begin mi=cnt(m); ci=cnt(c); f=mi+real'(k)/4294967296.0; p=1.0e6*ci/(50.0*f); if(50.0*f<300||50.0*f>760) begin $display("PLL: VCO %f",100*f); tb.errs++; end end endcase
endmodule
