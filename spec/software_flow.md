# UART software flow control

Use uart_xon_duplex_seq or uart_if.xon_duplex when the peer can pause a transmitter using in-band characters. The existing flow_duplex task keeps its hardware-only behavior. XON defaults to 11h and XOFF to 13h on the sequence, responder and monitor. Explicitly supply both codes to the direct interface task. Configure distinct values that fit both character widths. The selected codes are reserved across the link. A data word with bit 8 set does not match an eight-bit control code. If the application needs to transmit a reserved byte as data, provide escaping at the application layer.

## Combining the two flow-control mechanisms

Use the wiring in [hardware flow control](flow_control.md). This example assumes a 10 ns clock. Call configure_link before the responder starts. Run an independent consumer of peer.take_rx during send_stream. Leave enough space above the high mark for data already being serialized while the peer sends XOFF. In this example drain the FIFO to three or fewer entries to allow the source to resume.

~~~systemverilog
  import uart_vip_pkg::*;
  function automatic void configure_link(virtual uart_responder_if peer);
    if(!peer.configure_fifo(16,10,3) || !peer.configure_xon()) $fatal(1,"UART configuration");
    peer.flow_control=1; peer.period_ns=160;
  endfunction
  task automatic send_stream(uart_agent agent);
    uart_xon_duplex_seq seq=new();
    seq.command.p_tx_ticks=16; seq.command.p_rx_ticks=16;
    seq.command.p_tx_bits=8; seq.command.p_rx_bits=8;
    seq.command.p_tx_stop_halves=2; seq.command.p_rx_stop_halves=2;
    seq.command.p_xon=8'h11; seq.command.p_xoff=8'h13;
    seq.command.p_hardware_flow=1;
    seq.command.p_wait_budget=5000; seq.command.p_tail_ticks=180;
    repeat(24) seq.command.p_outgoing.push_back(8'h55);
    seq.start(agent.sequencer);
  endtask
~~~

## Active service

* Supply both RX and TX formats when sending. The service listens while sending even when p_rx_count is zero. RX-only operation uses an empty outgoing queue and a positive minimum receive count. The format rules match flow_duplex including half stops.
* A valid XOFF pauses the next data character. A valid XON resumes it. Both appear in p_controls in arrival order. Other frames, including damaged control characters, appear in p_incoming with matching p_errors. The requested count excludes recognized controls. Extra data received during transmission or drain is retained.
* Explicit controls at the head of p_outgoing may transmit during a software pause. They do not jump over earlier queued data. Set p_hardware_flow to also require active-low CTS for each character, including controls. RTS grants reception throughout the service unless continuous reception applies its FIFO watermarks.
* p_wait_budget bounds each wait for transmit permission and separately bounds the final receive and drain interval. p_tail_ticks sets the minimum consecutive idle samples after transmission and receipt of the requested data. Choose a tail covering the peer response delay. The service finishes an already detected frame within the remaining budget. The driver watchdog must cover the entire operation.
* p_sent includes outgoing control characters. p_paused_ticks counts data wait ticks under XOFF. Status values are 0 success, 1 invalid parameters, 2 character error, 3 permission timeout, 4 receive or drain timeout and 5 direct-task reset. The UVM driver can abort a service on reset or watchdog expiry.
* xon_paused persists between calls until reset or a received XON. Enable continuous reception to listen between duplex calls. Without it, only the running duplex service listens. For independent sessions with an agreed idle state, clear xon_paused between calls.

## Responder

configure_xon enables software flow control. Configure the character formats first. With no FIFO, the peer still obeys incoming controls. With configure_fifo, occupancy at the high mark requests XOFF and occupancy at the low mark requests XON. The serializer prioritizes pending transitions over payload. Changes cancel each other if the FIFO drains before the pause is sent. Controls bypass software pause. Hardware flow_control still gates transmission. A blocked automatic transition remains pending after a CTS timeout. A blocked ordinary reply expires according to cts_timeout_ns. Reset clears the pause state and the FIFO.

Valid incoming controls are published with meta bit 2 set. Bit 3 indicates XOFF. They bypass address filtering, keyed replies, the application FIFO and the mirror. Malformed frames do not change pause state. xon_seen, xoff_seen, xon_sent and xoff_sent count recognized inputs and automatically transmitted transitions.

## Passive observation

Set uart_cfg.monitor_xon before build and match xon and xoff to the two endpoints. uart_transfer.software_control marks a recognized control and stop_request distinguishes XOFF. paused_at_start reports the last observed software pause for the current direction at the start of a character. The monitor preserves control frames in its analysis stream. It tracks the link independently of the active service.

Runtime qualification remains pending.

## Continuous reception

See [continuous UART reception](continuous_rx.md) for persistent XON/XOFF state, timestamped readback and FIFO watermarks between calls.

## UART sampling

See [three-sample reception](sampling.md) for clocked and real-time voting, error handling and disagreement counters.

## Automatic software flow control

See [automatic flow control](automatic_flow.md) for watermark-driven XON and XOFF, queued transmission, optional CTS gating and graceful shutdown.

## Automatic payload release

See [Schedule UART payload release under automatic flow control](auto_release.md). Runtime qualification remains NOT_RUN.
