# UART · Address-mark filtering and fractional stop intervals

## Usage

Set multidrop and bits_per_word=9. Bit 8 marks address characters. local_address, address_mask and broadcast_address select the receiver until the next address. filtered counts discarded characters. Set rx_half_stop or tx_half_stop to add half a bit to the integer stop interval. A reply with meta bit 31 and positive count drives break for count bit periods followed by an idle bit and any queued words.

## Integration

Use matching character formats at both ends and allow break duration in stuck-low deadlines.

Use sim/uart_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/uart_responder_if.sv](../hdl/uart_responder_if.sv)

See [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Asynchronous UART project profile. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.

## Hardware flow control

See [RTS/CTS duplex transfers, FIFO watermarks and fractional stop monitoring](flow_control.md).

## Software flow control

See [XON and XOFF](software_flow.md) for uart_xon_duplex_seq, FIFO-driven controls, CTS interaction and monitor annotations.

## Continuous reception

See [continuous UART reception](continuous_rx.md) for persistent XON/XOFF state, timestamped readback and FIFO watermarks between calls.

## UART sampling

See [three-sample reception](sampling.md) for clocked and real-time voting, error handling and disagreement counters.

## BREAK and character faults

See [BREAK detection and per-character fault controls](break_faults.md) for optional retraining, data corruption, parity and fractional stop faults.
