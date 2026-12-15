module RISCVCORE (
    input  wire clk100,
    input  wire rst,
    output wire uart_txd
);

    // Divide 100 MHz board oscillator to 50 MHz on global clock network
    (* DONT_TOUCH = "TRUE" *) reg clk_div = 1'b0;
always @(posedge clk100) begin
    clk_div <= ~clk_div;
end

wire clk;
BUFG u_clk_bufg (
    .I (clk_div),
    .O (clk)
);

    

// STAGE 1: INSTRUCTION FETCH (IF)
    
    wire [31:0] if_pc;
    wire [31:0] if_pc_plus4 = if_pc + 32'd4;
    wire [31:0] if_instr;
    wire [31:0] pc_next;

    // Hazard control wires (driven by hazard_unit in Stage 2)
    wire        pc_stall, if_id_stall, haz_id_ex_flush;
    wire        ex_take_ctrl;
    wire [31:0] ex_ctrl_target;

    wire if_id_flush = ex_take_ctrl;
    wire id_ex_flush = haz_id_ex_flush || ex_take_ctrl;

    // For Milestone 3, PC increments sequentially (branch/jump mux comes in Milestone 4)
   assign pc_next = ex_take_ctrl ? ex_ctrl_target : if_pc_plus4;

    program_counter pcconnect (
        .clk     (clk),
        .rst     (rst),
        .stall (pc_stall && !ex_take_ctrl),
        .pc_next (pc_next),
        .pc      (if_pc)
    );

    imem imemconnect (
        .addr  (if_pc),
        .instr (if_instr)
    );

    // --- IF/ID Pipeline Register ---
    wire [31:0] id_pc;
    wire [31:0] id_pc_plus4;
    wire [31:0] id_instr;

    if_id_reg u_if_id (
        .clk          (clk),
        .rst          (rst),
        .stall        (if_id_stall),
        .flush        (if_id_flush),
        .pc_in        (if_pc),
        .pc_plus4_in  (if_pc_plus4),
        .instr_in     (if_instr),
        .pc_out       (id_pc),
        .pc_plus4_out (id_pc_plus4),
        .instr_out    (id_instr)
    );


