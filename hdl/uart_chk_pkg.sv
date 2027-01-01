`include "uart_defines.svh"
package uart_chk_pkg;
  timeunit 1ns; timeprecision 1ps;
  localparam string CHECK_ID = `UART_VIP_CHECK_ID;
  // A pair of known, matching samples wins. An unresolved vote stays X.
  function automatic logic majority(input logic a,b,c);
    return (a & b) | (a & c) | (b & c);
  endfunction
  typedef struct packed {
    int unsigned ticks,width,parity,halves;
  } format_t;
  typedef struct packed {
    bit enable,accept_broadcast;
    bit [7:0] local_address,address_mask,broadcast_address;
  } address_filter_t;
  // Count from the last stop sample, including the unsampled stop tail.
  function automatic longint unsigned idle_wait_ticks(
      input int unsigned ticks,width,parity,stops,input bit half_stop,voting);
    longint unsigned frame_ticks,stop_tail;
    frame_ticks=(64'd1+width+(parity!=0)+stops)*ticks;
    stop_tail=ticks-ticks/2-voting;
    if(half_stop) begin
      frame_ticks+=ticks/2;
      stop_tail-=ticks/4;
    end
    return frame_ticks+stop_tail;
  endfunction

  function automatic bit valid_format(input format_t fmt,input bit voting);
    return fmt.ticks>=(voting?8:2) && fmt.ticks<=32'h7fffffff &&
      fmt.width inside {[1:32]} && fmt.parity<=4 && fmt.halves inside {2,3,4} &&
      (fmt.halves!=3 || (fmt.ticks>=4 && !fmt.ticks[0]));
  endfunction
endpackage
