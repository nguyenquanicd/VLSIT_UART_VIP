// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class uart_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  logic [31:0] words[$];
  bit receive;
  logic parity_bit;
  bit parity_error;
  bit framing_error;
  bit break_seen;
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
    parity_bit=source.parity_bit;
    parity_error=source.parity_error;
    framing_error=source.framing_error;
    break_seen=source.break_seen;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    uart_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(words!==other.words) return 0;
    if(receive!==other.receive) return 0;
    if(parity_bit!==other.parity_bit) return 0;
    if(parity_error!==other.parity_error) return 0;
    if(framing_error!==other.framing_error) return 0;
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
    recorder.record_field("parity_bit",parity_bit,$bits(parity_bit),UVM_HEX);
    recorder.record_field("parity_error",parity_error,$bits(parity_error),UVM_HEX);
    recorder.record_field("framing_error",framing_error,$bits(framing_error),UVM_HEX);
    recorder.record_field("break_seen",break_seen,$bits(break_seen),UVM_HEX);
    recorder.record_string("reason",reason);
  endfunction
  function new(string name="uart_transfer");
    super.new(name); started=$time;
  endfunction
endclass

class uart_monitor extends uvm_monitor;
  `uvm_component_utils(uart_monitor)
  uart_cfg cfg;
  uvm_analysis_port #(uart_sample) samples;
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
  function void publish(transfer_t item);
    int index;
    index=-1;
    foreach(active_items[j]) if(active_items[j]==item) begin index=j; break; end
    if(index<0) return;
    active_items.delete(index);
    item.finished=$time; outstanding=active_items.size();
    if(item.aborted_by_reset) item.reason="reset";
    else if(item.malformed && !item.reason.len()) item.reason="framing";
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
        if(!in_reset) terminate_partial(1);
        in_reset=1; continue;
      end
      in_reset=0;
      if(cfg.decode_limit && active_items.size() &&
         cycle_count-active_items[0].start_cycle>=cfg.decode_limit)
        terminate_partial(0,"timeout");
      pkt=uart_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.tx=cfg.vif.mon.tx;
      pkt.rx=cfg.vif.mon.rx;
      decode_step(pkt);
      samples.write(pkt);
    end
  endtask

  transfer_t chars[2];
  logic previous[2];
  int position[2],delay_ticks[2];
  function void flush_decoder();
    foreach(chars[i]) begin chars[i]=null; previous[i]=1; end
  endfunction

  function void sample_line(int n,logic level);
    int width,parity_count;
    logic expected,old;
    old=previous[n]; previous[n]=level;
    width=cfg.monitor_bits; parity_count=cfg.monitor_parity!=0;
    if(width<1 || width>32 || !cfg.monitor_divisor || !cfg.monitor_stops) return;
    if(chars[n]==null) begin
      if(old!==1 || level!==0) return;
      chars[n]=begin_transfer("character"); chars[n].receive=n;
      chars[n].words.push_back(0);
      position[n]=-1; delay_ticks[n]=cfg.monitor_divisor/2;
    end else delay_ticks[n]--;
    if(delay_ticks[n]>0) return;
    delay_ticks[n]=cfg.monitor_divisor;
    if(position[n]==-1) begin
      if(level!==0) begin
        chars[n].malformed=1; publish(chars[n]); chars[n]=null; return;
      end
    end else if(position[n]<width) chars[n].words[0][position[n]]=level;
    else if(parity_count && position[n]==width) begin
      expected=^chars[n].words[0];
      case(cfg.monitor_parity)
        2:expected=!expected;
        3:expected=1;
        4:expected=0;
      endcase
      chars[n].parity_bit=level; chars[n].parity_error=$isunknown(expected) || level!==expected;
    end else begin
      chars[n].framing_error|=level!==1;
      if(position[n]+1==width+parity_count+cfg.monitor_stops) begin
        chars[n].break_seen=chars[n].words[0]===0 && level===0 &&
                           (!parity_count || chars[n].parity_bit===0);
        publish(chars[n]); chars[n]=null;
      end
    end
    position[n]++;
  endfunction
  function void decode_step(uart_sample p);

    sample_line(0,p.tx); sample_line(1,p.rx);
  endfunction
endclass
