# gf180mcu FazyRV Contour SoC

> [!NOTE]
> This work is derived from [FazyRV Hachure SoC](https://github.com/meiniKi/gf180mcu-fazyrv-hachure). The project involves the use of AI to support the adaptations of the design and verificaton code to the new requirements. Generated parts are adapted where necessary. 

## Boot Addresses

The boot addresses are offset to allow each core to execute its own firmware.

| Core                     | Instance    | Boot Addr |
| ------------------------ | ----------- | --------- |
| FazyRV 1-bit E           | i_frv_1     | 0x10      |
| FazyRV 4-bit I, CCX      | i_frv_4ccx  | 0x20      |
| FazyRV 8-bit IC          | i_frv_8     | 0x30      |
| FazyRV 1-bit I, CSR      | i_frv_1csr  | 0x40      |

## Pin Map

Pin map of the top-level chip.

| Pad           | Pin               | Package | Dir | Description                    |
| ------------- | ----------------- | ------- | --- | ------------------------------ |
| clk_pad       | clk_i             | S[0]    | in  | System clock                   |
| rst_n_pad     | rst_in            | S[1]    | in  | System reset (low active)      |
| bidir_PAD[0]  | en_frv_1          | S[2]    | in  | Enable respective core         |
| bidir_PAD[1]  | en_frv_4ccx       | S[3]    | in  | Enable respective core         |
| bidir_PAD[2]  | en_frv_8          | S[6]    | in  | Enable respective core         |
| bidir_PAD[3]  | en_frv_1csr       | S[7]    | in  | Enable respective core         |
| bidir_PAD[4]  | int               | S[8]    | in  | Interrupt (rising edge)        |
| bidir_PAD[5]  | trap              | S[9]    | out | i_frv_1csr is entering a trap  |
| bidir_PAD[6]  | gpio[0]           | S[10]   | io  | General Purpose I/O            |
| bidir_PAD[7]  | gpio[1]           | S[11]   | io  | General Purpose I/O            |
| bidir_PAD[8]  | gpio[2]           | S[12]   | io  | General Purpose I/O            |
| bidir_PAD[9]  | gpio[3]           | S[13]   | io  | General Purpose I/O            |
| bidir_PAD[10] | gpio[4]           | S[14]   | io  | General Purpose I/O            |
| bidir_PAD[11] | gpio[5]           | S[15]   | io  | General Purpose I/O            |
| bidir_PAD[12] | gpio[6]           | S[16]   | io  | General Purpose I/O            |
| bidir_PAD[13] | gpio[7]           | S[17]   | io  | General Purpose I/O            |
| bidir_PAD[14] | spi_cs            | S[20]   | out | SPI chip select (low active)   |
| bidir_PAD[15] | spi_sck           | S[21]   | out | SPI clock                      |
| bidir_PAD[16] | spi_sdo           | S[22]   | out | SPI data out                   |
| bidir_PAD[17] | spi_sdi           | S[23]   | in  | SPI data in                    |
| bidir_PAD[18] | xip_cs_n          | O[2]    | out | XIP chip select                |
| bidir_PAD[19] | xip_sck           | O[3]    | out | XIP clock                      |
| bidir_PAD[20] | xip_sdi[0]        | O[4]    | io  | XIP bidir data                 |
| bidir_PAD[21] | xip_sdi[1]        | O[5]    | io  | XIP bidir data                 |
| bidir_PAD[22] | xip_sdi[2]        | O[6]    | io  | XIP bidir data                 |
| bidir_PAD[23] | xip_sdi[3]        | O[7]    | io  | XIP bidir data                 |
| bidir_PAD[24] | gpio[8]           | O[8]    | io  | General Purpose I/O            |
| bidir_PAD[25] | gpio[9]           | O[9]    | io  | General Purpose I/O            |
| inputs[3]     | ccx4_res[0]       | W[2]    | in  | CCX result chunk               |
| inputs[2]     | ccx4_res[1]       | W[3]    | in  | CCX result chunk               |
| inputs[1]     | ccx4_res[2]       | W[4]    | in  | CCX result chunk               |
| inputs[0]     | ccx4_res[3]       | W[5]    | in  | CCX result chunk               |
| bidir_PAD[45] | ccx4_sel[0]       | N[0]    | out | CCX cinsn select               |
| bidir_PAD[44] | ccx4_sel[1]       | N[1]    | out | CCX cinsn select               |
| bidir_PAD[43] | ccx4_req          | N[2]    | out | CCX request                    |
| bidir_PAD[42] | ccx4_resp         | N[3]    | in  | CCX handshaking                |
| bidir_PAD[41] | ccx4_rs_a[0]      | N[6]    | out | CCX operand a chunk            |
| bidir_PAD[40] | ccx4_rs_a[1]      | N[7]    | out | CCX operand a chunk            |
| bidir_PAD[39] | ccx4_rs_a[2]      | N[8]    | out | CCX operand a chunk            |
| bidir_PAD[38] | ccx4_rs_a[3]      | N[9]    | out | CCX operand a chunk            |
| bidir_PAD[37] | ccx4_rs_b[0]      | N[10]   | out | CCX operand b chunk            |
| bidir_PAD[36] | ccx4_rs_b[1]      | N[11]   | out | CCX operand b chunk            |
| bidir_PAD[35] | ccx4_rs_b[2]      | N[12]   | out | CCX operand b chunk            |
| bidir_PAD[34] | ccx4_rs_b[3]      | N[13]   | out | CCX operand b chunk            |
| bidir_PAD[33] | uart_rx           | N[14]   | in  | UART RX input                  |
| bidir_PAD[32] | uart_tx           | N[15]   | out | UART TX output                 |
| bidir_PAD[31] | psram_cs_n        | N[16]   | out | PSRAM chip select              |
| bidir_PAD[30] | psram_sck         | N[17]   | out | PSRAM clock                    |
| bidir_PAD[29] | psram_sdio[0]     | N[20]   | io  | PSRAM bidir data               |
| bidir_PAD[28] | psram_sdio[1]     | N[21]   | io  | PSRAM bidir data               |
| bidir_PAD[27] | psram_sdio[2]     | N[22]   | io  | PSRAM bidir data               |
| bidir_PAD[26] | psram_sdio[3]     | N[23]   | io  | PSRAM bidir data               |


## Memory Map

Addresses of peripherals connected to the Wishbone bus. All peripherals are reachable from any FazyRV core.

| Base Address | Name      | Description                    |
| ------------ | --------- | ------------------------------ |
| 0x0000_0000  | XIP_ROM   | QSPI XIP ROM                   |
| 0x1000_0000  | PSRAM     | QSPI PSRAM                     |
| 0x2000_0000  | RAM       | On-Chip RAM (4 KiB)            |
| 0x3000_0000  | UART      | UART Peripheral                |
| 0x4000_0000  | SPI       | SPI Peripheral                 |
| 0x5000_0000  | CSRs      | GPIOs, IRQs, TIME           |


## CSR Map

| Name                      | Offset | Usage                          |
| :------------------------ | :----- | :----------------------------- |
| [GPI](#CSR-GPI)           | 0x00   | GPIO input value               |
| [GPO](#CSR-GPO)           | 0x04   | GPIO output value              |
| [GPOE](#CSR-GPOE)         | 0x08   | GPIO output enable             |
| [GPCS](#CSR-GPCS)         | 0x0c   | GPIO input type                |
| [GPSL](#CSR-GPSL)         | 0x10   | GPIO slew rate                 |
| [GPPU](#CSR-GPPU)         | 0x14   | GPIO pull up                   |
| [GPPD](#CSR-GPPD)         | 0x18   | GPIO pull down                 |
| [Irqs](#CSR-Irqs)         | 0x1c   | IRQ flags                      |
| [TIME_LO](#CSR-TIME_LO)   | 0x20   | TIME counter [31:0]            |
| [TIME_HI](#CSR-TIME_HI)   | 0x24   | TIME counter [63:32]           |
| [TIME_DIV](#CSR-TIME_DIV) | 0x28   | TIME tick divider              |


### <div id="CSR-GPI"></div>GPI: 0x00

Input value of the GPIO pins (synchronized).

| Name     | Bits    | type     | initial_value | Comment |
| :------- | :------ | :------- | :------------ | :------ |
| gpi      | [9:0]   | ro       |               |         |
| reserved | [31:10] | reserved |               |         |


### <div id="CSR-GPO"></div>GPO: 0x04

Output value of the GPIO pins.

| Name     | Bits    | type     | initial_value | Comment |
| :------- | :------ | :------- | :------------ | :------ |
| gpo      | [9:0]   | rw       | 0x000         |         |
| reserved | [31:10] | reserved |               |         |


### <div id="CSR-GPOE"></div>GPOE: 0x08

GPIO output enable.

| Name     | Bits    | type     | initial_value | Comment      |
| :------- | :------ | :------- | :------------ | :----------- |
| gpoe     | [9:0]   | rw       | 0x000         | Enable: high |
| reserved | [31:10] | reserved |               |              |


### <div id="CSR-GPCS"></div>GPCS: 0x0C

GPIO input type.

| Name     | Bits    | type     | initial_value | Comment                                 |
| :------- | :------ | :------- | :------------ | :-------------------------------------- |
| gpcs     | [9:0]   | rw       | 0x000         | CMOS buffer: low; Schmitt Trigger: high |
| reserved | [31:10] | reserved |               |                                         |


### <div id="CSR-GPSL"></div>GPSL: 0x10

GPIO slew rate.

| Name     | Bits    | type     | initial_value | Comment               |
| :------- | :------ | :------- | :------------ | :-------------------- |
| gpsl     | [9:0]   | rw       | 0x000         | fast: low; slow: high |
| reserved | [31:10] | reserved |               |                       |


### <div id="CSR-GPPU"></div>GPPU: 0x14

GPIO pull up.

| Name     | Bits    | type     | initial_value | Comment      |
| :------- | :------ | :------- | :------------ | :----------- |
| gppu     | [9:0]   | rw       | 0x000         | enable: high |
| reserved | [31:10] | reserved |               |              |


### <div id="CSR-GPPD"></div>GPPD: 0x18

GPIO pull down.

| Name     | Bits    | type     | initial_value | Comment      |
| :------- | :------ | :------- | :------------ | :----------- |
| gppd     | [9:0]   | rw       | 0x3FF         | enable: high |
| reserved | [31:10] | reserved |               |              |


### <div id="CSR-Irqs"></div>Irqs: 0x1C

Interrupt status flags and the pending interrupt of `i_frv_1csr`.

| Name      | Bits   | type     | initial_value | Comment                                          |
| :-------- | :----- | :------- | :------------ | :----------------------------------------------- |
| uart_irq  | [0]    | ro       |               | EF_UART IRQ (level)                              |
| spi_irq   | [1]    | ro       |               | EF_SPI IRQ (level)                               |
| timer_irq | [2]    | w1c      | 0x0           | Pending interrupt, drives `tirq_i` of i_frv_1csr |
| ext_irq   | [3]    | ro       |               | External `int` pin (synchronized level)          |
| TIME_irq  | [4]    | w1c      | 0x0           | TIME tick, set every `TIME_DIV` cycles           |
| reserved  | [31:5] | reserved |               |                                                  |

`timer_irq` is set by rising edge of either `uart_irq`, `spi_irq`, or `ext_irq`, and by every TIME tick. The firmware resets it by writing `1`.

### <div id="CSR-TIME_LO"></div>TIME_LO: 0x20

### <div id="CSR-TIME_HI"></div>TIME_HI: 0x24


| Name       | Bits   | type | initial_value | Comment                   |
| :--------- | :----- | :--- | :------------ | :------------------------ |
| TIME_lo    | [31:0] | ro   |               | counter [31:0] (TIME_LO)  |
| TIME_hi    | [31:0] | ro   |               | counter [63:32] (TIME_HI) |

### <div id="CSR-TIME_DIV"></div>TIME_DIV: 0x28

| Name        | Bits   | type | initial_value | Comment                                   |
| :---------- | :----- | :--- | :------------ | :---------------------------------------- |
| TIME_div    | [31:0] | rw   | 0x0           | tick period in clock cycles, 0: no tick   |



## Run Implementation
```shell
git submodule update --init --recursive
cd ip/FazyRV-csr/
git apply ../../patches/0001-fazyrv-csr.patch
cd ../FazyRV
git apply ../../patches/0002-fazyrv-rvc.patch
make clone-pdk
nix-shell
make librelane-macro
make copy-macro
make librelane
```
`make librelane` saves the final views to `final/`.

## RTL Simulation
```shell
git submodule update --init --recursive
make clone-pdk
make macro-nl
make firmware
make sim                          # all tests
make sim TESTS="test_toggle test_TIME"
make sim TESTS=test_toggle WAVES=1 && make sim-view TESTS=test_toggle
```

Note: Simulation times can get quite long.


## Gate-Level Simulation
```shell
git submodule update --init --recursive
make clone-pdk
nix-shell
make librelane-macro
make copy-macro
make librelane
make firmware
make sim-gl
make sim-gl TESTS=test_toggle
```
Note: Simulation times can get quite long. Select tests with `TESTS`.
