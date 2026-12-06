//------------------------------------------------------------------------------
// player.sv                                        OWNER: Person B (Player/Control)
//
// The player's ship and its missile.
//   BTNL / BTNR  : move left / right
//   BTNU / BTND  : move up / down (inside the bottom "flight zone")
//   BTNC         : fire (one missile on screen at a time, one shot per press)
//
// Positions are the TOP-LEFT corner of the 32x24 ship sprite (16x12 drawn 2x).
// Everything moves once per video frame (frame_tick = 60 times per second).
//------------------------------------------------------------------------------
module player #(
    parameter logic [10:0] X_MIN         = 11'd8,
    parameter logic [10:0] X_MAX         = 11'd760,  // 800 - 32 - 8
    parameter logic [10:0] Y_MIN         = 11'd420,  // top of flight zone
    parameter logic [10:0] Y_MAX         = 11'd548,  // keeps ship above the HUD line
    parameter logic [10:0] X_START       = 11'd384,
    parameter logic [10:0] Y_START       = 11'd540,
    parameter logic [10:0] SPEED_X       = 11'd4,    // pixels per frame
    parameter logic [10:0] SPEED_Y       = 11'd3,
    parameter logic [10:0] MISSILE_SPEED = 11'd12
) (
    input  logic        clk,
    input  logic        frame_tick,    // 1-clock pulse once per frame
    input  logic        respawn,       // pulse: put ship at start, clear missile
    input  logic        enable,        // ship may move and shoot

    input  logic        btn_l,
    input  logic        btn_r,
    input  logic        btn_u,
    input  logic        btn_d,
    input  logic        btn_fire,

    input  logic        missile_hit,   // pulse from alien_swarm: missile hit something

    output logic [10:0] ship_x,
    output logic [10:0] ship_y,
    output logic        missile_active,
    output logic [10:0] missile_x,
    output logic [10:0] missile_y,
    output logic        fire_pulse     // 1-clock pulse when a missile is launched (sound)
);

    logic fire_prev = 1'b0;
    logic fire_req  = 1'b0;   // remembers a button press until the next frame

    // registers behind the outputs (initial values = power-up state)
    logic [10:0] sx = X_START, sy = Y_START;
    logic        m_on = 1'b0, fire_q = 1'b0;
    logic [10:0] mx = '0, my = '0;

    assign ship_x         = sx;
    assign ship_y         = sy;
    assign missile_active = m_on;
    assign missile_x      = mx;
    assign missile_y      = my;
    assign fire_pulse     = fire_q;

    always_ff @(posedge clk) begin
        fire_q    <= 1'b0;
        fire_prev <= btn_fire;

        if (respawn) begin
            sx       <= X_START;
            sy       <= Y_START;
            m_on     <= 1'b0;
            fire_req <= 1'b0;
        end
        else if (frame_tick) begin
            //------------------------------------------------------------------
            // Ship movement (4 directions, clamped to the flight zone)
            //------------------------------------------------------------------
            if (enable) begin
                if (btn_l && !btn_r) begin
                    if (sx > X_MIN + SPEED_X) sx <= sx - SPEED_X;
                    else                      sx <= X_MIN;
                end
                else if (btn_r && !btn_l) begin
                    if (sx < X_MAX - SPEED_X) sx <= sx + SPEED_X;
                    else                      sx <= X_MAX;
                end

                if (btn_u && !btn_d) begin
                    if (sy > Y_MIN + SPEED_Y) sy <= sy - SPEED_Y;
                    else                      sy <= Y_MIN;
                end
                else if (btn_d && !btn_u) begin
                    if (sy < Y_MAX - SPEED_Y) sy <= sy + SPEED_Y;
                    else                      sy <= Y_MAX;
                end
            end

            //------------------------------------------------------------------
            // Missile: launch from the ship's nose, then fly straight up
            //------------------------------------------------------------------
            if (m_on) begin
                if (my <= MISSILE_SPEED) m_on <= 1'b0;          // off the top
                else                     my   <= my - MISSILE_SPEED;
            end
            else if (fire_req && enable) begin
                m_on   <= 1'b1;
                mx     <= sx + 11'd15;                          // centre of the ship
                my     <= sy - 11'd6;
                fire_q <= 1'b1;
            end
            fire_req <= 1'b0;
        end

        // catch the rising edge of the fire button at full clock rate.  This is
        // written AFTER the frame_tick block so a press on that exact clock is kept.
        if (btn_fire && !fire_prev && enable && !respawn) fire_req <= 1'b1;

        // alien_swarm tells us the missile hit something (arrives 1 clk after frame_tick)
        if (missile_hit) m_on <= 1'b0;
    end

endmodule
