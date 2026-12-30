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
 endinterface
