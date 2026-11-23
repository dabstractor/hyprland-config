-- Window-level helpers for the custom config. Pure logic; binds stay in
-- custom/keybinds.lua. (Replaced custom/scripts/tiledorfloating.sh, which
-- relied on the now-broken `hyprctl dispatch <name> <params>` form.)
local M = {}

-- The locked terminal scratchpad is launched with --title "terminal"; it is
-- immune to move/resize. Match the stable initialTitle, not the live title
-- (which is now dynamic: "terminal - <app>", driven by tmux set-titles).
function M.is_locked_terminal(win)
	return win ~= nil and win.initial_title == "terminal"
end

-- Resize active window by a relative delta; skip the locked terminal.
-- Also clamps against sub-zero sizes (Hyprland doesn't guard against
-- resizeactive driving a window below 0 px).
function M.resize_if_ok(dx, dy)
	local w = hl.get_active_window()
	if M.is_locked_terminal(w) then
		return
	end
	if w ~= nil then
		local cur_x, cur_y = w.size.x, w.size.y
		if dx < 0 and cur_x + dx < 0 then
			dx = -cur_x
		end
		if dy < 0 and cur_y + dy < 0 then
			dy = -cur_y
		end
	end
	hl.dispatch(hl.dsp.window.resize({ x = dx, y = dy, relative = true }))
end

-- Move the active (floating) window by a relative delta; skip the locked
-- terminal. No-op on tiled windows, matching old `moveactive` behavior.
function M.move_if_ok(dx, dy)
	local w = hl.get_active_window()
	if M.is_locked_terminal(w) then
		return
	end
	hl.dispatch(hl.dsp.window.move({ x = dx, y = dy, relative = true }))
end

-- Floating -> move by delta; Tiled -> focus in a direction. Skip locked terminal.
-- (Was: tiledorfloating.sh "moveactive Dx Dy" "movefocus <dir>".)
function M.move_or_focus(dx, dy, direction)
	local w = hl.get_active_window()
	if M.is_locked_terminal(w) then
		return
	end
	if w and w.floating then
		hl.dispatch(hl.dsp.window.move({ x = dx, y = dy, relative = true }))
	else
		hl.dispatch(hl.dsp.focus({ direction = direction }))
	end
end

----------------------------------------------------------------------
-- MRU cycling machinery (shared by the Super+Tab / Super+grave binds)
----------------------------------------------------------------------

