// SPDX-License-Identifier: Apache-2.0


bit majority_rx;
longint unsigned noisy_samples;
task automatic receive_sample(input int unsigned interval,input bit first_sample,
    input bit falling,output logic result);
  logic a,b,c;
  if(!majority_rx) begin
    repeat(interval) begin if(falling) tick(); else sample_edge(); end
    result=rx; return;
  end
  // The previous decision returned one tick after the nominal center.
  repeat(interval-(first_sample?1:2)) begin if(falling) tick(); else sample_edge(); end
  a=rx;
  if(falling) tick(); else sample_edge();
  b=rx;
  if(falling) tick(); else sample_edge();
  c=rx;
  if(a!==b || b!==c) noisy_samples++;
  result=uart_chk_pkg::majority(a,b,c);
endtask

task automatic transfer_block(
  input int unsigned receive_en, divisor, bits_per_word, parity, stops, break_bits,
  inout logic [31:0] words[$],
  input logic [31:0] masks[$],
  output logic [31:0] responses[$],
  output int unsigned status,
  input int unsigned extra_stop_ticks=0,prefix_break_ticks=0
);
  status=0; responses.delete();
  begin : execute_block
  logic p,observed;
  logic [31:0] errors;
  if(receive_en && majority_rx && divisor<8) begin status=1; return; end
  if(bits_per_word<5 || bits_per_word>9 || divisor<2 || parity>4 || !(stops inside {1,2})) begin status=1; return; end
  if((break_bits || prefix_break_ticks) && !receive_en) begin
    rs485_begin();
    tx=0;
    repeat(break_bits) repeat(divisor) tick();
    repeat(prefix_break_ticks) tick();
    tx=1; repeat(divisor) tick();
  end
  foreach(words[i]) begin
    p=0; errors=0;
    if(receive_en) begin
      do begin
        while(rx!==0) tick();
        receive_sample(divisor/2,1,1,observed);
      end while(observed!==0);
      words[i]=0;
    end else begin
      rs485_begin();
      tx=0; repeat(divisor) tick();
    end
    for(int j=0;j<bits_per_word;j++) begin
      if(receive_en) begin receive_sample(divisor,0,1,observed); words[i][j]=observed; if($isunknown(observed)) errors[2]=1; end
      else begin tx=words[i][j]; repeat(divisor) tick(); end
      p^=words[i][j];
    end
    if(parity) begin
      if(parity==2) p=!p;
      if(parity>=3) p=parity==3;
      if(receive_en) begin receive_sample(divisor,0,1,observed); errors[0]=$isunknown(p) || observed!==p; end
      else begin tx=p; repeat(divisor) tick(); end
    end
    repeat(stops) begin
      if(receive_en) begin receive_sample(divisor,0,1,observed); if(observed!==1) errors[1]=1; end
      else begin tx=1; repeat(divisor) tick(); end
    end
    if(!receive_en) begin
      repeat(extra_stop_ticks) tick();
      rs485_end();
    end
    responses.push_back(errors);
    if(errors) status=2;
  end
  // A BREAK-only block still owns the driver until the mark and guard end.
  if(!receive_en && !words.size()) rs485_end();
  end
endtask


