 int which, seed, vmin=-8; 
 initial begin void'($value$plusargs("c=%d",which)); w=0;
  case(which)
   0: cfg("768x512 31k",2,1,0,1,'h89,'h0E,'h1C,'h7C,'h237,5,'h28,'h228);
   1: cfg("512x512 31k",1,1,0,1,'h5B,'h09,'h11,'h51,'h237,5,'h28,'h228);
   2: cfg("256x256 31k",0,0,0,1,'h2D,'h04,'h06,'h26,'h237,5,'h28,'h228);
   3: cfg("512x512 15k interl.",1,1,0,0,'h4B,'h03,'h05,'h45,'h103,2,'h10,'h100);
   4: cfg("512x256 15k",1,0,0,0,'h4B,'h03,'h05,'h45,'h103,2,'h10,'h100);
   5: cfg("256x256 15k",0,0,0,0,'h25,'h01,'h00,'h20,'h103,2,'h10,'h100);
   6: cfg("640x480 VGA",3,1,0,1,'h63,'h0B,'h0D,'h5D,'h20C,1,'h21,'h201);
   7: cfg("768 24k",2,1,0,1,'hAF,'h0F,'h1F,'h7F,'h1D0,7,'h20,'h1C8);
   8: cfg("384 31k HRL",1,0,1,1,'h44,'h07,'h0A,'h3A,'h237,5,'h28,'h228);
   9: cfg("768x512 31k 60fps",2,1,0,1,'h89,'h0E,'h1C,'h7C,'h237,5,'h28,'h228);
  10: cfg("384x256 15k HRL",0,0,1,0,'h2C,'h02,'h04,'h24,'h103,2,'h10,'h100);
   11: cfg("fuori bordo 15k",0,0,0,0,'h25,'h01,'h02,'h23,'h103,2,'h10,'h100);
   12: cfg("portico ant. zero",1,1,0,1,'h5B,'h09,'h17,'h57,'h237,5,'h28,'h228);
   14: cfg("384x251 15k HF=1",0,0,1,1,'h43,'h04,'h08,'h38,'h103,2,'h06,'h101);
   13: begin void'($value$plusargs("s=%d",seed)); void'($urandom(seed)); r0=40+$urandom_range(110); r1=1+$urandom_range(r0/8); r2=$urandom_range(r0/3); r3=r2+r0/3+$urandom_range(r0/3); hd=$urandom; hrl=$urandom; hf=$urandom; cfg($sformatf("casuali %0d: %0d %0d %0d %0d",seed,r0,r1,r2,r3),hd,$urandom,hrl,hf,r0,r1,r2,r3,47,2,8,40); end
  endcase
  // casuali
  if($test$plusargs("corto")) begin r4=47; r5=2; r6=8; r7=40; vmin=-3; end
  v60=(which==9); repeat(10) @(posedge c40); rst=1; clr; m(0);
  if($test$plusargs("pos")) begin p(0,7,7); p(0,-8,vmin); p(-8,0,0); p(-8,7,2); p(3,3,-3); p(7,0,0); p(7,7,7); p(7,-8,vmin); p(-8,-8,0); p(4,-5,1); if(!hf) begin p(-24,0,0); p(-24,7,2); p(-24,-8,vmin); p(-16,3,-1); end end
  else if(which==13) begin m(-8); m(-3); m(4); m(7); end
  else all(which==9?-4:hf?-8:-24,7,1);
  $display("ERRORI %0d",errs); $finish; end
