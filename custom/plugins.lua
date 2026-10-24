---@module 'hl'

-- Manual plugin loading. This system has no hyprpm (Arch's hyprland package
-- doesn't ship it), so plugins are built from source and loaded by path.
-- Source + build tree live OUTSIDE the config at ~/.local/share/hypredging,
-- so no binaries end up in this dotfiles repo.
--
-- hypredging 0.6.4 (https://github.com/mscharstrom/hypredging)
-- Dragging a window (Super+LMB move) into the left/right screen edge carries
-- it into the adjacent numbered workspace, still attached to the pointer,
-- with the native workspace animation. Positive numbered workspaces only.
--
-- Built from commit a19e08a — the commit upstream's hyprpm.toml pins for our
-- exact compositor build (Hyprland 0.56.2 @ efb50993). Plugins are
-- ABI-sensitive: after any Hyprland update, rebuild BEFORE reloading:
--   cd ~/.local/share/hypredging && git pull
--   cmake -S . -B build -DCMAKE_BUILD_TYPE=Release && cmake --build build
-- (verify hyprpm.toml commit_pins has a pin for the new Hyprland commit,
-- and check out that pin, before building)

hl.plugin.load(HOME .. "/.local/share/hypredging/build/hypredging.so")

-- Options (both optional; upstream defaults are 0 and 350):
--   edge_delay_ms  — dwell time at an edge before switching workspaces
--                    (300 ms chosen over the 0 default so parking windows flush
--                    against a screen edge doesn't trigger a switch)
--   rearm_delay_ms — cooldown before the entry edge can switch back
--                    (also needs 96 logical px of inward pointer movement)
hl.config({
	plugin = {
		hypredging = {
			edge_delay_ms = 300,
			rearm_delay_ms = 350,
		},
	},
})
