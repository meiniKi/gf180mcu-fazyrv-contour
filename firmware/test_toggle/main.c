
#include "../soc.h"

void main(void)
{
  // Set GPIO to ouput
  GPEN = 0x3FF;

  while(1)
  {
    GPO = 0x3FF;
    GPO = 0x000;
  }
}
