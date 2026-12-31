# UART sequenced operations

Both directions start concurrently. The optional break precedes TX only. Inspect p_incoming and p_errors in character order. Size the watchdog for the slower direction.

## Example inside a UVM task

```systemverilog
uart_duplex_seq s = new();
s.command.p_tx_ticks=16;
s.command.p_rx_ticks=32;
s.command.p_tx_bits=8;
s.command.p_rx_bits=7;
s.command.p_tx_parity=0;
s.command.p_rx_parity=1;
s.command.p_tx_stops=1;
s.command.p_rx_stops=2;
s.command.p_outgoing='{65,66};
s.command.p_rx_count=2;
s.start(agent.sequencer);
```

[Service commands](../uvm/uart_services.svh)

| Sequence | Inputs | In/out | Outputs |
|---|---|---|---|
| uart_duplex_seq | p_tx_ticks, p_tx_bits, p_tx_parity, p_tx_stops, p_break_length, p_outgoing, p_rx_ticks, p_rx_bits, p_rx_parity, p_rx_stops, p_rx_count | — | p_incoming, p_errors, p_status |

## Dependent operations

Queue distinct uart_item instances or the corresponding command classes (replace the final _seq with _cmd) in uart_chain_seq.requests. The sequence locks the sequencer, clones each request and stores the completed copy in results. Override prepare_step to consume earlier results before sending the next request. first_error is zero based and defaults to −1. Set stop_on_error to zero to continue after a device error. Reset or watchdog abort always stops the chain.

Each service uses the existing active driver's hooks and watchdog. Configure all arguments explicitly. Use command.completion and command.status first. Output and in/out arguments may be stale after cancellation. Inspect protocol fields for device outcomes. Sequencer ownership does not imply a continuous chip select or a bus lock.


Runtime qualification remains deferred.

## Hardware flow control

See [RTS/CTS duplex transfers, FIFO watermarks and fractional stop monitoring](flow_control.md).

## Software flow control

See [XON and XOFF](software_flow.md) for uart_xon_duplex_seq, FIFO-driven controls, CTS interaction and monitor annotations.

## Continuous reception

See [continuous UART reception](continuous_rx.md) for persistent XON/XOFF state, timestamped readback and FIFO watermarks between calls.

## UART sampling

See [three-sample reception](sampling.md) for clocked and real-time voting, error handling and disagreement counters.

## Automatic software flow control

See [automatic flow control](automatic_flow.md) for watermark-driven XON and XOFF, queued transmission, optional CTS gating and graceful shutdown.

## BREAK and character faults

See [BREAK detection and per-character fault controls](break_faults.md) for optional retraining, data corruption, parity and fractional stop faults.

## Controller character streams

See [timed character streams](character_stream.md) for BREAK training, independent character formats, injected faults and RX ownership.

## Duplex formats

See [Schedule UART character formats independently in both directions](duplex_formats.md). Runtime qualification remains NOT_RUN.

## Mixed formats under automatic flow control

See [Queue per character UART formats with automatic flow control](auto_flow_formats.md). Runtime qualification remains NOT_RUN.

## Continuous receive formats

See [Capture changing UART character formats during continuous flow control](capture_formats.md). Runtime qualification remains NOT_RUN.

## Automatic payload release

See [Schedule UART payload release under automatic flow control](auto_release.md). Runtime qualification remains NOT_RUN.

## Duplex with continuous capture

See [Reuse continuous UART reception during hardware flow duplex](hardware_capture.md). Runtime qualification remains NOT_RUN.

## Multidrop continuous capture

See [Filter nine bit multidrop addresses during continuous UART capture](multidrop_capture.md). Runtime qualification remains NOT_RUN.
