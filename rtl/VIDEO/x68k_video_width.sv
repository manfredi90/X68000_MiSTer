// Picture width. The line keeps its duration: it only gets more or fewer pixels in the sync
// and in the porches, and x68k_video_clock changes the pixel clock in the same ratio. Each step
// is 1/64 of the line, around the centre of the picture; a porch never loses more than half.
module x68k_video_width (
    input               clk, reset_n,
    input signed  [5:0] width,         // positive: wider
    input        [95:0] config_in,     // from x68k_video_window
    input        [51:0] window_in,
    output reg   [95:0] config_out,
    output reg   [51:0] window_out,
    output reg   [65:0] raster,        // to x68k_raster_ce
    output reg   [19:0] ratio = 0,     // {characters per line, pixels removed}, 0: native
    output reg          valid = 0
);
    reg [153:0] held = 0;
    reg [3:0] age = 0;
    wire signed [5:0] w;
    wire [95:0] cfg;
    wire [51:0] win;
    assign {w, cfg, win} = held;
    wire [7:0] ht = cfg[89:82], hs = cfg[81:74];
    wire [7:0] pic_start = win[51:44], pic_end = win[43:36];

    // zones of the line in characters: sync, back porch, picture, front porch
    wire wrap = pic_end <= pic_start;              // the picture goes past the end of the line
    reg [7:0] back_start;
    reg [8:0] n, sync_len, back_len, front_len;
    reg [4:0] mag;

    // pixels to remove (or to add) in each zone
    reg [9:0] k, left, sync_px;
    reg [10:0] back_max, front_max;
    reg [10:0] back_want, front_want, back_all, front_all;
    reg [9:0] back_px, front_px;
    wire [10:0] total = sync_px + back_px + front_px;
    wire [10:0] removed = w[5] ? -total : total;
    wire [11:0] pixels = {n, 3'd0} - {removed[10], removed};

    always @(posedge clk) begin
        back_start <= (wrap && pic_end > hs) ? pic_end + 1'd1 : hs + 1'd1;
        n          <= ht + 9'd1;
        mag        <= 5'(w[5] ? -w : w);

        sync_len   <= (wrap || pic_start < hs) ? 9'd0 : hs + 9'd1;
        back_len   <= (pic_start >= back_start) ? pic_start - back_start + 9'd1 : 9'd0;
        front_len  <= (wrap || pic_end >= ht) ? 9'd0 : ht - {1'b0, pic_end};

        k          <= 10'((n * mag + 4) >> 3);
        left       <= 10'((({1'b0, pic_start} + pic_end + 10'd2) * mag + 8) >> 4);
        sync_px    <= 10'((sync_len * mag + 4) >> 3);
        back_max   <= !back_len  ? 11'd0 : w[5] ? 11'd1023 : 11'({back_len,  2'b00} - 1'd1);
        front_max  <= !front_len ? 11'd0 : w[5] ? 11'd1023 : 11'({front_len, 2'b00} - 1'd1);

        back_want  <= (left > sync_px) ? left - sync_px : 11'd0;
        front_want <= (k > left) ? k - left : 11'd0;
        // what does not fit on one side goes to the other
        back_all   <= back_want  + ((front_want > front_max) ? front_want - front_max : 11'd0);
        front_all  <= front_want + ((back_want  > back_max)  ? back_want  - back_max  : 11'd0);
        back_px    <= 10'((back_all  > back_max)  ? back_max  : back_all);
        front_px   <= 10'((front_all > front_max) ? front_max : front_all);

        // everything changes together, once the registers are still
        held <= {width, config_in, window_in};
        if (held != {width, config_in, window_in}) age <= 0;
        else if (~&age) age <= age + 1'd1;
        if (&age) begin
            config_out <= cfg;
            window_out <= win;
            raster <= {w[5], sync_px, back_px, front_px, back_start, pic_start, wrap ? 8'hff : pic_end, pixels[11:1]};
            ratio  <= total ? {n, removed} : 20'd0;
            valid  <= 1;
        end
        if (!reset_n) begin
            age   <= 0;
            valid <= 0;
        end
    end
endmodule

// Pixel enable of the raster: while it crosses the sync and the porches the raster makes some
// more steps than the pixels (shorter line) or stands still for some of them (longer line).
module x68k_raster_ce (
    input               clk,
    input               reset_n,
    input               pix_ce,
    input               mid_ce,        // between two pixels
    input        [65:0] raster,
    input         [7:0] hchar,
    input               line_end,      // last pixel of the line
    output              ce,
    output reg          second_half
);
    wire neg;
    wire [9:0] sync_px, back_px, front_px;
    wire [7:0] back_start, pic_start, pic_end;
    wire [10:0] half;
    assign {neg, sync_px, back_px, front_px, back_start, pic_start, pic_end, half} = raster;

    wire [1:0] zone = (hchar > pic_end) ? 2'd3 :
                      (hchar >= back_start && hchar <= pic_start) ? 2'd2 :
                      (hchar < back_start) ? 2'd1 : 2'd0;
    reg  [1:0] zone_d;
    reg  [9:0] left_q;
    wire [9:0] left = (zone == zone_d) ? left_q :
                      (zone == 1) ? sync_px : (zone == 2) ? back_px : (zone == 3) ? front_px : 10'd0;
    wire add  = mid_ce & ~neg & |left;
    wire hold = pix_ce &  neg & |left;
    assign ce = (pix_ce & ~hold) | add;

    reg [11:0] x;
    always @(posedge clk or negedge reset_n)
        if (!reset_n) begin
            zone_d <= 0;
            left_q <= 0;
            x <= 0;
        end else begin
            zone_d <= zone;
            left_q <= left - (add | hold);
            if (pix_ce) x <= (line_end & ce) ? 12'd0 : x + 1'd1;
        end
    always @* second_half = (x >= half);
endmodule
