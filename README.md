# RISC-V Control of an APB Timer and PWM on the DE2

<p align="center">
  <img alt="Quartus II 13.0" src="https://img.shields.io/badge/FPGA%20build-Quartus%20II%2013.0-6f42c1">
  <img alt="Icarus Verilog" src="https://img.shields.io/badge/Simulation-Icarus%20Verilog-0075a2">
  <img alt="GTKWave" src="https://img.shields.io/badge/Waveforms-GTKWave-2ea44f">
  <img alt="USB-Blaster" src="https://img.shields.io/badge/Programmer-USB--Blaster-d97706">
</p>

Digital System Design · Topic 05 · Nguyễn Trung Anh (ITITDK22137) and Lê Đoàn Minh Ngọc (ITITDK23023)

An RV32I processor sets the brightness of an LED on the Terasic DE2. In manual mode a switch selects the PWM duty. In automatic mode a hardware timer sets the pace of a repeating fade. The project combines the Lab 11 processor and GPIO with the team's midterm APB timer/PWM peripheral. Firmware replaces the midterm ROM sequencer as the source of peripheral commands.

## Architecture

[![Quartus RTL view inside the RISC-V SoC](docs/soc-core-rtl.png)](docs/soc-core-rtl.png)

*Figure 1. Quartus RTL view inside `soc_top`, showing the RV32I CPU, APB master and Topic 05 timer/PWM peripheral.*

[![Quartus RTL view of the DE2 top level](docs/de2-top-rtl.png)](docs/de2-top-rtl.png)

*Figure 2. Quartus RTL view of `top_de2`, showing the SoC, reset and KEY1 filtering logic, and board I/O.*

```mermaid
flowchart LR
  CPU["RV32I CPU"] --> Decode["Address decoder"]
  Decode --> GPIO["GPIO: switches and red LEDs"]
  Decode --> APB["APB master"]
  APB --> Timer["Topic 05 timer and PWM"]
  Timer --> LED["LEDG0"]
```

[SoC integration](rtl/soc_top.v) · [APB register map](rtl/topic05/apb_timer.v) · [C firmware](firmware/topic05.c) · [DE2 wrapper](board/top_de2.v)

Firmware checks the device ID at 0x10004054, writes the duty at 0x10004034 and reads it back for display on LEDR. In automatic mode it polls the timer overflow flag and clears the event after each step. At 50 MHz the timer overflows every 40 ms. A five-percentage-point change per overflow gives a full brightness cycle of about 1.6 seconds.

## Board demo

| Case | Control | Expected output |
|---|---|---|
| Manual, 25% | Reset with KEY0 and leave SW0 down | LEDG0 at 25% duty; LEDR reads 25 |
| Manual, 75% | Raise SW0 | LEDG0 at 75% duty; LEDR reads 75 |
| Automatic fading | Press and release KEY1 | LEDR15 lights; LEDG0 fades up and down. Press KEY1 again to restore manual mode. |

### Case 1 — Manual PWM at 25%

With SW0 down, LEDR4, LEDR3 and LEDR0 show the duty register readback of 25.

[![DE2 board with manual PWM set to 25%](docs/board-demo/case-1-pwm-25.webp)](docs/board-demo/case-1-pwm-25.webp)

[Second photo of the 25% setting](docs/board-demo/case-1-pwm-25-detail.webp)

### Case 2 — Manual PWM at 75%

With SW0 up, LEDR6, LEDR3, LEDR1 and LEDR0 show the duty register readback of 75.

[![DE2 board with manual PWM set to 75%](docs/board-demo/case-2-pwm-75.webp)](docs/board-demo/case-2-pwm-75.webp)

### Case 3 — Timer-controlled LED fading

After KEY1 is pressed, LEDR15 indicates automatic mode. The video shows LEDG0 changing brightness while the duty readback on the red LEDs changes.

| Hardware photo | Live demo |
| :---: | :---: |
| [![DE2 board with LEDR15 lit in automatic mode](docs/board-demo/case-3-fade.webp)](docs/board-demo/case-3-fade.webp) | [![LEDG0 fades on the DE2 board](docs/board-demo/case-3-fade.gif)](docs/board-demo/case-3-fade.mp4) |

The GIF shows a segment of the board recording. [Watch the full 8.4-second demo (MP4)](docs/board-demo/case-3-fade.mp4).

## Run the regression

From the repository root in WSL/Linux with Icarus Verilog installed:

```bash
bash run_sim.sh
gtkwave sim/topic05.vcd
# For the automatic-mode trace:
gtkwave sim/fade.vcd
```

[![Manual PWM waveform showing SW0, duty readback and PWM0](docs/waveform-manual-pwm.png)](docs/waveform-manual-pwm.png)

*Manual PWM simulation. The duty readback changes from 25 to 75 and back to 25 as SW0 changes.*

[![Timer fade waveform showing KEY1, the automatic-mode indicator and duty readback](docs/waveform-timer-fade.png)](docs/waveform-timer-fade.png)

*Timer-controlled fade simulation. The duty ramps from 0% to 100% and back to 0%. The testbench accelerates the timer.*

The manual test counts PWM high cycles over each 100-clock period. The automatic test exercises the board wrapper, press filtering, both ends of the ramp and the return to manual mode. It shortens the button filter and timer prescaler for simulation.

![PWM duty rises from zero to 100 percent and falls back to zero](docs/timer-fade.png)

The plot shows the duty readback recorded during the accelerated automatic-mode regression. [Manual test results](docs/tb_pwm.log) · [Automatic test results](docs/tb_fade.log)

## Build and program the FPGA

1. Open [topic05_timer_fade.qpf](topic05_timer_fade.qpf) with Quartus II 13.0. Target: Cyclone II EP2C35F672C6.
2. Run **Processing → Start Compilation**. The RAM is initialized from [firmware/topic05.hex](firmware/topic05.hex).
3. In **Tools → Programmer**, select USB-Blaster and JTAG, add output_files/topic05_timer_fade.sof, select Program/Configure and start.
4. Reset with KEY0 and try the three cases above.

## Source tree

| Directory | Contents |
|---|---|
| board | DE2 wrapper, button filtering and clock constraint |
| rtl | RV32I core, memory, GPIO and SoC address decoder |
| rtl/topic05 | APB master, timer, PWM and interrupt controller |
| firmware | C source, assembly startup, linker script and board firmware image |
| sim | Self-checking SystemVerilog tests |
| docs | Simulation evidence |
