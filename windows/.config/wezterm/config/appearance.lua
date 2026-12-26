local gpu_adapters = require('utils.gpu-adapter')
local colors = require('colors.custom')
local oled = require('colors.oled')

---@type Config
return {
   max_fps = 120,
   front_end = 'WebGpu', ---@type 'WebGpu' | 'OpenGL' | 'Software'
   webgpu_power_preference = 'HighPerformance',
   webgpu_preferred_adapter = gpu_adapters:pick_best(),
   -- webgpu_preferred_adapter = gpu_adapters:pick_manual('Dx12', 'IntegratedGpu'),
   -- webgpu_preferred_adapter = gpu_adapters:pick_manual('Gl', 'Other'),
   underline_thickness = '1.5pt',

   -- cursor
   animation_fps = 120,
   cursor_blink_ease_in = 'EaseOut',
   cursor_blink_ease_out = 'EaseOut',
   default_cursor_style = 'BlinkingBlock',
   cursor_blink_rate = 650,

   -- color scheme
   colors = colors,

   -- background: solid true black, no layers / images / opacity (pixels fully off on OLED)

   -- scrollbar
   enable_scroll_bar = false,

   -- tab bar: retro (cell-drawn) bar so every pixel follows the OLED palette
   enable_tab_bar = true,
   hide_tab_bar_if_only_one_tab = false,
   use_fancy_tab_bar = false,
   tab_bar_at_bottom = false,
   tab_max_width = 24,
   show_tab_index_in_tab_bar = false,
   show_new_tab_button_in_tab_bar = true,
   switch_to_last_active_tab_when_closing_tab = true,

   -- command palette
   command_palette_fg_color = oled.text,
   command_palette_bg_color = oled.chrome0,
   command_palette_font_size = 12,
   command_palette_rows = 25,

   -- window: opaque, no acrylic / mica / blur
   window_decorations = 'INTEGRATED_BUTTONS|RESIZE',
   integrated_title_button_style = 'Windows',
   integrated_title_button_color = oled.dim,
   window_background_opacity = 1.0,
   text_background_opacity = 1.0,
   win32_system_backdrop = 'Disable',
   window_padding = {
      left = 14,
      right = 14,
      top = 10,
      bottom = 8,
   },
   adjust_window_size_when_changing_font_size = false,
   window_close_confirmation = 'NeverPrompt',
   window_frame = {
      active_titlebar_bg = oled.black,
      inactive_titlebar_bg = oled.black,
      active_titlebar_fg = oled.text,
      inactive_titlebar_fg = oled.subtle,
      active_titlebar_border_bottom = oled.hairline,
      inactive_titlebar_border_bottom = oled.black,
      button_fg = oled.dim,
      button_bg = oled.black,
      button_hover_fg = oled.bright,
      button_hover_bg = oled.chrome2,
   },
   -- dim unfocused panes without washing out true black
   inactive_pane_hsb = {
      saturation = 0.9,
      brightness = 0.6,
   },

   visual_bell = {
      fade_in_function = 'EaseIn',
      fade_in_duration_ms = 250,
      fade_out_function = 'EaseOut',
      fade_out_duration_ms = 250,
      target = 'CursorColor',
   },
}