-- Frozen-ring bursts. Both cycling binds follow macOS Alt+Tab/Cmd+` rules:
-- while Super is held, the candidate windows are FROZEN into a ring, most-
-- recently-used first with the focused window at index 1, and each press
-- advances through that ring -- focus changes never reshuffle it, so every
-- candidate is visited before wrapping. (Recomputing a recency-sorted ring
-- per press would just ping-pong between the two most recent windows:
-- focus_history_id ranks the active window 0 and the window just left 1.)
-- A burst survives only while its anchor holds -- same scope/class, active
-- window == last landing, window set unchanged -- and dies on Super release
-- (the SUPER_L/SUPER_R release binds in custom/keybinds.lua call
-- reset_cycle_bursts) or when anything else (mouse focus, workspace switch,
-- open/close) breaks the anchor, starting a fresh burst from the current
-- window.
local class_cycle_seq = nil
local mru_seq = nil

function M.reset_class_cycle()
	class_cycle_seq = nil
end

function M.reset_mru_cycle()
	mru_seq = nil
end

function M.reset_cycle_bursts()
	class_cycle_seq = nil
	mru_seq = nil
end

-- focus_history_id ranks the active window 0 and others 1.. by recency, so
-- ascending order IS MRU order; the address tie-break keeps never-focused
-- windows (all rank 0) deterministic.
local function mru_less(a, b)
	if a.focus_history_id ~= b.focus_history_id then
		return a.focus_history_id < b.focus_history_id
	end
	return a.address < b.address
end

-- Mapped windows on normal (non-special) workspaces: the widest pool the
-- fallback rings may draw from. Scratchpads parked on special workspaces
-- stay reachable only through their own toggles -- cycling must never land
-- you inside a special workspace.
local function mapped_normal_windows()
	local out = {}
	for _, w in ipairs(hl.get_windows()) do
		if w.mapped and w.workspace ~= nil and not w.workspace.special and w.workspace.id >= 0 then
			out[#out + 1] = w
		end
	end
	return out
end

-- Make the window that just took focus inherit `from`'s fullscreen/maximized
-- state (internal + client values are replicated, so real fullscreen,
-- maximized and client-only variants all carry over). On the same workspace
-- Hyprland auto-unfullscreens the old window as soon as the new one takes
-- exclusive fullscreen; windows on other workspaces keep their own state.
-- Uses action="set" (not toggle) so cycling into an already-fullscreen window
-- or landing back on the same window is a no-op instead of dropping you out
-- of fullscreen.
local function carry_fs_state(from)
	if from == nil or (from.fullscreen == 0 and from.fullscreen_client == 0) then
		return
	end
	local now = hl.get_active_window()
	if now ~= nil then
		hl.dispatch(hl.dsp.window.fullscreen_state({
			internal = from.fullscreen,
			client = from.fullscreen_client,
			action = "set",
			window = "address:" .. now.address,
		}))
	end
end

-- One burst step over ring [focused window, candidates...]: reuse `seq`'s
-- frozen ring when `anchor_ok` holds, the focused window is the burst's last
-- landing, the ring size still matches the candidate count and every ring
-- member still exists; otherwise build a fresh MRU-first ring. `candidates`
-- must exclude the focused window. Returns the (possibly rebuilt) ring and
-- the stepped index.
local function burst_step(seq, cur, candidates, anchor_ok, next_)
	local ring, idx
	if
		seq ~= nil
		and anchor_ok
		and seq.last_addr == cur.address
		and #seq.ring == #candidates + 1
	then
		local present = {}
		present[cur.address] = true
		for _, w in ipairs(candidates) do
			present[w.address] = true
		end
		ring, idx = seq.ring, seq.idx
		for _, addr in ipairs(ring) do
			if not present[addr] then
				ring = nil
				break
			end
		end
	end
	if ring == nil then
		table.sort(candidates, mru_less)
		ring = { cur.address }
		for _, w in ipairs(candidates) do
			ring[#ring + 1] = w.address
		end
		idx = 1
	end
	idx = next_ and (idx % #ring) + 1 or ((idx - 2) % #ring) + 1
	return ring, idx
end

----------------------------------------------------------------------
-- Workspace window cycling (Super+Tab), with cross-workspace fallback
----------------------------------------------------------------------

-- With 2+ windows on the workspace this is the native cycle_next (fullscreen-
-- aware via carry_fs_state). With a LONE window -- where cycle_next would be
-- a dead keypress -- it falls back to an MRU ring over every mapped window on
-- the other normal workspaces, so "cycle" always means "take me to the last
-- thing I was doing", wherever it lives. Cross-workspace focus switches to
-- the target's workspace (focus({window}) semantics, verified on 0.56.2).
function M.cycle_fs_aware(next_)
	local prev = hl.get_active_window()
	local ws = prev ~= nil and (prev.workspace or hl.get_active_workspace()) or hl.get_active_workspace()
	if prev == nil or ws == nil or #hl.get_workspace_windows(ws) >= 2 then
		-- Native per-press cycle. Also kills any live fallback burst: its
		-- frozen ring described a world with nothing local to cycle.
		mru_seq = nil
		hl.dispatch(hl.dsp.window.cycle_next({ next = next_ }))
		carry_fs_state(prev)
		return
	end

	-- Fallback: lone window here -> MRU ring across the other normal
	-- workspaces (special-workspace windows are never ring targets).
	local candidates = {}
	for _, w in ipairs(mapped_normal_windows()) do
		if w.address ~= prev.address then
			candidates[#candidates + 1] = w
		end
	end
	if #candidates == 0 then
		return M.reset_mru_cycle() -- literally nothing else exists; stay put
	end
	local ring, idx = burst_step(mru_seq, prev, candidates, true, next_)
	mru_seq = { ring = ring, idx = idx, last_addr = ring[idx] }
	hl.dispatch(hl.dsp.focus({ window = "address:" .. ring[idx] }))
	carry_fs_state(prev)
end

----------------------------------------------------------------------
-- Same-class cycling (macOS Cmd+`-style), burst-based
----------------------------------------------------------------------

