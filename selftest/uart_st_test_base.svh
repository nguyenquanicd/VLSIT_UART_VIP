class uart_st_test_base;
  static function void check_defaults();
    uart_item item=new();
    if (!uart_counterpart::matches(item)) $fatal(1,"Default request changed");
  endfunction
endclass
