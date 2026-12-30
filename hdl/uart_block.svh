// SPDX-License-Identifier: Apache-2.0


task automatic transfer_block(
  input int unsigned receive_en, divisor, bits_per_word, parity, stops, break_bits,
  inout logic [31:0] words[$],
  input logic [31:0] masks[$],
  output logic [31:0] responses[$],
  output int unsigned status
);
  status=0; responses.delete();
  begin : execute_block
  bit p;
  logic [31:0] errors;
  if(bits_per_word<5 || bits_per_word>9 || divisor<2 || parity>4 || !(stops inside {1,2})) begin status=1; return; end
  if(break_bits && !receive_en) begin tx=0; repeat(break_bits) repeat(divisor) tick(); tx=1; repeat(divisor) tick(); end
  foreach(words[i]) begin
    p=0; errors=0;
    if(receive_en) begin
      do begin
        while(rx!==0) tick();
        repeat(divisor/2) tick();
      end while(rx!==0);
      words[i]=0;
    end else begin tx=0; repeat(divisor) tick(); end
    for(int j=0;j<bits_per_word;j++) begin
      if(receive_en) begin repeat(divisor) tick(); words[i][j]=rx; if($isunknown(rx)) errors[2]=1; end
      else begin tx=words[i][j]; repeat(divisor) tick(); end
      p^=words[i][j];
    end
    if(parity) begin
      if(parity==2) p=!p;
      if(parity>=3) p=parity==3;
      if(receive_en) begin repeat(divisor) tick(); errors[0]=rx!==p; end
      else begin tx=p; repeat(divisor) tick(); end
    end
    repeat(stops) begin
      if(receive_en) begin repeat(divisor) tick(); if(rx!==1) errors[1]=1; end
      else begin tx=1; repeat(divisor) tick(); end
    end
    responses.push_back(errors);
    if(errors) status=2;
  end
  end
endtask
