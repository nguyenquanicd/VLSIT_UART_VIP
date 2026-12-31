# Multidrop continuous capture

Set `p_address_filter.enable` on `uart_start_xon_capture_seq` to filter a nine-bit stream by its address mark. Configure `local_address` and `address_mask`. Optionally enable a separate `broadcast_address`. Direct callers pass the same address filter after the per-character formats queue. Every selected receive format, including the default, must use nine data bits.

A valid character with bit 8 set selects or deselects the receiver. Matching address characters are retained in the FIFO along with their selected data. A faulty address mark or unknown ninth bit clears selection. Nonmatching characters increment `xon_filtered` without taking FIFO space. The counter resets when a new listener starts. Existing accepted data, format history and loss counts remain available through the usual readback APIs.

Valid unmarked XON and XOFF characters remain global to the listener. They update the pause state even when no address is selected. FIFO watermarks still drive RTS from the retained records. Hardware-only duplex can reuse this FIFO without a second sampler. The passive decoder observes the physical stream independently.

Configure the same nine-bit framing on the sender. For this example a marked 142h or 1FFh selects the receiver.


~~~systemverilog

  import uart_vip_pkg::*;
  task automatic example(uart_agent agent);
    uart_start_xon_capture_seq seq=new();
    seq.command.p_rx_ticks=16;
    seq.command.p_rx_bits=9;
    seq.command.p_rx_stop_halves=2;
    seq.command.p_depth=8;
    seq.command.p_high_mark=6;
    seq.command.p_low_mark=2;
    seq.command.p_address_filter.enable=1;
    seq.command.p_address_filter.local_address=8'h42;
    seq.command.p_address_filter.address_mask=8'hff;
    seq.command.p_address_filter.accept_broadcast=1;
    seq.command.p_address_filter.broadcast_address=8'hff;
    seq.start(agent.sequencer);
  endtask

~~~


Runtime qualification remains NOT_RUN.
