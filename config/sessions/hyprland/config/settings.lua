-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--  ◈ SETTINGS
-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
local var = require("config.variables")

-- Leer estado persistente de padding (noGaps) desde ~/.config/hypr/settings.json
local no_gaps = false
local sf = io.open((os.getenv("HOME") or "") .. "/.config/hypr/settings.json", "r")
if sf then
  local content = sf:read("*a") or ""
  sf:close()
  if content:match('"noGaps"%s*:%s*true') then
    no_gaps = true
  end
end

-- 1. Configuraciones Estáticas Globales
hl.config({
  general = {
    border_size = no_gaps and 1 or 2,
    gaps_in = no_gaps and 0 or 4,
    gaps_out = no_gaps and 0 or 4,
    float_gaps = 6,
    resize_on_border = true,
    extend_border_grab_area = 30,
    col = {
      active_border = var.active_border,
      inactive_border = var.inactive_border,
    }
  },

  decoration = {
    rounding = no_gaps and 0 or 6,
    active_opacity = 0.92,
    inactive_opacity = 0.85,
    fullscreen_opacity = 1.0,
    blur = {
      enabled = true,
      size = 8,
      passes = 2,
      new_optimizations = true,
    },
    shadow = {
      enabled = not no_gaps,
      range = 12,
      render_power = 3,
      color = "rgba(00000033)",
    },
  },

  input = {
    kb_layout = "us,latam", -- Corregido: Múltiples layouts van en el mismo string
    kb_options = "grp:alt_shift_toggle",
    kb_variant = "",
    kb_model = "",
    kb_rules = "",
    accel_profile = "flat",

    touchpad = {
      natural_scroll = true,
    },
  },

  misc = {
    focus_on_activate = true,
    font_family = "JetBrains Mono",
    disable_hyprland_logo = true,
    disable_splash_rendering = true,
  },

  xwayland = {
    force_zero_scaling = true,
  },

  animations = {
    enabled = true
  }
})

-- Curvas Bezier calibradas por tipo de movimiento
hl.curve("winOpen", {
  type = "bezier",
  points = {
    { 0.05, 0.90 },
    { 0.10, 1.04 },
  },
})

hl.curve("winClose", {
  type = "bezier",
  points = {
    { 0.22, 1.00 },
    { 0.36, 1.00 },
  },
})

hl.curve("fluidMove", {
  type = "bezier",
  points = {
    { 0.16, 1.00 },
    { 0.30, 1.00 },
  },
})

hl.curve("wsSlide", {
  type = "bezier",
  points = {
    { 0.20, 0.95 },
    { 0.25, 1.00 },
  },
})

-- 2. Animaciones fluidas al abrir, cerrar, mover ventanas y cambiar workspaces
local animation_rules = {
  { leaf = "windows",             bezier = "fluidMove", speed = 4.2, style = "popin 55%" },
  { leaf = "windowsIn",           bezier = "winOpen",   speed = 4.2, style = "popin 55%" },
  { leaf = "windowsOut",          bezier = "winClose",  speed = 3.6, style = "popin 60%" },
  { leaf = "windowsMove",         bezier = "fluidMove", speed = 4.5, style = "slide" },
  { leaf = "fadeIn",              bezier = "winClose",  speed = 3.2 },
  { leaf = "fadeOut",             bezier = "winClose",  speed = 3.2 },
  { leaf = "fadeSwitch",          bezier = "fluidMove", speed = 3.5 },
  { leaf = "fadeDim",             bezier = "fluidMove", speed = 3.5 },
  { leaf = "border",              bezier = "fluidMove", speed = 4.5 },
  { leaf = "workspaces",          bezier = "wsSlide",   speed = 4.5, style = "slidefade 15%" },
  { leaf = "specialWorkspaceIn",  bezier = "winOpen",   speed = 4.0, style = "slidevert" },
  { leaf = "specialWorkspaceOut", bezier = "winClose",  speed = 3.6, style = "slidevert" },
  { leaf = "layersIn",            bezier = "winClose",  speed = 3.2, style = "fade" },
  { leaf = "layersOut",           bezier = "winClose",  speed = 3.0, style = "fade" },
}

for _, anim in ipairs(animation_rules) do
  hl.animation({
    leaf = anim.leaf,
    enabled = true,
    bezier = anim.bezier,
    speed = anim.speed,
    style = anim.style,
  })
end
