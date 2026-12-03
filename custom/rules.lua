-- Custom window / layer / workspace rules.
-- Reconstructed by hand from the pre-migration rules.conf (the hyprconf2lua
-- output had placed every effect into match.class, which is wrong).
-- Window/layer rules: https://wiki.hyprland.org/Configuring/Window-Rules/

-- Chrome/Electron file dialogs (open/save pickers) are hosted by the KDE
-- xdg-desktop-portal backend. Its dialog titles vary ("Save File", "All
-- Files", ...), so match by class and float + center every one of them;
-- otherwise the portal places them near the parent window and the Save/
-- Cancel buttons can end up off-screen.
hl.window_rule({
	match = { class = "^org\\.freedesktop\\.impl\\.portal\\.desktop\\.kde$" },
	float = true,
	center = true,
})

-- Jitsi screen-share indicator — shove offscreen (move needs both x and y).
hl.window_rule({
	match = { title = "^(jitsi\\.mulletware\\.io is sharing your screen.)$" },
	move = { "-100", "-100" },
})

-- Floating popup window at a default size.
hl.window_rule({
	match = { title = "^(Untitled - Google Chrome)$" },
	float = true,
	size = { "1000", "600" },
})

-- DevTools.
hl.window_rule({ match = { title = "^DevTools" }, tile = true })

-- Calculator: float at a sane size in the bottom-right corner -- 2% off the
-- right edge, 5% off the bottom. gnome-calculator's class is org.gnome.Calculator
-- and it ignores size rules (it constrains to a ~360px min width), so the move
-- expression uses the window-rule position vars (window_w/h, monitor_w/h -- all
-- logical, evaluated by muParser) to adapt to whatever size it actually takes.
-- The old rule omitted `float` (so size/move were ignored on the tiled window)
-- and used the brittle `100%-400px` form, which never parsed -- landing it
-- centered. No show-time move is needed; the position set here persists across
-- hyprscratch show/hide (which only re-applies float+size, keeping top-left).
-- hl.window_rule({
-- 	match = { title = "^(Calculator)$" },
-- 	float = true,
-- 	size = { "400", "600" },
-- 	move = { "monitor_w - window_w - monitor_w * 0.02", "monitor_h - window_h - monitor_h * 0.05" },
-- })
--
-- -- ClickUp (title match).
-- hl.window_rule({
-- 	match = { title = "^ClickUp$" },
-- 	float = true,
-- 	size = { "49%", "98%" },
-- 	move = { "0.4%", "1%" },
-- })
--
-- -- Mattermost.
-- hl.window_rule({
-- 	match = { title = "^Mattermost$" },
-- 	float = true,
-- 	size = { "80%", "80%" },
-- 	center = true,
-- })
--
-- -- Jitsi Meet.
-- hl.window_rule({
-- 	match = { title = "^Jitsi Meet" },
-- 	float = true,
-- 	size = { "100%", "100%" },
-- 	center = true,
-- })
--
-- -- Zoho Mail.
-- hl.window_rule({
-- 	match = { title = "^Zoho Mail$" },
-- 	float = true,
-- 	size = { "60%", "80%" },
-- 	center = true,
-- })
--
-- -- Gmail (both profiles; same geometry as Zoho Mail). These are --app=URL
-- -- windows, so match on class: Brave derives a stable app_id from the URL +
-- -- profile directory (brave-mail.google.com__-Profile_0 / -Profile_4), while the
-- -- title is dynamic ("Inbox - ... - Gmail"). See hyprscratch.conf Gmail_Profile_*.
-- hl.window_rule({
-- 	match = { class = "^brave-mail\\.google\\.com__-Profile_[04]$" },
-- 	float = true,
-- 	size = { "60%", "80%" },
-- 	center = true,
-- })
--
-- -- ChatGPT.
-- -- hl.window_rule({
-- -- 	match = { title = "www.chatgpt.com_/" },
-- -- 	float = true,
-- -- 	size = { "80%", "99.5%" },
-- -- 	move = { "0%", "-1.2%" },
-- -- })
--
-- -- Claude.
-- hl.window_rule({
-- 	match = { title = "^Claude" },
-- 	float = true,
-- 	size = { "80%", "99.5%" },
-- 	move = { "0%", "-1.2%" },
-- })
--
-- -- Google AI Studio.
-- -- hl.window_rule({
-- -- 	match = { title = "^Google AI Studio" },
-- -- 	float = true,
-- -- 	size = { "80%", "99.5%" },
-- -- move = { "0%", "-1.2%" },
-- -- })
--
-- -- -- YouTube Music.
-- -- hl.window_rule({
-- -- 	match = { title = "^YouTube Music" },
-- -- 	float = true,
-- -- 	size = { "40%", "60%" },
-- -- 	center = true,
-- -- })
--
-- -- ClickUp (class match).
-- hl.window_rule({
-- 	match = { class = "^ClickUp$" },
-- 	float = true,
-- 	size = { "49%", "98%" },
-- 	move = { "0.4%", "1%" },
-- })

-- Steam apps — fullscreen.
hl.window_rule({ match = { class = "^steam_app.*" }, fullscreen = true })
-- Looking Glass client (VM display passthrough) — always true fullscreen.
hl.window_rule({ match = { class = "^looking-glass-client$" }, fullscreen = true })
-- .exe apps — fullscreen.
hl.window_rule({ match = { class = "^.*\\.exe$" }, fullscreen = true })
-- Steam apps (alternate pattern).
hl.window_rule({ match = { class = "^steam.*app.*" }, fullscreen = true })

-- Bitwarden extension.
hl.window_rule({ match = { class = ".*nngceckbapebfimnlniiiahkandclblb.*" }, float = true })
hl.window_rule({ match = { title = "Bitwarden" }, size = { "200", "400" } })

-- -- pgmodeler.
-- hl.window_rule({ match = { class = "^pgmodeler$" }, float = true })
-- hl.window_rule({ match = { title = "^pgModeler  - .*" }, tile = true })

-- swayimg - always open fullscreen.
-- NOTE: the naive static rule `hl.window_rule({ match = { class = "^swayimg$" },
-- fullscreen = true })` does NOT work here. swayimg is Wayland-native and sizes its
-- toplevel to the image AFTER mapping, without itself requesting fullscreen.
-- Hyprland applies the static rule at open, but the client's subsequent
-- configure/commit drops the fullscreen state (verified: a fresh swayimg comes
-- up with fs=0). steam/looking-glass/.exe rules appear to work only because
-- those apps self-request fullscreen at the protocol level; swayimg does not.
-- Dispatching fullscreen from a `window.open` listener (fired after the window
-- is fully initialized) reliably sticks, so we use that instead.
hl.on("window.open", function(w)
	if w ~= nil and w.class == "swayimg" and w.address ~= nil then
		hl.dispatch(hl.dsp.window.fullscreen({
			mode = "fullscreen",
			action = "set",
			window = "address:" .. w.address,
		}))
	end
end)

----------------------------------------------------------------------
-- Terminal focus guard (replaces scripts/term-focus-guard.sh + the dead
-- custom/term-focus-guard.conf fragment, which is no longer sourced in 0.55).
--
-- A static catch-all no_initial_focus rule would also stop the ONLY window on
-- screen from focusing. We want to block focus-theft only WHILE the floating
-- terminal scratchpad is visible, and let lone windows focus normally when it
-- is hidden. So this is a NAMED rule toggled at runtime via :set_enabled().
--
-- The rule has to follow the terminal for the whole session, not just at load:
-- until 2026-11-30 it was set once here and again by the Alt+Space toggle in
-- custom/lib/hyprscratch.lua, which is no longer loaded, so it latched at
-- whatever the last reload saw (armed forever = nothing focuses anywhere;
-- disarmed forever = any new window focuses and spotless hides the terminal).
--
-- `local` is enough: everything that touches it lives in this chunk.
local term_focus_guard = hl.window_rule({
	name = "term-focus-guard",
	match = { class = ".*" },
	no_initial_focus = true,
})

-- Is the floating terminal scratchpad currently shown on a normal workspace?
-- (hyprscratch parks a hidden scratchpad on a special workspace.) Matches the
-- stable creation-time initial_title, NOT the live tmux-driven title.
local function visible_terminal()
	for _, w in ipairs(hl.get_windows()) do
		if
			w.initial_title == "terminal"
			and w.mapped
			and w.workspace
			and not w.workspace.special
			and w.workspace.id > 0
		then
			return w
		end
	end
	return nil
end

local function terminal_visible()
	return visible_terminal() ~= nil
end

-- hyprscratch shows/hides the pad with a silent workspace move (verified on
-- 0.57.2: both directions emit window.move_to_workspace), so re-derive the
-- guard from actual window state on every event that can change the answer.
-- The slow repeat is a safety net for any path that moves the pad without an
-- event; it only writes when the state is actually wrong.
local function sync_term_focus_guard()
	local want = terminal_visible()
	if term_focus_guard:is_enabled() ~= want then
		term_focus_guard:set_enabled(want)
	end
end

sync_term_focus_guard()

-- A new FLOATING window maps above everything, focused or not (verified on
-- 0.57.2 by sampling the pixel under the newcomer). Keep the terminal on top
-- of it: raising the active window does not move focus (verified), and the
-- active window is still the terminal because the guard denied the newcomer
-- its initial focus. Only raise when that actually holds.
hl.on("window.open", function(w)
	sync_term_focus_guard() -- also covers the terminal's own cold launch
	local term = visible_terminal()
	if w and w.floating and term and tostring(w.address) ~= tostring(term.address) then
		local active = hl.get_active_window()
		if active and tostring(active.address) == tostring(term.address) then
			hl.dispatch(hl.dsp.window.bring_to_top())
		end
	end
end)
hl.on("window.move_to_workspace", sync_term_focus_guard) -- show / hide / clean
hl.on("window.close", sync_term_focus_guard)
hl.on("window.destroy", sync_term_focus_guard)
hl.timer(sync_term_focus_guard, { timeout = 500, type = "repeat" })

-- dlna video picker — ephemeral floating terminal, same geometry the old
-- hyprscratch scratchpad used (60%x80% at 20%/10%)
hl.window_rule({
	match = { title = "^dlna-picker$" },
	float = true,
	size = { "(monitor_w*0.60)", "(monitor_h*0.80)" },
	move = { "(monitor_w*0.20)", "(monitor_h*0.10)" },
})

-- Floating windows don't grab focus on open the way tiled ones do (seen when
-- the picker spawns over another floating window). Focus it explicitly on
-- map; the window.active focus change then triggers pointer-focus.lua's
-- jiggle, which re-resolves pointer/scroll focus under the cursor.
hl.on("window.open", function(w)
	if w and w.title == "dlna-picker" then
		hl.dispatch(hl.dsp.focus({ window = "title:^dlna-picker$" }))
	end
end)
