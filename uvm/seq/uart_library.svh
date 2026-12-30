// SPDX-License-Identifier: Apache-2.0
class uart_block_seq extends uvm_sequence #(uart_item);
  `uvm_object_utils(uart_block_seq)
  uart_cfg cfg;
  uart_item last_item;
  rand int unsigned count;
  rand bit [31:0] payload[];
  constraint shape { payload.size()==count; }
  bit prepared;

  rand bit rx;
  rand int unsigned ticks,width,parity,stops,break_bits;
  constraint legal {
    count inside {[1:16]}; ticks inside {[2:256]}; width inside {[5:9]};
    parity inside {[0:4]}; stops inside {1,2}; break_bits inside {0,[12:32]};
    rx -> break_bits==0;
  }

  function new(string name="uart_block_seq");
    super.new(name);
  endfunction
  function void post_randomize();
    prepared=1;
  endfunction
  virtual function void configure_item(uart_item q);
    q.opt_receive_en=rx; q.opt_divisor=ticks; q.opt_bits_per_word=width;
    q.opt_parity=parity; q.opt_stops=stops; q.opt_break_bits=break_bits;
    foreach(q.words[k]) q.words[k]&=(1<<width)-1;
  endfunction
  virtual task body();
    uart_item q;
    if(!uvm_config_db #(uart_cfg)::get(get_sequencer(),"","cfg",cfg))
      `uvm_fatal("UART_SEQ","Missing sequencer configuration")
    if(!prepared) begin
      if(!this.randomize()) `uvm_fatal("UART_SEQ","Inconsistent constraints")
    end
    prepared=0;
    q=uart_item::type_id::create("block");
    start_item(q);
    q.extended_mode=1;
    foreach(payload[k]) q.words.push_back(payload[k]);
    configure_item(q);
    finish_item(q);
    last_item=q;
  endtask
endclass

class uart_transmit_seq extends uart_block_seq;
  `uvm_object_utils(uart_transmit_seq)
  constraint variant { rx==0; break_bits==0; }
  function new(string name="uart_transmit_seq");
    super.new(name);
  endfunction
endclass

class uart_receive_seq extends uart_block_seq;
  `uvm_object_utils(uart_receive_seq)
  constraint variant { rx==1; }
  function new(string name="uart_receive_seq");
    super.new(name);
  endfunction
endclass

class uart_break_seq extends uart_block_seq;
  `uvm_object_utils(uart_break_seq)
  constraint variant { break_bits>=12; rx==0; }
  function new(string name="uart_break_seq");
    super.new(name);
  endfunction
endclass

class uart_address_mark_seq extends uart_block_seq;
  `uvm_object_utils(uart_address_mark_seq)
  constraint variant { width==9; rx==0; payload[0][8]==1; }
  function new(string name="uart_address_mark_seq");
    super.new(name);
  endfunction
endclass

class uart_parity_seq extends uart_block_seq;
  `uvm_object_utils(uart_parity_seq)
  constraint variant { parity inside {[1:4]}; }
  function new(string name="uart_parity_seq");
    super.new(name);
  endfunction
endclass

class uart_error_seq extends uvm_sequence #(uart_item);
  `uvm_object_utils(uart_error_seq)
  uart_item last_item;
  function new(string name="uart_error_seq");
    super.new(name);
  endfunction
  virtual task body();
    last_item=uart_item::type_id::create("fault");
    start_item(last_item);
    last_item.inj=uart_item::UNKNOWN_TX;
    last_item.exp_chk_id=uart_chk_pkg::CHECK_ID;
    finish_item(last_item);
  endtask
endclass
