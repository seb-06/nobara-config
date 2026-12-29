-- Your keybinds. dms setup never overwrites this file.
-- Loaded after binds.lua: binding a stock key here replaces it, hl.unbind("SUPER + X") frees it.
-- Saving in the DMS keybind editor rewrites this file and keeps only hl.bind/hl.unbind lines.

hl.unbind("SUPER + B")
hl.bind("SUPER + B", hl.dsp.exec_cmd("dms ipc call defaultApp browser"), { description = "Default Web Browser: Open" })
hl.unbind("SUPER + E")
hl.bind("SUPER + E", hl.dsp.exec_cmd("dfiles"), { description = "open file explorer" })
hl.unbind("CTRL + ALT + space")
hl.bind("CTRL + ALT + space", hl.dsp.global("com.anthropic.Claude:F22FC36152A7F722D8B325192D55521D-Ctrl+Alt+Space"), { description = "Claude shortcut: Ctrl+Alt+Space" })
