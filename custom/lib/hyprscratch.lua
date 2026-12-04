-- Scratchpad bind MECHANICS. NEVER EDIT THIS FILE.
-- Everything here is driven by the pure-data table in custom/hyprscratch.lua.
-- Adding a scratchpad = add one line THERE (and a block in hyprscratch.conf);
-- grouping, focus-grab, geometry re-draws all happen automatically.
--
-- What this module does, in one screen:
--   1. Binds each table entry to its key.
--   2. AUTO-GROUPS entries that share a base key: any entry whose key is
--      SUPER+<K> (no other mods) plus entries with extra mods (ALT+SUPER+K,
--      CTRL+SUPER+K, ...) form one group. The plain SUPER+<K> entry is the
--      group's MAIN.
--        SUPER+<K>      -> if any group window is visible, hide them all;
--                          otherwise summon the main.  (one muscle memory)
--        <mods>+SUPER+K -> summon that member, hiding any sibling first.
--      Entries without SUPER in the key, lone entries, and entries with
--      `grouped = false` get a plain toggle.
--   3. Focus model: the floating terminal scratchpad is protected by a NAMED
--      no_initial_focus rule ("term-focus-guard", defined in custom/rules.lua)
--      that is ARMED only while the terminal is visible, so ordinary windows
--      opening beneath it don't steal focus. Every OTHER scratchpad must grab
--      focus the moment it opens; toggle_pad() reconciles the two.
--   4. Optional per-entry data fields, handled generically:
--        pre         shell command run before the toggle (e.g. ensure a VM)
--        settle      { delay=ms, w=px, h=px } re-assert geometry after every
--                    show (Electron apps that reshape themselves after map)
--        settle_cold { delay=ms, w=frac, h=frac } same, but only on the very
--                    first launch, sizes as fractions of the active monitor
--        grouped     false -> never group this entry (plain toggle)
local M = {}

-- ───────────────────────── focus-guard plumbing ──────────────────────────

-- Is the floating terminal scratchpad currently shown on a normal workspace?
-- (hyprscratch parks a hidden scratchpad on a special workspace.) This is also
-- the condition that arms term-focus-guard, so it doubles as the guard's
-- intended state. Matches the stable creation-time initialTitle, NOT the
-- current title ("terminal - <app>", driven by tmux set-titles).
local function terminal_visible()
	for _, w in ipairs(hl.get_windows()) do
		if
			w.initial_title == "terminal"
			and w.mapped
			and w.workspace
			and not w.workspace.special
			and w.workspace.id > 0
		then
			return true
		end
	end
	return false
end

