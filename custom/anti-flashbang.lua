-- Suspend the anti-flashbang screen shader while screenshot UI is up.
--
-- The shader (services/HyprlandAntiFlashbangShader in the quickshell "ii"
-- config, applied as decoration:screen_shader) computes average screen
-- brightness and lays a black veil over everything proportionally. When a
-- screenshot flow shows the (clean, bright) capture fullscreen -- the
-- quickshell region selector backdrop, slurp over a frozen image -- the
-- shader reads it as a flash and grays out the whole screen while you are
-- trying to select. Captures themselves are unaffected (screencopy skips
-- the shader; verified on 0.57.2), so only the on-screen experience needs
-- help: drop the shader for the lifetime of those overlay layers and put
-- back exactly what was there before.
--
-- Runtime-only via hl.config() -- the persistent override written by
-- quickshell (hyprland/shellOverrides/main.lua) is never touched, so
-- quickshell's own enable/disable/weak state survives. Note plain
-- `hyprctl keyword` is dead on this Lua-config build ("unknown request");
-- hl.config() through the Lua API is the working equivalent.
--
-- Loaded from custom/execs.lua, same pattern as custom/pointer-focus:
-- listeners registered at parse time, re-registered on every reload.

-- Layer namespaces that screenshot/selection UI maps under.
local TRIGGER_NAMESPACES = {
	-- quickshell region snip / OCR / lens / screen translator (ii and waffle
	-- variants; a PanelWindow per monitor, hence the refcount below).
	["quickshell:regionSelector"] = true,
	-- slurp (fallback snip/OCR/search binds, hyprshot --freeze selection).
	["selection"] = true,
}

-- namespace -> { count = open layers, shader = value to restore }
local state = {}

local function current_shader()
	-- Underlying type of decoration:screen_shader is a plain string
	-- ("" when unset). Guard anyway: if the read ever fails, returning
	-- nil makes suspend() a no-op rather than risking a broken restore.
	local ok, v = pcall(hl.get_config, "decoration.screen_shader")
	if not ok or v == nil then
		return nil
	end
	return tostring(v)
end

local function set_shader(v)
	hl.config({ decoration = { screen_shader = v } })
end

local function suspend(ns)
	local s = state[ns]
	if s ~= nil then
		s.count = s.count + 1
		return
	end
	local shader = current_shader()
	if shader == nil then
		return
	end
	state[ns] = { count = 1, shader = shader }
	if shader ~= "" then
		set_shader("")
	end
end

local function resume(ns)
	local s = state[ns]
	if s == nil then
		return
	end
	s.count = s.count - 1
	if s.count <= 0 then
		state[ns] = nil
		set_shader(s.shader)
	end
end

hl.on("layer.opened", function(layer)
	local ns = layer.namespace
	if ns ~= nil and TRIGGER_NAMESPACES[ns] then
		suspend(ns)
	end
end)

hl.on("layer.closed", function(layer)
	local ns = layer.namespace
	if ns ~= nil and TRIGGER_NAMESPACES[ns] then
		resume(ns)
	end
end)
