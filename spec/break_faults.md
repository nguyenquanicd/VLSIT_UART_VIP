# UART BREAK reception and reply faults

Configure uart_responder_if before serve(). Both detect_break and fault_enable default to zero. The example registers a three-character response to a clean 55h request.

```systemverilog
  logic clk,rst_n,tx,rx,cts_n,rts_n;
  uart_responder_if peer(clk,rst_n,tx,cts_n,rx,rts_n);
  initial begin
    uart_responder_pkg::packet reply;
    reply=new();
    peer.bits_per_word=8;
    peer.parity=1;
    peer.period_ns=1000;
    peer.detect_break=1;
    peer.break_min_bits=12;
    peer.retrain_on_break=1;
    peer.fault_enable=1;
    reply.data='{32'h35,32'h42,32'h53};
    reply.side='{32'h1,32'h2,32'h0};
    reply.fault_xor='{32'h0,32'h0,32'h04};
    peer.post_key(64'h55,reply);
    peer.serve();
  end
```

## BREAK reception

The receiver uses the current period after training. A zero-valued character with a failed stop sample is a BREAK candidate. TX must remain continuously low from the start edge for the longer of break_min_bits and one full receive character including start, parity and fractional stop. A high or unknown excursion interrupts the interval. A shorter low follows normal character error handling.

On qualification the responder emits one requests notification with code 0x10, meta bit 4, zero count and empty data. The UVM observed port forwards it. break_start_ns is the start timestamp and break_threshold_ns is the qualifying interval. The final duration is unknown at notification time. breaks_seen counts events. The receiver waits for high before accepting another start. The independent stuck-low deadline still applies.

BREAK clears multidrop address selection even when unaddressed. It bypasses the application FIFO, mirror and character-triggered replies. Existing FIFO entries and flow-control state persist. If retrain_on_break is set, send the configured training word after release. Training consumes that word. BREAK classification operates during character reception, outside the training phase. Reset cancels pending classification.

## Reply faults

Set fault_enable to apply the following per-character controls to queued and keyed replies. Both the ordinary and software flow-control serializers honor these settings. Index zero refers to the first payload character after any BREAK prefix. Missing entries default to zero.

| Field | Action |
| --- | --- |
| fault_xor[i] | XOR selected transmitted data bits after calculating parity from the original word |
| side[i] bit 0 | Invert the parity symbol when present |
| side[i] bit 1 | Force the first whole stop bit low |
| side[i] bit 2 | Force subsequent whole stop bits low |
| side[i] bit 3 | Force the optional final half stop low |

A forced low on the final stop interval adds a high recovery bit for a distinct next start. Combine flags to inject multiple faults. faulted_characters counts payload characters submitted with nonzero controls even if the configured format omits a selected symbol. Automatically generated XON and XOFF bypass these controls. User-queued control characters are payload.

Runtime qualification remains NOT_RUN.

## Controller character streams

See [timed character streams](character_stream.md) for BREAK training, independent character formats, injected faults and RX ownership.

## Duplex formats

See [Schedule UART character formats independently in both directions](duplex_formats.md). Runtime qualification remains NOT_RUN.

## BREAK and idle timing in automatic flow mode

See [UART BREAK and idle timing in automatic flow mode](auto_flow_break.md). Runtime qualification remains NOT_RUN.
