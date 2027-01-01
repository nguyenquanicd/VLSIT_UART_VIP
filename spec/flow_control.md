# UART hardware flow control

Cross-connect each active-low RTS output to the opposite CTS input. Use one driver per line. A low CTS grants a new character. A change during a frame takes effect at the next boundary. Use flow_duplex as the sole active owner of tx and rts_n for the duration of the call.

Use [modem status and local loopback](modem_status.md) when exercising DTR, DSR, RI or DCD alongside RTS/CTS.

## Addressed transfer

This fragment assumes a 10 ns clock. Configure the peer before starting its receive loop. Set monitor_divisor to 16, monitor_bits to 9, monitor_stops to 1 and monitor_half_stop to 1. The address mark selects station 0x42. The sequence below only transmits.

~~~systemverilog
  logic clk,rst_n;
  uart_if bus(clk,rst_n);
  uart_responder_if peer(.clk,.rst_n,.tx(bus.tx),.rx(bus.rx),
                         .cts_n(bus.rts_n),.rts_n(bus.cts_n));
  task automatic configure_peer();
    peer.flow_control=1;
    peer.multidrop=1; peer.bits_per_word=9; peer.local_address=8'h42;
    peer.period_ns=160; peer.rx_half_stop=1;
    if(!peer.configure_fifo(8,6,2)) $fatal(1,"FIFO geometry");
  endtask
  task automatic send_addressed(uart_vip_pkg::uart_agent agent);
    uart_vip_pkg::uart_flow_duplex_seq s=new();
    s.command.p_tx_ticks=16; s.command.p_tx_bits=9;
    s.command.p_tx_stop_halves=3; s.command.p_cts_budget=2000;
    s.command.p_outgoing='{32'h142,32'h55,32'haa};
    s.start(agent.sequencer);
  endtask
~~~

## Duplex service

Set p_rx_count to the desired number of received words and p_start_budget to the maximum ticks per start, including start confirmation. Set p_rx_bits, p_rx_ticks, p_rx_parity and p_rx_stop_halves independently of TX. Either direction can run alone. Zero words in both directions is invalid. Keep the clock running. The peer must hold its idle output high.

* Each active direction takes 5 through 9 bits, at least two ticks per bit and parity 0 through 4 for none, even, odd, mark and space.
* Stop lengths use half bits. Values 2, 3 and 4 select one, one and a half and two bits. A fractional stop needs an even divisor and at least four ticks for reception or monitoring.
* p_cts_budget applies per outgoing word. X and Z withhold permission. RTS stays asserted during the requested receive window.
* Read p_sent, p_incoming and p_errors after completion. Error bits 0, 1 and 2 indicate parity, stop and unknown data. Each direction finishes independently. Status 1 indicates invalid parameters, 2 character errors, 3 CTS timeout and 4 receive start timeout. TX status has priority in p_status. Inspect p_tx_status and p_rx_status for simultaneous errors.

## Responder

configure_fifo(depth, high_mark, low_mark, overwrite) requires 0 <= low_mark < high_mark <= depth. With flow_control enabled, reaching the high mark withdraws permission. Calling take_rx(item) until occupancy falls to or below the low mark restores it. Reset flushes the FIFO. Without a configured FIFO, rx_limit uses request mailbox occupancy.

Allow room for traffic already in flight. An arrival while throttled increments ignored_rts and sets meta[1]. A full FIFO increments overruns and sets code[3]. The default drops the new FIFO entry. Set overwrite to discard the oldest instead. Drain the analysis stream separately from the application FIFO.

## Observation

The raw sample carries both handshake levels. Each decoded character records permission_n at start detection. TX uses CTS and RX uses RTS. With separate_rx_format enabled, rx_half_stop controls RX independently. Set the integer stop count to one for 1.5 bits. The monitor samples the extension near its midpoint.

Implementation supplied without functional qualification.

## Software flow control

See [XON and XOFF](software_flow.md) for uart_xon_duplex_seq, FIFO-driven controls, CTS interaction and monitor annotations.

## Continuous reception

See [continuous UART reception](continuous_rx.md) for persistent XON/XOFF state, timestamped readback and FIFO watermarks between calls.

## UART sampling

See [three-sample reception](sampling.md) for clocked and real-time voting, error handling and disagreement counters.

## Automatic software flow control

See [automatic flow control](automatic_flow.md) for watermark-driven XON and XOFF, queued transmission, optional CTS gating and graceful shutdown.

## Duplex with continuous capture

See [Reuse continuous UART reception during hardware flow duplex](hardware_capture.md). Runtime qualification remains NOT_RUN.

## Multidrop continuous capture

See [Filter nine bit multidrop addresses during continuous UART capture](multidrop_capture.md). Runtime qualification remains NOT_RUN.
