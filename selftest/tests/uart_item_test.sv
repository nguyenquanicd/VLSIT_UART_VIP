module uart_item_test;
  timeunit 1ns; timeprecision 1ps;
  import uart_vip_pkg::*;
  initial begin
    uart_item item;
    item=new();
    if ({item.data, item.parity_en, item.odd, item.two_stop, item.divisor} !== 23'd2785296)
      $fatal(1,"Default request changed");
  end
endmodule
