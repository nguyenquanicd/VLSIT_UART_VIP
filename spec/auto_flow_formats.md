# Mixing payload formats under automatic flow control

Start continuous capture and automatic flow control as described in [automatic flow](automatic_flow.md). On uart_enqueue_auto_flow_seq supply p_formats alongside p_outgoing. The direct interface accepts formats after status. Each format specifies ticks per bit, width, parity and stop duration in half bits. Use an empty format queue for the startup format or supply exactly one format per payload word.

The batch is accepted only if every format and value is valid and the complete batch fits. The payload width can be five through nine bits. Reserved XON and XOFF values are rejected as payload. The queue keeps each word and its format together from admission through transmission, including pauses and CTS stalls. Automatic control characters use the startup format and can preempt payload at character boundaries.

The receiver must know the actual order of formats, including any interleaved control characters. The format changes are local configuration and do not add framing metadata to the UART line. The example queues 8E1, 7O1.5 and 9N2 under an existing automatic flow session.

~~~systemverilog
  import uart_vip_pkg::*;
  task automatic example(uart_agent agent);
    uart_enqueue_auto_flow_seq seq=new();
    seq.command.p_outgoing='{32'h55,32'h39,32'h180};
    seq.command.p_formats='{ '{16,8,1,2}, '{24,7,2,3}, '{16,9,0,4} };
    seq.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Continuous receive formats

See [Capture changing UART character formats during continuous flow control](capture_formats.md). Runtime qualification remains NOT_RUN.

## Automatic payload release

See [Schedule UART payload release under automatic flow control](auto_release.md). Runtime qualification remains NOT_RUN.

## BREAK and idle timing in automatic flow mode

See [UART BREAK and idle timing in automatic flow mode](auto_flow_break.md). Runtime qualification remains NOT_RUN.
