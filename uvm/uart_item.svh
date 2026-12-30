class uart_item extends uvm_sequence_item;
  `uvm_object_utils(uart_item)
  rand bit [7:0] data;
  rand bit parity_en;
  rand bit odd;
  rand bit two_stop;
  rand bit [11:0] divisor;
  logic [31:0] result;
  bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_receive_en = 0;
  int unsigned opt_divisor = 16;
  int unsigned opt_bits_per_word = 8;
  int unsigned opt_parity = 0;
  int unsigned opt_stops = 1;
  int unsigned opt_break_bits = 0;
  function new(string name="uart_item");
    super.new(name);
    data=85; divisor=16;
  endfunction
endclass

class uart_sample extends uvm_sequence_item;
  `uvm_object_utils(uart_sample)
  logic tx;
  logic rx;
  time stamp;
  function new(string name="uart_sample"); super.new(name); endfunction
endclass
