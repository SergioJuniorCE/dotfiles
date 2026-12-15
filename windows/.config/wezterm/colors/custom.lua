-- OLED: true-black canvas, zinc chrome, high-contrast ANSI tuned for OLED panels
local oled = require('colors.oled')

local colorscheme = {
   foreground = oled.text,
   background = oled.black,
   cursor_bg = oled.bright,
   cursor_border = oled.bright,
   cursor_fg = oled.black,
   selection_bg = '#2a3350',
   selection_fg = oled.bright,
   ansi = {
      '#18181b', -- black (raised off #000 so it stays visible)
      oled.red,
      oled.green,
      oled.yellow,
      '#60a5fa', -- blue
      oled.magenta,
      oled.cyan,
      '#d4d4d8', -- white
   },
   brights = {
      '#52525b', -- black
      '#ff8597', -- red
      '#86efac', -- green
      '#fde047', -- yellow
      '#93c5fd', -- blue
      '#d8b4fe', -- magenta
      '#67e8f9', -- cyan
      oled.bright, -- white
   },
   tab_bar = {
      background = oled.black,
      inactive_tab_edge = oled.hairline,
      active_tab = { bg_color = oled.chrome2, fg_color = oled.bright },
      inactive_tab = { bg_color = oled.chrome0, fg_color = oled.subtle },
      inactive_tab_hover = { bg_color = oled.chrome1, fg_color = oled.text },
      new_tab = { bg_color = oled.black, fg_color = oled.subtle },
      new_tab_hover = { bg_color = oled.chrome1, fg_color = oled.accent },
   },
   visual_bell = oled.chrome2,
   indexed = {
      [16] = oled.orange,
      [17] = '#ffb4a8',
   },
   scrollbar_thumb = oled.hairline,
   split = oled.hairline,
   compose_cursor = oled.orange,
}

return colorscheme
