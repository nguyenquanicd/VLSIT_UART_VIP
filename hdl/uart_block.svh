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


// Independent TX/RX formats. The enclosing driver's deadline bounds both branches.
task automatic duplex(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stops,break_length,
    input logic [31:0] outgoing[$],input int unsigned rx_ticks,rx_bits,rx_parity,rx_stops,rx_count,
    output logic [31:0] incoming[$],errors[$],output int unsigned status);
  logic [31:0] tx_data[$],tx_flags[$],empty[$];
  int unsigned tx_rc,rx_rc;
  tx_data=outgoing; incoming.delete(); errors.delete(); status=1;
  if(tx_ticks<2 || rx_ticks<2 || tx_bits<5 || tx_bits>9 || rx_bits<5 || rx_bits>9 ||
     tx_parity>4 || rx_parity>4 || !(tx_stops inside {1,2}) || !(rx_stops inside {1,2})) return;
  repeat(rx_count) incoming.push_back(0);
  fork
    transfer_block(0,tx_ticks,tx_bits,tx_parity,tx_stops,break_length,tx_data,empty,tx_flags,tx_rc);
    transfer_block(1,rx_ticks,rx_bits,rx_parity,rx_stops,0,incoming,empty,errors,rx_rc);
  join
  status=rx_rc?rx_rc:tx_rc;
endtask
