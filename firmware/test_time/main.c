#include "../types.h"
#include "../soc.h"

// Time test
//
// gpio[7:0] outputs:
//   [0]    toggles on every time tick (TIME_DIV = DIV)
//   [4]    all checks passed, toggling
//   [5]    waiting for the bench to preset the counter
//   [7]    error, code in [3:1]
// gpio[9:8] inputs from the bench:
//   [8]    counter preset done
//   [9]    skip the counter value checks (gate level: the counter has no reset there)

#define DIV 3000UL

static void fail(uint32_t code)
{
  GPO = 0x80 | (code << 1);
  while (1);
}

void main(void)
{
  GPEN = 0x0FF;
  GPO  = 0;

  if (!(GPI & 0x200)) {
    // the counter runs
    uint64_t a = time();
    uint64_t b = time();
    if (!(b > a)) fail(1);

    // carry from LO to HI: the bench presets the counter just below a carry
    GPO = 0x20;
    while (!(GPI & 0x100));
    uint64_t prev = time();
    uint32_t h0   = (uint32_t)(prev >> 32);
    while (1) {
      uint64_t now = time();
      if (!(now > prev)) fail(2);
      prev = now;
      if ((uint32_t)(now >> 32) != h0) break;
    }
    if ((uint32_t)(prev >> 32) != h0 + 1) fail(3);
    GPO = 0;
  }

  // divider 0: no tick
  IRQS = IRQS_TIME | IRQS_TIMER;
  for (volatile uint32_t i = 0; i < 50; i++);
  if (IRQS & IRQS_TIME) fail(4);

  // divider set: ticks set the time flag and the pending interrupt
  TIME_DIV = DIV;
  if (TIME_DIV != DIV) fail(5);
  while (!(IRQS & IRQS_TIME));
  if (!(IRQS & IRQS_TIMER)) fail(6);
  IRQS = IRQS_TIME | IRQS_TIMER;
  if (IRQS & (IRQS_TIME | IRQS_TIMER)) fail(7);

  uint32_t n = 0;
  GPO = 0x10;
  while (1) {
    while (!(IRQS & IRQS_TIME));
    IRQS = IRQS_TIME | IRQS_TIMER;
    n++;
    GPO = 0x10 | (n & 1);
  }
}
