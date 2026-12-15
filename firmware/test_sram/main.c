
#include "../types.h"
#include "../soc.h"

// PSRAM in QPI mode (0x0B quad read with 4 wait states, 0x38 quad write)

static void psram_qpi(void)
{
  // Leave QPI first: the PSRAM keeps its mode over a reset of this chip
  PSRAM_MODE        = 2;
  PSRAM_EXIT_QPI    = 1;    // next access sends XQPI (0xF5)
  (void)*ADR_PSRAM;
  PSRAM_EXIT_QPI    = 0;
  PSRAM_MODE        = 0;
  PSRAM_ENTER_QPI   = 1;    // next access sends EQPI (0x35)
  (void)*ADR_PSRAM;
  PSRAM_ENTER_QPI   = 0;
  PSRAM_RD_CMD      = 0x0B;
  PSRAM_WR_CMD      = 0x38;
  PSRAM_WAIT_STATES = 4;
  PSRAM_MODE        = 2;    // QPI
}

unsigned long pattern(unsigned long addr, unsigned long seed)
{
  unsigned long x = addr + seed;
  x ^= (x >> 13);
  x += (x << 7);
  x ^= (x >> 17);
  x += (x << 5);
  return x;
}

void main(void)
{
  // Set GPIO to ouput
  GPEN = 0x3FF;

  // Ensure this does not conflict with the stack!
  // Word offsets; on-chip RAM has 1024 words, stack at the top
  uint32_t offsets[]     = {0, 211, 256, 511, 512, 1023, 1024};
  uint32_t offsets_ram[] = {0, 211, 256, 511, 512, 767, 900};
  unsigned int n_offsets = sizeof(offsets) / sizeof(offsets[0]);
  unsigned long seed;
  uint8_t result;
  uint8_t correct;

  GPO = 1;

  psram_qpi();

  // --- write ---
  // off-chip ram
  seed = 42UL;
  for(unsigned int i = 0; i < n_offsets; ++i)
  {
    uint32_t off = offsets[i];
    volatile uint32_t *addr = ADR_PSRAM + off;
    *addr = pattern((unsigned long)off, (unsigned long)seed);
  }

  // on-chip ram
  seed = 43UL;
  for(unsigned int i = 0; i < n_offsets; ++i)
  {
    uint32_t off = offsets_ram[i];
    volatile uint32_t *addr = ADR_RAM + off;
    *addr = pattern((unsigned long)off, (unsigned long)seed);
  }

  GPO = 2;
  // --- verify ---
  result = 0;
  
  // off-chip ram
  correct = 1;
  seed = 42UL;
  for(unsigned int i = 0; i < n_offsets; ++i)
  {
    uint32_t off = offsets[i];
    volatile uint32_t *addr = ADR_PSRAM + off;
    uint32_t expected = pattern((unsigned long)off, (unsigned long)seed);
    uint32_t actual   = *addr;
    if (expected != actual)
    {
      correct = 0;
      break;
    }
  }
  result |= (correct << 1);

  // on-chip ram
  correct = 1;
  seed = 43UL;
  for(unsigned int i = 0; i < n_offsets; ++i)
  {
    uint32_t off = offsets_ram[i];
    volatile uint32_t *addr = ADR_RAM + off;
    uint32_t expected = pattern((unsigned long)off, (unsigned long)seed);
    uint32_t actual   = *addr;
    if (expected != actual)
    {
      correct = 0;
      break;
    }
  }
  result |= (correct << 2);

  // sub-word accesses (byte / half-word lanes)
  correct = 1;
  {
    volatile uint32_t *w = ADR_PSRAM + 2000UL;
    volatile uint16_t *h = (volatile uint16_t *)w;
    volatile uint8_t  *b = (volatile uint8_t  *)w;
    *w   = 0x11223344;
    b[1] = 0xEE;
    h[1] = 0xBEEF;
    if (*w   != 0xBEEFEE44) correct = 0;
    if (b[0] != 0x44)       correct = 0;
    if (h[1] != 0xBEEF)     correct = 0;
  }
  result |= (correct << 3);

  result |= 0x01;

  // Write GPO
  GPO = 3;
  GPO = 7;
  GPO = 31;
  GPO = result | 0x20;   // GPO[5]: result valid

  while(1);

  // excpeted at GPO:
  // GPO[0] ... 0 (stuck), 1 (done)
  // GPO[1] ... 0 (ADR_PSRAM error), 1 (ADR_PSRAM ok)
  // GPO[2] ... 0 (ADR_RAM error), 1 (ADR_RAM ok)
  // GPO[3] ... 0 (PSRAM byte/half error), 1 (ok)
  // GPO[5] ... 1 (result valid)
  // OK: GPO[5:0] == 0b101111
}