-- Super+grave cycles same-class windows in the widest scope that actually
-- has a sibling: same-class windows on the focused window's workspace when
-- there are any, otherwise same-class windows on the OTHER normal
-- workspaces. It never falls back to unrelated windows -- the grave binds
-- are an intentionally class-limited selector, and "any window" is Super+
-- Tab's job. The scope is fixed at burst start; cross-workspace rings
-- necessarily ignore the workspace half of the anchor (walking them changes
-- the workspace by design). Everything else is the shared burst contract
-- above. Also works inside a special/scratchpad workspace: it anchors on the
-- focused window's own workspace, and its fallback escapes to normal ones.
function M.cycle_class_matches(next_)
	local cur = hl.get_active_window()
	if cur == nil then
		return M.reset_class_cycle()
	end
	-- Anchor on the focused window's own workspace (falls back to the active
	-- one) so this also works inside a special/scratchpad workspace.
	local ws = cur.workspace or hl.get_active_workspace()
	if ws == nil then
		return M.reset_class_cycle()
	end

	-- Pick the scope: same-class on this workspace if a sibling exists,
	-- else same-class on other normal workspaces.
	local scope, candidates = "class-ws", {}
	local local_class_count = 0
	for _, w in ipairs(hl.get_workspace_windows(ws)) do
		if w.class == cur.class then
			local_class_count = local_class_count + 1
			if w.address ~= cur.address then
				candidates[#candidates + 1] = w
			end
		end
	end
	if local_class_count < 2 then
		scope = "class-any"
		candidates = {}
		for _, w in ipairs(mapped_normal_windows()) do
			if w.class == cur.class and w.workspace.id ~= ws.id then
				candidates[#candidates + 1] = w
			end
		end
		if #candidates == 0 then
			return M.reset_class_cycle() -- no same-class sibling anywhere reachable
		end
	end

	-- Continue the burst only if the anchor holds: same class, same scope,
	-- and (for workspace rings) still on the workspace the ring was frozen
	-- on. Ring membership/count are validated inside burst_step.
	local seq = class_cycle_seq
	local anchor_ok = seq ~= nil
		and seq.class == cur.class
		and seq.scope == scope
		and (scope == "class-any" or seq.ws_id == ws.id)

	local ring, idx = burst_step(seq, cur, candidates, anchor_ok, next_)
	class_cycle_seq = {
		ring = ring,
		idx = idx,
		class = cur.class,
		scope = scope,
		ws_id = ws.id,
		last_addr = ring[idx],
	}

	-- Focus the target, carrying fullscreen/maximized state.
	hl.dispatch(hl.dsp.focus({ window = "address:" .. ring[idx] }))
	carry_fs_state(cur)
end

----------------------------------------------------------------------
-- Cursor zoom (screen magnifier)
----------------------------------------------------------------------

-- zoom_rigid = false so the magnified region tracks the cursor. Mirrors the
-- zoomfunction local to hyprland/keybinds.lua (end4 default SUPER+-/= zoom
-- binds were reclaimed there for resize).
function M.zoomfunction(value)
	local zoomvalue = hl.get_config("cursor:zoom_factor")
	if (zoomvalue + value) > 3.0 then
		hl.config({ cursor = { zoom_factor = 3.0 } })
	elseif (zoomvalue + value) < 1.0 then
		hl.config({ cursor = { zoom_factor = 1.0 } })
	else
		hl.config({ cursor = { zoom_factor = zoomvalue + value } })
	end
end

return M
