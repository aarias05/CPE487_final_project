//------------------------------------------------------------------------------
// alien_swarm.sv  (LAYERS 2 + 3)                   OWNER: Person C (Enemies)
//
// Layer 2: a 5 x 8 formation that sways left and right across the top.
// Layer 3: the player's missile can hit aliens -> alien disappears, a small
//          explosion is shown, and points are reported for the score.
// (Layer 4 will add aliens diving out of the formation and dropping bombs.)
//
// Screen layout of the formation (all sizes in pixels):
//   cell = 64 wide x 32 tall, alien sprite = 32 x 24 (16x12 bitmap drawn 2x)
//   alien (row r, col c) top-left = (swarm_x + 64*c, swarm_y + 32*r)
//   Using powers of two means the column/row of any pixel is just a bit-slice.
//
// Rows:  0 = gold ghosts   1 = violet ghosts   2..4 = green ghosts
//
// All coordinates are 11-bit unsigned and wrap mod 2048, so a test like
// (a - b) < size works even when a < b (the difference becomes huge).
//------------------------------------------------------------------------------
module alien_swarm (
    input  logic        clk,
    input  logic        frame_tick,
    input  logic        new_wave,       // pulse: rebuild the full formation

    input  logic        missile_active,
    input  logic [10:0] missile_x,
    input  logic [10:0] missile_y,

    output logic [10:0] swarm_x,
    output logic [10:0] swarm_y,
    output logic [39:0] formation,      // bit {row,col} = alien is alive

    output logic        boom_active,    // small explosion where an alien died
    output logic [10:0] boom_x,
    output logic [10:0] boom_y,
    output logic [3:0]  boom_timer,

    output logic        missile_hit,    // 1-clk pulses, one clock after frame_tick
    output logic        kill_pulse,
    output logic [11:0] kill_points,    // BCD

    output logic        wave_clear      // level: every alien is dead
);

    //--------------------------------------------------------------------------
    // constants
    //--------------------------------------------------------------------------
    localparam logic [10:0] SWARM_X_MIN   = 11'd32;
    localparam logic [10:0] SWARM_X_MAX   = 11'd288;   // 800 - 32 - (7*64 + 32)
    localparam logic [10:0] SWARM_X_START = 11'd160;
    localparam logic [10:0] SWARM_Y       = 11'd64;

    //--------------------------------------------------------------------------
    // state (initial values = power-up state; new_wave also resets them)
    //--------------------------------------------------------------------------
    logic [39:0] alive     = '1;
    logic        swarm_dir = 1'b1;          // 1 = moving right
    logic [10:0] sx        = SWARM_X_START;
    logic [10:0] bx = '0, by = '0;
    logic [3:0]  btmr      = '0;
    logic        mhit_q = 1'b0, kill_q = 1'b0;
    logic [11:0] pts_q  = '0;

    assign swarm_x     = sx;
    assign swarm_y     = SWARM_Y;
    assign formation   = alive;
    assign wave_clear  = (alive == 40'd0);
    assign boom_x      = bx;
    assign boom_y      = by;
    assign boom_timer  = btmr;
    assign boom_active = (btmr != 4'd0);
    assign missile_hit = mhit_q;
    assign kill_pulse  = kill_q;
    assign kill_points = pts_q;

    // points in BCD: more for the top rows
    function automatic logic [11:0] points(input logic [2:0] row);
        case (row)
            3'd0:    return 12'h060;   // gold ghosts (top row)
            3'd1:    return 12'h050;   // violet ghosts
            default: return 12'h030;   // green ghosts
        endcase
    endfunction

    //--------------------------------------------------------------------------
    // Layer 3: does the missile tip sit on a live alien?  (combinational)
    //--------------------------------------------------------------------------
    logic [10:0] m_rx, m_ry;
    logic [5:0]  m_idx;
    logic        m_hit;
    always_comb begin
        m_rx  = missile_x - sx;
        m_ry  = missile_y - SWARM_Y;
        m_idx = {m_ry[7:5], m_rx[8:6]};              // {row, col}
        m_hit = missile_active &&
                (m_rx < 11'd512) && (m_rx[5:0] < 6'd32) &&   // inside a column's sprite
                (m_ry < 11'd160) && (m_ry[4:0] < 5'd24) &&   // inside a row's sprite
                alive[m_idx];
    end

    //--------------------------------------------------------------------------
    // per-frame update
    //--------------------------------------------------------------------------
    always_ff @(posedge clk) begin
        mhit_q <= 1'b0;
        kill_q <= 1'b0;

        if (new_wave) begin
            alive     <= '1;
            sx        <= SWARM_X_START;
            swarm_dir <= 1'b1;
            btmr      <= '0;
        end
        else if (frame_tick) begin
            // Layer 2: sway one pixel per frame, turn around at the edges
            if (swarm_dir) begin
                if (sx >= SWARM_X_MAX) swarm_dir <= 1'b0;
                else                   sx        <= sx + 11'd1;
            end
            else begin
                if (sx <= SWARM_X_MIN) swarm_dir <= 1'b1;
                else                   sx        <= sx - 11'd1;
            end

            if (btmr != 4'd0) btmr <= btmr - 4'd1;

            // Layer 3: missile hits an alien
            if (m_hit) begin
                alive[m_idx] <= 1'b0;
                mhit_q       <= 1'b1;
                kill_q       <= 1'b1;
                pts_q        <= points(m_idx[5:3]);
                bx           <= sx + {2'b00, m_idx[2:0], 6'd0};      // + 64*col
                by           <= SWARM_Y + {3'b000, m_idx[5:3], 5'd0}; // + 32*row
                btmr         <= 4'd15;
            end
        end
    end

endmodule
