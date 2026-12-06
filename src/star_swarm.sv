//------------------------------------------------------------------------------
// star_swarm.sv  (TOP LEVEL, LAYER 1)              OWNER: Person A (Graphics/Top)
//
// Layer 1: moving starfield background + a rocket that moves and shoots.
//
//   BTNL / BTNR / BTNU / BTND : move rocket left / right / up / down
//   BTNC                      : fire
//   CPU RESET                 : put the rocket back at the start
//   VGA                       : 800 x 600 @ 60 Hz
//   LED15..LED11              : show which buttons are pressed (U, D, L, R, C)
//
// Everything runs on ONE clock (40 MHz pixel clock); once-per-frame work uses
// the one-clock pulse frame_tick.
//------------------------------------------------------------------------------
module star_swarm (
    input  logic        clk_in,        // 100 MHz
    input  logic        cpu_resetn,    // active-low reset button

    input  logic        btnc,
    input  logic        btnu,
    input  logic        btnd,
    input  logic        btnl,
    input  logic        btnr,

    output logic [3:0]  VGA_red,
    output logic [3:0]  VGA_green,
    output logic [3:0]  VGA_blue,
    output logic        VGA_hsync,
    output logic        VGA_vsync,

    output logic [15:0] LED
);

    //--------------------------------------------------------------------------
    // Clock, reset, frame tick
    //--------------------------------------------------------------------------
    logic pxl_clk;                     // 40 MHz (clk_wiz_0 from Lab 6)

    clk_wiz_0 clk_wiz_inst_0 (
        .clk_in1 (clk_in),
        .clk_out1(pxl_clk)
    );

    logic rst_s0 = 1'b1, rst = 1'b1;   // synchronized, active-high reset
    always_ff @(posedge pxl_clk) begin
        rst_s0 <= ~cpu_resetn;
        rst    <= rst_s0;
    end

    logic [10:0] pixel_row, pixel_col;
    logic [3:0]  r_in, g_in, b_in;
    logic        vsync;
    logic        vsync_d = 1'b1;
    logic        frame_tick;
    logic [9:0]  frame_cnt = '0;

    always_ff @(posedge pxl_clk) begin
        vsync_d <= vsync;
        if (frame_tick) frame_cnt <= frame_cnt + 10'd1;
    end
    assign frame_tick = vsync_d & ~vsync;   // start of vertical sync = end of a frame

    //--------------------------------------------------------------------------
    // Buttons
    //--------------------------------------------------------------------------
    logic b_c, b_u, b_d, b_l, b_r;
    btn_debounce db_c (.clk(pxl_clk), .btn_in(btnc), .btn_out(b_c));
    btn_debounce db_u (.clk(pxl_clk), .btn_in(btnu), .btn_out(b_u));
    btn_debounce db_d (.clk(pxl_clk), .btn_in(btnd), .btn_out(b_d));
    btn_debounce db_l (.clk(pxl_clk), .btn_in(btnl), .btn_out(b_l));
    btn_debounce db_r (.clk(pxl_clk), .btn_in(btnr), .btn_out(b_r));

    //--------------------------------------------------------------------------
    // Rocket (player) -- always enabled in Layer 1, nothing to hit yet
    //--------------------------------------------------------------------------
    logic [10:0] ship_x, ship_y, missile_x, missile_y;
    logic        missile_active, fire_pulse;

    player ply (
        .clk           (pxl_clk),
        .frame_tick    (frame_tick),
        .respawn       (rst),
        .enable        (!rst),
        .btn_l         (b_l),
        .btn_r         (b_r),
        .btn_u         (b_u),
        .btn_d         (b_d),
        .btn_fire      (b_c),
        .missile_hit   (1'b0),
        .ship_x        (ship_x),
        .ship_y        (ship_y),
        .missile_active(missile_active),
        .missile_x     (missile_x),
        .missile_y     (missile_y),
        .fire_pulse    (fire_pulse)
    );

    //--------------------------------------------------------------------------
    // Video
    //--------------------------------------------------------------------------
    renderer draw (
        .pixel_row     (pixel_row),
        .pixel_col     (pixel_col),
        .frame_cnt     (frame_cnt),
        .missile_active(missile_active),
        .missile_x     (missile_x),
        .missile_y     (missile_y),
        .ship_x        (ship_x),
        .ship_y        (ship_y),
        .red           (r_in),
        .green         (g_in),
        .blue          (b_in)
    );

    vga_sync vga_driver (
        .pixel_clk(pxl_clk),
        .red_in   (r_in),
        .green_in (g_in),
        .blue_in  (b_in),
        .red_out  (VGA_red),
        .green_out(VGA_green),
        .blue_out (VGA_blue),
        .pixel_row(pixel_row),
        .pixel_col(pixel_col),
        .hsync    (VGA_hsync),
        .vsync    (vsync)
    );
    assign VGA_vsync = vsync;

    //--------------------------------------------------------------------------
    // LEDs: button test
    //--------------------------------------------------------------------------
    assign LED[15:11] = {b_u, b_d, b_l, b_r, b_c};
    assign LED[10:1]  = '0;
    assign LED[0]     = missile_active;

endmodule