// Independent TX/RX formats. The enclosing driver's deadline bounds both branches.
task automatic duplex(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stops,break_length,
    input logic [31:0] outgoing[$],input int unsigned rx_ticks,rx_bits,rx_parity,rx_stops,rx_count,
    output logic [31:0] incoming[$],errors[$],output int unsigned status);
  logic [31:0] tx_data[$],tx_flags[$],empty[$];
  int unsigned tx_rc,rx_rc;
  tx_data=outgoing; incoming.delete(); errors.delete(); status=1;
  if(tx_ticks<2 || rx_ticks<(majority_rx?8:2) || tx_bits<5 || tx_bits>9 || rx_bits<5 || rx_bits>9 ||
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
uart_chk_pkg::format_t listen_formats[$];

task automatic capture_flow_formatted(input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,start_budget,inout bit need_idle,ref bit sampling,output bit started,
    output logic [31:0] word_value,err,input bit use_schedule,
    output uart_chk_pkg::format_t sampled_format);
  bit scheduled;
  uart_chk_pkg::format_t fallback;
  int unsigned waited,low_samples;
  logic expected,observed,prev1,prev2;
  fallback='{rx_ticks,rx_bits,rx_parity,rx_stop_halves};
  sampled_format=fallback; scheduled=0;
  waited=0; low_samples=0; started=0; sampling=0;
  while(waited<start_budget) begin
    sample_edge(); waited++;
    if(use_schedule) observe_xon_idle(rx);
    if(rx===1) need_idle=0;
    if(!sampling && !need_idle && rx===0) begin
      scheduled=use_schedule && listen_formats.size()!=0;
      sampled_format=scheduled?listen_formats[0]:fallback;
    end
    if(majority_rx) begin
      if(!sampling && !need_idle && rx===0) begin sampling=1; low_samples=0; end
      if(sampling && low_samples++==sampled_format.ticks/2+1) begin
        if(prev2!==prev1 || prev1!==rx) noisy_samples++;
        if(uart_chk_pkg::majority(prev2,prev1,rx)===0) begin started=1; break; end
        sampling=0;
      end
      prev2=prev1; prev1=rx;
    end else begin
      sampling=!need_idle && rx===0;
      if(!sampling) low_samples=0;
      else if(++low_samples>sampled_format.ticks/2) begin started=1; break; end
    end
  end
  if(!started) begin sampling=0; return; end
  if(scheduled) void'(listen_formats.pop_front());
  word_value=0; err=0;
  for(int j=0;j<sampled_format.width;j++) begin
    receive_sample(sampled_format.ticks,0,0,observed); word_value[j]=observed;
    if($isunknown(observed)) err[2]=1;
  end
  if(sampled_format.parity) begin
    expected=^word_value;
    case(sampled_format.parity)
      2: expected=!expected;
      3: expected=1;
      4: expected=0;
    endcase
    receive_sample(sampled_format.ticks,0,0,observed);
    err[0]=$isunknown(expected) || observed!==expected;
  end
  repeat(sampled_format.halves/2) begin
    receive_sample(sampled_format.ticks,0,0,observed);
    if(observed!==1) err[1]=1;
  end
  if(sampled_format.halves==3) begin
    receive_sample(sampled_format.ticks/2+sampled_format.ticks/4,0,0,observed);
    if(observed!==1) err[1]=1;
  end
  need_idle=observed!==1; sampling=0;
endtask

task automatic capture_flow_word(input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,start_budget,inout bit need_idle,ref bit sampling,output bit started,
    output logic [31:0] word_value,err);
  uart_chk_pkg::format_t ignored;
  capture_flow_formatted(rx_ticks,rx_bits,rx_parity,rx_stop_halves,start_budget,
                       need_idle,sampling,started,word_value,err,0,ignored);
endtask

// Persistent reception is owned by the interface, independent of the
// lifetime of a driver's transaction fork.
typedef struct packed {
  logic [31:0] value,errors;
  bit control_word;
  longint unsigned stamp;
  uart_chk_pkg::format_t format;
} xon_record_t;
xon_record_t xon_fifo[$];
bit xon_paused,xon_sampling;
bit auto_hw,auto_busy,auto_stopped;
int unsigned auto_ticks,auto_bits,auto_parity,auto_stops,auto_capacity;
longint unsigned auto_epoch,auto_sent,auto_xons,auto_xoffs;
typedef struct packed {
  logic [31:0] value;
  uart_chk_pkg::format_t format;
  longint unsigned queued_cycle;
  int unsigned release_ticks,break_ticks,idle_ticks;
} auto_character_t;
auto_character_t auto_words[$];
int unsigned listen_ticks,listen_bits,listen_parity,listen_stops;
int unsigned listen_depth,listen_high,listen_low;
byte unsigned listen_xon,listen_xoff;
uart_chk_pkg::address_filter_t listen_address_filter;
bit listen_addressed;
longint unsigned xon_filtered=0;
longint unsigned listen_epoch,xon_losses;
bit listen_detect_idle;
longint unsigned xon_idle_remaining,xon_idle_count,xon_idle_stamp;
longint unsigned xon_cycles=0;

function automatic void observe_xon_idle(input logic level);
  if(!xon_idle_remaining) return;
  if(level!==1) xon_idle_remaining=0;
  else begin
    xon_idle_remaining--;
    if(!xon_idle_remaining) begin
      xon_idle_count++;
      xon_idle_stamp=xon_cycles;
    end
  end
endfunction

function automatic void get_xon_idle(output longint unsigned count,stamp);
  count=xon_idle_count;
  stamp=xon_idle_stamp;
endfunction
always @(posedge clk) xon_cycles<=xon_cycles+1;

function automatic void update_xon_rts();
  if(!xon_capturing || rst_n!==1) rts_n=1;
  else if(xon_fifo.size()>=listen_high) rts_n=1;
  else if(xon_fifo.size()<=listen_low) rts_n=0;
endfunction

function automatic void clear_xon_listener();
  if(auto_tx) begin
    auto_tx=0; auto_epoch++; auto_words.delete(); auto_busy=0; auto_stopped=0; tx=1; rs485_de=0;
  end
  xon_capturing=0; xon_sampling=0; xon_paused=0; listen_addressed=0;
  listen_detect_idle=0; xon_idle_remaining=0; xon_idle_count=0; xon_idle_stamp=0;
  listen_epoch++; xon_fifo.delete(); listen_formats.delete(); xon_losses=0; rts_n=1;
endfunction
always @(negedge rst_n) begin
  clear_xon_listener();
  rs485_de=0;
end

initial forever begin : persistent_receiver
  longint unsigned epoch;
  bit need_idle;
  wait(xon_capturing && rst_n===1);
  epoch=listen_epoch; need_idle=0;
  fork
    begin
      forever begin
        bit started;
        xon_record_t rec;
        capture_flow_formatted(listen_ticks,listen_bits,listen_parity,listen_stops,'1,
                               need_idle,xon_sampling,started,rec.value,rec.errors,1,rec.format);
        if(epoch!=listen_epoch || rst_n!==1) break;
        if(!started) continue;
        rec.stamp=xon_cycles;
        if(listen_detect_idle && !rec.errors && rx===1)
          xon_idle_remaining=uart_chk_pkg::idle_wait_ticks(
            rec.format.ticks,rec.format.width,rec.format.parity,rec.format.halves/2,
            rec.format.halves[0],majority_rx);
        rec.control_word=!rec.errors && (rec.value==listen_xon || rec.value==listen_xoff);
        // Flow state advances even if no more history fits.
        if(rec.control_word) xon_paused=rec.value==listen_xoff;
        else if(listen_address_filter.enable) begin
          if($isunknown(rec.value[8])) listen_addressed=0;
          else if(rec.value[8]) begin
            listen_addressed=!rec.errors &&
              (((rec.value[7:0] & listen_address_filter.address_mask) ===
                (listen_address_filter.local_address & listen_address_filter.address_mask)) ||
               (listen_address_filter.accept_broadcast &&
                rec.value[7:0]===listen_address_filter.broadcast_address));
          end
          if(!listen_addressed) begin xon_filtered++; continue; end
        end
        if(xon_fifo.size()<listen_depth) xon_fifo.push_back(rec);
        else xon_losses++;
        update_xon_rts();
      end
    end
    wait(!xon_capturing || epoch!=listen_epoch || rst_n!==1);
  join_any
  disable fork;
end

task automatic start_xon_capture(input int unsigned rx_ticks,rx_bits,rx_parity,rx_stop_halves,
    input byte unsigned xon,xoff,input int unsigned depth,high_mark,low_mark,
    output int unsigned status,input uart_chk_pkg::format_t formats[$]={},
    input uart_chk_pkg::address_filter_t address_filter='0,input bit detect_idle=0);
  status=1;
  if(xon_capturing || rst_n!==1 || rx!==1 || !depth || !high_mark ||
     high_mark>depth || low_mark>=high_mark || xon==xoff || (xon>>rx_bits) ||
     (xoff>>rx_bits) || !(rx_bits inside {[5:9]}) || rx_ticks<(majority_rx?8:2) || rx_parity>4 ||
     !(rx_stop_halves inside {2,3,4}) ||
     (rx_stop_halves==3 && (rx_ticks<4 || rx_ticks%2))) return;
  if(address_filter.enable && rx_bits!=9) return;
  foreach(formats[i]) begin
    if(!uart_chk_pkg::valid_format(formats[i],majority_rx) || !(formats[i].width inside {[5:9]}) ||
       (address_filter.enable && formats[i].width!=9)) return;
  end
  listen_address_filter=address_filter; listen_addressed=0; xon_filtered=0;
  listen_detect_idle=detect_idle; xon_idle_remaining=0; xon_idle_count=0; xon_idle_stamp=0;
  listen_formats=formats;
  listen_ticks=rx_ticks; listen_bits=rx_bits; listen_parity=rx_parity;
  listen_stops=rx_stop_halves; listen_xon=xon; listen_xoff=xoff;
  listen_depth=depth; listen_high=high_mark; listen_low=low_mark;
  listen_epoch++; xon_fifo.delete(); xon_losses=0;
  xon_capturing=1; update_xon_rts(); status=0;
endtask

task automatic read_xon_capture_detailed(input int unsigned minimum,maximum,wait_budget,
    output logic [31:0] values[$],flags[$],output longint unsigned stamps[$],
    output longint unsigned lost,output bit paused,output int unsigned status,
    output uart_chk_pkg::format_t formats[$]);
  int unsigned waited;
  longint unsigned epoch;
  formats.delete(); values.delete(); flags.delete(); stamps.delete(); lost=0; paused=xon_paused; status=1;
  if(!xon_capturing || minimum>listen_high || (maximum && minimum>maximum)) return;
  epoch=listen_epoch; waited=0;
  while(xon_fifo.size()<minimum && epoch==listen_epoch && waited<wait_budget) begin
    tick(); waited++;
  end
  if(epoch!=listen_epoch || rst_n!==1) begin status=5; return; end
  status=xon_fifo.size()<minimum?4:0;
  while(xon_fifo.size() && (!maximum || values.size()<maximum)) begin
    xon_record_t rec;
    rec=xon_fifo.pop_front();
    values.push_back(rec.value);
    flags.push_back(rec.errors | (rec.control_word?32'h100:0));
    stamps.push_back(rec.stamp);
    formats.push_back(rec.format);
    if(rec.errors && !status) status=2;
  end
  lost=xon_losses; xon_losses=0; paused=xon_paused;
  if(lost) status=6;
  update_xon_rts();
endtask

task automatic read_xon_capture(input int unsigned minimum,maximum,wait_budget,
    output logic [31:0] values[$],flags[$],output longint unsigned stamps[$],
    output longint unsigned lost,output bit paused,output int unsigned status);
  uart_chk_pkg::format_t ignored[$];
  read_xon_capture_detailed(minimum,maximum,wait_budget,values,flags,stamps,
                            lost,paused,status,ignored);
endtask

task automatic stop_xon_capture(input bit discard,output int unsigned status);
  status=1;
  if(!xon_capturing) return;
  if(auto_tx) begin status=7; return; end
  if(!discard && (rx!==1 || xon_sampling || xon_fifo.size() || xon_losses)) begin
    status=7; return;
  end
  clear_xon_listener(); status=0;
endtask

task automatic flow_duplex(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stop_halves,
    input logic [31:0] outgoing[$],input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,rx_count,cts_budget,start_budget,
    output logic [31:0] incoming[$],errors[$],output int unsigned sent,tx_status,rx_status,status,input bit reuse_capture=0);
  logic [31:0] single_word[$],flags[$],unused[$];
  sent=0; tx_status=0; rx_status=0; status=1;
  incoming.delete(); errors.delete();
  if(auto_tx || xon_capturing!=reuse_capture || (!outgoing.size() && !rx_count) ||
     (outgoing.size() && (!cts_budget || tx_ticks<2 || tx_bits<5 || tx_bits>9 ||
         tx_parity>4 || !(tx_stop_halves inside {2,3,4}) ||
         (tx_stop_halves==3 && tx_ticks%2))) ||
     (rx_count && (!start_budget || rx_ticks<(majority_rx?8:2) || rx_bits<5 || rx_bits>9 ||
         rx_parity>4 || !(rx_stop_halves inside {2,3,4}) ||
         (rx_stop_halves==3 && (rx_ticks<4 || rx_ticks%2))))) return;
  if(reuse_capture && rx_count && (listen_ticks!=rx_ticks || listen_bits!=rx_bits ||
     listen_parity!=rx_parity || listen_stops!=rx_stop_halves)) return;
  tx=1;
  if(!reuse_capture) rts_n=rx_count==0;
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
                       single_word,unused,flags,tx_status,tx_stop_halves==3?tx_ticks/2:0);
        if(tx_status) break;
        sent++;
      end
      tx=1;
    end
    begin
      bit need_idle,sampling;
      longint unsigned epoch;
      epoch=listen_epoch;
      if(reuse_capture) repeat(rx_count) begin
        int unsigned waited;
        xon_record_t record;
        waited=0;
        while(!xon_fifo.size() && epoch==listen_epoch && rst_n===1 && waited<start_budget) begin
          tick(); waited++;
        end
        if(epoch!=listen_epoch || rst_n!==1) begin rx_status=5; break; end
        if(!xon_fifo.size()) begin rx_status=4; break; end
        record=xon_fifo.pop_front();
        incoming.push_back(record.value);
        errors.push_back(record.errors);
        if(record.errors) rx_status=2;
        update_xon_rts();
      end else repeat(rx_count) begin
        bit started;
        logic [31:0] word_value,err;
        capture_flow_word(rx_ticks,rx_bits,rx_parity,rx_stop_halves,start_budget,
                          need_idle,sampling,started,word_value,err);
        if(!started) begin rx_status=4; break; end
        incoming.push_back(word_value); errors.push_back(err);
        if(err) rx_status=2;
      end
      if(!reuse_capture) rts_n=1;
    end
  join
  status=tx_status?tx_status:rx_status;
endtask

task automatic run_xon_window(input bit retain,input int unsigned tx_ticks,tx_bits,tx_parity,tx_stop_halves,
    input logic [31:0] outgoing[$],input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,rx_count,wait_budget,tail_ticks,input bit hardware_flow,
    input byte unsigned xon,xoff,output logic [31:0] incoming[$],errors[$],controls[$],
    output int unsigned sent,paused_ticks,status);
  int unsigned quiet;
  bit need_idle,sampling;
  logic [31:0] words[$],unused[$],flags[$];
  status=1; sent=0; paused_ticks=0; quiet=0;
  incoming.delete(); errors.delete(); controls.delete();
  if(auto_tx || !wait_budget || xon==xoff || (!outgoing.size() && !rx_count) ||
     !(rx_bits inside {[5:9]}) || rx_ticks<(majority_rx?8:2) || rx_parity>4 ||
     !(rx_stop_halves inside {2,3,4}) || (rx_stop_halves==3 && (rx_ticks<4 || rx_ticks%2)) ||
     (outgoing.size() && (!(tx_bits inside {[5:9]}) || tx_ticks<2 || tx_parity>4 ||
      !(tx_stop_halves inside {2,3,4}) || (tx_stop_halves==3 && tx_ticks%2)))) return;
  if((xon>>rx_bits) || (xoff>>rx_bits) ||
     (outgoing.size() && ((xon>>tx_bits) || (xoff>>tx_bits)))) return;
  foreach(outgoing[i]) if($isunknown(outgoing[i]) || (outgoing[i]>>tx_bits)) return;
  if(xon_capturing && (rx_ticks!=listen_ticks || rx_bits!=listen_bits ||
     rx_parity!=listen_parity || rx_stop_halves!=listen_stops ||
     xon!=listen_xon || xoff!=listen_xoff)) return;
  tx=1; if(!xon_capturing) rts_n=0; status=0;
  fork begin
    fork
      begin
        forever begin
          logic [31:0] value,err;
          bit started;
          if(retain) wait(1'b0);
          if(xon_capturing) begin
            xon_record_t rec;
            wait(xon_fifo.size()!=0 || !xon_capturing);
            if(!xon_capturing) break;
            rec=xon_fifo.pop_front(); update_xon_rts();
            value=rec.value; err=rec.errors;
          end else begin
            capture_flow_word(rx_ticks,rx_bits,rx_parity,rx_stop_halves,'1,
                              need_idle,sampling,started,value,err);
            if(!started) continue;
          end
          if(!err && (value==xon || value==xoff)) begin
            if(!xon_capturing) xon_paused=value==xoff;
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
          transfer_block(0,tx_ticks,tx_bits,tx_parity,tx_stop_halves/2,0,
                         words,unused,flags,rc,tx_stop_halves==3?tx_ticks/2:0);
          if(rc) begin status=rc; break; end
          sent++;
        end
        waited=0;
        while(status!=3 && (incoming.size()<rx_count || quiet<tail_ticks || (!xon_capturing && sampling))) begin
          if(waited>=wait_budget) begin status=4; break; end
          tick(); waited++;
          if(sampling || xon_sampling || rx!==1 || incoming.size()<rx_count) quiet=0;
          else quiet++;
        end
      end
      wait(rst_n!==1);
    join_any
    disable fork;
  end join
  if(rst_n!==1) begin status=5; xon_paused=0; end
  else if(xon_capturing && xon_losses && status inside {0,2}) status=6;
  tx=1; rs485_de=0; if(!xon_capturing) rts_n=1;
endtask

task automatic xon_duplex(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stop_halves,
    input logic [31:0] outgoing[$],input int unsigned rx_ticks,rx_bits,rx_parity,
    rx_stop_halves,rx_count,wait_budget,tail_ticks,input bit hardware_flow,
    input byte unsigned xon,xoff,output logic [31:0] incoming[$],errors[$],controls[$],
    output int unsigned sent,paused_ticks,status);
  run_xon_window(0,tx_ticks,tx_bits,tx_parity,tx_stop_halves,outgoing,
                 rx_ticks,rx_bits,rx_parity,rx_stop_halves,rx_count,wait_budget,
                 tail_ticks,hardware_flow,xon,xoff,incoming,errors,controls,sent,paused_ticks,status);
endtask

// TX-only command for a running receiver. It never consumes the RX queue.
task automatic send_xon_capture(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stop_halves,
    input logic [31:0] outgoing[$],input int unsigned wait_budget,input bit hardware_flow,
    output int unsigned sent,paused_ticks,status);
  logic [31:0] incoming[$],errors[$],controls[$];
  sent=0; paused_ticks=0; status=1;
  if(!xon_capturing) return;
  run_xon_window(1,tx_ticks,tx_bits,tx_parity,tx_stop_halves,outgoing,
                 listen_ticks,listen_bits,listen_parity,listen_stops,0,wait_budget,
                 0,hardware_flow,listen_xon,listen_xoff,incoming,errors,controls,sent,paused_ticks,status);
endtask


// One TX owner between UVM items. Watermark transitions coalesce until
// the next character boundary. A started control always finishes.
initial forever begin : automatic_transmitter
  longint unsigned epoch;
  wait(auto_tx && rst_n===1);
  epoch=auto_epoch;
  fork
    begin
      forever begin
        bit control,stop_request;
        uart_chk_pkg::format_t fmt;
        int unsigned rc,break_ticks;
        logic [31:0] words[$],unused[$],flags[$];
        tick();
        if(!auto_tx || epoch!=auto_epoch || rst_n!==1) break;
        if(auto_hw && cts_n!==0) continue;
        stop_request=rts_n;
        control=stop_request!=auto_stopped;
        if(!control) begin
          if(xon_paused || !auto_words.size()) continue;
          if(xon_cycles-auto_words[0].queued_cycle<auto_words[0].release_ticks) continue;
        end
        auto_busy=1; break_ticks=0;
        if(control) begin
          words='{stop_request?listen_xoff:listen_xon};
          fmt='{auto_ticks,auto_bits,auto_parity,auto_stops};
        end else begin
          words='{auto_words[0].value};
          fmt=auto_words[0].format;
          break_ticks=auto_words[0].break_ticks;
        end
        transfer_block(0,fmt.ticks,fmt.width,fmt.parity,fmt.halves/2,0,
                       words,unused,flags,rc,fmt.halves==3?fmt.ticks/2:0,break_ticks);
        if(!control) repeat(auto_words[0].idle_ticks) tick();
        if(!auto_tx || epoch!=auto_epoch || rst_n!==1) break;
        if(control) begin
          auto_stopped=stop_request;
          if(stop_request) auto_xoffs++; else auto_xons++;
        end else begin
          void'(auto_words.pop_front()); auto_sent++;
        end
        auto_busy=0;
      end
    end
    wait(!auto_tx || epoch!=auto_epoch || rst_n!==1);
  join_any
  disable fork;
  rs485_de=0;
  if(rst_n!==1) tx=1;
end

task automatic start_auto_flow(input int unsigned tx_ticks,tx_bits,tx_parity,tx_stop_halves,
    input bit hardware_flow,input int unsigned capacity,output int unsigned status);
  status=1;
  if(!xon_capturing || auto_tx || rst_n!==1 || !capacity || tx_ticks<2 ||
     !(tx_bits inside {[5:9]}) || tx_parity>4 || !(tx_stop_halves inside {2,3,4}) ||
     (tx_stop_halves==3 && tx_ticks%2) || (listen_xon>>tx_bits) || (listen_xoff>>tx_bits)) return;
  auto_ticks=tx_ticks; auto_bits=tx_bits; auto_parity=tx_parity; auto_stops=tx_stop_halves;
  auto_capacity=capacity; auto_hw=hardware_flow; auto_words.delete();
  auto_sent=0; auto_xons=0; auto_xoffs=0; auto_stopped=0; auto_busy=0;
  auto_epoch++; tx=1; auto_tx=1; status=0;
endtask

// Admission is all-or-nothing. Capacity includes the in-flight data word.
task automatic enqueue_auto_flow(input logic [31:0] outgoing[$],
    output int unsigned free_slots,status,input uart_chk_pkg::format_t formats[$]={},
    input int unsigned release_ticks[$]={},break_ticks[$]={},idle_ticks[$]={});
  uart_chk_pkg::format_t default_fmt;
  longint unsigned queued_cycle;
  free_slots=0; status=1;
  if(!auto_tx || rst_n!==1 || !outgoing.size()) return;
  free_slots=auto_capacity-auto_words.size();
  if((formats.size() && formats.size()!=outgoing.size()) ||
     (release_ticks.size() && release_ticks.size()!=outgoing.size()) ||
     (break_ticks.size() && break_ticks.size()!=outgoing.size()) ||
     (idle_ticks.size() && idle_ticks.size()!=outgoing.size())) return;
  foreach(release_ticks[i]) if($isunknown(release_ticks[i])) return;
  foreach(break_ticks[i]) if($isunknown(break_ticks[i])) return;
  foreach(idle_ticks[i]) if($isunknown(idle_ticks[i])) return;
  default_fmt='{auto_ticks,auto_bits,auto_parity,auto_stops};
  foreach(outgoing[i]) begin
    uart_chk_pkg::format_t fmt;
    fmt=formats.size()?formats[i]:default_fmt;
    if(!uart_chk_pkg::valid_format(fmt,0) || !(fmt.width inside {[5:9]}) ||
       $isunknown(outgoing[i]) || (outgoing[i]>>fmt.width) ||
       outgoing[i]==listen_xon || outgoing[i]==listen_xoff) return;
  end
  if(outgoing.size()>free_slots) begin status=8; return; end
  queued_cycle=xon_cycles;
  foreach(outgoing[i]) begin
    auto_character_t entry;
    entry.value=outgoing[i];
    entry.format=formats.size()?formats[i]:default_fmt;
    entry.queued_cycle=queued_cycle;
    entry.release_ticks=release_ticks.size()?release_ticks[i]:0;
    entry.break_ticks=break_ticks.size()?break_ticks[i]:0;
    entry.idle_ticks=idle_ticks.size()?idle_ticks[i]:0;
    auto_words.push_back(entry);
  end
  free_slots-=outgoing.size(); status=0;
endtask

// A failed drain leaves ownership and the queue intact for a later retry.
task automatic drain_auto_flow(input int unsigned wait_budget,input bit stop_after,
    output longint unsigned sent,xons,xoffs,output int unsigned queued,
    output bit remote_stopped,local_paused,busy,output int unsigned status);
  longint unsigned epoch;
  int unsigned waited;
  sent=0; xons=0; xoffs=0; queued=0; remote_stopped=0; local_paused=0; busy=0;
  status=1;
  if(!auto_tx) return;
  epoch=auto_epoch; waited=0;
  while(auto_tx && auto_epoch==epoch && rst_n===1 && waited<wait_budget &&
        (auto_busy || auto_words.size() || auto_stopped!=rts_n ||
         (stop_after && auto_stopped))) begin
    tick(); waited++;
  end
  if(!auto_tx || auto_epoch!=epoch || rst_n!==1) begin status=5; return; end
  sent=auto_sent; xons=auto_xons; xoffs=auto_xoffs; queued=auto_words.size();
  remote_stopped=auto_stopped; local_paused=xon_paused; busy=auto_busy;
  if(busy || queued || auto_stopped!=rts_n || (stop_after && auto_stopped)) begin
    status=3; return;
  end
  if(stop_after) begin auto_tx=0; auto_epoch++; tx=1; rs485_de=0; end
  status=0;
endtask

// Per-character TX timing with simultaneous bounded reception.
// BREAK and post-character gaps use reference ticks, independent of baud.
task automatic character_stream(input logic [31:0] outgoing[$],
    input int unsigned periods[$],widths[$],parities[$],stop_halves[$],
    input int unsigned break_ticks[$],idle_ticks[$],faults[$],flip_data[$],
    input bit use_cts,honor_pause,input int unsigned cts_budget,
    input int unsigned rx_ticks,rx_bits,rx_parity,rx_stop_halves,rx_count,start_budget,
    output logic [31:0] incoming[$],errors[$],output int unsigned cts_waits[$],
    output int unsigned sent,tx_status,rx_status,status,
    input uart_chk_pkg::format_t rx_formats[$]={});
  bit finished;
  int unsigned n;
  sent=0; tx_status=0; rx_status=0; status=1;
  incoming.delete(); errors.delete(); cts_waits.delete();
  n=outgoing.size();
  if(!n || (xon_capturing && rx_count) || auto_tx ||
     (honor_pause && !xon_capturing) || ((use_cts || honor_pause) && !cts_budget) ||
     periods.size()!=n || widths.size()!=n || parities.size()!=n ||
     stop_halves.size()!=n || (break_ticks.size() && break_ticks.size()!=n) ||
     (idle_ticks.size() && idle_ticks.size()!=n) || (faults.size() && faults.size()!=n) ||
     (flip_data.size() && flip_data.size()!=n)) return;
  if(rx_formats.size()) begin
    if(rx_formats.size()!=rx_count || !start_budget) return;
    foreach(rx_formats[i])
      if(!uart_chk_pkg::valid_format(rx_formats[i],majority_rx) ||
         !(rx_formats[i].width inside {[5:9]})) return;
  end else if(rx_count && (!start_budget || rx_ticks<(majority_rx?8:2) ||
     !(rx_bits inside {[5:9]}) || rx_parity>4 || !(rx_stop_halves inside {2,3,4}) ||
     (rx_stop_halves==3 && (rx_ticks<4 || rx_ticks%2)))) return;
  foreach(outgoing[i]) begin
    int unsigned flags;
    flags=faults.size()?faults[i]:0;
    if(periods[i]<2 || !(widths[i] inside {[5:9]}) || parities[i]>4 ||
       !(stop_halves[i] inside {2,3,4}) || (stop_halves[i]==3 && periods[i]%2) ||
       $isunknown(outgoing[i]) || (outgoing[i]>>widths[i]) ||
       (flip_data.size() && (flip_data[i]>>widths[i])) ||
       flags>15 || (flags[0] && !parities[i]) ||
       (flags[2] && stop_halves[i]!=4) || (flags[3] && stop_halves[i]!=3)) return;
  end
  if(rst_n!==1) begin idle(); status=6; return; end
  tx=1; if(!xon_capturing) rts_n=rx_count==0;
  fork begin
    fork
      begin
        fork
          begin
            tick();
            foreach(outgoing[i]) begin
              int unsigned flags,changed,waited;
              bit check_bit;
              flags=faults.size()?faults[i]:0;
              changed=flip_data.size()?flip_data[i]:0;
              waited=0; check_bit=0;
              while(((use_cts && cts_n!==0) || (honor_pause && xon_paused)) &&
                    waited<cts_budget) begin tick(); waited++; end
              cts_waits.push_back(waited);
              if(use_cts && cts_n!==0) begin tx_status=3; break; end
              if(honor_pause && xon_paused) begin tx_status=5; break; end
              rs485_begin();
              if(break_ticks.size() && break_ticks[i]) begin
                tx=0; repeat(break_ticks[i]) tick();
                tx=1; repeat(periods[i]) tick();
              end
              tx=0; repeat(periods[i]) tick();
              for(int j=0;j<widths[i];j++) begin
                tx=outgoing[i][j]^changed[j]; check_bit^=outgoing[i][j];
                repeat(periods[i]) tick();
              end
              if(parities[i]) begin
                case(parities[i])
                  2: check_bit=!check_bit;
                  3: check_bit=1;
                  4: check_bit=0;
                endcase
                tx=check_bit^flags[0]; repeat(periods[i]) tick();
              end
              tx=!flags[1]; repeat(periods[i]) tick();
              if(stop_halves[i]==4) begin tx=!flags[2]; repeat(periods[i]) tick(); end
              if(stop_halves[i]==3) begin tx=!flags[3]; repeat(periods[i]/2) tick(); end
              sent++;
              if(!tx) begin tx=1; repeat(periods[i]) tick(); end
              rs485_end();
              if(idle_ticks.size()) repeat(idle_ticks[i]) tick();
            end
            tx=1;
          end
          begin
            bit need_idle,sampling;
            for(int unsigned k=0;k<rx_count;k++) begin
              bit started;
              logic [31:0] word_value,err;
              uart_chk_pkg::format_t f;
              if(rx_formats.size()) f=rx_formats[k];
              else f='{rx_ticks,rx_bits,rx_parity,rx_stop_halves};
              capture_flow_word(f.ticks,f.width,f.parity,f.halves,start_budget,
                                need_idle,sampling,started,word_value,err);
              if(!started) begin rx_status=4; break; end
              incoming.push_back(word_value); errors.push_back(err);
              if(err) rx_status=2;
            end
            if(!xon_capturing) rts_n=1;
          end
        join
        finished=1;
      end
      wait(rst_n!==1);
    join_any
    disable fork;
  end join
  idle();
  status=(!finished || rst_n!==1)?6:(tx_status?tx_status:rx_status);
endtask
