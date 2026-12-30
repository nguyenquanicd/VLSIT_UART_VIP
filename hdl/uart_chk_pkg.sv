`include "uart_defines.svh"
package uart_chk_pkg;
  timeunit 1ns; timeprecision 1ps;
  localparam string CHECK_ID = `UART_VIP_CHECK_ID;
  // A pair of known, matching samples wins. An unresolved vote stays X.
  function automatic logic majority(input logic a,b,c);
    return (a & b) | (a & c) | (b & c);
  endfunction
endpackage
