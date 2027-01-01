`timescale 1ps/1fs
module tb;
 int errs=0;
 reg c50=0,c40=0,c80=0; always #10000 c50=~c50; always #12500 c40=~c40; always #6250 c80=~c80;
 reg rst=0; reg [1:0] hd=2,vd=1; reg hrl=0,hf=1; reg [7:0] r0,r1,r2,r3; reg [9:0] r4,r5,r6,r7; reg v60=0; reg signed [5:0] w=0; reg signed [3:0] hp=0,vp=0; reg box=0;
 wire pclk,ready; wire [3:0] am,pm; wire [19:0] ar,pr;
 x68k_video_clock vc(.refclk(c50),.mgmt_clk(c40),.reset_n(rst),.mode(pm),.v60(v60),.ratio(pr),.clk_video(pclk),.ready(ready),.active_mode(am),.active_ratio(ar));
 wire hs,vs,hr,vr,hrb,vrb,ce,hc,vps,lsel,f1; wire [9:0] la; wire [5:0] R,G,B; reg [15:0] ld;
 always @(posedge pclk) ld<={la[9:0]^10'h155,la[5:0]};
 x68k_native_crtc dut(.gclk(c80),.config_clk(c40),.pclk(pclk),.scan_ready(ready),.active_mode(am),.width(w),.active_ratio(ar),.pix_ratio(pr),.rstn(rst),.LRAMDAT(ld),
  .HMODE(hd),.VMODE(vd),.HRL(hrl),.hfreq(hf),.htotal(r0),.hsynl(r1),.hvbgn(r2),.hvend(r3),.vtotal(r4),.vsynl(r5),.vvbgn(r6),.vvend(r7),.hadj(8'd0),.v60hz(1'b0),.rintl(10'd0),
  .pix_ce(ce),.LRAMADR(la),.RFOUT(R),.GFOUT(G),.BFOUT(B),.HSYNC(hs),.VSYNC(vs),.HRTC(hr),.VRTC(vr),.HRTC_b(hrb),.VRTC_b(vrb),.HCOMP(hc),.VPSTART(vps),.scan_LRAMSEL(lsel),.pix_mode(pm),.ext_pix_en(1'b0),.ext_pix_ce(1'b0),.f1(f1));
`ifdef CMP
 // l'originale, sullo stesso clock: uscite uguali a ogni colpo
 wire ohs,ovs,ohr,ovr,ohrb,ovrb,oce,olsel,orun; wire [9:0] ola; wire [5:0] oR,oG,oB; reg [15:0] old_ld; always @(posedge pclk) old_ld<={ola^10'h155,ola[5:0]};
 old_crtc old(.gclk(c80),.config_clk(c40),.pclk(pclk),.scan_ready(ready & dut.scan_ok),.active_mode(am),.rstn(rst),.LRAMDAT(old_ld),
  .HMODE(hd),.VMODE(vd),.HRL(hrl),.hfreq(hf),.htotal(r0),.hsynl(r1),.hvbgn(r2),.hvend(r3),.vtotal(r4),.vsynl(r5),.vvbgn(r6),.vvend(r7),.hadj(8'd0),.v60hz(1'b0),.rintl(10'd0),
  .pix_ce(oce),.LRAMADR(ola),.RFOUT(oR),.GFOUT(oG),.BFOUT(oB),.HSYNC(ohs),.VSYNC(ovs),.HRTC(ohr),.VRTC(ovr),.HRTC_b(ohrb),.VRTC_b(ovrb),.scan_LRAMSEL(olsel),.scan_reset_n(orun),.ext_pix_en(1'b0),.ext_pix_ce(1'b0));
 longint cmp=0,dif=0; always @(posedge pclk) if(w==0 && dut.c_ratio==0 && am==pm && orun && dut.scan_reset_n) begin cmp++; if({ohs,ovs,ohr,ovr,ohrb,ovrb,oce,olsel,ola,oR,oG,oB}!=={hs,vs,hr,vr,hrb,vrb,ce,lsel,la,R,G,B}) begin dif++; if(dif<4) $display("diverso a %.3f us, dopo %0d clock dall'avvio del raster (w %0d) %b %b",$realtime/1e6,run,$signed(w),{ohs,ovs,ohr,ovr,ohrb,ovrb,oce,olsel,ola},{hs,vs,hr,vr,hrb,vrb,ce,lsel,la}); end end
 longint run=0; always @(posedge pclk) run<=(orun&&dut.scan_reset_n)?run+1:0;
`endif
 // come pixel_sync_pipe in X68K_top
 reg [5:0] p1; reg cq1=0,cq2=0,CE=0; reg HS=0,VS=0,HB=1,VB=1; reg [17:0] rgb1,RGB;
 always @(posedge pclk) begin cq1<=ce; cq2<=cq1; CE<=cq2; p1<={hs,vs,box?hrb:hr,box?vrb:vr,2'b0}; {HS,VS,HB,VB}<=p1[5:2]; rgb1<={R,G,B}; RGB<=rgb1; end
 wire HSo,VSo; crt_pos #(16) pos(.clk(pclk),.enable(1'b1),.hpos(hp),.vpos(vp),.hs_in(HS),.vs_in(VS),.hbl(HB),.vbl(VB),.hs_out(HSo),.vs_out(VSo));
 // misure sui pixel, all'uscita
 reg hd1=0,vd1=0,hb1=1,vb1=1; real tl,tf,ta0,ta1,thr; real lmin,lmax,fper,fper1,hsw,actL,cen,vph; int npx,pmin,pmax,nl,hcn,cf,bad; longint hash,hs_f; int frames=0; longint hashf; int nlf,hcf,cef,line_ce,lcmin,lcmax; real t0f,vphf[2];
 // dal vsync alla prima riga visibile, per ogni semiquadro
 real tv[2], tv0[2], dv0, dv1; reg fld=0, seen=0; real tvs;
 always @(posedge pclk) if(CE) begin if(VSo&~vd1) begin tvs=$realtime; seen=0; end else if(~HB&~VB&~seen) begin seen=1; tv[dut.timing_f1]=$realtime-tvs; end end
 always @(posedge c80) if(hc) begin hcn<=hcn+1; if(vps) begin hcf<=hcn; hcn<=1; end end
 always @(posedge pclk) if(CE) begin
  hd1<=HSo; vd1<=VSo; hb1<=HB; vb1<=VB; line_ce++;
  if(HSo&~hd1) begin if($realtime-tl<lmin) lmin=$realtime-tl; if($realtime-tl>lmax) lmax=$realtime-tl; tl=$realtime; nl++; if(line_ce<lcmin) lcmin=line_ce; if(line_ce>lcmax) lcmax=line_ce; line_ce=0; end
  if(~HSo&hd1) hsw=$realtime-tl;
  if(~HB & ~VB) begin if(hb1|vb1) begin npx=0; ta0=$realtime-tl; ta1=$realtime; end npx++; hash=hash*1000003+RGB; if(HSo|VSo) bad++; end
  if(HB&~hb1&~VB) begin if(npx<pmin) pmin=npx; if(npx>pmax) pmax=npx; actL=$realtime-ta1; cen=ta0+actL/2; end
  if(VSo&~vd1) begin fper1=fper; fper=$realtime-tf; tf=$realtime; vphf[frames&1]=$realtime-tl; frames++; hashf=hash; hash=0; nlf=nl; nl=0; end
 end
 task clr; begin lmin=1e18; lmax=0; pmin=1<<30; pmax=0; lcmin=1<<30; lcmax=0; bad=0; end endtask
 task waitf(int n); int f0; real t0; begin f0=frames; t0=$realtime; while(frames<f0+n && $realtime-t0<6.0e10*n) @(posedge c50); if(frames<f0+n) begin $display("FERMO: nessun quadro"); errs++; end end endtask
 real L0,F0,S0,A0,C0,V0a,V0b; int P0,P1,B0,N0,H0,T0; longint Q0; string nm; real k; int clamp;
 task m(int ww); string r; begin w=ww; repeat(3) waitf(1); waitf(4); clr; waitf(3); r="";
  if(ww==0) begin L0=(lmin+lmax)/2; F0=(fper+fper1)/2; S0=hsw; A0=actL; C0=cen; P0=pmin; P1=pmax; B0=bad; N0=nlf; H0=hcf; Q0=hashf; T0=lcmin; tv0[0]=tv[0]; tv0[1]=tv[1]; V0a=vphf[0]<vphf[1]?vphf[0]:vphf[1]; V0b=vphf[0]<vphf[1]?vphf[1]:vphf[0]; end
  if(lmax-lmin>50||lmin<L0-50||lmax>L0+50) r={r," RIGA"}; if((fper+fper1)/2<F0-2000||(fper+fper1)/2>F0+2000) r={r," QUADRO"};
  if(pmin!=P0||pmax!=P1) r={r," PIXEL"}; if(hashf!=Q0) r={r," CONTENUTO"}; if(hcf!=H0) r={r," HCOMP"}; if(lcmin!=lcmax) r={r," PIXEL-RIGA"};
  if(bad && !B0) r={r," SYNC-IN-IMMAGINE"};
  if(hsw<S0*0.92||hsw>S0*1.06) r={r,$sformatf(" SYNC(%.2f)",hsw/S0)};
  if(r!="") errs++;
  $display("%-22s w%3d clk %7.3f MHz | riga %8.4f us (%5.3f kHz) quadro %7.3f Hz | sync %5.2f us | pixel %4d/%4d | larghezza %6.2f%% centro %5.2f%%%s",nm,ww,1e6/vc.pll_inst.per,lmax/1e6,1e9/lmax,2e12/(fper+fper1),hsw/1e6,pmin,lcmin,100.0*actL/A0,100.0*(cen-C0)/L0,r==""?"":{"  <<<",r});
 end endtask
 real gw; task g; begin gw=100.0*actL/A0; if(gw>115||gw<71) begin errs++; $display("   <<< LARGHEZZA %.1f",gw); end end endtask
 task cfg(string n,int h,v,d,f,a0,a1,a2,a3,a4,a5,a6,a7); begin nm=n; hd=h;vd=v;hrl=d;hf=f;r0=a0;r1=a1;r2=a2;r3=a3;r4=a4;r5=a5;r6=a6;r7=a7; end endtask
 task p(int ww,hh,vv); string r; real a,b; begin w=ww; hp=hh; vp=vv; waitf(1); waitf(5); clr; waitf(2); r="";
  if(lmax-lmin>50||lmin<L0-50||lmax>L0+50) r={r," RIGA"}; if((fper+fper1)/2<F0-2000||(fper+fper1)/2>F0+2000) r={r," QUADRO"};
  if(pmin!=P0||pmax!=P1) r={r," PIXEL"}; if(hashf!=Q0) r={r," CONTENUTO"}; if(bad) r={r," SYNC-IN-IMMAGINE"}; if(lcmin!=lcmax) r={r," PIXEL-RIGA"};
  a=vphf[0]<vphf[1]?vphf[0]:vphf[1]; b=vphf[0]<vphf[1]?vphf[1]:vphf[0]; if(b>L0*0.9) begin b=a; a=0; end
  if(b-V0b>L0*0.004||V0b-b>L0*0.004||a-V0a>L0*0.004||V0a-a>L0*0.004) r={r,$sformatf(" FASE-VS %.2f %.2f (%.2f %.2f)",a/1e6,b/1e6,V0a/1e6,V0b/1e6)};
  dv0=(tv[0]-tv0[0])/L0; dv1=(tv[1]-tv0[1])/L0; if(!vd[0]||hf) dv1=(tv[1]!=0&&tv0[1]!=0)?dv1:dv0;
  if(dv0-dv1>0.02||dv1-dv0>0.02) r={r,$sformatf(" SEMIQUADRI %.2f %.2f",dv0,dv1)};
  if(dv0>vv+0.2||(vv<=0&&dv0<vv-0.2)||(vv>0&&dv0<-0.2)) r={r,$sformatf(" POSIZIONE-V %.2f",dv0)};
  if(r!="") errs++;
  $display("%-20s w%2d h%2d v%2d | %6.3f kHz %7.3f Hz | sync %4.2f us | immagine %6.2f%% larga, %5.2f us dal sync | vsync a %5.2f e %5.2f us, spostato di %5.2f righe%s",nm,ww,hh,vv,1e9/lmax,2e12/(fper+fper1),hsw/1e6,100.0*actL/A0,ta0/1e6,a/1e6,b/1e6,dv0,r==""?"  ok":{"  <<<",r}); end endtask
 task all(int lo,hi,st); for(int i=lo;i<=hi;i+=st) if(i!=0) m(i); endtask
 `include "run.sv"
endmodule
