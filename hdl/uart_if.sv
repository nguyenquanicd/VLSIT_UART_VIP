// SPDX-License-Identifier: Apache-2.0
interface uart_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  logic tx;
  wire rx,cts_n;
  logic rts_n=1;
  bit rs485_enable;
  logic rs485_de=0;
  int unsigned rs485_lead_ticks=0,rs485_guard_ticks=0;
  bit xon_capturing,auto_tx;
  modport flow_peer(input tx,rts_n,output rx,cts_n);
  modport peer(input tx, output rx);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask

  task automatic idle();
    if(!auto_tx) begin tx=1; rs485_de=0; end
    if(!xon_capturing) rts_n=1;
  endtask
  task automatic transfer(
    input bit [7:0] data,
    input bit parity_en,
    input bit odd,
    input bit two_stop,
    input bit [11:0] divisor,
    output logic [31:0] result);
    int n;
    result='0;
    n=divisor==0?16:int'(divisor);
    tx=0; repeat(n) tick();
    for(int i=0;i<8;i++) begin tx=data[i]; repeat(n) tick(); end
    if(parity_en) begin tx=(^data)^odd; repeat(n) tick(); end
    tx=1; repeat(two_stop?2*n:n) tick();
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, tx, rx, cts_n, rts_n;
  endclocking
  uart_checker u_checker (.*);
  `include "uart_block.svh"
endinterface
