-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--  ◈ WINDOW & LAYER RULES
-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

-- ───────── App Launcher ─────────
hl.window_rule({ match = { title = "^(app-launcher)$" }, float = true })
hl.window_rule({ match = { title = "^(app-launcher)$" }, center = true })
hl.window_rule({ match = { title = "^(app-launcher)$" }, size = "1200 600" })

-- ───────── Picture-in-Picture (Firefox / Browsers) ─────────
hl.window_rule({ match = { title = "^(Picture-in-Picture)$" }, float = true })
hl.window_rule({ match = { title = "^(Picture-in-Picture)$" }, pin = true })
hl.window_rule({ match = { title = "^(Picture-in-Picture)$" }, size = "480 270" })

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
