class uart_seq extends uvm_sequence #(uart_item);
  `uvm_object_utils(uart_seq)
  uart_item transaction;
  function new(string name="uart_seq"); super.new(name); endfunction
  task body();
    if(transaction==null) transaction=uart_item::type_id::create("transaction");
    start_item(transaction); finish_item(transaction);
  endtask
endclass
