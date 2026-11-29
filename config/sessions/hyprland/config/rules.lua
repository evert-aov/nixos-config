-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--  ◈ WINDOW & LAYER RULES
-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

-- ───────── App Launcher ─────────
hl.window_rule({ match = { title = "^(app-launcher)$" }, float = true })
hl.window_rule({ match = { title = "^(app-launcher)$" }, center = true })
hl.window_rule({ match = { title = "^(app-launcher)$" }, size = "1200 600" })

-- ───────── Picture-in-Picture (Firefox / Browsers) ─────────
for _, pip_title in ipairs({ "^(Picture-in-Picture)$", "^(Imagen en imagen)$" }) do
  hl.window_rule({ match = { title = pip_title }, float = true })
  hl.window_rule({ match = { title = pip_title }, pin = true })
  hl.window_rule({ match = { title = pip_title }, size = "480 270" })
end

-- ───────── Floating Scratchpad Terminal (Super + `) ─────────
hl.window_rule({ match = { class = "^(scratchpad-term)$" }, float = true })
hl.window_rule({ match = { class = "^(scratchpad-term)$" }, center = true })
hl.window_rule({ match = { class = "^(scratchpad-term)$" }, size = "1100 650" })
hl.window_rule({ match = { class = "^(scratchpad-term)$" }, workspace = "special:scratchpad silent" })

-- ───────── Floating Android Mirror (scrcpy) ─────────
hl.window_rule({ match = { title = "^(Android Phone)$" }, float = true })
hl.window_rule({ match = { title = "^(Android Phone)$" }, center = true })

-- ───────── Floating System Utilities & Dialogs ─────────
for _, cls in ipairs({
  "^(org\\.pulseaudio\\.pavucontrol)$",
  "^(pavucontrol)$",
  "^(\\.blueman-manager-wrapped)$",
  "^(blueman-manager)$",
  "^(nm-connection-editor)$",
  "^(xdg-desktop-portal-gtk)$",
}) do
  hl.window_rule({ match = { class = cls }, float = true })
  hl.window_rule({ match = { class = cls }, center = true })
end
