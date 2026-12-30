# Three-sample UART reception

Single-sample operation remains the default. Select voting before starting traffic. Configure each receiver separately. In this example the manager transmits at 16 reference clocks per bit and receives at eight. The responder measures time in ns. Set its period_ns and tx_period_ns to the actual inbound and outbound bit periods. The example only selects sampling.

~~~systemverilog
  import uart_vip_pkg::*;
  function automatic void set_sampling(virtual uart_if bus,
      virtual uart_responder_if peer,uart_cfg cfg);
    bus.majority_rx=1;
    peer.vote_divisor=16;
    cfg.monitor_divisor=16;
    cfg.separate_rx_format=1; cfg.rx_divisor=8;
    cfg.majority_tx=1; cfg.majority_rx=1;
  endfunction
~~~

| Receiver | Setting | Timing |
| --- | --- | --- |
| uart_if block, duplex, hardware and software flow control, continuous capture | majority_rx | Receive divisor at least eight |
| uart_responder_if listening to TX | vote_divisor | Zero disables voting. Otherwise use at least eight and a spacing of at least 1 ps |
| uart_monitor | uart_cfg majority_tx and majority_rx | Enable independently. Use at least eight ticks per bit for each enabled direction |

## Decisions

Each start, data, parity and stop decision uses three levels. The middle sample is at the normal decision time. On clocked paths the outer samples are one reference cycle earlier and later. The responder spaces samples by period_ns divided by vote_divisor after any autobaud training. The measurement of the training edge itself remains unchanged.

The receiver waits for the late sample and compensates on the next bit. For 1.5 stop bits the last decision is centered three quarters of a bit after the first stop center. Use the existing even-divisor rule. Include the extra start tick in the start deadline. Continuous FIFO timestamps record the decision after the late sample.

A matching pair of known levels determines the result even with one disagreeing or unknown sample. Without a known pair the result is X. An unresolved start is rejected. Unresolved data, parity or stop bits follow the existing error reporting paths. Only clean decoded control words can change software flow state. A corrected sample does not by itself create a parity or framing error. Break detection in the passive monitor still tracks the raw low interval.

Read noisy_samples on each interface or noisy_samples[0] for TX and [1] for RX in the monitor. The counters accumulate decisions with nonidentical observations, including rejected starts. They do not count every glitch between observations. Keep settings fixed until capture stops and the current character has finished. Functional qualification is pending.
