`timescale 1ns / 1ps

module interrupt_generator_v1_0_S00_AXI #
(
    parameter integer C_S_AXI_DATA_WIDTH = 32,
    parameter integer C_S_AXI_ADDR_WIDTH = 6
)
(
    input wire S_AXI_ACLK,
    input wire S_AXI_ARESETN,

    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_AWADDR,
    input wire [2:0] S_AXI_AWPROT,
    input wire S_AXI_AWVALID,
    output wire S_AXI_AWREADY,

    input wire [C_S_AXI_DATA_WIDTH-1:0] S_AXI_WDATA,
    input wire [(C_S_AXI_DATA_WIDTH/8)-1:0] S_AXI_WSTRB,
    input wire S_AXI_WVALID,
    output wire S_AXI_WREADY,

    output wire [1:0] S_AXI_BRESP,
    output wire S_AXI_BVALID,
    input wire S_AXI_BREADY,

    input wire [C_S_AXI_ADDR_WIDTH-1:0] S_AXI_ARADDR,
    input wire [2:0] S_AXI_ARPROT,
    input wire S_AXI_ARVALID,
    output wire S_AXI_ARREADY,

    output wire [C_S_AXI_DATA_WIDTH-1:0] S_AXI_RDATA,
    output wire [1:0] S_AXI_RRESP,
    output wire S_AXI_RVALID,
    input wire S_AXI_RREADY,

    output wire int_out
);

    reg aw_hold;
    reg w_hold;
    reg [C_S_AXI_ADDR_WIDTH-1:0] awaddr_hold;
    reg [C_S_AXI_DATA_WIDTH-1:0] wdata_hold;
    reg [(C_S_AXI_DATA_WIDTH/8)-1:0] wstrb_hold;

    reg bvalid_reg;
    reg rvalid_reg;
    reg [C_S_AXI_DATA_WIDTH-1:0] rdata_reg;

    reg [31:0] reg_revision;
    reg [31:0] reg_int_en;

    reg gen_pulse;
    reg clr_pulse;

    wire int_out_core;

    wire write_fire;
    wire read_fire;

    assign S_AXI_AWREADY = !aw_hold && !bvalid_reg;
    assign S_AXI_WREADY  = !w_hold  && !bvalid_reg;

    assign S_AXI_BVALID = bvalid_reg;
    assign S_AXI_BRESP  = 2'b00;

    assign S_AXI_ARREADY = !rvalid_reg;
    assign S_AXI_RVALID  = rvalid_reg;
    assign S_AXI_RRESP  = 2'b00;
    assign S_AXI_RDATA  = rdata_reg;

    assign write_fire = aw_hold && w_hold && !bvalid_reg;
    assign read_fire  = S_AXI_ARVALID && S_AXI_ARREADY;

    assign int_out = int_out_core;

    interrupt_generator interrupt_generator_inst (
        .sys_clk(S_AXI_ACLK),
        .sys_rst(!S_AXI_ARESETN),
        .int_en(reg_int_en[0]),
        .int_clr(clr_pulse),
        .sig_in(gen_pulse),
        .int_out(int_out_core)
    );

    always @(posedge S_AXI_ACLK) begin
        if (!S_AXI_ARESETN) begin
            aw_hold      <= 1'b0;
            w_hold       <= 1'b0;
            awaddr_hold  <= 0;
            wdata_hold   <= 0;
            wstrb_hold   <= 0;
            bvalid_reg   <= 1'b0;
            rvalid_reg   <= 1'b0;
            rdata_reg    <= 0;
            reg_revision <= 32'h00000001;
            reg_int_en   <= 32'h00000000;
            gen_pulse    <= 1'b0;
            clr_pulse    <= 1'b0;
        end
        else begin
            gen_pulse <= 1'b0;
            clr_pulse <= 1'b0;

            if (S_AXI_AWVALID && S_AXI_AWREADY) begin
                aw_hold     <= 1'b1;
                awaddr_hold <= S_AXI_AWADDR;
            end

            if (S_AXI_WVALID && S_AXI_WREADY) begin
                w_hold     <= 1'b1;
                wdata_hold  <= S_AXI_WDATA;
                wstrb_hold  <= S_AXI_WSTRB;
            end

            if (write_fire) begin
                aw_hold    <= 1'b0;
                w_hold     <= 1'b0;
                bvalid_reg <= 1'b1;

                case (awaddr_hold[5:2])
                    4'h1: begin
                        if (wstrb_hold[0])
                            reg_int_en[7:0] <= wdata_hold[7:0];
                    end

                    4'h2: begin
                        if (wdata_hold[0])
                            clr_pulse <= 1'b1;
                    end

                    4'h4: begin
                        if (wdata_hold[0])
                            gen_pulse <= 1'b1;
                    end

                    default: begin
                    end
                endcase
            end

            if (bvalid_reg && S_AXI_BREADY)
                bvalid_reg <= 1'b0;

            if (read_fire) begin
                rvalid_reg <= 1'b1;

                case (S_AXI_ARADDR[5:2])
                    4'h0:
                        rdata_reg <= reg_revision;

                    4'h1:
                        rdata_reg <= reg_int_en;

                    4'h2:
                        rdata_reg <= 32'h00000000;

                    4'h3:
                        rdata_reg <= {31'b0, int_out_core};

                    4'h4:
                        rdata_reg <= 32'h00000000;

                    default:
                        rdata_reg <= 32'h00000000;
                endcase
            end

            if (rvalid_reg && S_AXI_RREADY)
                rvalid_reg <= 1'b0;
        end
    end

endmodule