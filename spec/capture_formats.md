# Character schedules for continuous UART reception

Pass formats after status in start_xon_capture or set p_formats on uart_start_xon_capture_seq. Each entry describes ticks per bit, width, parity and stop duration in half bits. Widths are five through nine. Use the existing minimum tick count for sampling modes and an even divisor of at least four for one-and-a-half stop bits. The complete schedule is checked before reception starts. An empty or exhausted schedule uses the configured default receive format.

At a candidate start, the listener selects the next format to qualify the start bit. A rejected candidate leaves the entry queued. A confirmed start consumes one format even if the character has a framing error or its record overflows the FIFO. A reset or listener stop clears the remaining schedule. Use a matching sender schedule and account for any XON or XOFF characters in their actual wire order. Automatic format detection is outside this explicit schedule.

Read through uart_read_xon_capture_seq to obtain p_formats aligned with values, flags and timestamps. The detailed pin task read_xon_capture_detailed has an extra output after status. The original read_xon_capture returns the original fields. The receive FIFO and watermarks still count accepted records in the same way. Clean XON/XOFF values still update flow state independently of whether the FIFO has room.

The example expects 8E1, 7O1.5 and 9N2. Arm continuous capture before the peer begins transmitting.

~~~systemverilog
  import uart_vip_pkg::*;
  task automatic example(uart_agent agent);
    uart_start_xon_capture_seq arm=new();
    uart_read_xon_capture_seq result=new();
    arm.command.p_rx_ticks=16; arm.command.p_rx_bits=8;
    arm.command.p_rx_stop_halves=2;
    arm.command.p_depth=32; arm.command.p_high_mark=24; arm.command.p_low_mark=8;
    arm.command.p_formats='{ '{16,8,1,2}, '{24,7,2,3}, '{16,9,0,4} };
    arm.start(agent.sequencer);
    if(arm.command.p_status) return;
    result.command.p_minimum=3; result.command.p_wait_budget=4000;
    result.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Multidrop continuous capture

See [Filter nine bit multidrop addresses during continuous UART capture](multidrop_capture.md). Runtime qualification remains NOT_RUN.
