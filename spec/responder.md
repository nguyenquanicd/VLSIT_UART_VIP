# UART responder

UART peer with sync-byte autobaud, fractional timing, active-low CTS/RTS and framing status.

## Connection

Compile sim/uart_vip.f with UVM. Use uart_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The uart_responder component in uart_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default interface parameters, call serve directly from the testbench instead of using the default-width component.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual uart_responder_if)::set(this,"peer","vif",bus);
peer = uart_vip_pkg::uart_responder::type_id::create("peer",this);
~~~

Declare peer as uart_vip_pkg::uart_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use uart_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Queue contents persist across reset so the testbench must remove stale policy entries before deassertion.

Configure period_ns or enable autobaud. Match the block API parity encodings. The peer receives and transmits concurrently.

## Limits

Choose deadlines above valid low and flow-control intervals. A permanently low RX pin can signal a fault but cannot carry new characters. See [extension API](extensions.md) for details. No qualification results.

## Companion API

The responder captures characters while processing the queued reply stream. Configure idle-high TX and RX and a 0x55 training character for autobaud.

Use standalone interface tasks only with the corresponding driver quiescent, reset released and an external timeout. Do not run a second service loop on the same pins.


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
