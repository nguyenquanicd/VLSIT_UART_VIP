// SPDX-License-Identifier: Apache-2.0
interface uart_rs485_echo_if(input logic clk, rst_n, de, tx, echo);
  timeunit 1ns; timeprecision 1ps;

  typedef enum {ECHO_OK, ECHO_MISMATCH, ECHO_UNKNOWN, ECHO_OPEN} echo_status_t;
  bit enable;
  int unsigned settle_ticks=1;
  int unsigned confirm_ticks=1;
  longint unsigned fault_count=0;
  echo_status_t last_status=ECHO_OK;
  logic last_tx=1'bx, last_echo=1'bx;
  realtime last_fault_at=0;
  event echo_fault;

  bit driving, reported;
  logic sampled_tx;
  int unsigned blank_ticks=0, bad_ticks=0;

  always @(posedge clk or negedge rst_n) begin
    if(rst_n!==1'b1) begin
      driving=0;
      reported=0;
      sampled_tx=1'bx;
      blank_ticks=0;
      bad_ticks=0;
      fault_count=0;
      last_status=ECHO_OK;
      last_tx=1'bx;
      last_echo=1'bx;
      last_fault_at=0;
    end else if(!enable || de!==1'b1) begin
      driving=0;
      reported=0;
      blank_ticks=0;
      bad_ticks=0;
    end else begin
      if(!driving || sampled_tx!==tx) begin
        driving=1;
        sampled_tx=tx;
        blank_ticks=settle_ticks;
        bad_ticks=0;
      end
      if(blank_ticks) begin
        blank_ticks--;
      end else if($isunknown(tx) || echo===tx) begin
        bad_ticks=0;
        reported=0;
      end else if(!reported) begin
        bad_ticks++;
        if(bad_ticks>=confirm_ticks) begin
          if(echo===1'bz) last_status=ECHO_OPEN;
          else if(echo===1'bx) last_status=ECHO_UNKNOWN;
          else last_status=ECHO_MISMATCH;
          last_tx=tx;
          last_echo=echo;
          last_fault_at=$realtime;
          reported=1;
          fault_count++;
          ->echo_fault;
        end
      end
    end
  end
endinterface
