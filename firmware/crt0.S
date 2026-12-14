# crt0.S  start-up code: set the stack pointer, clear .bss, call main, then stop
    .section .text.start
    .globl _start
_start:
    la   sp, _stack_top
    la   t0, _bss_start
    la   t1, _bss_end
1:  bgeu t0, t1, 2f
    sw   zero, 0(t0)
    addi t0, t0, 4
    j    1b
2:  call main
    li   t0, 0x1000F000          # SIMCTRL: tell the testbench that main has returned
    sw   a0, 0(t0)
3:  j    3b
