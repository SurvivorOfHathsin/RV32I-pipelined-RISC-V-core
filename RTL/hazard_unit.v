module hazard_unit (
    input  wire       ex_mem_read,
    input  wire [4:0] ex_rd,
    input  wire [4:0] id_rs1,
    input  wire [4:0] id_rs2,
    output wire       pc_stall,
    output wire       if_id_stall,
    output wire       id_ex_flush
);
    // Load-use hazard: instruction in EX is a load (ex_mem_read) and its destination
    // register matches either source register of the instruction currently in ID.
    wire load_use_hazard = ex_mem_read && (ex_rd != 5'd0) &&
                           ((ex_rd == id_rs1) || (ex_rd == id_rs2));

    assign pc_stall    = load_use_hazard;
    assign if_id_stall = load_use_hazard;
    assign id_ex_flush = load_use_hazard;
endmodule