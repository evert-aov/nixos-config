-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
--  ◈ MONITORS
-- ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
hl.monitor({
  output = "eDP-1",
  mode = "1920x1080@60",
  position = "0x0",
  scale = 1.25,
})

-- Apply the last layout accepted and verified by the monitor panel.
local savedLayout = os.getenv("HOME") .. "/.config/hypr/monitors-generated.lua"
local savedFile = io.open(savedLayout, "r")
if savedFile then
  savedFile:close()
  dofile(savedLayout)
end
