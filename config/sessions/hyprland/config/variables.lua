-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--  ◈ CORE VARIABLES
-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
-- Native Lua Custom Variables (loads live Matugen colors when available)
local M = {
  mainMod = "SUPER",
  terminal = "kitty",
  active_border = "rgba(cba6f7ff)",
  inactive_border = "rgba(585b70ff)"
}

local ok, matugen = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/colors.lua")
if ok and type(matugen) == "table" then
  if matugen.active_border then M.active_border = matugen.active_border end
  if matugen.inactive_border then M.inactive_border = matugen.inactive_border end
end

return M
