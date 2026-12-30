class uart_coverage extends uvm_subscriber #(uart_sample);
  `uvm_component_utils(uart_coverage)
  covergroup pin_cg with function sample(logic drive_bit, logic sense_bit);
    option.per_instance=1;
    drive_cp: coverpoint drive_bit;
    sense_cp: coverpoint sense_bit;
    pair: cross drive_cp,sense_cp;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent); pin_cg=new;
  endfunction
  function void write(uart_sample t);
    pin_cg.sample(t.tx,t.rx);
  endfunction
endclass

class uart_transfer_coverage extends uvm_subscriber #(uart_transfer);
  `uvm_component_utils(uart_transfer_coverage)
  typedef uart_transfer item_t;
  // COV-UART-OUTCOME
  covergroup outcomes with function sample(bit aborted,bit malformed);
    option.per_instance=1;
    reset_abort: coverpoint aborted;
    invalid_frame: coverpoint malformed;
  endgroup
  // COV-UART-MODES
  covergroup modes with function sample(item_t x,int unsigned n);
    option.per_instance=1;
    span: coverpoint n {
      bins zero={0}; bins single={1}; bins short_block={[2:4]};
      bins medium_block={[5:16]}; bins long_block={[17:$]};
    }
    cp_receive: coverpoint x.receive { option.auto_bin_max=16; }
    cp_parity_error: coverpoint x.parity_error { option.auto_bin_max=16; }
    cp_framing_error: coverpoint x.framing_error { option.auto_bin_max=16; }
    cp_break_seen: coverpoint x.break_seen { option.auto_bin_max=16; }
    width: coverpoint x.data_bits { bins formats[]={[5:9]}; }
    parity: coverpoint x.parity_mode { bins formats[]={[0:4]}; }
    stops: coverpoint x.stop_count { bins formats[]={1,2}; }
    format_direction: cross cp_receive,width,parity,stops;
    by_length: cross cp_receive,span;
    by_parity_error: cross cp_receive,cp_parity_error;
    by_framing_error: cross cp_receive,cp_framing_error;
    by_break_seen: cross cp_receive,cp_break_seen;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent);
    outcomes=new();
    modes=new();
  endfunction
  virtual function void write(item_t t);
    outcomes.sample(t.aborted_by_reset,t.malformed);
    if(t.aborted_by_reset || t.malformed) return;
    modes.sample(t,t.words.size());
  endfunction
endclass
