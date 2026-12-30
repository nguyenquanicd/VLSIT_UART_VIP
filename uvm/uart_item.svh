class uart_item extends uvm_sequence_item;
  `uvm_object_utils(uart_item)
  rand bit [7:0] data;
  rand bit parity_en;
  rand bit odd;
  rand bit two_stop;
  rand bit [11:0] divisor;
  logic [31:0] result;
  bit aborted;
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
