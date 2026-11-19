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

-- Cycle windows (fullscreen-aware). If the window we're leaving is fullscreen
-- (or maximized), the window we land on inherits the exact same state
-- (internal + client values are replicated, so real fullscreen, maximized and
-- client-only variants all carry over). On the same workspace Hyprland
-- auto-unfullscreens the old window as soon as the new one takes exclusive
-- fullscreen; windows on other workspaces keep their own state. Uses
-- action="set" (not toggle) so cycling into an already-fullscreen window or
-- landing back on the same window is a no-op instead of dropping you out of
-- fullscreen.
function M.cycle_fs_aware(next_)
	local prev = hl.get_active_window()
	if prev ~= nil and (prev.fullscreen ~= 0 or prev.fullscreen_client ~= 0) then
		local fs, fsc = prev.fullscreen, prev.fullscreen_client
		hl.dispatch(hl.dsp.window.cycle_next({ next = next_ }))
		local now = hl.get_active_window()
		if now ~= nil then
			hl.dispatch(hl.dsp.window.fullscreen_state({
				internal = fs,
				client = fsc,
				action = "set",
				window = "address:" .. now.address,
			}))
		end
	else
		hl.dispatch(hl.dsp.window.cycle_next({ next = next_ }))
	end
end

----------------------------------------------------------------------
-- Same-class cycling (macOS Cmd+`-style), burst-based
----------------------------------------------------------------------

-- A burst starts on the first Super+grave press after Super was released
-- (the SUPER_L/SUPER_R release binds in custom/keybinds.lua call
-- reset_class_cycle): matching windows are FROZEN into a ring, most-recently-
-- used first with the focused window at index 1. While Super stays held, each
-- press advances the index through that frozen list -- focus changes never
-- reshuffle it, so every sibling is visited before wrapping. (Recomputing a
-- recency-sorted ring per press would just ping-pong between the two most
-- recent windows: focus_history_id ranks the active window 0 and the window
-- just left 1.) The burst survives only while its anchor holds -- same class
-- and workspace, active window == last landing, window set unchanged;
-- anything else (mouse focus, workspace switch, open/close) starts a fresh
-- burst from the current window.
local class_cycle_seq = nil

function M.reset_class_cycle()
	class_cycle_seq = nil
end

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

	local fresh = {}
	for _, w in ipairs(hl.get_workspace_windows(ws)) do
		if w.class == cur.class then
			fresh[#fresh + 1] = w
		end
	end
	if #fresh < 2 then
		return M.reset_class_cycle() -- no siblings to cycle to
	end

	-- Continue the burst only if the anchor holds and the set is unchanged
	-- (same count AND every frozen address still present).
	local seq = class_cycle_seq
	if seq ~= nil
		and seq.class == cur.class
		and seq.ws_id == ws.id
		and seq.last_addr == cur.address
		and #seq.ring == #fresh
	then
		local present = {}
		for _, w in ipairs(fresh) do
			present[w.address] = true
		end
		for _, addr in ipairs(seq.ring) do
			if not present[addr] then
				seq = nil
				break
				end
		end
	else
		seq = nil
	end

	local ring, idx
	if seq ~= nil then
		ring, idx = seq.ring, seq.idx
	else
		-- Fresh burst: [active, then siblings MRU-first]. focus_history_id
		-- ranks the active window 0 and siblings 1.. by recency, so ascending
		-- order IS MRU order; the address tie-break keeps never-focused
		-- siblings (all rank 0) deterministic.
		local siblings = {}
		for _, w in ipairs(fresh) do
			if w.address ~= cur.address then
				siblings[#siblings + 1] = w
			end
		end
		table.sort(siblings, function(a, b)
			if a.focus_history_id ~= b.focus_history_id then
				return a.focus_history_id < b.focus_history_id
			end
			return a.address < b.address
		end)
		ring = { cur.address }
		for _, w in ipairs(siblings) do
			ring[#ring + 1] = w.address
		end
		idx = 1
	end

	local n = #ring
	idx = next_ and (idx % n) + 1 or ((idx - 2) % n) + 1
	class_cycle_seq = {
		ring = ring,
		idx = idx,
		class = cur.class,
		ws_id = ws.id,
		last_addr = ring[idx],
	}

	-- Focus the target, carrying fullscreen/maximized state (cycle_fs_aware).
	local fs, fsc = cur.fullscreen, cur.fullscreen_client
	hl.dispatch(hl.dsp.focus({ window = "address:" .. ring[idx] }))
	if fs ~= 0 or fsc ~= 0 then
		local now = hl.get_active_window()
		if now ~= nil then
			hl.dispatch(hl.dsp.window.fullscreen_state({
				internal = fs,
				client = fsc,
				action = "set",
				window = "address:" .. now.address,
			}))
		end
	end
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