// STAGE 2: INSTRUCTION DECODE (ID)
    
    wire [6:0] id_opcode = id_instr[6:0];
    wire [4:0] id_rd     = id_instr[11:7];
    wire [2:0] id_funct3 = id_instr[14:12];
    wire [4:0] id_rs1    = id_instr[19:15];
    wire [4:0] id_rs2    = id_instr[24:20];
    wire [6:0] id_funct7 = id_instr[31:25];

    hazard_unit u_haz (
        .ex_mem_read (ex_mem_read),
        .ex_rd       (ex_rd),
        .id_rs1      (id_rs1),
        .id_rs2      (id_rs2),
        .pc_stall    (pc_stall),
        .if_id_stall (if_id_stall),
        .id_ex_flush (haz_id_ex_flush)
    );

    wire       id_reg_write, id_alu_src;
    wire [3:0] id_alu_op;
    wire [2:0] id_imm_sel;
    wire       id_mem_read, id_mem_write, id_branch, id_jump;
    wire [1:0] id_wb_sel;

    control ctrl (
        .opcode    (id_opcode),
        .funct3    (id_funct3),
        .funct7    (id_funct7),
        .reg_write (id_reg_write),
        .alu_src   (id_alu_src),
        .mem_read  (id_mem_read),
        .mem_write (id_mem_write),
        .branch    (id_branch),
        .jump      (id_jump),
        .wb_sel    (id_wb_sel),
        .alu_op    (id_alu_op),
        .imm_sel   (id_imm_sel)
    );

    // Write-back signals declared early so regfile can connect to Stage 5 (WB)
    wire        wb_reg_write;
    wire [4:0]  wb_rd;
    wire [31:0] wb_data;

    wire [31:0] id_rdata1, id_rdata2;

    regfile rf (
        .clk    (clk),
        .wen    (wb_reg_write), // Driven by WB stage
        .waddr  (wb_rd),        // Driven by WB stage
        .wdata  (wb_data),      // Driven by WB stage
        .raddr1 (id_rs1),
        .raddr2 (id_rs2),
        .rdata1 (id_rdata1),
        .rdata2 (id_rdata2)
    );

    wire [31:0] id_imm;

    immgen ig0 (
        .instr     (id_instr),
        .imm_sel   (id_imm_sel),
        .immediate (id_imm)
    );

    // --- ID/EX Pipeline Register ---
    wire        ex_reg_write, ex_alu_src, ex_mem_read, ex_mem_write;
    wire        ex_branch, ex_jump;
    wire [1:0]  ex_wb_sel;
    wire [3:0]  ex_alu_op;
    wire [6:0]  ex_opcode;
    wire [2:0]  ex_funct3;
    wire [31:0] ex_pc, ex_pc_plus4, ex_rdata1, ex_rdata2, ex_imm;
    wire [4:0]  ex_rs1, ex_rs2, ex_rd;

    id_ex_reg u_id_ex (
        .clk           (clk),
        .rst           (rst),
        .flush         (id_ex_flush),
        .reg_write_in  (id_reg_write),
        .alu_src_in    (id_alu_src),
        .mem_read_in   (id_mem_read),
        .mem_write_in  (id_mem_write),
        .branch_in     (id_branch),
        .jump_in       (id_jump),
        .wb_sel_in     (id_wb_sel),
        .alu_op_in     (id_alu_op),
        .opcode_in     (id_opcode),
        .funct3_in     (id_funct3),
        .pc_in         (id_pc),
        .pc_plus4_in   (id_pc_plus4),
        .rdata1_in     (id_rdata1),
        .rdata2_in     (id_rdata2),
        .imm_in        (id_imm),
        .rs1_in        (id_rs1),
        .rs2_in        (id_rs2),
        .rd_in         (id_rd),
        .reg_write_out (ex_reg_write),
        .alu_src_out   (ex_alu_src),
        .mem_read_out  (ex_mem_read),
        .mem_write_out (ex_mem_write),
        .branch_out    (ex_branch),
        .jump_out      (ex_jump),
        .wb_sel_out    (ex_wb_sel),
        .alu_op_out    (ex_alu_op),
        .opcode_out    (ex_opcode),
        .funct3_out    (ex_funct3),
        .pc_out        (ex_pc),
        .pc_plus4_out  (ex_pc_plus4),
        .rdata1_out    (ex_rdata1),
        .rdata2_out    (ex_rdata2),
        .imm_out       (ex_imm),
        .rs1_out       (ex_rs1),
        .rs2_out       (ex_rs2),
        .rd_out        (ex_rd)
    );

    
    // STAGE 3: EXECUTE (EX)
    wire [1:0] forward_a, forward_b;

    forwarding_unit u_fwd (
        .ex_rs1        (ex_rs1),
        .ex_rs2        (ex_rs2),
        .mem_reg_write (mem_reg_write),
        .mem_rd        (mem_rd),
        .wb_reg_write  (wb_reg_write),
        .wb_rd         (wb_rd),
        .forward_a     (forward_a),
        .forward_b     (forward_b)
    );

    // Handle LUI/AUIPC edge case if EX/MEM holds an LUI instruction (wb_sel == 2'b11)
    wire [31:0] mem_forward_val = (mem_wb_sel == 2'b11) ? mem_imm : mem_alu_result;

    // 3-to-1 Forwarding Muxes for rs1 and rs2
    wire [31:0] ex_fwd_rdata1 = (forward_a == 2'b10) ? mem_forward_val :
                                (forward_a == 2'b01) ? wb_data         :
                                                       ex_rdata1;

    wire [31:0] ex_fwd_rdata2 = (forward_b == 2'b10) ? mem_forward_val :
                                (forward_b == 2'b01) ? wb_data         :
                                                       ex_rdata2;

    // Final ALU Operand A & B Muxes (AUIPC and Immediate select happen AFTER forwarding)
    wire        ex_alu_src_a = (ex_opcode == 7'b0010111); // AUIPC
    wire [31:0] ex_alu_a     = ex_alu_src_a ? ex_pc  : ex_fwd_rdata1;
    wire [31:0] ex_alu_b     = ex_alu_src   ? ex_imm : ex_fwd_rdata2;

    wire [31:0] ex_alu_result;
    wire        ex_zero, ex_alu_lt, ex_alu_ltu;

    alu alu0 (
        .a       (ex_alu_a),
        .b       (ex_alu_b),
        .aluop   (ex_alu_op),
        .result  (ex_alu_result),
        .zero    (ex_zero),
        .alu_lt  (ex_alu_lt),
        .alu_ltu (ex_alu_ltu)
    );

    wire        ex_branch_taken;
    wire [31:0] ex_branch_target;

    branch_unit bu0 (
        .funct3        (ex_funct3),
        .zero          (ex_zero),
        .alu_lt        (ex_alu_lt),
        .alu_ltu       (ex_alu_ltu),
        .pc            (ex_pc),
        .b_imm         (ex_imm),
        .branch_taken  (ex_branch_taken),
        .branch_target (ex_branch_target)
    );
    // Branch & Jump Resolution in EX
    wire        ex_pc_sel_branch = ex_branch & ex_branch_taken;
    wire [31:0] ex_jal_target    = ex_pc + ex_imm;
    wire [31:0] ex_jalr_target   = {ex_alu_result[31:1], 1'b0};

    assign ex_take_ctrl   = (ex_opcode == 7'b1100111) || ex_jump || ex_pc_sel_branch;
    assign ex_ctrl_target = (ex_opcode == 7'b1100111) ? ex_jalr_target   : // JALR
                            (ex_jump)                 ? ex_jal_target    : // JAL
                                                        ex_branch_target;  // Taken Branch

    // --- EX/MEM Pipeline Register ---
    wire        mem_reg_write, mem_read, mem_write;
    wire [1:0]  mem_wb_sel;
    wire [2:0]  mem_funct3;
    wire [31:0] mem_alu_result, mem_write_data, mem_pc_plus4, mem_imm;
    wire [4:0]  mem_rd;

    ex_mem_reg u_ex_mem (
        .clk            (clk),
        .rst            (rst),
        .reg_write_in   (ex_reg_write),
        .mem_read_in    (ex_mem_read),
        .mem_write_in   (ex_mem_write),
        .wb_sel_in      (ex_wb_sel),
        .funct3_in      (ex_funct3),
        .alu_result_in  (ex_alu_result),
        .write_data_in  (ex_fwd_rdata2), // Was ex_rdata2 — now supports back-to-back add -> sw!
        .pc_plus4_in    (ex_pc_plus4),
        .imm_in         (ex_imm),
        .rd_in          (ex_rd),
        .reg_write_out  (mem_reg_write),
        .mem_read_out   (mem_read),
        .mem_write_out  (mem_write),
        .wb_sel_out     (mem_wb_sel),
        .funct3_out     (mem_funct3),
        .alu_result_out (mem_alu_result),
        .write_data_out (mem_write_data),
        .pc_plus4_out   (mem_pc_plus4),
        .imm_out        (mem_imm),
        .rd_out         (mem_rd)
    );

    
   // STAGE 4: MEMORY ACCESS (MEM)

    // 1. Address Decoder for Memory-Mapped UART
    wire is_uart_data   = (mem_alu_result == 32'h1000_0000);
    wire is_uart_status = (mem_alu_result == 32'h1000_0004);

    // 2. Write-Enable Gating (blocks dmem when writing to UART)
    wire dmem_we       = mem_write && !is_uart_data && !is_uart_status;
    wire uart_tx_start = mem_write && is_uart_data;

    // 3. UART Transmitter Instance
    wire uart_busy;
    uart_tx #(
        .CLK_FREQ  (50_000_000),
        .BAUD_RATE (115_200)
    ) u_uart_tx (
        .clk      (clk),
        .rst      (rst),
        .tx_start (uart_tx_start),
        .tx_data  (mem_write_data[7:0]),
        .tx       (uart_txd),
        .busy     (uart_busy)
    );

    // 4. Data Memory
    wire [31:0] mem_dmem_rdata;
    dmem dmem0 (
        .clk    (clk),
        .we     (dmem_we),
        .addr   (mem_alu_result),
        .wdata  (mem_write_data),
        .funct3 (mem_funct3),
        .rdata  (mem_dmem_rdata)
    );

    // 5. Read Mux (returns uart_busy for 0x1000_0004, otherwise RAM data)
    wire [31:0] mem_read_data = is_uart_status ? {31'b0, uart_busy} : mem_dmem_rdata;

    // --- MEM/WB Pipeline Register ---
    wire [1:0]  wb_wb_sel;
    wire [31:0] wb_dmem_rdata, wb_alu_result, wb_pc_plus4, wb_imm;

    mem_wb_reg u_mem_wb (
        .clk            (clk),
        .rst            (rst),
        .reg_write_in   (mem_reg_write),
        .wb_sel_in      (mem_wb_sel),
        .dmem_rdata_in  (mem_read_data),
        .alu_result_in  (mem_alu_result),
        .pc_plus4_in    (mem_pc_plus4),
        .imm_in         (mem_imm),
        .rd_in          (mem_rd),
        .reg_write_out  (wb_reg_write),
        .wb_sel_out     (wb_wb_sel),
        .dmem_rdata_out (wb_dmem_rdata),
        .alu_result_out (wb_alu_result),
        .pc_plus4_out   (wb_pc_plus4),
        .imm_out        (wb_imm),
        .rd_out         (wb_rd)
    );

    
    // STAGE 5: WRITE-BACK (WB)
    
    assign wb_data = (wb_wb_sel == 2'b00) ? wb_alu_result :
                     (wb_wb_sel == 2'b01) ? wb_dmem_rdata :
                     (wb_wb_sel == 2'b10) ? wb_pc_plus4   :
                     (wb_wb_sel == 2'b11) ? wb_imm        :
                                            32'b0;

endmodule