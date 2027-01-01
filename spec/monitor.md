# UART · Independent TX and RX characters

## Usage

Each falling start edge opens one character. The receiver and transmitter decode independently at bit centers. receive selects RX, words[0] carries low-first data, and parity_bit, parity_error, framing_error and break_seen record the observed format.

Connect agent.monitor.transfers to a subscriber of uart_transfer. The existing samples port continues to publish uart_sample on the reference clock. Set cfg.en_monitor_ap to zero to suppress decoded publication. cfg.en_cov controls pin coverage construction and cfg.trace_en enables transaction logging.

The monitor holds an objection while a transfer is open. Its outstanding_ap publishes the current count, and in_reset records sampled reset state. cfg.drain_time_ns adds phase drain time. cfg.decode_limit defaults to 200000 sample clocks and zero disables expiration. Expiration flushes partial records with malformed set. Sampled reset publishes unfinished records with aborted_by_reset set before clearing the decoder.

For serial links choose a reference rate that resolves every protocol transition. Only the fields visible at sampled edges can be reconstructed.

The base driver calls item_done at completion, including cancellation. The completion enum distinguishes OK, ERROR, ABORTED_BY_RESET and TIMEOUT. The existing status is the BFM return code. Subclasses can override pre_drive, post_drive and post_observe. Payload comparison excludes timing, completion and diagnostic metadata. All scalar and queue payload fields retain physical positions. For a list of fields consult do_compare in the item and monitor sources.

Each published object is a new observation. Call clone() before retaining or modifying a received transaction.

## Integration

Set monitor_divisor in reference clocks, monitor_bits, monitor_stops and monitor_parity (0 none, 1 even, 2 odd, 3 mark, 4 space). The default is 16 ticks, 8N1.

Use sim/uart_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [uvm/uart_agent.svh](../uvm/uart_agent.svh)
- [uvm/uart_cfg.svh](../uvm/uart_cfg.svh)
- [uvm/uart_driver.svh](../uvm/uart_driver.svh)
- [uvm/uart_item.svh](../uvm/uart_item.svh)
- [uvm/uart_monitor.svh](../uvm/uart_monitor.svh)

See [target behavior](peer_modes.md), [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Asynchronous UART project profile. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Independent TX and RX decoding

Set separate_rx_format to 1 and supply rx_bits, rx_divisor, rx_parity and rx_stops. TX retains the monitor settings. Both lines latch format at the falling start edge and expire independently. Each record carries data_bits, parity_mode, stop_count and ticks_per_bit. Unknown center samples are malformed. Break detection requires continuous low through the final stop sample. Coverage crosses direction with character format.

## Hardware flow control

See [RTS/CTS duplex transfers, FIFO watermarks and fractional stop monitoring](flow_control.md).

## Software flow control

See [XON and XOFF](software_flow.md) for uart_xon_duplex_seq, FIFO-driven controls, CTS interaction and monitor annotations.

## Passive idle line events

Set `cfg.monitor_idle=1` before build and subscribe to `agent.monitor.idle_events` with `uart_idle_event_t`. The record contains `receive` (RX when set, TX otherwise), the reference sample `cycle`, and the simulation `stamp`. Each direction detects idle using the format of its last valid decoded character, including independently scheduled formats. The event is published after the stop tail and one full character time of sampled high. Any sampled low or unknown level cancels the pending event. Reset cancels pending events in both directions. Idle events use a separate analysis port and honor `en_monitor_ap`.

## UART sampling

See [three-sample reception](sampling.md) for clocked and real-time voting, error handling and disagreement counters.

## Duplex formats

See [Schedule UART character formats independently in both directions](duplex_formats.md). Runtime qualification remains NOT_RUN.
