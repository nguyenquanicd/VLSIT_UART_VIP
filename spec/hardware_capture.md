# Duplex with continuous capture

Set `p_reuse_capture` on a hardware flow-duplex command to consume the existing continuous receive FIFO instead of starting a competing sampler. The direct `flow_duplex` task accepts the same option after its status output. Start the continuous receiver first. The base receive format must match the listener when requesting received words. An existing per-character receive format schedule continues to apply.

RX consumes completed FIFO records in order. It returns the sampled word and its framing, parity and unknown-data flags. Hardware-only duplex treats received software-control characters as ordinary received words and gates its own transmit path using CTS. The continuous listener remains responsible for RTS watermarks. Use one FIFO reader during the command.

The start budget bounds the wait for each completed record in reuse mode. A receive timeout reports status 4 and any earlier returned words remain available. An interrupted listener reports receive status 5. The command preserves the continuous listener, its remaining records and its loss counter. Inspect loss separately with the existing capture readback. Remaining received words can be consumed by another authorized reader after this command ends.

This option also allows a transmit-only duplex request while the listener runs. It leaves RTS and RX records with the listener. Automatic transmit ownership is incompatible with this command.


~~~systemverilog

  import uart_vip_pkg::*;
  task automatic example(uart_agent agent);
    uart_flow_duplex_seq seq=new();
    seq.command.p_reuse_capture=1;
    seq.command.p_tx_ticks=16;
    seq.command.p_tx_bits=9;
    seq.command.p_tx_stop_halves=3;
    seq.command.p_outgoing='{32'h142,32'h55};
    seq.command.p_rx_ticks=16;
    seq.command.p_rx_bits=9;
    seq.command.p_rx_stop_halves=3;
    seq.command.p_rx_count=2;
    seq.command.p_cts_budget=1000;
    seq.command.p_start_budget=1000;
    seq.start(agent.sequencer);
  endtask

~~~


Runtime qualification remains NOT_RUN.

## Multidrop continuous capture

See [Filter nine bit multidrop addresses during continuous UART capture](multidrop_capture.md). Runtime qualification remains NOT_RUN.
