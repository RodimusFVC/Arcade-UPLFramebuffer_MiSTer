// Copyright (C) 2026 Rodimus
// ym2203sv on the fleet pool bus types (chip_pool_pkg::ym2203sv_i_t / _o_t, verify/pool_type_proposal.sv). Fields are assigned one by one (Quartus 17: no whole-struct
// outputs driven from a sub-instance).

module ym2203sv_fleet #(
    parameter int QLOG2 = 4
) (
    input  logic                         clk,
    input  chip_pool_pkg::ym2203sv_i_t   i,
    output chip_pool_pkg::ym2203sv_o_t   o
);

logic [7:0]  dout, ioa_out, iob_out;
logic        irq_n, ioa_oe, iob_oe, ioa_wr, iob_wr, fm_ce, sample_ce, ovf;
logic signed [15:0] fm;
logic [13:0] ssg_a, ssg_b, ssg_c;

ym2203sv #(.QLOG2(QLOG2)) chip (
    .clk(clk), .rst(i.rst), .ce(i.ce), .ic_n(i.ic_n), .cs_n(i.cs_n), .we_n(i.we_n), .rd_n(i.rd_n), .a0(i.a0),
    .din(i.din), .dout(dout), .irq_n(irq_n), .ioa_in(i.ioa_in), .iob_in(i.iob_in), .ioa_out(ioa_out),
    .iob_out(iob_out), .ioa_oe(ioa_oe), .iob_oe(iob_oe), .ioa_wr(ioa_wr), .iob_wr(iob_wr), .fm(fm), .fm_ce(fm_ce),
    .ssg_a(ssg_a), .ssg_b(ssg_b), .ssg_c(ssg_c), .sample_ce(sample_ce), .ovf(ovf)
);

assign o.dout      = dout;
assign o.irq_n     = irq_n;
assign o.ioa_out   = ioa_out;
assign o.iob_out   = iob_out;
assign o.ioa_oe    = ioa_oe;
assign o.iob_oe    = iob_oe;
assign o.ioa_wr    = ioa_wr;
assign o.iob_wr    = iob_wr;
assign o.fm        = fm;
assign o.fm_ce     = fm_ce;
assign o.ssg_a     = ssg_a;
assign o.ssg_b     = ssg_b;
assign o.ssg_c     = ssg_c;
assign o.sample_ce = sample_ce;
assign o.ovf       = ovf;

endmodule
