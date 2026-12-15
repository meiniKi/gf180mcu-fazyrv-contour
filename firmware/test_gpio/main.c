
#include "../soc.h"

// gpio[7:0] are outputs, gpio[9:8] are inputs with pull-ups.
// The firmware mirrors gpio[9:8] to gpio[1:0] and sets gpio[4] as alive flag.

void main(void)
{
  GPPU = 0x300;
  GPPD = 0x0FF;   // GPPD resets to 0x3FF; PU and PD both set means no pull
  GPCS = 0x300;   // Schmitt trigger on the inputs
  GPEN = 0x0FF;

  while(1)
  {
    uint32_t g = GPI;
    GPO = ((g >> 8) & 0x3UL) | 0x10UL;
  }
}
