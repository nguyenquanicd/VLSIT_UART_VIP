// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class uart_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  logic [31:0] words[$];
  bit receive;
  bit software_control,stop_request,paused_at_start;
  logic parity_bit;
  bit parity_error;
  bit framing_error;
  bit break_seen,half_stop;
  logic permission_n;
  int unsigned data_bits,stop_count,parity_mode,ticks_per_bit;
  string reason;
  `uvm_object_utils(uart_transfer)
  virtual function void do_copy(uvm_object rhs);
    uart_transfer source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    started=source.started;
    finished=source.finished;
    aborted_by_reset=source.aborted_by_reset;
    malformed=source.malformed;
    start_cycle=source.start_cycle;
    words=source.words;
    receive=source.receive;
    software_control=source.software_control; stop_request=source.stop_request;
    paused_at_start=source.paused_at_start;
    parity_bit=source.parity_bit;
    parity_error=source.parity_error;
    framing_error=source.framing_error;
    break_seen=source.break_seen;
    half_stop=source.half_stop; permission_n=source.permission_n;
    data_bits=source.data_bits;
    stop_count=source.stop_count;
    parity_mode=source.parity_mode;
    ticks_per_bit=source.ticks_per_bit;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(data_bits!=other.data_bits) return 0;
    if(stop_count!=other.stop_count) return 0;
    if(parity_mode!=other.parity_mode) return 0;
    if(ticks_per_bit!=other.ticks_per_bit) return 0;
    if(words!==other.words) return 0;
    if(receive!==other.receive || software_control!=other.software_control ||
       stop_request!=other.stop_request || paused_at_start!=other.paused_at_start) return 0;
    if(parity_bit!==other.parity_bit) return 0;
    if(parity_error!==other.parity_error) return 0;
    if(framing_error!==other.framing_error) return 0;
    if(half_stop!=other.half_stop || permission_n!==other.permission_n) return 0;
    if(break_seen!==other.break_seen) return 0;
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="uart_transfer";
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    text={text,$sformatf(" aborted_by_reset=%0h",aborted_by_reset)};
    text={text,$sformatf(" malformed=%0h",malformed)};
    text={text,$sformatf(" start_cycle=%0h",start_cycle)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    text={text,$sformatf(" receive=%0h",receive)};
    text={text,$sformatf(" parity_bit=%0h",parity_bit)};
    text={text,$sformatf(" parity_error=%0h",parity_error)};
    text={text,$sformatf(" framing_error=%0h",framing_error)};
    text={text,$sformatf(" break_seen=%0h",break_seen)};
    text={text," ",reason};
    text={text,$sformatf(" data_bits=%0d",data_bits)};
    text={text,$sformatf(" stop_count=%0d half_stop=%b permission_n=%b",stop_count,half_stop,permission_n)};
    text={text,$sformatf(" parity_mode=%0d",parity_mode)};
    text={text,$sformatf(" ticks_per_bit=%0d",ticks_per_bit)};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
    recorder.record_field("aborted_by_reset",aborted_by_reset,$bits(aborted_by_reset),UVM_HEX);
    recorder.record_field("malformed",malformed,$bits(malformed),UVM_HEX);
    recorder.record_field("start_cycle",start_cycle,$bits(start_cycle),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    recorder.record_field("receive",receive,$bits(receive),UVM_HEX);
    recorder.record_field("software_control",software_control,1,UVM_BIN);
    recorder.record_field("stop_request",stop_request,1,UVM_BIN);
    recorder.record_field("paused_at_start",paused_at_start,1,UVM_BIN);
    recorder.record_field("parity_bit",parity_bit,$bits(parity_bit),UVM_HEX);
    recorder.record_field("parity_error",parity_error,$bits(parity_error),UVM_HEX);
    recorder.record_field("framing_error",framing_error,$bits(framing_error),UVM_HEX);
    recorder.record_field("break_seen",break_seen,$bits(break_seen),UVM_HEX);
    recorder.record_field("data_bits",data_bits,32,UVM_DEC);
    recorder.record_field("stop_count",stop_count,32,UVM_DEC);
    recorder.record_field("half_stop",half_stop,1,UVM_BIN);
    recorder.record_field("permission_n",permission_n,1,UVM_BIN);
    recorder.record_field("parity_mode",parity_mode,32,UVM_DEC);
    recorder.record_field("ticks_per_bit",ticks_per_bit,32,UVM_DEC);
    recorder.record_string("reason",reason);
  endfunction
  function new(string name="uart_transfer");
    super.new(name); started=$time;
  endfunction
endclass

typedef struct packed {
  bit receive;
  longint unsigned cycle;
  time stamp;
} uart_idle_event_t;

class uart_monitor extends uvm_monitor;
  `uvm_component_utils(uart_monitor)
  uart_cfg cfg;
  uvm_analysis_port #(uart_sample) samples;
  uvm_analysis_port #(uart_idle_event_t) idle_events;
  typedef uart_transfer transfer_t;
  uvm_analysis_port #(transfer_t) transfers,internal_ap;
  uvm_analysis_port #(int unsigned) outstanding_ap;
  bit in_reset=1;
  int unsigned outstanding;
  longint unsigned cycle_count;
  protected transfer_t active_items[$];
  protected uvm_phase current_phase;
  function transfer_t begin_transfer(string label);
    transfer_t item;
    item=transfer_t::type_id::create(label);
    item.start_cycle=cycle_count;
    if(!outstanding) current_phase.raise_objection(this,"receiving");
    active_items.push_back(item);
    outstanding=active_items.size(); outstanding_ap.write(outstanding);
    return item;
  endfunction
  virtual function void post_observe(transfer_t item);
  endfunction
  bit [1:0] paused;
  function void publish(transfer_t item);
    int index;
    index=-1;
    foreach(active_items[j]) if(active_items[j]==item) begin index=j; break; end
    if(index<0) return;
    active_items.delete(index);
    item.finished=$time; outstanding=active_items.size();
    if(item.aborted_by_reset) item.reason="reset";
    else if(item.malformed && !item.reason.len()) item.reason="framing";
    if(cfg.monitor_xon && !item.aborted_by_reset && !item.malformed &&
       !item.parity_error && !item.framing_error && !item.break_seen && item.words.size() &&
       (item.words[0]===32'(cfg.xon) || item.words[0]===32'(cfg.xoff))) begin
      item.software_control=1; item.stop_request=item.words[0]==cfg.xoff;
      paused[!item.receive]=item.stop_request;
    end
    internal_ap.write(item);
    post_observe(item);
    if(cfg.trace_en) `uvm_info("OBSERVED",item.convert2string(),UVM_MEDIUM)
    if(cfg.en_monitor_ap) transfers.write(item);
    outstanding_ap.write(outstanding);
    if(!outstanding) current_phase.drop_objection(this,"received");
  endfunction
  function void terminate_partial(bit reset,string reason="framing");
    while(active_items.size()) begin
      transfer_t partial;
      partial=active_items[0]; partial.aborted_by_reset=reset; partial.malformed=!reset; partial.reason=reason;
      publish(partial);
    end
    flush_decoder();
  endfunction
  function new(string name,uvm_component parent);
    super.new(name,parent); transfers=new("transfers",this);
    internal_ap=new("internal_ap",this);
    outstanding_ap=new("outstanding_ap",this); samples=new("samples",this);
    idle_events=new("idle_events",this);
  endfunction
  task run_phase(uvm_phase phase);
    uart_sample pkt;
    current_phase=phase;
    if(cfg.drain_time_ns) phase.phase_done.set_drain_time(this,cfg.drain_time_ns*1ns);
    flush_decoder();
    forever begin
      @(cfg.vif.mon);
      cycle_count++;
      if(cfg.vif.mon.rst_n!==1) begin
        if(!in_reset) begin
          terminate_partial(1);
          if(cfg.flush_formats_on_reset) foreach(cfg.formats[i]) cfg.formats[i].delete();
        end
        paused=0;
        in_reset=1; continue;
      end
      in_reset=0;
      if(cfg.decode_limit && active_items.size() &&
         cycle_count-active_items[0].start_cycle>=cfg.decode_limit)
        expire_pending();
      pkt=uart_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.tx=cfg.vif.mon.tx;
      pkt.rx=cfg.vif.mon.rx;
      pkt.rts_n=cfg.vif.mon.rts_n; pkt.cts_n=cfg.vif.mon.cts_n;
      decode_step(pkt);
      samples.write(pkt);
    end
  endtask

  transfer_t chars[2];
  logic previous[2],older[2];
  longint unsigned noisy_samples[2],idle_remaining[2];
  int position[2],delay_ticks[2];
  bit continuous_low[2],scheduled[2];
  function void timed_out(transfer_t item);
    item.malformed=1; item.reason="timeout";
    publish(item);
  endfunction
  function bit expired(transfer_t item);
    if(item==null) return 0;
    return cycle_count-item.start_cycle>=cfg.decode_limit;
  endfunction
  function void expire_pending();
    foreach(chars[n]) if(expired(chars[n])) begin
      timed_out(chars[n]); chars[n]=null;
    end
  endfunction
  function void flush_decoder();
    foreach(chars[i]) begin chars[i]=null; previous[i]=1; idle_remaining[i]=0; end
  endfunction

  function void sample_line(int n,logic level,permission_n);
    int width,parity_count;
    logic expected,old,early;
    bit pin_high;
    bit voting;
    voting=n?cfg.majority_rx:cfg.majority_tx;
    pin_high=level===1;
    early=older[n]; old=previous[n]; older[n]=old; previous[n]=level;
    if(chars[n]==null) begin
      bit rx_override;
      if(idle_remaining[n]) begin
        if(!pin_high) idle_remaining[n]=0;
        else begin
          idle_remaining[n]--;
          if(!idle_remaining[n] && cfg.en_monitor_ap) begin
            uart_idle_event_t event_data;
            event_data='{receive:(n==1),cycle:cycle_count,stamp:$time};
            idle_events.write(event_data);
          end
        end
      end
      if(old!==1 || level!==0) return;
      rx_override=n && cfg.separate_rx_format;
      chars[n]=begin_transfer("character"); chars[n].receive=n;
      chars[n].paused_at_start=paused[n];
      chars[n].data_bits=rx_override?cfg.rx_bits:cfg.monitor_bits;
      chars[n].stop_count=rx_override?cfg.rx_stops:cfg.monitor_stops;
      chars[n].half_stop=rx_override?cfg.rx_half_stop:cfg.monitor_half_stop;
      chars[n].permission_n=permission_n;
      chars[n].parity_mode=rx_override?cfg.rx_parity:cfg.monitor_parity;
      chars[n].ticks_per_bit=rx_override?cfg.rx_divisor:cfg.monitor_divisor;
      scheduled[n]=cfg.formats[n].size()!=0;
      if(scheduled[n]) begin
        uart_chk_pkg::format_t fmt;
        fmt=cfg.formats[n][0];
        chars[n].data_bits=fmt.width;
        chars[n].stop_count=fmt.halves/2;
        chars[n].half_stop=fmt.halves[0];
        chars[n].parity_mode=fmt.parity;
        chars[n].ticks_per_bit=fmt.ticks;
      end
      continuous_low[n]=1;
      chars[n].words.push_back(0);
      position[n]=-1; delay_ticks[n]=chars[n].ticks_per_bit/2+voting;
    end else delay_ticks[n]--;
    continuous_low[n]&=level===0;
    width=chars[n].data_bits; parity_count=chars[n].parity_mode!=0;
    if(delay_ticks[n]>0) return;
    delay_ticks[n]=chars[n].ticks_per_bit;
    if(voting) begin
      if(early!==old || old!==level) noisy_samples[n]++;
      level=uart_chk_pkg::majority(early,old,level);
    end
    if($isunknown(level)) begin
      chars[n].malformed=1; chars[n].reason="unknown sample";
    end
    if(position[n]==-1) begin
      if(level!==0) begin
        chars[n].malformed=1; publish(chars[n]); chars[n]=null; return;
      end
      if(scheduled[n]) void'(cfg.formats[n].pop_front());
    end else if(position[n]<width) chars[n].words[0][position[n]]=level;
    else if(parity_count && position[n]==width) begin
      expected=^chars[n].words[0];
      case(chars[n].parity_mode)
        2:expected=!expected;
        3:expected=1;
        4:expected=0;
      endcase
      chars[n].parity_bit=level; chars[n].parity_error=$isunknown(expected) || level!==expected;
    end else begin
      chars[n].framing_error|=level!==1;
      if(chars[n].half_stop && position[n]+1==width+parity_count+chars[n].stop_count)
        delay_ticks[n]=chars[n].ticks_per_bit/2+chars[n].ticks_per_bit/4;
      else if(position[n]+1==width+parity_count+chars[n].stop_count+chars[n].half_stop) begin
        chars[n].break_seen=continuous_low[n];
        if(cfg.monitor_idle && pin_high && !chars[n].malformed &&
           !chars[n].framing_error && !chars[n].parity_error)
          idle_remaining[n]=uart_chk_pkg::idle_wait_ticks(
            chars[n].ticks_per_bit,width,chars[n].parity_mode,chars[n].stop_count,
            chars[n].half_stop,voting);
        publish(chars[n]); chars[n]=null;
      end
    end
    position[n]++;
  endfunction
  function void decode_step(uart_sample p);

    sample_line(0,p.tx,p.cts_n); sample_line(1,p.rx,p.rts_n);
  endfunction
endclass
