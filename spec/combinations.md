# UART · Concurrent UART break, CTS timeout and mirror overflow handling

## Usage

Set max_low_ns to flag stuck_low and increment stuck_count independently of autobaud. A positive cts_timeout_ns abandons the unsent remainder of the current reply on timeout and increments cts_timeouts. Use mirror_depth with drop_oldest to retain the newest packets. Zero timeouts preserve indefinite waiting.

## Integration

Choose deadlines above valid low and flow-control intervals. A permanently low RX pin can signal a fault but cannot carry new characters.

Use sim/uart_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/uart_responder_if.sv](../hdl/uart_responder_if.sv)

See [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Asynchronous UART project profile. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Address-mark filtering and fractional stop intervals

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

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

## BREAK and idle timing in automatic flow mode

See [UART BREAK and idle timing in automatic flow mode](auto_flow_break.md). Runtime qualification remains NOT_RUN.
