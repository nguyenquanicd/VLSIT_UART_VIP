// Expected constructor values only. No DUT behavior.
class uart_counterpart;
  static function bit matches(input uart_item item);
    return {item.data, item.parity_en, item.odd, item.two_stop, item.divisor} === 23'd2785296;
  endfunction
endclass
