module id_ex_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire        flush,

    // Control signals from control.v
    input  wire        reg_write_in,
    input  wire        alu_src_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire        branch_in,
    input  wire        jump_in,
    input  wire [1:0]  wb_sel_in,
    input  wire [3:0]  alu_op_in,

    // Datapath & Instruction fields from Decode
    input  wire [6:0]  opcode_in,
    input  wire [2:0]  funct3_in,
    input  wire [31:0] pc_in,
    input  wire [31:0] pc_plus4_in,
    input  wire [31:0] rdata1_in,
    input  wire [31:0] rdata2_in,
    input  wire [31:0] imm_in,
    input  wire [4:0]  rs1_in,
    input  wire [4:0]  rs2_in,
    input  wire [4:0]  rd_in,

    // Registered outputs to Execute
    output reg         reg_write_out,
    output reg         alu_src_out,
    output reg         mem_read_out,
    output reg         mem_write_out,
    output reg         branch_out,
    output reg         jump_out,
    output reg  [1:0]  wb_sel_out,
    output reg  [3:0]  alu_op_out,
    output reg  [6:0]  opcode_out,
    output reg  [2:0]  funct3_out,
    output reg  [31:0] pc_out,
    output reg  [31:0] pc_plus4_out,
    output reg  [31:0] rdata1_out,
    output reg  [31:0] rdata2_out,
    output reg  [31:0] imm_out,
    output reg  [4:0]  rs1_out,
    output reg  [4:0]  rs2_out,
    output reg  [4:0]  rd_out
);
    always @(posedge clk) begin
        if (rst || flush) begin
            reg_write_out <= 1'b0;
            alu_src_out   <= 1'b0;
            mem_read_out  <= 1'b0;
            mem_write_out <= 1'b0;
            branch_out    <= 1'b0;
            jump_out      <= 1'b0;
            wb_sel_out    <= 2'b00;
            alu_op_out    <= 4'd0;
            opcode_out    <= 7'd0;
            funct3_out    <= 3'd0;
            pc_out        <= 32'd0;
            pc_plus4_out  <= 32'd0;
            rdata1_out    <= 32'd0;
            rdata2_out    <= 32'd0;
            imm_out       <= 32'd0;
            rs1_out       <= 5'd0;
            rs2_out       <= 5'd0;
            rd_out        <= 5'd0;
        end else begin
            reg_write_out <= reg_write_in;
            alu_src_out   <= alu_src_in;
            mem_read_out  <= mem_read_in;
            mem_write_out <= mem_write_in;
            branch_out    <= branch_in;
            jump_out      <= jump_in;
            wb_sel_out    <= wb_sel_in;
            alu_op_out    <= alu_op_in;
            opcode_out    <= opcode_in;
            funct3_out    <= funct3_in;
            pc_out        <= pc_in;
            pc_plus4_out  <= pc_plus4_in;
            rdata1_out    <= rdata1_in;
            rdata2_out    <= rdata2_in;
            imm_out       <= imm_in;
            rs1_out       <= rs1_in;
            rs2_out       <= rs2_in;
            rd_out        <= rd_in;
        end
    end
endmodule