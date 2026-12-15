
#include "../soc.h"

// Interrupt test for i_frv_1csr (only meaningful on that core).
// GPO[3:0] ... number of ISR entries
// GPO[7:4] ... OR of the Irqs flags seen in the ISR {ext, timer, spi, uart}
// GPO[8]   ... ready for external interrupts
// GPO[9]   ... done

#define UART_IM    (*(ADR_UART + (0xFF00UL >> 2)))
#define UART_IC    (*(ADR_UART + (0xFF0CUL >> 2)))
#define UART_GCLK  (*(ADR_UART + (0xFF10UL >> 2)))

volatile uint32_t irq_cnt;
volatile uint32_t irq_src;

void __attribute__((interrupt("machine"))) isr(void)
{
  uint32_t s = IRQS;
  irq_src |= s;
  if (s & IRQS_UART)
  {
    UART_IM = 0;        // clear the source first
    UART_IC = 0x3FF;
  }
  IRQS = IRQS_TIMER;    // then the pending flag (write 1 to clear)
  irq_cnt = irq_cnt + 1;
  GPO = (irq_cnt & 0xFUL) | ((irq_src & 0xFUL) << 4);
}

void main(void)
{
  uint32_t v;

  GPEN = 0x3FF;
  irq_cnt = 0;
  irq_src = 0;
  GPO = 0;

  v = (uint32_t)&isr;
  __asm__ volatile ("csrw mtvec, %0" :: "r"(v));
  __asm__ volatile ("csrw 0x343, %0" :: "r"(v));   // FazyRV keeps the trap vector here
  v = 1UL << 7;
  __asm__ volatile ("csrw mie, %0" :: "r"(v));     // MTIE
  v = 1UL << 3;
  __asm__ volatile ("csrw mstatus, %0" :: "r"(v)); // MIE

  GPO = 0x100;                                     // ready

  // three external interrupts from the testbench, the last one is held
  while (irq_cnt < 3);
  while (IRQS & IRQS_EXT);                         // wait until it is released

  // peripheral source: UART TX-empty interrupt
  UART_GCLK = 1;
  UART_IM   = 1;
  while (irq_cnt < 4);

  v = (irq_cnt & 0xFUL) | ((irq_src & 0xFUL) << 4) | 0x200UL;
  if (IRQS & IRQS_TIMER)                           // must be cleared
    v &= ~0x200UL;
  GPO = v;

  while(1);
}
