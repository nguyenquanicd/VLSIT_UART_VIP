# UART · Zero-pattern training, break recovery and configurable mirror capacity

## Usage

Set training_word to zero for training against the first high parity or stop bit. Set max_training_ns above the longest legal low run to skip breaks. training_timeouts counts discarded attempts. Call mirror_depth before serve with zero for unbounded capacity or a positive depth for bounded storage.

## Integration

Choose deadlines above valid low and flow-control intervals. A permanently low RX pin can signal a fault but cannot carry new characters.

Use sim/uart_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/uart_responder_if.sv](../hdl/uart_responder_if.sv)

See [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Asynchronous UART project profile. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Concurrent UART break, CTS timeout and mirror overflow handling

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Address-mark filtering and fractional stop intervals

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
