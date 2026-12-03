local home_dir = os.getenv("HOME")

-- Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- Applications
-- Make sure the flatpak exports and the system data dirs are present,
-- exactly once. This used to prepend them to the *current* value on every
-- config (re)load, so XDG_DATA_DIRS grew with each reload (1,575 entries /
-- 42 KB after ~400 reloads on 2026-12-01). Every exec'd child inherits it;
-- tools that walk data dirs (fuzzel's icon-theme scan) then hit Hyprland's
-- 1024-fd cap for children and stall for 30-45s. Deduping also repairs an
-- already-bloated value on the next reload.
local function dedupe_paths(first, rest)
	local seen, out = {}, {}
	local function add(path)
		if path ~= "" and not seen[path] then
			seen[path] = true
			table.insert(out, path)
		end
	end
	for path in tostring(first):gmatch("[^:]+") do
		add(path)
	end
	for path in tostring(rest):gmatch("[^:]+") do
		add(path)
	end
	return table.concat(out, ":")
end

hl.env(
	"XDG_DATA_DIRS",
	dedupe_paths(
		home_dir
			.. "/.local/share/flatpak/exports/share:/var/lib/flatpak/exports/share:/usr/local/share:/usr/share",
		os.getenv("XDG_DATA_DIRS") or ""
	)
)

-- Themes
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("QT_STYLE_OVERRIDE", "kvantum")
hl.env("XDG_MENU_PREFIX", "plasma-")

-- Virtual environment
hl.env("ILLOGICAL_IMPULSE_VIRTUAL_ENV", home_dir .. "/.local/state/quickshell/.venv")
