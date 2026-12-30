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


// Bounded full duplex with active-low hardware flow control. Stop duration
// is measured in half bits (2, 3 or 4). Error flags match the receiver.
task automatic capture_flow_word(input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,start_budget,inout bit need_idle,ref bit sampling,output bit started,
    output logic [31:0] word_value,err);
  int unsigned waited,low_samples;
  logic expected;
  waited=0; low_samples=0; started=0; sampling=0;
  while(waited<start_budget) begin
    sample_edge(); waited++;
    if(rx===1) need_idle=0;
    sampling=!need_idle && rx===0;
    if(!sampling) low_samples=0;
    else if(++low_samples>rx_ticks/2) begin started=1; break; end
  end
  if(!started) return;
  word_value=0; err=0;
  for(int j=0;j<rx_bits;j++) begin
    repeat(rx_ticks) sample_edge(); word_value[j]=rx;
    if($isunknown(rx)) err[2]=1;
  end
  if(rx_parity) begin
    expected=^word_value;
    case(rx_parity)
      2: expected=!expected;
      3: expected=1;
      4: expected=0;
    endcase
    repeat(rx_ticks) sample_edge();
    err[0]=$isunknown(expected) || rx!==expected;
  end
  repeat(rx_stop_halves/2) begin
    repeat(rx_ticks) sample_edge();
    if(rx!==1) err[1]=1;
  end
  if(rx_stop_halves==3) begin
    repeat(rx_ticks/2+rx_ticks/4) sample_edge();
    if(rx!==1) err[1]=1;
  end
  need_idle=rx!==1; sampling=0;
endtask

task automatic flow_duplex(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stop_halves,
    input logic [31:0] outgoing[$],input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,rx_count,cts_budget,start_budget,
    output logic [31:0] incoming[$],errors[$],output int unsigned sent,tx_status,rx_status,status);
  logic [31:0] single_word[$],flags[$],unused[$];
  sent=0; tx_status=0; rx_status=0; status=1;
  incoming.delete(); errors.delete();
  if((!outgoing.size() && !rx_count) ||
     (outgoing.size() && (!cts_budget || tx_ticks<2 || tx_bits<5 || tx_bits>9 ||
         tx_parity>4 || !(tx_stop_halves inside {2,3,4}) ||
         (tx_stop_halves==3 && tx_ticks%2))) ||
     (rx_count && (!start_budget || rx_ticks<2 || rx_bits<5 || rx_bits>9 ||
         rx_parity>4 || !(rx_stop_halves inside {2,3,4}) ||
         (rx_stop_halves==3 && (rx_ticks<4 || rx_ticks%2))))) return;
  tx=1; rts_n=rx_count==0;
  fork
    begin
      foreach(outgoing[i]) begin
        int unsigned waited;
        waited=0;
        if(!i) tick();
        while(cts_n!==0 && waited<cts_budget) begin tick(); waited++; end
        if(cts_n!==0) begin tx_status=3; break; end
        single_word='{outgoing[i]};
        transfer_block(0,tx_ticks,tx_bits,tx_parity,tx_stop_halves/2,0,
                       single_word,unused,flags,tx_status);
        if(tx_status) break;
        if(tx_stop_halves==3) repeat(tx_ticks/2) tick();
        sent++;
      end
      tx=1;
    end
    begin
      bit need_idle,sampling;
      repeat(rx_count) begin
        bit started;
        logic [31:0] word_value,err;
        capture_flow_word(rx_ticks,rx_bits,rx_parity,rx_stop_halves,start_budget,
                          need_idle,sampling,started,word_value,err);
        if(!started) begin rx_status=4; break; end
        incoming.push_back(word_value); errors.push_back(err);
        if(err) rx_status=2;
      end
      rts_n=1;
    end
  join
  status=tx_status?tx_status:rx_status;
endtask

// Software pause persists across adjacent service calls. Only valid
// control frames received while the duplex service is listening affect it.
bit xon_paused;
always @(negedge rst_n) xon_paused=0;
task automatic xon_duplex(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stop_halves,
    input logic [31:0] outgoing[$],input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,rx_count,wait_budget,tail_ticks,input bit hardware_flow,
    input byte unsigned xon,xoff,output logic [31:0] incoming[$],errors[$],controls[$],
    output int unsigned sent,paused_ticks,status);
  int unsigned quiet;
  bit need_idle,sampling;
  logic [31:0] words[$],unused[$],flags[$];
  status=1; sent=0; paused_ticks=0; quiet=0;
  incoming.delete(); errors.delete(); controls.delete();
  if(!wait_budget || xon==xoff || (!outgoing.size() && !rx_count) ||
     !(rx_bits inside {[5:9]}) || rx_ticks<2 || rx_parity>4 ||
     !(rx_stop_halves inside {2,3,4}) || (rx_stop_halves==3 && (rx_ticks<4 || rx_ticks%2)) ||
     (outgoing.size() && (!(tx_bits inside {[5:9]}) || tx_ticks<2 || tx_parity>4 ||
      !(tx_stop_halves inside {2,3,4}) || (tx_stop_halves==3 && tx_ticks%2)))) return;
  if((xon>>rx_bits) || (xoff>>rx_bits) ||
     (outgoing.size() && ((xon>>tx_bits) || (xoff>>tx_bits)))) return;
  foreach(outgoing[i]) if($isunknown(outgoing[i]) || (outgoing[i]>>tx_bits)) return;
  tx=1; rts_n=0; status=0;
  fork begin
    fork
      begin
        forever begin
          logic [31:0] value,err;
          bit started;
          capture_flow_word(rx_ticks,rx_bits,rx_parity,rx_stop_halves,'1,
                            need_idle,sampling,started,value,err);
          if(!started) continue;
          if(!err && (value==xon || value==xoff)) begin
            xon_paused=value==xoff;
            controls.push_back(value);
          end else begin
            incoming.push_back(value); errors.push_back(err);
            if(err && !status) status=2;
          end
        end
      end
      begin
        int unsigned waited,rc;
        tick();
        foreach(outgoing[i]) begin
          bit control_word;
          control_word=outgoing[i]==xon || outgoing[i]==xoff;
          waited=0;
          while((hardware_flow && cts_n!==0) || (xon_paused && !control_word)) begin
            if(waited>=wait_budget) begin status=3; break; end
            if(xon_paused && !control_word) paused_ticks++;
            tick(); waited++;
          end
          if(status==3) break;
          words='{outgoing[i]};
          transfer_block(0,tx_ticks,tx_bits,tx_parity,tx_stop_halves/2,0,words,unused,flags,rc);
          if(rc) begin status=rc; break; end
          if(tx_stop_halves==3) repeat(tx_ticks/2) tick();
          sent++;
        end
        waited=0;
        while(status!=3 && (incoming.size()<rx_count || quiet<tail_ticks || sampling)) begin
          if(waited>=wait_budget) begin status=4; break; end
          tick(); waited++;
          if(sampling || rx!==1 || incoming.size()<rx_count) quiet=0;
          else quiet++;
        end
      end
      wait(rst_n!==1);
    join_any
    disable fork;
  end join
  if(rst_n!==1) begin status=5; xon_paused=0; end
  tx=1; rts_n=1;
endtask
