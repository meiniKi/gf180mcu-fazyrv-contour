#include "../types.h"
#include "../soc.h"

// Code execution from on-chip RAM and PSRAM.
//
// A small position-independent routine is copied from flash to RAM/PSRAM and
// called there. It keeps fetching while it stores to and loads from a buffer,
// so instruction fetches and data accesses alternate on the bus.
//
// gpio[9] = 0: single core
//   GPO[0] routine called in flash
//   GPO[1] executed from on-chip RAM, buffer in RAM
//   GPO[2] executed from PSRAM (SPI), buffer in RAM
//   GPO[3] executed from PSRAM (SPI), buffer in PSRAM
//   GPO[4] executed from PSRAM (QPI), buffer in PSRAM
//   GPO[6] done                                     -> pass: 0x5F
//
// gpio[9] = 1: all cores at once from on-chip RAM, each with its own code and
//   buffer region. frv_1 starts alone, clears the mailboxes and shows 0x80;
//   then the testbench enables the other cores. frv_1 collects the results:
//   GPO[3:0] one bit per core, GPO[6] done          -> pass: 0x4F

#define N_RAM     16
#define N_PSRAM    6
#define N_LOOPS    4

#define MBOX      (ADR_RAM + 0xC0UL)    // 0x2000_0300, one word per core
#define MBOX_OK   0xA5A50000UL

typedef uint32_t (*fn_t)(volatile uint32_t *buf, uint32_t n);

extern const uint32_t ramfunc_start[];
extern const uint32_t ramfunc_end[];

// uint32_t ramfunc(volatile uint32_t *buf, uint32_t n)
//   for i = 1..n: acc += i; acc ^= acc << 3; buf[i-1] = acc (checked by a
//   load), upper half-word = i (checked by a load); return acc ^ 0x5A5
//   (applied in a local subroutine) or 0 on a mismatch.
//   Only PC-relative control flow, so it runs at any address.
__asm__ (
"    .pushsection .text\n"
"    .balign 4\n"
"    .global ramfunc_start\n"
"    .global ramfunc_end\n"
"ramfunc_start:\n"
"    li      t0, 0\n"
"    li      t1, 0\n"
"1:  addi    t1, t1, 1\n"
"    add     t0, t0, t1\n"
"    slli    t2, t0, 3\n"
"    xor     t0, t0, t2\n"
"    sw      t0, 0(a0)\n"
"    lw      t2, 0(a0)\n"
"    bne     t2, t0, 3f\n"
"    sh      t1, 2(a0)\n"
"    lhu     t2, 2(a0)\n"
"    bne     t2, t1, 3f\n"
"    addi    a0, a0, 4\n"
"    bltu    t1, a1, 1b\n"
"    jal     t2, 2f\n"
"    mv      a0, t0\n"
"    ret\n"
"2:  xori    t0, t0, 0x5A5\n"
"    jr      t2\n"
"3:  li      a0, 0\n"
"    ret\n"
"    .balign 4\n"
"ramfunc_end:\n"
"    .popsection\n"
);

static uint32_t ref(uint32_t n)
{
  uint32_t acc = 0;
  for (uint32_t i = 1; i <= n; i++)
  {
    acc += i;
    acc ^= acc << 3;
  }
  return acc ^ 0x5A5UL;
}

// copy the routine to dst and check the copy
static fn_t place(volatile uint32_t *dst)
{
  uint32_t len = (uint32_t)(ramfunc_end - ramfunc_start);

  for (uint32_t i = 0; i < len; i++)
    dst[i] = ramfunc_start[i];
  for (uint32_t i = 0; i < len; i++)
    if (dst[i] != ramfunc_start[i]) return 0;

  return (fn_t)(uint32_t)dst;
}

// copy the routine to dst and call it there
static uint32_t run(volatile uint32_t *dst, volatile uint32_t *buf, uint32_t n)
{
  fn_t f = place(dst);
  if (!f) return 0;
  return f(buf, n) == ref(n);
}

static void psram_exit_qpi(void)
{
  // the PSRAM keeps its mode over a reset of this chip
  PSRAM_MODE        = 2;
  PSRAM_EXIT_QPI    = 1;    // next access sends XQPI (0xF5)
  (void)*ADR_PSRAM;
  PSRAM_EXIT_QPI    = 0;
  PSRAM_MODE        = 0;    // SPI, reset configuration
}

static void psram_qpi(void)
{
  PSRAM_ENTER_QPI   = 1;    // next access sends EQPI (0x35)
  (void)*ADR_PSRAM;
  PSRAM_ENTER_QPI   = 0;
  PSRAM_RD_CMD      = 0x0B;
  PSRAM_WR_CMD      = 0x38;
  PSRAM_WAIT_STATES = 4;
  PSRAM_MODE        = 2;    // QPI
}

static void all_cores(uint32_t id)
{
  if (id == 0)
  {
    for (uint32_t c = 0; c < 4; c++)
      MBOX[c] = 0;
    GPEN = 0x1FF;
    GPO  = 0x80;            // testbench: enable the other cores
  }

  // copy once, then call the copy repeatedly: the fetches go to the RAM
  // while the other cores fetch and access data there as well
  volatile uint32_t *buf = ADR_RAM + 0x200UL + id * 0x20UL;  // 0x800 + id * 0x80
  fn_t f = place(ADR_RAM + 0x100UL + id * 0x40UL);          // 0x400 + id * 0x100
  uint32_t exp = ref(N_RAM);
  uint32_t ok = (f != 0);
  for (uint32_t k = 0; ok && (k < N_LOOPS); k++)
    ok = (f(buf, N_RAM) == exp);
  MBOX[id] = MBOX_OK | (id << 8) | ok;

  if (id == 0)
  {
    uint32_t r = 0;
    for (uint32_t c = 0; c < 4; c++)
    {
      while ((MBOX[c] & 0xFFFFFF00UL) != (MBOX_OK | (c << 8)));
      r |= (MBOX[c] & 1UL) << c;
    }
    GPO = 0x40 | r;
  }

  while (1);
}

void main(uint32_t id)
{
  if (GPI & (1UL << 9))
    all_cores(id);

  GPEN = 0x1FF;             // gpio[9] stays an input
  GPO  = 0;

  uint32_t r = 0;

  // reference: the routine where the linker put it (flash)
  if (((fn_t)(uint32_t)ramfunc_start)(ADR_RAM + 0x200UL, N_RAM) == ref(N_RAM))
    r |= 1;

  // on-chip RAM
  if (run(ADR_RAM + 0x100UL, ADR_RAM + 0x200UL, N_RAM))
    r |= 2;

  // PSRAM, SPI mode (reset configuration)
  psram_exit_qpi();
  if (run(ADR_PSRAM + 0x400UL, ADR_RAM + 0x200UL, N_PSRAM))
    r |= 4;
  if (run(ADR_PSRAM + 0x400UL, ADR_PSRAM + 0x800UL, N_PSRAM))
    r |= 8;

  // PSRAM, QPI mode
  psram_qpi();
  if (run(ADR_PSRAM + 0x600UL, ADR_PSRAM + 0x800UL, N_PSRAM))
    r |= 16;

  GPO = 0x40 | r;

  while (1);
}