-- After toggling the terminal, mirror its visibility onto term-focus-guard:
-- guard ON while visible (new windows don't steal focus), OFF when hidden.
local function sync_term_focus_guard()
	if not term_focus_guard then
		return
	end
	term_focus_guard:set_enabled(terminal_visible())
end

-- Is a scratchpad process running AT ALL -- mapped on any workspace, normal OR
-- special? Matches on the stable creation-time initialTitle/initialClass (the
-- live title can change after mapping -- e.g. fzf rewrites it inside the
-- cliphist terminal). Only a window that exists nowhere is a true COLD launch.
local function pad_running(match_title)
	for _, w in ipairs(hl.get_windows()) do
		if (w.initial_title == match_title or w.initial_class == match_title) and w.mapped then
			return true
		end
	end
	return false
end

-- Find a scratchpad window by stable creation-time title/class, but ONLY when
-- currently shown (mapped on a normal workspace). hyprscratch hides by parking
-- on a special workspace, so this returns nil while hidden.
local function find_visible_pad(title)
	for _, w in ipairs(hl.get_windows()) do
		if
			(w.initial_title == title or w.initial_class == title)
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

-- Toggle a pad, ensuring it grabs focus even while term-focus-guard is armed.
--
-- The guard suppresses the INITIAL focus of any window that maps while armed.
-- hyprscratch's cold-launch path relies on that initial focus; its warm path
-- (show of an already-running app) focuses explicitly, which the guard can't
-- touch. So a freshly-spawned pad maps UNFOCUSED while the terminal is open --
-- the "press the hotkey twice just to focus it" symptom. Fix: on a COLD launch
-- while the guard is ARMED, briefly disarm, then re-arm (mirroring terminal
-- visibility) once the window has mapped (~2s give-up).
local function toggle_pad(name, match_title)
	local armed = term_focus_guard ~= nil and term_focus_guard:is_enabled()
	if pad_running(match_title) or not armed then
		hl.exec_cmd("hyprscratch toggle " .. name)
		return
	end

	term_focus_guard:set_enabled(false)
	hl.exec_cmd("hyprscratch toggle " .. name)

	local attempts = 0
	local timer
	timer = hl.timer(function()
		attempts = attempts + 1
		if pad_running(match_title) or attempts >= 20 then
			if timer then
				timer:set_enabled(false)
			end
			sync_term_focus_guard()
		end
	end, { timeout = 100, type = "repeat" })
end

-- ───────────────────────── geometry re-draws ─────────────────────────────

-- Re-draw a pad's geometry ({ size = {w,h}, center = true }) after a delay.
-- Some apps (Electron: Figma) map at one size, then reshape themselves,
-- clobbering the geometry hyprscratch applied at SHOW time. Re-asserting after
-- the app settles puts it back. On a HIDE the window is on a special workspace
-- so find_visible_pad returns nil and this correctly no-ops.
local function redraw_after(title, geometry, delay_ms)
	hl.timer(function()
		local w = find_visible_pad(title)
		if not w then
			return
		end
		local addr = "address:" .. w.address
		if geometry.size then
			hl.dispatch(hl.dsp.window.resize({
				x = geometry.size[1],
				y = geometry.size[2],
				relative = false, -- exact pixel size (not a delta)
				window = addr,
			}))
		end
		if geometry.center then
			hl.dispatch(hl.dsp.window.center({ window = addr }))
		end
	end, { timeout = delay_ms, type = "oneshot" })
end

-- ──────────────────────────── summon / hide ───────────────────────────────

local function hide_pad(sp)
	hl.exec_cmd("hyprscratch hide " .. sp.name)
end

local function pad_visible(sp)
	return find_visible_pad(sp.title) ~= nil
end

-- Summon (warm-show or cold-launch) an entry, honoring its optional data
-- fields: pre / settle / settle_cold.
local function summon(sp)
	local cold = sp.settle_cold ~= nil and not pad_running(sp.title)
	if sp.pre then
		hl.exec_cmd(sp.pre)
	end
	toggle_pad(sp.name, sp.title)
	if sp.settle then
		redraw_after(sp.title, { size = { sp.settle.w, sp.settle.h }, center = true }, sp.settle.delay)
	elseif sp.settle_cold and cold then
		-- Only on the very first launch, so the user's own resize/move survives
		-- later toggles. Sizes are monitor-relative fractions, so they track
		-- resolution / multi-monitor changes.
		local m = hl.get_active_monitor()
		if m then
			redraw_after(sp.title, {
				size = {
					math.floor(m.width * sp.settle_cold.w),
					math.floor(m.height * sp.settle_cold.h),
				},
				center = true,
			}, sp.settle_cold.delay)
		end
	end
end

-- ─────────────────── auto-grouping by shared base key ────────────────────

-- Split "CTRL + SUPER + A" into mods {CTRL, SUPER} and base key "A".
local function split_key(key)
	local parts = {}
	for tok in key:gmatch("[^%s+]+") do
		table.insert(parts, tok)
	end
	return parts
end

-- Build groups[base_key] = { main = entry|nil, members = {entry,...} } from
-- the data table. A group only forms when >= 2 SUPER-bearing entries share a
-- base key. `main` is the entry whose key is exactly "SUPER + <base>".
local function derive_groups(pads)
	local groups = {}
	for _, sp in ipairs(pads) do
		sp._parts = split_key(sp.key)
		local n = #sp._parts
		if n >= 2 and sp.grouped ~= false then
			local has_super = false
			for i = 1, n - 1 do
				if sp._parts[i] == "SUPER" then
					has_super = true
				end
			end
			if has_super then
				local base = sp._parts[n]
				local g = groups[base] or { main = nil, members = {} }
				if n == 2 then
					g.main = sp
				end
				table.insert(g.members, sp)
				groups[base] = g
			end
		end
	end
	-- Keep only real groups (>= 2 members sharing the key).
	for base, g in pairs(groups) do
		if #g.members < 2 then
			groups[base] = nil
		end
	end
	return groups
end

-- ──────────────────────────── installation ───────────────────────────────

function M.install(pads)
	local groups = derive_groups(pads)

	for _, sp in ipairs(pads) do
		local n = #sp._parts
		local group = nil
		if n >= 2 and sp.grouped ~= false then
			local g = groups[sp._parts[n]]
			if g then
				group = g
			end
		end

		local name = sp.name -- capture for closures
		if group and sp == group.main then
			-- BASE key (SUPER+K): one muscle memory for the whole group.
			-- Any member up -> hide them all; none up -> summon the main.
			hl.bind(sp.key, function()
				local any_visible = false
				for _, member in ipairs(group.members) do
					if pad_visible(member) then
						any_visible = true
						hide_pad(member)
					end
				end
				if not any_visible then
					summon(group.main)
				end
			end, { desc = "scratchpad group " .. name })
		elseif group then
			-- MEMBER key (<mods>+SUPER+K): summon this member, hiding any
			-- sibling that is up first (one group window at a time).
			hl.bind(sp.key, function()
				for _, member in ipairs(group.members) do
					if member ~= sp and pad_visible(member) then
						hide_pad(member)
					end
				end
				summon(sp)
			end, { desc = "scratchpad group member " .. name })
		else
			hl.bind(sp.key, function()
				summon(sp)
			end, { desc = "scratchpad " .. name })
		end
	end

	-- The terminal is special: it IS the window term-focus-guard protects, so
	-- its toggle syncs the guard rather than disarming it. Fixed bind, not data.
	hl.bind("ALT + Space", function()
		hl.exec_cmd("hyprscratch toggle terminal")
		-- hyprscratch toggle is async; re-check visibility once it settles.
		hl.timer(sync_term_focus_guard, { timeout = 150, type = "oneshot" })
	end)
end

-- Is a scratchpad currently SHOWN (mapped on a normal workspace)? hyprscratch
-- parks a hidden scratchpad on a special workspace, and a cold launch has no
-- window yet -- both mean the next toggle will OPEN it. Matches the stable
-- creation-time initialTitle (the live title can change after mapping).
function M.scratchpad_visible(match_title)
	for _, w in ipairs(hl.get_windows()) do
		if (w.initial_title == match_title or w.title == match_title) and w.mapped then
			if w.workspace and not w.workspace.special then
				return true
			end
		end
	end
	return false
end

return M
