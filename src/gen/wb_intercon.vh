wire [31:0] wb_frv1_adr;
wire [31:0] wb_frv1_dat;
wire  [3:0] wb_frv1_sel;
wire        wb_frv1_we;
wire        wb_frv1_cyc;
wire        wb_frv1_stb;
wire  [2:0] wb_frv1_cti;
wire  [1:0] wb_frv1_bte;
wire [31:0] wb_frv1_rdt;
wire        wb_frv1_ack;
wire        wb_frv1_err;
wire        wb_frv1_rty;
wire [31:0] wb_frv4ccx_adr;
wire [31:0] wb_frv4ccx_dat;
wire  [3:0] wb_frv4ccx_sel;
wire        wb_frv4ccx_we;
wire        wb_frv4ccx_cyc;
wire        wb_frv4ccx_stb;
wire  [2:0] wb_frv4ccx_cti;
wire  [1:0] wb_frv4ccx_bte;
wire [31:0] wb_frv4ccx_rdt;
wire        wb_frv4ccx_ack;
wire        wb_frv4ccx_err;
wire        wb_frv4ccx_rty;
wire [31:0] wb_frv8_adr;
wire [31:0] wb_frv8_dat;
wire  [3:0] wb_frv8_sel;
wire        wb_frv8_we;
wire        wb_frv8_cyc;
wire        wb_frv8_stb;
wire  [2:0] wb_frv8_cti;
wire  [1:0] wb_frv8_bte;
wire [31:0] wb_frv8_rdt;
wire        wb_frv8_ack;
wire        wb_frv8_err;
wire        wb_frv8_rty;
wire [31:0] wb_frv1csr_adr;
wire [31:0] wb_frv1csr_dat;
wire  [3:0] wb_frv1csr_sel;
wire        wb_frv1csr_we;
wire        wb_frv1csr_cyc;
wire        wb_frv1csr_stb;
wire  [2:0] wb_frv1csr_cti;
wire  [1:0] wb_frv1csr_bte;
wire [31:0] wb_frv1csr_rdt;
wire        wb_frv1csr_ack;
wire        wb_frv1csr_err;
wire        wb_frv1csr_rty;
wire [31:0] wb_xip_adr;
wire [31:0] wb_xip_dat;
wire  [3:0] wb_xip_sel;
wire        wb_xip_we;
wire        wb_xip_cyc;
wire        wb_xip_stb;
wire  [2:0] wb_xip_cti;
wire  [1:0] wb_xip_bte;
wire [31:0] wb_xip_rdt;
wire        wb_xip_ack;
wire        wb_xip_err;
wire        wb_xip_rty;
wire [31:0] wb_psram_adr;
wire [31:0] wb_psram_dat;
wire  [3:0] wb_psram_sel;
wire        wb_psram_we;
wire        wb_psram_cyc;
wire        wb_psram_stb;
wire  [2:0] wb_psram_cti;
wire  [1:0] wb_psram_bte;
wire [31:0] wb_psram_rdt;
wire        wb_psram_ack;
wire        wb_psram_err;
wire        wb_psram_rty;
wire [31:0] wb_ram_adr;
wire [31:0] wb_ram_dat;
wire  [3:0] wb_ram_sel;
wire        wb_ram_we;
wire        wb_ram_cyc;
wire        wb_ram_stb;
wire  [2:0] wb_ram_cti;
wire  [1:0] wb_ram_bte;
wire [31:0] wb_ram_rdt;
wire        wb_ram_ack;
wire        wb_ram_err;
wire        wb_ram_rty;
wire [31:0] wb_uart_adr;
wire [31:0] wb_uart_dat;
wire  [3:0] wb_uart_sel;
wire        wb_uart_we;
wire        wb_uart_cyc;
wire        wb_uart_stb;
wire  [2:0] wb_uart_cti;
wire  [1:0] wb_uart_bte;
wire [31:0] wb_uart_rdt;
wire        wb_uart_ack;
wire        wb_uart_err;
wire        wb_uart_rty;
wire [31:0] wb_spi_adr;
wire [31:0] wb_spi_dat;
wire  [3:0] wb_spi_sel;
wire        wb_spi_we;
wire        wb_spi_cyc;
wire        wb_spi_stb;
wire  [2:0] wb_spi_cti;
wire  [1:0] wb_spi_bte;
wire [31:0] wb_spi_rdt;
wire        wb_spi_ack;
wire        wb_spi_err;
wire        wb_spi_rty;
wire [31:0] wb_csrs_adr;
wire [31:0] wb_csrs_dat;
wire  [3:0] wb_csrs_sel;
wire        wb_csrs_we;
wire        wb_csrs_cyc;
wire        wb_csrs_stb;
wire  [2:0] wb_csrs_cti;
wire  [1:0] wb_csrs_bte;
wire [31:0] wb_csrs_rdt;
wire        wb_csrs_ack;
wire        wb_csrs_err;
wire        wb_csrs_rty;

