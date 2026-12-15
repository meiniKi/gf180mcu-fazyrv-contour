
#include "../soc.h"

// Custom instructions of i_frv_4ccx (opcode custom-2, funct3 = ccx_sel).
// The testbench coprocessor implements: sel 0 xor, 1 and, 2 or, 3 add.
// GPO[0] done, GPO[4:1] results ok -> expected 0x1F

#define CCX(sel, rd, a, b) __asm__ volatile (".insn r 0x5B, " #sel ", 0, %0, %1, %2" : "=r"(rd) : "r"(a), "r"(b))

void main(void)
{
  uint32_t a = 0x12345678;
  uint32_t b = 0x0F0F00FF;
  uint32_t c = 0x0FFFFFFF;
  uint32_t d = 0x00000001;
  uint32_t r0, r1, r2, r3, r4;
  uint32_t res = 0;

  GPEN = 0x3FF;
  GPO = 0;

  CCX(0, r0, a, b);
  CCX(1, r1, a, b);
  CCX(2, r2, a, b);
  CCX(3, r3, a, b);
  CCX(3, r4, c, d);   // carry through all chunks

  if (r0 == (a ^ b)) res |= (1UL << 1);
  if (r1 == (a & b)) res |= (1UL << 2);
  if (r2 == (a | b)) res |= (1UL << 3);
  if ((r3 == (a + b)) && (r4 == 0x10000000UL)) res |= (1UL << 4);

  GPO = res | 1UL;

  while(1);
}
