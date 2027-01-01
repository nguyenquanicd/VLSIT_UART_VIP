# UART · uart_vip

**Development preview · NOT_RUN · no approved gates**

5–9 bit transmit and center-sampled receive, even/odd/mark/space parity, 1/2 stop bits and break. See [current limits](spec/responder.md).

[Draft contract](spec/uart_vip_spec.md) · [Interface and transfer task](hdl/uart_if.sv) · [Active example](examples/quickstart/uart_quickstart.sv) · [Passive example](examples/passive/uart_passive.sv)

Compile UVM first and expose its macro headers. From this root use sim/quickstart.f or sim/passive.f. From an external directory use `python /path/to/sim/run.py quickstart vlog -sv +incdir+/path/to/uvm/src` with UVM mapped. Instantiate uart_if(clk,rst_n) in your top, connect the peer pins, create the example environment in your test and set its virtual interface using the vif key. The active example issues one default request. The passive environment relies on the enclosing test for phase duration.

The sample stream is agent.monitor.samples. The item test checks constructor defaults only. No simulation, interoperability, coverage closure or release claim.

[Checker](hdl/uart_checker.sv) · [Preview configuration](spec/vip_config.json) · [Parent catalog](https://github.com/nguyenquanicd/VLSIT_OPEN_VIP_CORE)

The preview configuration documents the source interface. It has not been approved as a flow input. The self-test covers item construction only. The shared base snapshot comes from VLSIT_ASIC_VIP_DESIGN_AI_FLOW d27f1da35e6d.

## Extended transfers

[Block API, protocol options and limitations](spec/block_api.md) · Development source, verification deferred.


## Responder extension

UART peer with sync-byte autobaud, fractional timing, active-low CTS/RTS and framing status. [Integration and limitations](spec/responder.md). Verification deferred.


The responder captures characters while processing the queued reply stream. Configure idle-high TX and RX and a 0x55 training character for autobaud.

**Current limits** — Choose deadlines above valid low and flow-control intervals. A permanently low RX pin can signal a fault but cannot carry new characters.


## Extended profile

[Concurrent receive and transmit with independent flow control](spec/extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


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

## Base pin checks

See the [property inventory](spec/pin_checks.md) for strict_pins configuration, signal assumptions and runtime status.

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
