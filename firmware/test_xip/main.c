
#include "../types.h"
#include "../soc.h"

void main(void)
{
  // Set GPIO to ouput
  GPEN = 0x3FF;
  GPO = 0;

  // Data reads through the XIP cache: values from start.S that we know

  if (*(ADR_ROM+0UL)  != 0x00000013) { GPO = 4; goto done; };   // nop
  if (*(ADR_ROM+10UL) != 0x00000013) { GPO = 4; goto done; };   // nop
  if (*(ADR_ROM+28UL) != 0x00000093) { GPO = 4; goto done; };   // addi x1, zero, 0
  if (*(ADR_ROM+36UL) != 0x00000493) { GPO = 4; goto done; };   // addi x9, zero, 0

  GPO = 5;

done:
  while (1);

}
