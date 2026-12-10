//------------------------------------------------------------------------------
// score_keeper.sv  (LAYER 3)                       OWNER: Person B (Player/Control)
//
// Keeps the score as 6 BCD digits (so the 7-segment display needs no
// division), counts waves, and rebuilds the formation ~2 s after the last
// alien is shot.  Layer 4's game_fsm.sv will take over this job (and add
// lives and game over).
//------------------------------------------------------------------------------
module score_keeper #(
    parameter logic [7:0] CLEAR_FRAMES = 8'd120    // pause before the next wave
) (
    input  logic        clk,
    input  logic        rst,          // CPU RESET: score 0, wave 1, new formation
    input  logic        frame_tick,
    input  logic        kill_pulse,   // from alien_swarm
    input  logic [11:0] kill_points,  // 3 BCD digits, valid with kill_pulse
    input  logic        wave_clear,   // from alien_swarm

    output logic [23:0] score,        // 6 BCD digits
    output logic [3:0]  wave_num,
    output logic        new_wave      // pulse -> alien_swarm rebuilds formation
);

    logic [23:0] score_q = '0;
    logic [3:0]  wave_q  = 4'd1;
    logic        nw_q    = 1'b0;
    logic [7:0]  timer   = '0;

    assign score    = score_q;
    assign wave_num = wave_q;
    assign new_wave = nw_q;

    // 6-digit BCD + 3-digit BCD: add digit by digit, carry when a digit > 9
    function automatic logic [23:0] bcd_add(input logic [23:0] a, input logic [11:0] b);
        logic [23:0] bb;
        logic [23:0] r;
        logic [4:0]  d;
        logic        c;
        bb = {12'd0, b};
        c  = 1'b0;
        for (int i = 0; i < 6; i++) begin
            d = {1'b0, a[i*4 +: 4]} + {1'b0, bb[i*4 +: 4]} + {4'd0, c};
            if (d > 5'd9) begin
                d = d + 5'd6;
                c = 1'b1;
            end
            else c = 1'b0;
            r[i*4 +: 4] = d[3:0];
        end
        return r;
    endfunction

    always_ff @(posedge clk) begin
        nw_q <= 1'b0;

        if (rst) begin
            score_q <= '0;
            wave_q  <= 4'd1;
            timer   <= '0;
            nw_q    <= 1'b1;
        end
        else begin
            if (kill_pulse) score_q <= bcd_add(score_q, kill_points);

            // all aliens gone: wait CLEAR_FRAMES frames, then the next wave
            if (frame_tick) begin
                if (wave_clear) begin
                    timer <= timer + 8'd1;
                    if (timer == CLEAR_FRAMES) begin
                        timer <= '0;
                        nw_q  <= 1'b1;
                        if (wave_q != 4'd9) wave_q <= wave_q + 4'd1;
                    end
                end
                else timer <= '0;
            end
        end
    end

endmodule
