interface uart_checker(
  input logic clk,
  input logic rst_n,
  input logic tx,
  input logic rx
);
  timeunit 1ns; timeprecision 1ps;
  a_uart_001: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    !$isunknown(tx)) else $error(uart_chk_pkg::CHECK_ID);
  c_uart_activity: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
    !tx || !rx || $changed(tx) || $changed(rx));
  c_uart_fault_condition: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
     (1));

  // Opt in before releasing reset. These checks assume connected pins.
  bit strict_pins=0;
  a_uart_receive: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1) |-> (!$isunknown(rx))) else $error("UART_PIN_RECEIVE");
  c_uart_receive_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (1));
  a_uart_start: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    ($past(rst_n)===1 && $fell(tx)) |-> ($past(tx)===1)) else $error("UART_PIN_START");
  c_uart_start_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    ($past(rst_n)===1 && $fell(tx)));
endinterface
