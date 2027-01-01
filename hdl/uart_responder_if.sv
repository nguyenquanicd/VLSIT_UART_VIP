// SPDX-License-Identifier: Apache-2.0
package uart_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    longint unsigned ticket;
    int unsigned epoch;
    bit needs_reply;
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    logic [31:0] fault_xor[$];
    realtime break_start_ns,break_threshold_ns;
    uart_chk_pkg::format_t reply_formats[$],sampled_format;
    realtime sampled_period_ns;
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface uart_responder_if  (
  input logic clk,rst_n,
  input logic tx,cts_n,output logic rx,rts_n
);
  timeunit 1ns; timeprecision 1ps;
  import uart_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  typedef bit [63:0] policy_key_t;
  packet by_key[policy_key_t][$];
  function automatic void post_key(input policy_key_t k,input packet response);
    packet snapshot;
    if(response==null) $fatal(1,"Null response policy");
    snapshot=new response;
    by_key[k].push_back(snapshot);
  endfunction
  function automatic bit take_key(input policy_key_t k,output packet response);
    if(!by_key.exists(k)) return 0;
    response=by_key[k].pop_front();
    if(!by_key[k].size()) by_key.delete(k);
    return 1;
  endfunction
  bit flush_on_reset=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  bit flow_control,autobaud,mirror_enable;
  bit rs485_enable;
  logic rs485_de=0;
  wire rs485_peer_de;
  wire rs485_bus_echo;
  uart_rs485_echo_if rs485_echo(clk,rst_n,rs485_de,rx,rs485_bus_echo);
  time rs485_lead=0,rs485_guard=0;
  bit software_flow,remote_paused,local_pause,announced_pause;
  byte unsigned xon=8'h11,xoff=8'h13;
  int unsigned xon_sent,xoff_sent,xon_seen,xoff_seen;
  int unsigned rx_limit=16;
  // Optional application FIFO, independent of the analysis mailbox.
  packet rx_fifo[$];
  int unsigned fifo_depth,stop_level,resume_level,overruns,ignored_rts;
  bit overwrite_oldest;
  function automatic bit configure_fifo(input int unsigned depth,high_mark,low_mark,
                                         input bit overwrite=0);
    if(running || rx_fifo.size() || !depth || !high_mark || high_mark>depth ||
       low_mark>=high_mark) return 0;
    fifo_depth=depth; stop_level=high_mark; resume_level=low_mark;
    overwrite_oldest=overwrite; return 1;
  endfunction
  function automatic void refresh_rts();
    if(software_flow && fifo_depth) begin
      if(rx_fifo.size()>=stop_level) local_pause=1;
      else if(rx_fifo.size()<=resume_level) local_pause=0;
    end
    if(rst_n!==1) rts_n=1;
    else if(!flow_control) rts_n=0;
    else if(fifo_depth) begin
      if(rx_fifo.size()>=stop_level) rts_n=1;
      else if(rx_fifo.size()<=resume_level) rts_n=0;
    end else rts_n=rx_limit!=0 && requests.num()>=rx_limit;
  endfunction
  function automatic bit take_rx(output packet item);
    item=null;
    if(!rx_fifo.size()) return 0;
    item=rx_fifo.pop_front(); refresh_rts(); return 1;
  endfunction
  bit rx_half_stop,tx_half_stop,multidrop,addressed;
  bit [7:0] local_address=0,address_mask='1,broadcast_address='1;
  int unsigned filtered=0;
  bit [31:0] training_word='h55;
  mailbox #(packet) mirror=new(256);
  bit drop_oldest=0,stuck_low=0;
  realtime max_training_ns=0,max_low_ns=0,cts_timeout_ns=0;
  int unsigned stuck_count=0,cts_timeouts=0;
  int unsigned training_timeouts=0;
  function automatic void mirror_depth(int unsigned depth);
    if(mirror.num()!=0 || running) $fatal(1,"Configure an empty mirror before serve");
    mirror=new(depth);
  endfunction
  int unsigned mirror_drops=0,tx_bits=0,tx_parity=0,tx_stops=1;
  realtime tx_period_ns=0;
  int unsigned bits_per_word=8, parity=0, stops=1;
  realtime period_ns=8680.55556;
  function automatic bit configure_xon(input byte unsigned resume_code=8'h11,
                                        stop_code=8'h13);
    int width;
    width=tx_bits?tx_bits:bits_per_word;
    if(running || resume_code==stop_code || width<5 || width>9 ||
       bits_per_word<5 || bits_per_word>9 || (resume_code>>width) || (stop_code>>width) ||
       (resume_code>>bits_per_word) || (stop_code>>bits_per_word)) return 0;
    xon=resume_code; xoff=stop_code; software_flow=1; return 1;
  endfunction
  int unsigned vote_divisor;
  realtime reference_ns;
  uart_chk_pkg::format_t receive_formats[$];
  function automatic bit queue_format(input uart_chk_pkg::format_t fmt);
    if(!uart_chk_pkg::valid_format(fmt,vote_divisor!=0) || reference_ns<0.001 ||
       (multidrop && fmt.width!=9) ||
       (software_flow && ((xon>>fmt.width) || (xoff>>fmt.width)))) return 0;
    receive_formats.push_back(fmt);
    return 1;
  endfunction
  function automatic logic parity_bit(input logic [31:0] x,
      input int unsigned width=bits_per_word,mode=parity);
    logic p;
    p=0;
    for(int j=0;j<width;j++) p^=x[j];
    return mode==1?p:mode==2?!p:mode==3;
  endfunction

  task automatic idle();
    rx=1; rts_n=1; rs485_de=0; stuck_low=0; addressed=0;
    rx_fifo.delete(); remote_paused=0; local_pause=0; announced_pause=0;
  endtask

  bit fault_enable=0,detect_break=0,retrain_on_break=0;
  int unsigned break_min_bits=0;
  longint unsigned breaks_seen=0,faulted_characters=0;
  // Any excursion to 1, X or Z interrupts a continuous low interval.
  realtime last_nonlow_ns=-1;
  always @(tx) if(tx!==0) last_nonlow_ns=$realtime;

  task automatic classify_break(input realtime started,output bit matched,
                                output realtime threshold,input realtime bit_ns,
                                input int unsigned width,mode,halves);
    realtime frame_bits,remaining;
    matched=0;
    frame_bits=1.0+width+(mode!=0)+halves*0.5;
    threshold=bit_ns*(break_min_bits>frame_bits?break_min_bits:frame_bits);
    if(tx!==0 || last_nonlow_ns>started) return;
    remaining=started+threshold-$realtime;
    if(remaining>0) begin
      fork begin
        fork
          wait(tx!==0);
          #(remaining);
        join_any
        disable fork;
      end join
    end
    // Times are in ns at 1 ps resolution. Include release on the boundary.
    matched=($realtime-started+0.0005>=threshold) &&
            (last_nonlow_ns<=started || last_nonlow_ns-started+0.0005>=threshold);
  endtask

  task automatic rs485_begin();
    if(!rs485_enable) return;
    wait(rs485_peer_de!==1'b1);
    rs485_de=1;
    if(rs485_lead) #(rs485_lead);
  endtask

  task automatic rs485_end();
    if(!rs485_de) return;
    if(rs485_guard) #(rs485_guard);
    rs485_de=0;
  endtask

  task automatic send_break(input int unsigned count);
    realtime unit_ns;
    unit_ns=tx_period_ns>0?tx_period_ns:period_ns;
    rs485_begin();
    rx=0; #(count*unit_ns); rx=1; #(unit_ns);
    rs485_end();
  endtask

  task automatic send_character(input logic [31:0] value,
      input logic [31:0] faults=0,flip_data=0,
      input uart_chk_pkg::format_t fmt='0);
  begin
    int width,mode;
    realtime delay_ns;
    logic check_bit,bad_stop;
    int stop_count;
    bit half;
    width=tx_bits?tx_bits:bits_per_word; mode=tx_bits?tx_parity:parity;
    delay_ns=tx_period_ns>0?tx_period_ns:period_ns;
    stop_count=tx_bits?tx_stops:stops; half=tx_half_stop;
    if(fmt.ticks) begin
      width=fmt.width; mode=fmt.parity; delay_ns=fmt.ticks*reference_ns;
      stop_count=fmt.halves/2; half=fmt.halves[0];
    end
    if(width<1 || width>32) $fatal(1,"UART width");
    rs485_begin();
    rx=0; #(delay_ns); check_bit=0;
    for(int j=0;j<width;j++) begin
      rx=value[j]^flip_data[j];
      check_bit^=value[j];
      #(delay_ns);
    end
    if(mode) begin
      rx=(mode==1?check_bit:mode==2?!check_bit:mode==3)^faults[0];
      #(delay_ns);
    end
    for(int j=0;j<stop_count;j++) begin
      bad_stop=(j==0 && faults[1]) || (j>0 && faults[2]);
      rx=!bad_stop; #(delay_ns);
    end
    if(half) begin rx=!faults[3]; #(delay_ns/2); end
    rx=1;
    // Preserve a distinct falling start edge after a forced final low.
    if(half?faults[3]:(stop_count==1?faults[1]:faults[2])) #(delay_ns);
    rs485_end();
  end
  endtask

  task automatic send_payload(input packet r,input int unsigned index);
    logic [31:0] faults,flip_data;
    faults=fault_enable?r.aux(index):0;
    flip_data=(fault_enable && index<r.fault_xor.size())?r.fault_xor[index]:0;
    if(faults[3:0]!==0 || flip_data!==0) faulted_characters++;
    if(r.reply_formats.size()) begin
      if(!index) begin
        if(r.reply_formats.size()!=r.data.size() || reference_ns<0.001)
          $fatal(1,"Invalid UART reply schedule");
        foreach(r.reply_formats[i])
          if(!uart_chk_pkg::valid_format(r.reply_formats[i],0))
            $fatal(1,"Invalid UART reply format");
      end
      send_character(r.data[index],faults,flip_data,r.reply_formats[index]);
    end else send_character(r.data[index],faults,flip_data);
  endtask

  // One serializer owns the line. A flow-control transition takes priority
  // over queued payload and may release a peer while both directions pause.
  task automatic software_sender();
    packet r;
    int unsigned index,delay_left;
    bit break_due,waiting_cts;
    realtime since_cts;
    forever begin
      bit control_due,allowed;
      refresh_rts();
      if(r==null && replies.try_get(r)) begin
        index=0; delay_left=r.delay_cycles;
        break_due=r.meta[31] && r.count!=0;
      end
      control_due=local_pause!=announced_pause;
      allowed=0;
      if(r!=null) begin
        if(!break_due && index>=r.data.size()) r=null;
        else if(!delay_left) begin
          allowed=break_due || !remote_paused;
          if(!break_due && (r.data[index]===32'(xon) || r.data[index]===32'(xoff))) allowed=1;
        end
      end
      if(!control_due && !allowed) begin
        waiting_cts=0;
        @(posedge clk);
        if(delay_left) delay_left--;
        continue;
      end
      if(flow_control && cts_n!==0) begin
        if(!waiting_cts) begin since_cts=$realtime; waiting_cts=1; end
        if(cts_timeout_ns>0 && $realtime-since_cts>=cts_timeout_ns) begin
          cts_timeouts++; waiting_cts=0;
          if(!control_due) r=null;
        end
        @(posedge clk); continue;
      end
      waiting_cts=0;
      if(control_due) begin
        bit pause_now;
        pause_now=local_pause;
        send_character(pause_now?xoff:xon);
        announced_pause=pause_now;
        if(pause_now) xoff_sent++; else xon_sent++;
      end else if(break_due) begin
        send_break(r.count);
        break_due=0;
      end else begin
        send_payload(r,index); index++;
      end
    end
  endtask

  // Zero keeps the original center sample. A positive value specifies
  // samples per bit and defines spacing between the three observations.
  longint unsigned noisy_samples;
  task automatic observe(input realtime distance,input bit first_sample,
                         output logic result,input realtime bit_ns);
    realtime step_ns;
    logic a,b,c;
    if(!vote_divisor) begin #(distance); result=tx; return; end
    step_ns=bit_ns/vote_divisor;
    #(distance-(first_sample?step_ns:2*step_ns)); a=tx;
    #(step_ns); b=tx;
    #(step_ns); c=tx;
    if(a!==b || b!==c) noisy_samples++;
    result=uart_chk_pkg::majority(a,b,c);
  endtask

  // Validate a complete synchronization character before replacing period_ns.
  bit verify_training_edges;
  realtime training_min_bit_ns, training_max_bit_ns;
  real training_tolerance=0.05;
  int unsigned training_rejects=0;

  function automatic bit configure_edge_training(input realtime min_bit_ns,max_bit_ns,
                                                   input real tolerance=0.05);
    if (running || !(min_bit_ns>=0.001 && max_bit_ns>=min_bit_ns &&
                     tolerance>=0 && tolerance<0.5)) return 0;
    training_min_bit_ns=min_bit_ns;
    training_max_bit_ns=max_bit_ns;
    training_tolerance=tolerance;
    verify_training_edges=1;
    return 1;
  endfunction

  task automatic await_training_transition(input realtime deadline, output bit changed);
    realtime remaining;
    changed=0;
    remaining=deadline-$realtime;
    if (remaining<=0) return;
    fork begin
      fork
        begin @(tx); changed=1; end
        #(remaining);
      join_any
      disable fork;
    end join
  endtask

  task automatic train_on_edges(output bit trained);
    bit symbols[$], expected[$], changed;
    int unsigned boundaries[$];
    realtime edge_times[$];
    realtime started, deadline, candidate, stop_check;
    trained=0;
    if (!bits_per_word || bits_per_word>32 || !stops || parity>4)
      $fatal(1,"Bad UART training format");
    symbols.push_back(0);
    for (int i=0;i<bits_per_word;i++) symbols.push_back(training_word[i]);
    if (parity) symbols.push_back(parity_bit(training_word));
    symbols.push_back(1);
    for (int i=1;i<symbols.size();i++) if (symbols[i]!=symbols[i-1]) begin
      boundaries.push_back(i);
      expected.push_back(symbols[i]);
    end
    if (boundaries.size()<2 || training_min_bit_ns<0.001 ||
        training_max_bit_ns<training_min_bit_ns)
      $fatal(1,"Edge training requires a bounded baud range and a multi-edge training word");

    // Ignore transitions to low from X/Z while searching for the first start.
    wait(tx===1);
    forever begin
      @(tx);
      if (tx===0) break;
      if (tx!==1) wait(tx===1);
    end
    started=$realtime;
    edge_times.push_back(started);
    foreach (boundaries[i]) begin
      deadline=started+boundaries[i]*training_max_bit_ns+0.001;
      if (max_training_ns>0 && deadline>started+max_training_ns)
        deadline=started+max_training_ns;
      await_training_transition(deadline,changed);
      if (!changed) begin training_timeouts++; return; end
      if (tx!==expected[i]) return;
      edge_times.push_back($realtime);
    end

    candidate=(edge_times[$]-started)/boundaries[$];
    if (candidate<training_min_bit_ns || candidate>training_max_bit_ns) return;
    foreach (boundaries[i]) begin
      int unsigned width;
      realtime interval, error_ns;
      width=i==0?boundaries[i]:boundaries[i]-boundaries[i-1];
      interval=edge_times[i+1]-edge_times[i];
      error_ns=interval-width*candidate;
      if ((error_ns<0?-error_ns:error_ns)>width*candidate*training_tolerance+0.001)
        return;
    end

    // Validate the stop level late enough to include a fractional stop.
    // Leave the final quarter bit for arming the subsequent start detector.
    stop_check=started+candidate*(symbols.size()-1+stops+(rx_half_stop?0.5:0.0)-0.25);
    if (max_training_ns>0 && stop_check>started+max_training_ns) begin
      training_timeouts++;
      return;
    end
    await_training_transition(stop_check,changed);
    if (changed || tx!==1) return;
    period_ns=candidate;
    trained=1;
  endtask

  task automatic respond();
    refresh_rts();
    fork
      forever begin @(posedge clk); refresh_rts(); end
      forever begin
        wait(tx===0);
        if(max_low_ns>0) begin
          fork
            wait(tx!==0);
            #(max_low_ns);
          join_any
          disable fork;
          if(tx===0) begin stuck_low=1; stuck_count++; end
        end
        wait(tx!==0); stuck_low=0;
      end
      forever begin
        packet q; logic [31:0] v;
        bit throttled,matched;
        realtime started,threshold,bit_ns;
        uart_chk_pkg::format_t fmt;
        bit scheduled;
        logic observed;
        if(autobaud && verify_training_edges) begin
          bit trained;
          train_on_edges(trained);
          if(!trained) begin training_rejects++; continue; end
          autobaud=0;
        end
        if(autobaud) begin
          realtime t;
          int zeros;
          zeros=0;
          while(zeros<bits_per_word && !training_word[zeros]) zeros++;
          if(!bits_per_word || bits_per_word>32 || !stops) $fatal(1,"Bad UART format");
          // An all-zero character rises at parity (if high) or the first stop.
          if(zeros==bits_per_word && parity && !parity_bit(training_word)) zeros++;
          @(negedge tx); t=$realtime;
          if(max_training_ns>0) begin
            bit rose;
            rose=0;
            fork begin
              fork
                begin @(posedge tx); rose=1; end
                #(max_training_ns);
              join_any
              disable fork;
            end join
            if(!rose) begin training_timeouts++; wait(tx===1); continue; end
          end else @(posedge tx);
          period_ns=($realtime-t)/(zeros+1);
          #(period_ns*(bits_per_word+(parity!=0)+stops-zeros-0.5+(rx_half_stop?0.5:0.0))); autobaud=0;
        end
        @(negedge tx); started=$realtime; throttled=flow_control && rts_n;
        scheduled=receive_formats.size()!=0;
        if(scheduled) begin
          fmt=receive_formats[0]; bit_ns=fmt.ticks*reference_ns;
        end else begin
          fmt='{0,bits_per_word,parity,2*stops+rx_half_stop}; bit_ns=period_ns;
        end
        if(vote_divisor && (vote_divisor<8 || bit_ns/vote_divisor<0.001))
          $fatal(1,"UART voting requires eight or more samples per bit and at least 1 ps spacing");
        observe(bit_ns/2,1,observed,bit_ns);
        if(observed!==0) continue;
        if(scheduled) void'(receive_formats.pop_front());
        if(throttled) ignored_rts++;
        q=new(); q.sampled_format=fmt; q.sampled_period_ns=bit_ns; v=0; q.meta[1]=throttled;
        for(int i=0;i<fmt.width;i++) begin observe(bit_ns,0,observed,bit_ns); v[i]=observed; end
        if(fmt.parity) begin
          observe(bit_ns,0,observed,bit_ns);
          q.code[0]=$isunknown(parity_bit(v,fmt.width,fmt.parity)) || observed!==parity_bit(v,fmt.width,fmt.parity);
        end
        repeat(fmt.halves/2) begin observe(bit_ns,0,observed,bit_ns); if(observed!==1) q.code[1]=1; end
        if(fmt.halves[0]) begin observe(bit_ns*0.75,0,observed,bit_ns); if(observed!==1) q.code[1]=1; end
        if($isunknown(v)) q.code[2]=1;
        if(detect_break && q.code[1] && v===0) begin
          classify_break(started,matched,threshold,bit_ns,fmt.width,fmt.parity,fmt.halves);
          if(matched) begin
            breaks_seen++; addressed=0;
            q.code=32'h10; q.meta[4]=1;
            q.break_start_ns=started; q.break_threshold_ns=threshold;
            notify_request(q);
            wait(tx===1);
            if(retrain_on_break) autobaud=1;
            continue;
          end
        end
        if(software_flow && !q.code && (v==xon || v==xoff)) begin
          remote_paused=v==xoff;
          if(remote_paused) xoff_seen++; else xon_seen++;
          q.meta[2]=1; q.meta[3]=remote_paused;
          q.data.push_back(v); q.count=1;
          notify_request(q); continue;
        end
        if(multidrop) begin
          if($isunknown(v[8])) addressed=0;
          if(fmt.width!=9) $fatal(1,"Multidrop uses a ninth address bit");
          if(v[8]===1) addressed=q.code==0 &&
              ((v[7:0]&address_mask)==(local_address&address_mask) || v[7:0]==broadcast_address);
          if(!addressed) begin filtered++; continue; end
          q.meta[0]=v[8];
        end
        q.data.push_back(v); q.count=1;
        if(fifo_depth && rx_fifo.size()>=fifo_depth) begin
          overruns++; q.code[3]=1;
          if(overwrite_oldest) void'(rx_fifo.pop_front());
        end
        if(mirror_enable) begin
          packet copy;
          copy=new q;
          if(!mirror.try_put(copy)) begin
            packet discarded;
            mirror_drops++;
            if(drop_oldest && mirror.try_get(discarded)) void'(mirror.try_put(copy));
          end
        end
        begin
          packet response;
          if(!q.code && !$isunknown(q.data[0]) && take_key(q.data[0],response))
            replies.put(response);
        end
        notify_request(q);
        if(fifo_depth && rx_fifo.size()<fifo_depth) begin
          packet queued;
          queued=new q; rx_fifo.push_back(queued);
        end
        refresh_rts();
      end
      if(software_flow) software_sender();
      else forever begin
        packet r;
        replies.get(r); repeat(r.delay_cycles) @(posedge clk);
        if(r.meta[31] && r.count) send_break(r.count);
        foreach(r.data[i]) begin
          if(flow_control && cts_n!==0) begin
            if(cts_timeout_ns>0) begin
              fork begin
                fork
                  wait(cts_n===0);
                  #(cts_timeout_ns);
                join_any
                disable fork;
              end join
              if(cts_n!==0) begin cts_timeouts++; break; end
            end else wait(cts_n===0);
          end
          send_payload(r,i);
        end
      end
    join
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin forever respond(); end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
      if(flush_on_reset) discard_queued();
    end
  endtask

  longint unsigned last_ticket=0;
  task automatic notify_request(input packet q,input bit reactive=0);
    packet snapshot;
    last_ticket++;
    q.ticket=last_ticket; q.epoch=reset_epoch;
    q.needs_reply=reactive;
    snapshot=new q;

    requests.put(snapshot);
  endtask
  function automatic void discard_queued();
    packet old;
    by_key.delete(); receive_formats.delete();
    while(requests.try_get(old)) begin end
    while(replies.try_get(old)) begin end
    while(mirror.try_get(old)) begin end
  endfunction
endinterface
