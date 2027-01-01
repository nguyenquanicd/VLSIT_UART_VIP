# Unreleased

Added configurable RS-485 driver-enable lead and guard timing for controller and responder output, including legacy transfers, character streams, flow control and automatic TX.

Initial unverified initiator and pin monitor preview.

## Unreleased block API

5–9 bit transmit and center-sampled receive, even/odd/mark/space parity, 1/2 stop bits and break. Verification deferred.


## Responder extension

UART peer with sync-byte autobaud, fractional timing, active-low CTS/RTS and framing status. [Integration and limitations](spec/responder.md). Verification deferred.


## Unreleased extended profile

Concurrent receive and transmit with independent flow control. See [integration notes](spec/extensions.md).


## Pattern autobaud, independent TX format and receive mirror

See the [profile API and configuration](spec/profiles.md). Runtime qualification is deferred.


## Zero-pattern training, break recovery and configurable mirror capacity

See the [advanced mode API and configuration](spec/modes.md). Runtime qualification is deferred.


## Concurrent UART break, CTS timeout and mirror overflow handling

See the [combined mode API](spec/combinations.md). Runtime qualification is deferred.


## Address-mark filtering and fractional stop intervals

See the [peer and monitor API](spec/peer_modes.md). Runtime qualification is deferred.


## Independent TX and RX characters

See the [decoded transfer API](spec/monitor.md). Clone any published transaction before retaining or modifying it. Runtime qualification is deferred.


## Constrained stimulus and functional coverage

See [sequence classes and monitor coverage](spec/stimulus.md). Runtime qualification remains deferred.


## Sequenced operations

See [multi-step UVM operations](spec/services.md) for command fields and an example.


## Independent TX and RX decoding

Set separate_rx_format to 1 and supply rx_bits, rx_divisor, rx_parity and rx_stops. TX retains the monitor settings. Both lines latch format at the falling start edge and expire independently. Each record carries data_bits, parity_mode, stop_count and ticks_per_bit. Unknown center samples are malformed. Break detection requires continuous low through the final stop sample. Coverage crosses direction with character format.

Runtime qualification remains deferred.


## Character-triggered replies

Key by the received word including a ninth bit when configured. Each error-free character passing address filtering moves one matching policy to the transmit queue. Existing queued transmissions take precedence.

See [response policy and reset behavior](spec/responder.md).

## Hardware flow control

See [RTS/CTS duplex transfers, FIFO watermarks and fractional stop monitoring](spec/flow_control.md).

## Software flow control

See [XON and XOFF](spec/software_flow.md) for uart_xon_duplex_seq, FIFO-driven controls, CTS interaction and monitor annotations.

## Continuous reception

See [continuous UART reception](spec/continuous_rx.md) for persistent XON/XOFF state, timestamped readback and FIFO watermarks between calls.

## UART sampling

See [three-sample reception](spec/sampling.md) for clocked and real-time voting, error handling and disagreement counters.

## Automatic software flow control

See [automatic flow control](spec/automatic_flow.md) for watermark-driven XON and XOFF, queued transmission, optional CTS gating and graceful shutdown.

## BREAK and character faults

See [BREAK detection and per-character fault controls](spec/break_faults.md) for optional retraining, data corruption, parity and fractional stop faults.

## Controller character streams

See [timed character streams](spec/character_stream.md) for BREAK training, independent character formats, injected faults and RX ownership.

## Duplex formats

See [Schedule UART character formats independently in both directions](spec/duplex_formats.md). Runtime qualification remains NOT_RUN.

## Mixed formats under automatic flow control

See [Queue per character UART formats with automatic flow control](spec/auto_flow_formats.md). Runtime qualification remains NOT_RUN.

## Continuous receive formats

See [Capture changing UART character formats during continuous flow control](spec/capture_formats.md). Runtime qualification remains NOT_RUN.

## Automatic payload release

See [Schedule UART payload release under automatic flow control](spec/auto_release.md). Runtime qualification remains NOT_RUN.

## Duplex with continuous capture

See [Reuse continuous UART reception during hardware flow duplex](spec/hardware_capture.md). Runtime qualification remains NOT_RUN.

## Multidrop continuous capture

See [Filter nine bit multidrop addresses during continuous UART capture](spec/multidrop_capture.md). Runtime qualification remains NOT_RUN.

## BREAK and idle timing in automatic flow mode

See [UART BREAK and idle timing in automatic flow mode](spec/auto_flow_break.md). Runtime qualification remains NOT_RUN.

## Multi-edge UART baud training

Validate the synchronization pattern and stop level before committing a new receive period. See [edge training](spec/edge_training.md).
