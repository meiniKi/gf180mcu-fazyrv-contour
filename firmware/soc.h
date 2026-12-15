
#include "types.h"

#define ADR_ROM     ((volatile uint32_t*)(0x00000000))
#define ADR_PSRAM   ((volatile uint32_t*)(0x10000000))
#define ADR_RAM     ((volatile uint32_t*)(0x20000000))
#define ADR_UART    ((volatile uint32_t*)(0x30000000))
#define ADR_SPI     ((volatile uint32_t*)(0x40000000))
#define ADR_CSR     ((volatile uint32_t*)(0x50000000))

// CSRs (word offsets)
#define GPI         (*(ADR_CSR+0UL))
#define GPO         (*(ADR_CSR+1UL))
#define GPEN        (*(ADR_CSR+2UL))
#define GPCS        (*(ADR_CSR+3UL))
#define GPSL        (*(ADR_CSR+4UL))
#define GPPU        (*(ADR_CSR+5UL))
#define GPPD        (*(ADR_CSR+6UL))
#define IRQS        (*(ADR_CSR+7UL))

#define IRQS_UART   (1UL << 0)
#define IRQS_SPI    (1UL << 1)
#define IRQS_TIMER  (1UL << 2)   // pending flag of i_frv_1csr, write 1 to clear
#define IRQS_EXT    (1UL << 3)
#define IRQS_TIME   (1UL << 4)   // set every TIME_DIV cycles, write 1 to clear

#define TIME_LO     (*(ADR_CSR+8UL))
#define TIME_HI     (*(ADR_CSR+9UL))
#define TIME_DIV    (*(ADR_CSR+10UL)) // tick period in cycles, 0: no tick

// 64-bit time: read HI, LO, HI and retry if HI changed in between
static inline uint64_t time(void)
{
  uint32_t hi, lo;
  do {
    hi = TIME_HI;
    lo = TIME_LO;
  } while (hi != TIME_HI);
  return ((uint64_t)hi << 32) | lo;
}

// EF_PSRAM_CTRL configuration registers (0x1080_0000 + offset)
#define PSRAM_CFG(off)        (*(volatile uint32_t*)(0x10800000UL + (off)))
#define PSRAM_RD_CMD          PSRAM_CFG(0x0100UL)
#define PSRAM_WR_CMD          PSRAM_CFG(0x0200UL)
#define PSRAM_EQPI_CMD        PSRAM_CFG(0x0400UL)
#define PSRAM_XQPI_CMD        PSRAM_CFG(0x0800UL)
#define PSRAM_WAIT_STATES     PSRAM_CFG(0x1000UL)
#define PSRAM_MODE            PSRAM_CFG(0x2000UL)   // {qpi, qspi}
#define PSRAM_ENTER_QPI       PSRAM_CFG(0x4000UL)
#define PSRAM_EXIT_QPI        PSRAM_CFG(0x8000UL)

// EF_SPI registers (word offsets)
#define EF_SPI_RXDATA_OFFSET  0
#define EF_SPI_TXDATA_OFFSET  1
#define EF_SPI_CFG_OFFSET     2
#define EF_SPI_CTRL_OFFSET    3
#define EF_SPI_PR_OFFSET      4
#define EF_SPI_STATUS_OFFSET  5
#define EF_SPI_GCLK_OFFSET    16324
