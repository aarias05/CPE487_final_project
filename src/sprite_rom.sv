//------------------------------------------------------------------------------
// sprite_rom.sv                                    OWNER: Person A (Graphics/Top)
//
// 16 x 12 one-bit bitmaps for every sprite in the game (original artwork).
// Bit 15 is the LEFT-most pixel of the row.  The renderer draws them 2x.
//
//   id 0 = player ship
//   id 1 = ghost (2 frames: arms up / arms down, hem flutters)
//   id 4 = explosion
//
// The ghost's eyes are NOT in this bitmap: renderer.sv paints them on top
// (sprite columns 2-5 and 10-13, rows 3-6) so the pupils can move.
//
//------------------------------------------------------------------------------
module sprite_rom (
    input  logic [2:0]  id,
    input  logic        frame,    // animation frame
    input  logic [3:0]  row,      // 0..11
    output logic [15:0] bits
);

    always_comb begin
        bits = 16'h0000;
        case (id)
            //------------------------------------------------------------------
            3'd0: case (row)                     // player ship
                4'd0:  bits = 16'b0000000110000000;
                4'd1:  bits = 16'b0000000110000000;
                4'd2:  bits = 16'b0000001111000000;
                4'd3:  bits = 16'b0000001111000000;
                4'd4:  bits = 16'b0000011111100000;
                4'd5:  bits = 16'b0100011001100010;
                4'd6:  bits = 16'b0100111111110010;
                4'd7:  bits = 16'b0101111111111010;
                4'd8:  bits = 16'b0111111111111110;
                4'd9:  bits = 16'b0111110110111110;
                4'd10: bits = 16'b0110000110000110;
                4'd11: bits = 16'b0100000000000010;
                default: bits = 16'h0000;
            endcase
            //------------------------------------------------------------------
            3'd1: if (!frame) case (row)         // ghost, frame A: arms up
                4'd0:  bits = 16'b0000011111100000;
                4'd1:  bits = 16'b0001111111111000;
                4'd2:  bits = 16'b0011111111111100;
                4'd3:  bits = 16'b0011111111111100;
                4'd4:  bits = 16'b1011111111111101;
                4'd5:  bits = 16'b1111111111111111;
                4'd6:  bits = 16'b0111111111111110;
                4'd7:  bits = 16'b0111111111111110;
                4'd8:  bits = 16'b0111111111111110;
                4'd9:  bits = 16'b0111111111111110;
                4'd10: bits = 16'b0110111001110110;
                4'd11: bits = 16'b0100010000100010;
                default: bits = 16'h0000;
            endcase
            else case (row)                      // ghost, frame B: arms down
                4'd0:  bits = 16'b0000011111100000;
                4'd1:  bits = 16'b0001111111111000;
                4'd2:  bits = 16'b0011111111111100;
                4'd3:  bits = 16'b0011111111111100;
                4'd4:  bits = 16'b0011111111111100;
                4'd5:  bits = 16'b0111111111111110;
                4'd6:  bits = 16'b1111111111111111;
                4'd7:  bits = 16'b1011111111111101;
                4'd8:  bits = 16'b0111111111111110;
                4'd9:  bits = 16'b0111111111111110;
                4'd10: bits = 16'b0111011100111010;
                4'd11: bits = 16'b0010001000010100;
                default: bits = 16'h0000;
            endcase
            //------------------------------------------------------------------
            3'd4: case (row)                     // explosion
                4'd1:  bits = 16'b0001000100010000;
                4'd2:  bits = 16'b0000100100100000;
                4'd3:  bits = 16'b0100010001000100;
                4'd4:  bits = 16'b0010000000001000;
                4'd5:  bits = 16'b0000001010000000;
                4'd6:  bits = 16'b1110010001001110;
                4'd7:  bits = 16'b0000001010000000;
                4'd8:  bits = 16'b0010000000001000;
                4'd9:  bits = 16'b0100010001000100;
                4'd10: bits = 16'b0000100100100000;
                4'd11: bits = 16'b0001000100010000;
                default: bits = 16'h0000;
            endcase
            default: bits = 16'h0000;
        endcase
    end

endmodule
