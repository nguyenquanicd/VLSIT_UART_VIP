# UART controller character streams

Use uart_if.character_stream or uart_character_stream_seq. A single driver grant covers all TX characters and the optional concurrent RX window. Configure a reference clock, idle input levels and a driver watchdog long enough for both directions.

Enable [RS-485 direction timing](rs485_direction.md) on the interface to drive a shared half-duplex link.

## BREAK and retraining example

With a 125 ns reference period the example uses 1000 ns bits and starts with a 14-bit BREAK. With the [example responder](break_faults.md), the first 55h trains the receiver after release. The second 55h requests a keyed response. The last character has inverted parity. The RX window starts before transmission and retains error flags from the responder's three fault-injected words.

```systemverilog
  import uart_vip_pkg::*;
  task automatic retrain(uart_agent agent);
    uart_character_stream_seq seq;
    seq=new();
    seq.command.p_outgoing='{32'h55,32'h55,32'h2a};
    seq.command.p_periods='{8,8,8};
    seq.command.p_widths='{8,8,8};
    seq.command.p_parities='{1,1,1};
    seq.command.p_stop_halves='{2,2,2};
    seq.command.p_break_ticks='{112,0,0};
    seq.command.p_idle_ticks='{8,0,0};
    seq.command.p_faults='{0,0,1};
    seq.command.p_flip_data='{0,0,0};
    seq.command.p_rx_ticks=8;
    seq.command.p_rx_bits=8;
    seq.command.p_rx_parity=1;
    seq.command.p_rx_stop_halves=2;
    seq.command.p_rx_count=3;
    seq.command.p_start_budget=1024;
    seq.start(agent.sequencer);
  endtask

## Transmission

The interface task uses the same argument names without the p_ prefix. Supply one periods, widths, parities and stop_halves entry per outgoing word. Periods count reference ticks per bit, minimum two. Widths range from five through nine. Parity values 0 through 4 select none, even, odd, mark and space. Stop lengths of 2, 3 and 4 half bits select one, one and a half and two bit periods. A fractional stop requires an even period.

break_ticks, idle_ticks, faults and flip_data may be empty or have one entry per word. Positive break_ticks drives low for that many reference ticks followed by one mark bit before the character. idle_ticks adds a gap after the stop interval. A baud change can use a BREAK duration based on the previous rate and a training word at the new rate. Configure the peer's format accordingly.

flip_data XORs the transmitted data after parity calculation. Fault bits 0 through 3 respectively invert parity, force the first stop low, force the second whole stop low and force the fractional stop low. Request only symbols present in that character. A forced final low adds a mark bit before the next character. Invalid geometry or out-of-width data rejects the entire stream before driving.

## Flow and results

use_cts checks active-low CTS. honor_pause additionally requires a running [continuous receiver](continuous_rx.md) and observes its XON/XOFF state. Set rx_count to zero with this listener. It keeps ownership of RX and RTS. Automatic transmission must be stopped. cts_budget limits the combined wait before each character and its optional BREAK prefix. cts_waits records actual waits including a final timed-out attempt. A started prefix and character finish together.

Without a listener, set rx_count and independent RX timing to collect responses concurrently. start_budget applies separately to each start search. incoming and errors retain completed words. Error bits 0, 1 and 2 identify parity, stop and unknown data. sent counts completed TX characters. A failure in one direction leaves the other running until completion or its deadline.

Status 0 indicates completion, 1 invalid settings or ownership, 2 receive error, 3 CTS timeout, 4 receive start timeout, 5 software pause timeout and 6 reset. Inspect tx_status and rx_status separately. Reset takes priority, then TX errors, then RX errors. Check the UVM completion for an outer abort or automatic transmitter conflict before consuming outputs.

Runtime qualification remains NOT_RUN.

## Duplex formats

See [Schedule UART character formats independently in both directions](duplex_formats.md). Runtime qualification remains NOT_RUN.