wb_intercon wb_intercon0
   (.wb_clk_i         (wb_clk),
    .wb_rst_i         (wb_rst),
    .wb_frv1_adr_i    (wb_frv1_adr),
    .wb_frv1_dat_i    (wb_frv1_dat),
    .wb_frv1_sel_i    (wb_frv1_sel),
    .wb_frv1_we_i     (wb_frv1_we),
    .wb_frv1_cyc_i    (wb_frv1_cyc),
    .wb_frv1_stb_i    (wb_frv1_stb),
    .wb_frv1_cti_i    (wb_frv1_cti),
    .wb_frv1_bte_i    (wb_frv1_bte),
    .wb_frv1_rdt_o    (wb_frv1_rdt),
    .wb_frv1_ack_o    (wb_frv1_ack),
    .wb_frv1_err_o    (wb_frv1_err),
    .wb_frv1_rty_o    (wb_frv1_rty),
    .wb_frv4ccx_adr_i (wb_frv4ccx_adr),
    .wb_frv4ccx_dat_i (wb_frv4ccx_dat),
    .wb_frv4ccx_sel_i (wb_frv4ccx_sel),
    .wb_frv4ccx_we_i  (wb_frv4ccx_we),
    .wb_frv4ccx_cyc_i (wb_frv4ccx_cyc),
    .wb_frv4ccx_stb_i (wb_frv4ccx_stb),
    .wb_frv4ccx_cti_i (wb_frv4ccx_cti),
    .wb_frv4ccx_bte_i (wb_frv4ccx_bte),
    .wb_frv4ccx_rdt_o (wb_frv4ccx_rdt),
    .wb_frv4ccx_ack_o (wb_frv4ccx_ack),
    .wb_frv4ccx_err_o (wb_frv4ccx_err),
    .wb_frv4ccx_rty_o (wb_frv4ccx_rty),
    .wb_frv8_adr_i    (wb_frv8_adr),
    .wb_frv8_dat_i    (wb_frv8_dat),
    .wb_frv8_sel_i    (wb_frv8_sel),
    .wb_frv8_we_i     (wb_frv8_we),
    .wb_frv8_cyc_i    (wb_frv8_cyc),
    .wb_frv8_stb_i    (wb_frv8_stb),
    .wb_frv8_cti_i    (wb_frv8_cti),
    .wb_frv8_bte_i    (wb_frv8_bte),
    .wb_frv8_rdt_o    (wb_frv8_rdt),
    .wb_frv8_ack_o    (wb_frv8_ack),
    .wb_frv8_err_o    (wb_frv8_err),
    .wb_frv8_rty_o    (wb_frv8_rty),
    .wb_frv1csr_adr_i (wb_frv1csr_adr),
    .wb_frv1csr_dat_i (wb_frv1csr_dat),
    .wb_frv1csr_sel_i (wb_frv1csr_sel),
    .wb_frv1csr_we_i  (wb_frv1csr_we),
    .wb_frv1csr_cyc_i (wb_frv1csr_cyc),
    .wb_frv1csr_stb_i (wb_frv1csr_stb),
    .wb_frv1csr_cti_i (wb_frv1csr_cti),
    .wb_frv1csr_bte_i (wb_frv1csr_bte),
    .wb_frv1csr_rdt_o (wb_frv1csr_rdt),
    .wb_frv1csr_ack_o (wb_frv1csr_ack),
    .wb_frv1csr_err_o (wb_frv1csr_err),
    .wb_frv1csr_rty_o (wb_frv1csr_rty),
    .wb_xip_adr_o     (wb_xip_adr),
    .wb_xip_dat_o     (wb_xip_dat),
    .wb_xip_sel_o     (wb_xip_sel),
    .wb_xip_we_o      (wb_xip_we),
    .wb_xip_cyc_o     (wb_xip_cyc),
    .wb_xip_stb_o     (wb_xip_stb),
    .wb_xip_cti_o     (wb_xip_cti),
    .wb_xip_bte_o     (wb_xip_bte),
    .wb_xip_rdt_i     (wb_xip_rdt),
    .wb_xip_ack_i     (wb_xip_ack),
    .wb_xip_err_i     (wb_xip_err),
    .wb_xip_rty_i     (wb_xip_rty),
    .wb_psram_adr_o   (wb_psram_adr),
    .wb_psram_dat_o   (wb_psram_dat),
    .wb_psram_sel_o   (wb_psram_sel),
    .wb_psram_we_o    (wb_psram_we),
    .wb_psram_cyc_o   (wb_psram_cyc),
    .wb_psram_stb_o   (wb_psram_stb),
    .wb_psram_cti_o   (wb_psram_cti),
    .wb_psram_bte_o   (wb_psram_bte),
    .wb_psram_rdt_i   (wb_psram_rdt),
    .wb_psram_ack_i   (wb_psram_ack),
    .wb_psram_err_i   (wb_psram_err),
    .wb_psram_rty_i   (wb_psram_rty),
    .wb_ram_adr_o     (wb_ram_adr),
    .wb_ram_dat_o     (wb_ram_dat),
    .wb_ram_sel_o     (wb_ram_sel),
    .wb_ram_we_o      (wb_ram_we),
    .wb_ram_cyc_o     (wb_ram_cyc),
    .wb_ram_stb_o     (wb_ram_stb),
    .wb_ram_cti_o     (wb_ram_cti),
    .wb_ram_bte_o     (wb_ram_bte),
    .wb_ram_rdt_i     (wb_ram_rdt),
    .wb_ram_ack_i     (wb_ram_ack),
    .wb_ram_err_i     (wb_ram_err),
    .wb_ram_rty_i     (wb_ram_rty),
    .wb_uart_adr_o    (wb_uart_adr),
    .wb_uart_dat_o    (wb_uart_dat),
    .wb_uart_sel_o    (wb_uart_sel),
    .wb_uart_we_o     (wb_uart_we),
    .wb_uart_cyc_o    (wb_uart_cyc),
    .wb_uart_stb_o    (wb_uart_stb),
    .wb_uart_cti_o    (wb_uart_cti),
    .wb_uart_bte_o    (wb_uart_bte),
    .wb_uart_rdt_i    (wb_uart_rdt),
    .wb_uart_ack_i    (wb_uart_ack),
    .wb_uart_err_i    (wb_uart_err),
    .wb_uart_rty_i    (wb_uart_rty),
    .wb_spi_adr_o     (wb_spi_adr),
    .wb_spi_dat_o     (wb_spi_dat),
    .wb_spi_sel_o     (wb_spi_sel),
    .wb_spi_we_o      (wb_spi_we),
    .wb_spi_cyc_o     (wb_spi_cyc),
    .wb_spi_stb_o     (wb_spi_stb),
    .wb_spi_cti_o     (wb_spi_cti),
    .wb_spi_bte_o     (wb_spi_bte),
    .wb_spi_rdt_i     (wb_spi_rdt),
    .wb_spi_ack_i     (wb_spi_ack),
    .wb_spi_err_i     (wb_spi_err),
    .wb_spi_rty_i     (wb_spi_rty),
    .wb_csrs_adr_o    (wb_csrs_adr),
    .wb_csrs_dat_o    (wb_csrs_dat),
    .wb_csrs_sel_o    (wb_csrs_sel),
    .wb_csrs_we_o     (wb_csrs_we),
    .wb_csrs_cyc_o    (wb_csrs_cyc),
    .wb_csrs_stb_o    (wb_csrs_stb),
    .wb_csrs_cti_o    (wb_csrs_cti),
    .wb_csrs_bte_o    (wb_csrs_bte),
    .wb_csrs_rdt_i    (wb_csrs_rdt),
    .wb_csrs_ack_i    (wb_csrs_ack),
    .wb_csrs_err_i    (wb_csrs_err),
    .wb_csrs_rty_i    (wb_csrs_rty));

