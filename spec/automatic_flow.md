# Automatic UART software flow control

Start [continuous reception](continuous_rx.md) with the intended XON and XOFF values and RX FIFO thresholds. Then start_auto_flow gives the interface exclusive TX ownership between sequence items. It starts with the peer presumed able to send. Use an idle link with no outstanding manual XOFF. Keep the clock and UVM run phase alive.

## Scheduling

* Reaching the high watermark deasserts active-low RTS and requests XOFF. Draining to the low watermark asserts RTS and requests XON. Between thresholds the previous state persists. Controls and damaged characters count toward FIFO occupancy. Leave space above the high mark for traffic already in flight.
* At a character boundary the worker compares the requested state with the last completed outbound control. It sends a required control before data. A change that reverses before transmission coalesces. A control already started completes, then the worker reevaluates the threshold. Local controls bypass a pause requested by the peer.
* hardware_flow gates every start on CTS being known low, including control characters. In software-only mode leave hardware_flow clear. With both mechanisms active each endpoint needs an independent RX consumer. Drain the FIFO to restore RTS even if the local sender is blocked. Waiting for TX completion before draining RX at both ends can deadlock.
* The worker uses the configured data width, parity and stop duration for both controls and data. It checks for work on the next reference tick after a frame. Each data word must fit the configured width and differ from both reserved codes. No byte escaping is applied.

## Queue and ownership

enqueue_auto_flow accepts a whole nonempty batch or none. free_slots reflects space after the call, counting in-flight data against capacity. Status 8 means insufficient room. Status 1 means inactive or invalid parameters. Admission does not imply delivery.

Use read_xon_capture to consume RX records while TX runs. Call drain_auto_flow with wait_budget zero for a snapshot. A positive budget waits in reference ticks for the data queue to empty and controls to catch up. sent counts completed data words, xons and xoffs count completed controls. queued includes in-flight data. busy includes a control being serialized. remote_stopped describes the most recent outbound control and local_paused describes received flow state.

With stop_after set, the worker also needs the peer released before yielding TX. If the FIFO remains high, read it down to the low threshold and retry. Status 3 leaves the worker and pending data intact. A driver timeout can also leave background transmission in progress. Inspect the current state before submitting another batch. Stop the listener separately once the worker is off. Reset aborts both processes, drops the queues and returns TX to idle. Restart reception and transmission after reset and coordinate peer recovery.

The UVM driver rejects competing sends, raw transfers, injection and incompatible services with status 7. Direct callers must reserve TX themselves. Only use the worker queue, drain and receive readback during automatic operation. Legacy continuous capture still defaults to RTS-only watermark signaling.

## UVM example

The example starts a session, sends a batch and attempts one receive and drain cycle. Check each completion in the surrounding environment and handle pending data before ending the run phase. The listener stays active.

~~~systemverilog
  import uart_vip_pkg::*;
  task automatic stream(uart_agent agent);
    uart_start_xon_capture_seq rx=new();
    uart_start_auto_flow_seq tx=new();
    uart_enqueue_auto_flow_seq send_q=new();
    uart_read_xon_capture_seq collect=new();
    uart_drain_auto_flow_seq drain=new();
    rx.command.p_rx_ticks=16; rx.command.p_rx_bits=8; rx.command.p_rx_stop_halves=2;
    rx.command.p_xon=8'h11; rx.command.p_xoff=8'h13;
    rx.command.p_depth=32; rx.command.p_high_mark=24; rx.command.p_low_mark=8;
    rx.start(agent.sequencer);
    if(rx.command.completion!=uart_item::OK) return;
    tx.command.p_tx_ticks=16; tx.command.p_tx_bits=8; tx.command.p_tx_stop_halves=2;
    tx.command.p_hardware_flow=1; tx.command.p_capacity=16;
    tx.start(agent.sequencer);
    if(tx.command.completion!=uart_item::OK) return;
    send_q.command.p_outgoing='{32'h41,32'h42};
    send_q.start(agent.sequencer);
    collect.command.p_minimum=8; collect.command.p_wait_budget=4096;
    collect.start(agent.sequencer);
    drain.command.p_wait_budget=2048; drain.command.p_stop_after=1;
    drain.start(agent.sequencer);
    if(drain.command.completion==uart_item::OK)
      $display("Sent %0d data, %0d XOFF, %0d XON",drain.command.p_sent,
               drain.command.p_xoffs,drain.command.p_xons);
  endtask
~~~

Runtime qualification remains deferred.

## Mixed formats under automatic flow control

See [Queue per character UART formats with automatic flow control](auto_flow_formats.md). Runtime qualification remains NOT_RUN.

## Automatic payload release

See [Schedule UART payload release under automatic flow control](auto_release.md). Runtime qualification remains NOT_RUN.

## BREAK and idle timing in automatic flow mode

See [UART BREAK and idle timing in automatic flow mode](auto_flow_break.md). Runtime qualification remains NOT_RUN.
