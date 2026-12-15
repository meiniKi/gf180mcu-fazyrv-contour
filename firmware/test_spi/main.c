
#include "../soc.h"

// EF_SPI: send 0x1D with CS asserted, the testbench loops sdo back to sdi

void main(void)
{
  // Set GPIO to ouput
  GPEN = 0x3FF;
  GPO = 0;

  // Enable clock
  *(ADR_SPI + EF_SPI_GCLK_OFFSET) = 0x1UL;

  // CPHA 0, CPOL 0
  *(ADR_SPI + EF_SPI_CFG_OFFSET) = 0x00UL;

  // Prescaler 10
  *(ADR_SPI + EF_SPI_PR_OFFSET) = 10UL;

  // Peripheral select (CS low), enable, rx enable
  *(ADR_SPI + EF_SPI_CTRL_OFFSET) = 0x07UL;

  // send
  *(ADR_SPI + EF_SPI_TXDATA_OFFSET) = 0x1D;

  // wait until a byte has been received (status: rx_empty == 0)
  while (1)
  {
    uint32_t v = *(ADR_SPI + EF_SPI_STATUS_OFFSET);
    if ((v & (1<<2)) == 0)
      break;
  }

  uint32_t rx = *(ADR_SPI + EF_SPI_RXDATA_OFFSET) & 0xFFUL;

  // CS high: ends the frame
  *(ADR_SPI + EF_SPI_CTRL_OFFSET) = 0x00UL;

  if (rx == 0x1D)
    GPO = 1;
  else
    GPO = 2;

  while(1);
}
