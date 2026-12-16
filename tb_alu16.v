module tb_alu16;
        reg [15:0] a,b;
        reg [6:0] select;
        wire [15:0] sum, diff , and_out , xor_out, shifta,shiftb;
        wire [1:0] comp;
        wire add_ovf, sub_ovf;
        reg [15:0] exp_and;
        reg [15:0] exp_sha;
        reg [15:0] exp_shb;
        reg [15:0] exp_xor;

        alu16 dut (
    .a(a),
    .b(b),
    .select(select),
    .sum(sum),
    .diff(diff),
    .and_out(and_out),
    .xor_out(xor_out),
    .shifta(shifta),
    .shiftb(shiftb),
    .comp(comp),
    .add_ovf(add_ovf),
    .sub_ovf(sub_ovf)
);


        initial begin
                $dumpfile("dump.vcd");
                $dumpvars(0, tb_alu16);
                a = 16'hF0F0;
                b = 16'hFF00;
                select = 7'b0001111;
                
                #10;
                exp_and = select[3] ? (a & b) : 16'h0000;
                exp_sha = select[1] ? (a << 1) : 16'h0000;
                exp_shb = select[0] ? (b << 1) : 16'h0000;
                exp_xor = select[2] ? (a ^ b) : 16'h0000;

                    



                
            if (and_out !== exp_and)
                $display("FAIL: and_out = %h, expected %h", and_out, exp_and);
            else
                $display("PASS and_out");

            if (xor_out !== exp_xor)
                $display("FAIL: xor_out = %h, expected %h", xor_out, exp_xor);
            else
                $display("PASS xor_out");

            if (shifta !== exp_sha)
                $display("FAIL: shifta = %h, expected %h", shifta, exp_sha);
            else
                $display("PASS shifta");

            if (shiftb !== exp_shb)
                $display("FAIL: shiftb = %h, expected %h", shiftb, exp_shb);
            else
                $display("PASS shiftb");

            $finish;

        end


        


endmodule

