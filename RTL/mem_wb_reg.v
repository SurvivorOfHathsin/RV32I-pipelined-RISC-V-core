module mem_wb_reg (
    input  wire        clk,
    input  wire        rst,

    // Control signals
    input  wire        reg_write_in,
    input  wire [1:0]  wb_sel_in,

    // Datapath values from Memory
    input  wire [31:0] dmem_rdata_in,
    input  wire [31:0] alu_result_in,
    input  wire [31:0] pc_plus4_in,
    input  wire [31:0] imm_in,
    input  wire [4:0]  rd_in,

    // Registered outputs to Write-Back
    output reg         reg_write_out,
    output reg  [1:0]  wb_sel_out,
    output reg  [31:0] dmem_rdata_out,
    output reg  [31:0] alu_result_out,
    output reg  [31:0] pc_plus4_out,
    output reg  [31:0] imm_out,
    output reg  [4:0]  rd_out
);
    always @(posedge clk) begin
        if (rst) begin
            reg_write_out  <= 1'b0;
            wb_sel_out     <= 2'b00;
            dmem_rdata_out <= 32'd0;
            alu_result_out <= 32'd0;
            pc_plus4_out   <= 32'd0;
            imm_out        <= 32'd0;
            rd_out         <= 5'd0;
        end else begin
            reg_write_out  <= reg_write_in;
            wb_sel_out     <= wb_sel_in;
            dmem_rdata_out <= dmem_rdata_in;
            alu_result_out <= alu_result_in;
            pc_plus4_out   <= pc_plus4_in;
            imm_out        <= imm_in;
            rd_out         <= rd_in;
        end
    end
endmodule