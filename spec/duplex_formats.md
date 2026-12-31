# Bidirectional format changes during a UART stream

Use uart_chk_pkg::format_t in the order ticks per bit, data width, parity and stop duration in half bits. The [controller](character_stream.md) supports five through nine data bits. Responder and monitor schedules allow one through 32. Parity 0 through 4 selects none, even, odd, mark or space. Stop durations 2, 3 and 4 select one, one and a half and two bits. Use at least two ticks per bit, eight for voting, and an even count of at least four for fractional stops.

Set peer.vif.reference_ns to the reference clock period in ns before queuing formats. Keep it stable during traffic. Match the live monitor configuration and connect the peer in both directions.

* Queue controller TX formats with peer.queue_format(fmt) and cfg.queue_format(0,fmt). A rejected start bit leaves the format pending. An accepted start consumes one entry even on parity or framing error, address filtering or a software control character. The responder records sampled_format and sampled_period_ns. A zero sampled tick count denotes fixed or trained real-time timing. Multidrop requires nine bits. XON and XOFF must fit the width when enabled.
* Attach reply_formats to a keyed or posted packet, one entry per payload word. Data fault injection follows the individual character format. Automatic flow control characters and an optional reply BREAK prefix use default TX timing. Queue the actual observed order separately with cfg.queue_format(1,fmt). The passive monitor receives geometry only and samples both pins independently.
* For concurrent reception set p_rx_formats to the expected reply schedule, p_rx_count to its size and p_start_budget to the per-character search budget. The equivalent extra argument to character_stream is optional and follows status. An empty queue preserves the original fixed RX settings.
* A received BREAK consumes a format for the low interval. Schedule that entry before the following character on both receiver and monitor. With retrain_on_break the responder measures the training word separately using the configured training shape. Queue the training character on the monitor only. Subsequent scheduled ticks take precedence over the trained period until the FIFO empties.
* Set flush_on_reset at the peer and flush_formats_on_reset on the monitor to discard queued schedules during reset. Requeue after reset or lost synchronization. Timed-out and discarded transmissions may require realignment. Keep the continuous listener disabled when using the bounded RX window.

The example uses a 125 ns reference clock. The host sends 8E1, 7O1.5 and 9N2. The first word triggers two replies using the latter two formats.

~~~systemverilog
  import uart_vip_pkg::*;
  task automatic example(uart_agent agent,uart_cfg cfg,uart_responder peer);
    uart_character_stream_seq seq=new();
    uart_responder_pkg::packet reply=new();
    uart_chk_pkg::format_t formats[$];
    formats.push_back('{8,8,1,2});
    formats.push_back('{12,7,2,3});
    formats.push_back('{10,9,0,4});
    peer.vif.reference_ns=125.0;
    foreach(formats[i]) begin
      if(!peer.queue_format(formats[i]) || !cfg.queue_format(0,formats[i])) return;
      seq.command.p_periods.push_back(formats[i].ticks);
      seq.command.p_widths.push_back(formats[i].width);
      seq.command.p_parities.push_back(formats[i].parity);
      seq.command.p_stop_halves.push_back(formats[i].halves);
    end
    seq.command.p_outgoing='{32'h55,32'h35,32'h101};
    reply.data='{32'h42,32'h100};
    reply.reply_formats.push_back(formats[1]);
    reply.reply_formats.push_back(formats[2]);
    foreach(reply.reply_formats[i])
      if(!cfg.queue_format(1,reply.reply_formats[i])) return;
    seq.command.p_rx_formats=reply.reply_formats;
    seq.command.p_rx_count=2;
    seq.command.p_start_budget=1024;
    peer.post_key('h55,reply);
    seq.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Mixed formats under automatic flow control

See [Queue per character UART formats with automatic flow control](auto_flow_formats.md). Runtime qualification remains NOT_RUN.

## Continuous receive formats

See [Capture changing UART character formats during continuous flow control](capture_formats.md). Runtime qualification remains NOT_RUN.

## Duplex with continuous capture

See [Reuse continuous UART reception during hardware flow duplex](hardware_capture.md). Runtime qualification remains NOT_RUN.
