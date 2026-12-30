# UART stimulus and coverage

Set ticks per bit, character width, parity and stop count to match the peer. The break sequence sends a low interval before its payload.

The active agent supplies cfg to its sequencer. Use the block sequence for combinations or a named variant for a fixed constraint. The sequence randomizes at start if the caller has not randomized it. Each start consumes one configuration. Read last_item after completion. A window holds the sequencer until all slots complete or the watchdog aborts it. Set max_cycles for the entire request. Span counts decoded words.

The opt-in uart_error_seq drives UNKNOWN_TX for one sample and restores idle. Its exp_chk_id names uart_chk_pkg::CHECK_ID. Use a four-state simulator for X injection. A peer can accept an invalid transfer or remain stalled. Isolate negative traffic and reset the peer before resuming normal operation. An expected ID does not suppress or confirm the assertion.

## Sequence classes

- uart_block_seq
- uart_transmit_seq
- uart_receive_seq
- uart_break_seq
- uart_address_mark_seq
- uart_parity_seq
- uart_error_seq

## Example inside a UVM task

```systemverilog
uart_block_seq s = new();
if (!s.randomize() with { count == 1; }) $fatal;
s.start(agent.sequencer);
```

## Coverage

With en_cov enabled the monitor supplies the subscriber independently of external listeners. COV-UART-OUTCOME samples malformed and reset-aborted records. COV-UART-MODES excludes those records and crosses receive with span and each remaining field individually.

Observed fields include receive, parity_error, framing_error, break_seen. These are coverage definitions. No coverage percentage or compliance result is available.

## Source files

- [hdl/uart_checker.sv](../hdl/uart_checker.sv)
- [uvm/uart_agent.svh](../uvm/uart_agent.svh)
- [uvm/uart_coverage.svh](../uvm/uart_coverage.svh)
- [uvm/uart_driver.svh](../uvm/uart_driver.svh)
- [uvm/uart_item.svh](../uvm/uart_item.svh)
- [uvm/uart_monitor.svh](../uvm/uart_monitor.svh)
- [uvm/uart_vip_pkg.sv](../uvm/uart_vip_pkg.sv)
- [uvm/seq/uart_library.svh](../uvm/seq/uart_library.svh)


## Sequenced operations

See [multi-step UVM operations](services.md) for command fields and an example.
