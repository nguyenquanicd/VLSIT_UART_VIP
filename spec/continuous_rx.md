# Continuous UART reception

Enable this optional mode to hear XON and XOFF between sequence items. An interface process samples RX independently of the active driver. It can finish a character that started in a previous sequence. The driver does not need to hold a sequencer grant to keep listening. Keep the reference clock and UVM run phase alive.

## Service sequence

Start with RX idle high and reset released. Each command below also has a direct uart_if task with the uart_ prefix and _seq suffix removed. Use one owner for configuration and consumption. A stopped receiver needs a new start after reset.

~~~systemverilog
  import uart_vip_pkg::*;
  task automatic listen(uart_agent agent);
    uart_start_xon_capture_seq arm=new();
    uart_send_xon_capture_seq sender=new();
    uart_read_xon_capture_seq readback=new();
    uart_stop_xon_capture_seq stop_seq=new();
    arm.command.p_rx_bits=8; arm.command.p_rx_ticks=16;
    arm.command.p_rx_stop_halves=2;
    arm.command.p_depth=32; arm.command.p_high_mark=24; arm.command.p_low_mark=8;
    arm.start(agent.sequencer);
    if(arm.command.p_status) return;
    sender.command.p_tx_ticks=16; sender.command.p_tx_bits=8;
    sender.command.p_tx_stop_halves=2; sender.command.p_wait_budget=2000;
    sender.command.p_outgoing='{32'h41,32'h42};
    sender.start(agent.sequencer);
    readback.command.p_minimum=1;
    readback.command.p_wait_budget=4000;
    readback.start(agent.sequencer);
    foreach(readback.command.p_values[i])
      $display("tick %0d value %h flags %h",readback.command.p_stamps[i],
               readback.command.p_values[i],readback.command.p_flags[i]);
    stop_seq.start(agent.sequencer);
    if(stop_seq.command.p_status==7) $display("Receiver still active");
  endtask
~~~

* uart_start_xon_capture_seq sets the receive format, FIFO depth and RTS watermarks. Set 0 <= low_mark < high_mark <= depth. Use the [software flow](software_flow.md) character formats. XON and XOFF default to 11h and 13h on the sequence. A second start is rejected. To change formats, quiesce the peer, drain the queue, stop and start again.
* uart_send_xon_capture_seq sends without consuming the receive history. The transmitter honors incoming software pause and optionally active-low CTS at each character boundary. The sent and paused_ticks fields count completed transmissions and software stalls. Use wait_budget for each wait. Data sent by the peer during this time remains available for readback.
* uart_read_xon_capture_seq waits up to wait_budget reference ticks for minimum records. Use zero minimum to poll. Keep minimum at or below high_mark so RTS cannot prevent reaching it. Set maximum to zero to drain all available records or choose a batch size at least equal to minimum. A timed-out read returns available records. Inspect p_values, p_flags and p_stamps in parallel. Flags bits 0, 1 and 2 indicate parity, framing and unknown data errors. Bit 8 marks a valid control. Stamps count completed positive clock edges before the final sample. p_paused is the current state, which may be newer than a partial batch.
* uart_stop_xon_capture_seq normally refuses to stop with a low or unknown RX, an incomplete character, unread data or unreported loss. Set p_discard to force release and clear state. Reset also stops reception, discards history, clears pause and deasserts RTS. Capture does not delay the end of a UVM phase.

## Idle line events

Set `p_detect_idle=1` on `uart_start_xon_capture_seq`, or set the trailing `detect_idle` argument on `start_xon_capture`. After a valid received character, the listener reports one idle event if RX stays sampled high through the remaining stop interval and for one full character time. It uses the last character's actual divisor, width, parity and stop format, including formats from the receive schedule. A low or unknown sample cancels the pending event. Initial line idle does not report an event, and a continuing gap reports only once.

Call `vif.get_xon_idle(count, stamp)` to read the number reported since the listener started and the reference-clock timestamp of the most recent event. This query does not drain the receive FIFO. History overflow, address filtering and XON/XOFF classification do not suppress line idle events. Starting, stopping or resetting the listener clears the count and last timestamp.

[STM32G0 HAL receive-to-idle semantics](https://www.st.com/resource/en/user_manual/um2319-description-of-stm32g0-hal-and-lowlayer-drivers-stmicroelectronics.pdf#page=868)

## Backpressure and loss

RTS deasserts at the high mark and asserts again at or below the low mark. Leave margin for in-flight data. By default watermarks drive RTS only. Enable start_auto_flow to send control characters automatically or send them explicitly in manual mode. A full FIFO retains the earliest records and drops new entries. Valid controls still update pause state when dropped. p_lost reports the number dropped since the last readback and clears that count. Allow enough FIFO space for controls as well as ordinary data. When the peer respects RTS, allow room for XON during long sends or use the duplex consumer.

Status 0 indicates success, 1 a configuration or state error, 2 a damaged received character, 3 a transmit permission timeout, 4 a receive timeout, 5 reset in a direct call, 6 lost records and 7 a busy stop. Loss takes precedence over receive timeout or character errors on readback. Inspect individual flags even after an error. The UVM driver has its own watchdog and reset completion status.

## Combining with duplex calls

uart_xon_duplex_seq uses the same running receiver if the receive format and control values match. It drains existing records and new arrivals, separating controls from data. A zero tail interval permits returning during a frame. That frame stays with the receiver and can be read on the next call. Duplex consumption omits timestamps and leaves the loss counter for explicit readback. Do not run another queue consumer concurrently. The hardware-only flow_duplex command can reuse an active continuous receiver when explicitly enabled. Legacy raw transmit calls do not enforce software pause.

Source implementation only. Runtime qualification remains pending.

## UART sampling

See [three-sample reception](sampling.md) for clocked and real-time voting, error handling and disagreement counters.

## Automatic software flow control

See [automatic flow control](automatic_flow.md) for watermark-driven XON and XOFF, queued transmission, optional CTS gating and graceful shutdown.

## Continuous receive formats

See [Capture changing UART character formats during continuous flow control](capture_formats.md). Runtime qualification remains NOT_RUN.

## Duplex with continuous capture

See [Reuse continuous UART reception during hardware flow duplex](hardware_capture.md). Runtime qualification remains NOT_RUN.

## Multidrop continuous capture

See [Filter nine bit multidrop addresses during continuous UART capture](multidrop_capture.md). Runtime qualification remains NOT_RUN.
