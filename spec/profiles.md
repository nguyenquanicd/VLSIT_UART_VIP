# UART · Pattern autobaud, independent TX format and receive mirror

## Usage

Set training_word before enabling autobaud. The first low run covers start and trailing zeros. Set tx_bits, tx_parity, tx_stops and tx_period_ns for the transmit side. A zero width inherits the RX format. Enable mirror_enable to consume copies from mirror while UVM drains requests. mirror_drops counts overflow.

## Integration

The peer must eventually return to idle. An unbounded mirror requires an active consumer for long runs.

Use sim/uart_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/uart_responder_if.sv](../hdl/uart_responder_if.sv)

See [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Asynchronous UART project profile. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Zero-pattern training, break recovery and configurable mirror capacity

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.
