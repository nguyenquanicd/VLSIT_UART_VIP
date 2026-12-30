# UART block API

5–9 bit transmit and center-sampled receive, even/odd/mark/space parity, 1/2 stop bits and break. Reference profile — Asynchronous UART framing profile.

Create a uart_seq and assign transaction = uart_item::type_id::create("request") on that sequence. Set transaction.extended_mode to 1. Fill transaction.words and optional masks using push_back before starting on the active sequencer. Each entry is a 32-bit four-state value. Set the scalar options explicitly as needed. These options are independent of the original single-request fields.

One character per entry. Receive replaces words. Parity 0/1/2/3/4 means none/even/odd/mark/space. Responses report parity, framing and unknown data errors in bits 0, 1 and 2. Divisor counts reference clocks. Break duration is in bit periods.

| Transaction field | Initial value |
|---|---|
| opt_receive_en | 0 |
| opt_divisor | 16 |
| opt_bits_per_word | 8 |
| opt_parity | 0 |
| opt_stops | 1 |
| opt_break_bits | 0 |

Status 0 indicates task completion, 1 rejects an invalid option or length, 2 reports a bus or frame error, 3 reports busy or arbitration loss, and 4 reports reset or watchdog expiry. Inspect responses and words after the sequence finishes. A partial result following reset is invalid. Increase cfg.max_cycles for long transfers.

The initial single-role scope is extended below. This is an unqualified source extension. Pin samples are available through monitor.samples. They do not constitute a protocol decoder or compliance evidence.


## Updated scope

Flow-controlled UART reply with fractional timing and autobaud. The responder captures characters while processing the queued reply stream. Configure idle-high TX and RX and a 0x55 training character for autobaud.

Choose deadlines above valid low and flow-control intervals. A permanently low RX pin can signal a fault but cannot carry new characters. See [responder usage](responder.md).


## Extended profile

[Concurrent receive and transmit with independent flow control](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Pattern autobaud, independent TX format and receive mirror

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Zero-pattern training, break recovery and configurable mirror capacity

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Concurrent UART break, CTS timeout and mirror overflow handling

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Address-mark filtering and fractional stop intervals

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Hardware flow control

See [RTS/CTS duplex transfers, FIFO watermarks and fractional stop monitoring](flow_control.md).

## Software flow control

See [XON and XOFF](software_flow.md) for uart_xon_duplex_seq, FIFO-driven controls, CTS interaction and monitor annotations.

## Continuous reception

See [continuous UART reception](continuous_rx.md) for persistent XON/XOFF state, timestamped readback and FIFO watermarks between calls.
