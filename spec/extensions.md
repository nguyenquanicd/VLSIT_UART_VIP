# UART · Concurrent receive and transmit with independent flow control

## API

The peer runs separate workers. Post transmit characters to replies at any time, including during RX. RX posts requests without waiting for TX. Set rx_limit to assert active-low RTS backpressure according to undrained receive queue depth, or zero to disable the threshold. CTS is sampled before each transmit character.

## Integration limits

The peer must eventually return to idle. An unbounded mirror requires an active consumer for long runs.

Use the updated sim/uart_vip.f from the repository root with UVM compiled first. Additional standalone interfaces and modules require explicit instantiation. The default UVM agent does not automatically enable them. Run standalone tasks only while their pins have no other active driver. Provide external reset and timeout handling.

## Source map

- [hdl/uart_responder_if.sv](../hdl/uart_responder_if.sv)
- [hdl/uart_if.sv](../hdl/uart_if.sv)
- [hdl/uart_block.svh](../hdl/uart_block.svh)

## Reference and evidence

Design reference — Asynchronous UART project profile. Development source only. Simulation, conformance, coverage, mutation and independent RTL qualification are NOT_RUN. Never substitute these stimulus utilities for a separately sourced RTL DUT.


## Pattern autobaud, independent TX format and receive mirror

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Zero-pattern training, break recovery and configurable mirror capacity

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.
