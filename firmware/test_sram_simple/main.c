
#include "../types.h"
#include "../soc.h"

// PSRAM in the reset configuration of EF_PSRAM_CTRL (SPI, 0x03/0x02)

void main(void)
{
  // Set GPIO to ouput
  GPEN = 0x3FF;
  GPO = 0;

  // On-chip RAM: 1024 words, stack at the top (0x20000FF0)

  *(ADR_PSRAM+10UL)   = 0xFF00FF00;
  *(ADR_PSRAM+511UL)  = 0xA523AAAD;
  *(ADR_PSRAM+512UL)  = 0xCAFECAFE;
  *(ADR_PSRAM+1023UL) = 0x12345678;
  *(ADR_PSRAM+1024UL) = 0x871A2192;

  *(ADR_RAM+10UL)     = 0x8127122D;
  *(ADR_RAM+255UL)    = 0x238913DE;
  *(ADR_RAM+256UL)    = 0xDEEDAADE;
  *(ADR_RAM+511UL)    = 0x23723721;
  *(ADR_RAM+512UL)    = 0xABCD1234;

  if (*(ADR_PSRAM+10UL)   != 0xFF00FF00) { GPO = 4; goto done; };
  if (*(ADR_PSRAM+511UL)  != 0xA523AAAD) { GPO = 4; goto done; };
  if (*(ADR_PSRAM+512UL)  != 0xCAFECAFE) { GPO = 4; goto done; };
  if (*(ADR_PSRAM+1023UL) != 0x12345678) { GPO = 4; goto done; };
  if (*(ADR_PSRAM+1024UL) != 0x871A2192) { GPO = 4; goto done; };

  if (*(ADR_RAM+10UL)     != 0x8127122D) { GPO = 4; goto done; };
  if (*(ADR_RAM+255UL)    != 0x238913DE) { GPO = 4; goto done; };
  if (*(ADR_RAM+256UL)    != 0xDEEDAADE) { GPO = 4; goto done; };
  if (*(ADR_RAM+511UL)    != 0x23723721) { GPO = 4; goto done; };
  if (*(ADR_RAM+512UL)    != 0xABCD1234) { GPO = 4; goto done; };

  GPO = 5;

done:
  while (1);

}
