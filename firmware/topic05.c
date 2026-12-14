#define REG32(addr) (*(volatile unsigned *)(addr))
#define GPIO_LED REG32(0x10000000u)
#define GPIO_SW  REG32(0x10000004u)
#define TOPIC(offset) REG32(0x10004000u + (offset))
#define TIMER_CTRL TOPIC(0x00)
#define TIMER_PSC TOPIC(0x04)
#define TIMER_LOAD TOPIC(0x08)
#define PWM_CTRL TOPIC(0x28)
#define PWM_PERIOD TOPIC(0x30)
#define PWM_DUTY0 TOPIC(0x34)
#define PENDING TOPIC(0x48)
#define TIMER_EVENT 1u
#define KEY_EVENT (1u << 5)
#define AUTO_LED (1u << 15)

static unsigned manual_duty(void) { return (GPIO_SW & 1u) ? 75u : 25u; }

static void show_duty(unsigned duty, unsigned mode_led) {
    PWM_DUTY0 = duty;
    GPIO_LED = mode_led | PWM_DUTY0;
}

int main(void) {
    if (TOPIC(0x54) != 0x54494d31u) {
        GPIO_LED = 0xdead;
        for (;;) {}
    }
    TIMER_PSC = 1999;
    TIMER_LOAD = 999;  // 2,000,000 clocks = 40 ms at 50 MHz
    PWM_PERIOD = 100;
    unsigned duty = manual_duty();
    unsigned automatic = 0, rising = 1;
    show_duty(duty, 0);
    PWM_CTRL = 1;
    for (;;) {
        unsigned events = PENDING;
        if (events & KEY_EVENT) {
            TIMER_CTRL = 4; // stop and clear the timer counter
            PENDING = KEY_EVENT | TIMER_EVENT;
            automatic ^= 1u;
            rising = 1;
            duty = automatic ? 0u : manual_duty();
            show_duty(duty, automatic ? AUTO_LED : 0u);
            if (automatic) TIMER_CTRL = 1;
        } else if (automatic && (events & TIMER_EVENT)) {
            PENDING = TIMER_EVENT;
            if (duty == 100) rising = 0;
            if (duty == 0) rising = 1;
            duty = rising ? duty + 5 : duty - 5;
            show_duty(duty, AUTO_LED);
        } else if (!automatic) {
            unsigned selected = manual_duty();
            if (selected != duty) {
                duty = selected;
                show_duty(duty, 0);
            }
        }
    }
}
