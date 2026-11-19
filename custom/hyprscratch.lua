-- ═══════════════════════════════════════════════════════════════════════════
-- SCRATCHPADS — THE ONLY FILE YOU EDIT.
--
-- One line per keybind. The scratchpad itself is defined in
-- ~/.config/hypr/hyprscratch.conf (same `name`); all mechanics -- focus
-- grabbing, geometry re-draws, grouping -- live in custom/lib/hyprscratch.lua
-- and are applied automatically. `title` must match the window's CREATION-TIME
-- initialTitle or initialClass (check with `hyprctl clients`), never the live
-- title.
--
-- GROUPING IS AUTOMATIC: entries sharing a base key form a group.
--   { key = "SUPER + A", ... }         <- the group's MAIN (plain SUPER+K)
--   { key = "ALT + SUPER + A", ... }   <- member (extra mods)
--   SUPER+A      hides whichever group window is up; if none, summons MAIN.
--   ALT+SUPER+A  summons that member, hiding any sibling first.
-- Add `grouped = false` to an entry to opt it out (plain toggle).
--
-- Optional fields: pre = "cmd" (run before toggle);
--   settle = { delay = ms, w = px, h = px } (re-assert geometry after show);
--   settle_cold = { delay = ms, w = frac, h = frac } (first launch only,
--   fractions of the active monitor).
-- ═══════════════════════════════════════════════════════════════════════════
local scratchpads = {
	-- System monitor
	{ key = "SUPER + B", name = "btop", title = "btop" },

	-- Calculator (two keys -> same toggle; XF86 key has no SUPER -> ungrouped)
	{ key = "ALT + SUPER + C", name = "Calculator", title = "Calculator" },
	{ key = "XF86Calculator", name = "Calculator", title = "Calculator" },

	-- Collaboration tools (group U: ClickUp main, Docmost member)
	{ key = "SUPER + U", name = "ClickUp", title = "ClickUp" },
	{ key = "ALT + SUPER + U", name = "Docmost", title = "Docmost" },

	-- Messaging (group M: Mattermost main, Signal member)
	{ key = "SUPER + M", name = "Mattermost", title = "Mattermost" },
	{ key = "ALT + SUPER + M", name = "Signal", title = "Signal" },

	{ key = "SUPER + V", name = "Jitsi_Meet", title = "Jitsi Meet" },

	-- Mail (group I: Gmail Profile 0 main; Gmail 4 + Zoho members)
	{ key = "SUPER + I", name = "Gmail_Profile_0", title = "brave-mail.google.com__-Profile_0" },
	{ key = "ALT + SUPER + I", name = "Gmail_Profile_4", title = "brave-mail.google.com__-Profile_4" },
	{ key = "SUPER + CTRL + I", name = "Zoho_Mail", title = "Zoho Mail" },

	-- AI chats (group A: Claude main, ChatGPT + AI Studio members)
	-- ChatGPT title = its initialTitle (www.chatgpt.com_/), NOT "ChatGPT - Brave".
	{ key = "SUPER + A", name = "Claude", title = "Claude" },
	{ key = "ALT + SUPER + A", name = "ChatGPT", title = "www.chatgpt.com_/" },
	{ key = "CTRL + SUPER + A", name = "AI_Studio_Profile_0", title = "brave-mojogeknlbnppmajemmkcfkilgaapppk-Profile_0" },
	-- AI_Studio_Profile_1 (key SUPER+SHIFT+ALT+A?) lives only in hyprscratch.conf for now.

	-- Obsidian (group Semicolon: neovide main, GUI member)
	{ key = "SUPER + Semicolon", name = "neovide-obsidian-vault", title = "neovide-obsidian-vault" },
	{ key = "ALT + SUPER + Semicolon", name = "obsidian", title = "obsidian" },

	-- Clipboard history / character picker
	{ key = "SUPER + Return", name = "cliphist", title = "cliphist" },
	{ key = "SUPER + E", name = "chars", title = "chars" },

	-- Looking Glass: start the qmk-win VM if it's down, then attach.
	{ key = "SUPER + R", name = "Looking_Glass", title = "looking-glass-client",
		pre = os.getenv("HOME") .. "/.config/hypr/custom/scripts/ensure-qmk-win.sh" },

	-- Figma: Electron reshapes after map -- re-assert geometry 0.5s after show.
	{ key = "SUPER + ALT + F", name = "Figma", title = "figma-linux",
		settle = { delay = 500, w = 3560, h = 2060 } },

	-- YouTube Music: redraw only on FIRST launch (40%/60% of the monitor), so
	-- manual resizes survive later toggles.
	{ key = "SUPER + Y", name = "YouTube_Music", title = "YouTube Music",
		settle_cold = { delay = 500, w = 0.40, h = 0.60 } },
}

require("custom.lib.hyprscratch").install(scratchpads)
