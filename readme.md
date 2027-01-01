# X68000 CRT for [MiSTer](https://github.com/MiSTer-devel/Main_MiSTer/wiki)

The [official Sharp X68000 core](https://github.com/MiSTer-devel/X68000_MiSTer) with **CRT Adjust**:
the width and the position of the picture on a CRT can be set from the OSD menu, in every video mode
(15, 24 and 31 kHz).

> **Unofficial and AI-assisted.** This project was made with the help of AI. The code was written
> together with Claude. Please do not report its problems to the official core.

## CRT Adjust

| Option | 15 kHz modes | 24 and 31 kHz modes |
|---|---|---|
| **H Width** | -12 to +7 (73% to about 105%) | -8 to +7 (89% to about 112%) |
| **H Position** | -8 to +7 | -8 to +7 |
| **V Position** | -8 to +7 | -8 to +7 |

The 15 kHz modes have their own settings. With everything at 0 the video is the same as in the
official core.

* **Width** changes the pixel clock and the number of pixels in the blanking together. The horizontal
  and vertical frequencies stay the same, and so does the picture on HDMI: no scaling and no blur. At
  each step the monitor may lose the signal for a moment.
* How much wider the picture can get depends on the blanking of the video mode: when there is no
  more room, it stops growing. With *60fps* the picture stops getting narrower at -4.
* A few games (such as *Cotton*) make 15 kHz with the clocks of the 31 kHz modes: they use the 15 kHz
  settings, and their picture stops getting narrower at -4.
* **Position** moves the syncs, never into the picture.
* It works on the native video output: it does nothing with `vga_scaler=1`.

## Installation

Copy `X68000_CRT_*.rbf` from [releases](releases) to the `_Computer` folder of the SD card, or let the
MiSTer Downloader install it and keep it up to date with my
[MiSTer_db](https://github.com/manfredi90/MiSTer_db). It can stay side by side with the official core
and uses the same `games/X68000` folder.

For everything else, `boot.rom` included, see the
[official core](https://github.com/MiSTer-devel/X68000_MiSTer).

## Updates

Every night the changes of the official core are merged here. When they change the core, a new version
is built, its video timing is checked in simulation ([sim/crt](sim/crt)) and it is published.

## Credits

Puu-san, author of the X68000 core, and all the contributors of the
[MiSTer version](https://github.com/MiSTer-devel/X68000_MiSTer). The licenses are the ones of the
official core.
