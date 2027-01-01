# UART modem status and local loopback

`uart_modem_link` connects the existing UART controller, responder or an independent UART DUT to a digital modem fixture. Connect TX and active-low RTS from the UART to the link. Route the link's UART RX and active-low CTS back to that endpoint. The connector carries active-low CTS, DSR, RI and DCD from the peer and TX, RTS, DTR, OUT1 and OUT2 toward the peer. The bench controls DTR, OUT1 and OUT2 with active-high logical values.

In normal operation, connector RX and the observed connector CTS feed the UART. DSR, RI and DCD feed the modem-status observer. To observe these signals from an already connected UART, instantiate `uart_modem_status` directly on the four active-low modem inputs.

~~~systemverilog
uart_if bus(clk,rst_n);
uart_modem_link modem (
  .clk(clk), .rst_n(rst_n), .loopback(loopback),
  .uart_tx(bus.tx), .uart_rts_n(bus.rts_n), .uart_rx(bus.rx), .uart_cts_n(bus.cts_n),
  .external_rx(peer_tx), .external_cts_n(peer_rts_n),
  .external_dsr_n(peer_dsr_n), .external_ri_n(peer_ri_n), .external_dcd_n(peer_dcd_n),
  .external_tx(peer_rx), .external_rts_n(peer_cts_n), .external_dtr_n(conn_dtr_n),
  .external_out1_n(conn_out1_n), .external_out2_n(conn_out2_n),
  .dtr(dtr), .out1(out1), .out2(out2),
  .status_read(read_msr), .irq_enable(enable_modem_irq), .status(msr),
  .read_status(read_msr_value), .read_valid(read_valid), .irq(modem_irq)
);
~~~

## Status and interrupt behavior

| MSR bit | Meaning |
| --- | --- |
| 7:4 | Current logical assertions for DCD, RI, DSR and CTS respectively. |
| 3 | DCD changed between known states. |
| 2 | RI deasserted after being asserted, corresponding to a low-to-high transition on RI#. |
| 1 | DSR changed between known states. |
| 0 | CTS changed between known states. |

Drive `status_read` for one clock. The observer presents a registered snapshot on `read_status` with `read_valid`, and clears the previously accumulated delta bits. A new change sampled on that edge remains pending for the next read. `irq` asserts when a delta is pending and `irq_enable` is set. After reset or an unknown sample, the next known level establishes a new baseline. The current-status bits retain four-state pin values.

Enable `SYNC_INPUTS` to sample the modem inputs through two reference-clock stages. The same selected CTS signal feeds the UART flow-control input and the status observer. Hold short input pulses long enough to be sampled. Leave synchronization disabled when the fixture already supplies clock-aligned values.

## Loopback

Assert `loopback` between characters. External TX stays at mark and external modem outputs are deasserted. The UART's TX feeds its local RX. Local RTS feeds CTS, DTR feeds DSR, OUT1 feeds RI and OUT2 feeds DCD. The same status, delta and interrupt rules apply to the looped signals. When using a CTS-gated sequence in loopback, assert the local RTS path or enable receive so the UART can transmit. Reset makes the connector outputs inactive and clears the status observer's delta history.

The link models logic-level pins and status behavior. Runtime qualification remains NOT_RUN.

[Texas Instruments PC16550D datasheet, Modem Control and Modem Status registers](https://media.digikey.com/pdf/Data%20Sheets/Texas%20Instruments%20PDFs/PC16550D.pdf#page=24)
