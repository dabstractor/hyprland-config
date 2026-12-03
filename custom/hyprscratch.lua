-- a══════════════════════════════════════════════════════════════════════════
-- SCRATCHPADS
-- ═══════════════════════════════════════════════════════════════════════════

hl.on("hyprland.start", function()
	hl.exec_cmd("hyprscratch init clean spotless")
end)

hl.window_rule({
	name = "BrowsersBehavingBadly",
	match = { initial_class = "^brave-\\D{10,}-Profile_\\d+|Claude$" },
	float = true,
})

-- ClickUp
hl.bind(
	"SUPER + U",
	hl.dsp.exec_cmd(
		"hyprscratch ClickUp '[size monitor_w*0.90 montor_h*0.60] brave --profile-directory=Profile\\ 0 --app-id=edcmabgkbicempmpgmniellhbjopafjh --remote-debugging-port=9692' persist lazy"
	)
)

-- Terminal
hl.bind(
	"ALT + Space",
	hl.dsp.exec_cmd(
		"hyprscratch terminal '[float;size (monitor_w*0.997) (monitor_h*0.997);move (monitor_w*0.0017) (monitor_h*0.0017)] alacritty -e tmux new-session -A -s main' persist lazy"
	)
)

-- BTOP
hl.bind(
	"SUPER + B",
	hl.dsp.exec_cmd(
		"hyprscratch btop '[float;size (monitor_w*0.62) (monitor_h*0.62);center] kitty --title btop -e btop' persist sticky"
	)
)

-- Calculator
hl.bind(
	"SUPER + C",
	hl.dsp.exec_cmd(
		"hyprscratch Calculator '[float 1;size 400px 600px;move (monitor_w-window_w-monitor_w*0.02) (monitor_h-window_h-monitor_h*0.05)] /usr/bin/gnome-calculator' lazy shiny"
	)
)

-- Mattermost
hl.bind(
	"SUPER + M",
	hl.dsp.exec_cmd(
		"hyprscratch Mattermost '[float;size (monitor_w*0.8) (monitor_h*0.8); center;] brave --profile-directory=Profile\\ 0 --app-id=fjfnihdkbmkholglpghpnmnbijmeedij --remote-debugging-port=9692' persist"
	)
)

-- Signal Desktop
hl.bind(
	"ALT + SUPER + M",
	hl.dsp.exec_cmd(
		"hyprscratch Signal '[float;size (monitor_w*0.42) (monitor_h*0.42);center] signal-desktop' persist lazy shiny"
	)
)

-- YouTube Music
hl.bind(
	"SUPER + Y",
	hl.dsp.exec_cmd(
		"hyprscratch brave-cinhimbnkkaeohfgghhklpknlkffjgod-Profile_0 '[float; size monitor_w*0.42 monitor_h*0.42;center] brave --profile-directory=Profile\\ 0 --app-id=cinhimbnkkaeohfgghhklpknlkffjgod --remote-debugging-port=9692' persist lazy"
	)
)

-- Limoni-Voice chat
hl.bind(
	"SUPER + V",
	hl.dsp.exec_cmd(
		"hyprscratch limoni-voice '[float;size (monitor_w*0.3) (monitor_h*0.4);move (monitor_w*0.5) (monitor_h*0.5)] kitty --title limoni-voice -e zsh -c \"limoni-voice --lan-only --join hotbox --token itup\"' persist lazy"
	)
)

-- Jitsi Meet
hl.bind(
	"CTRL + ALT + SUPER + V",
	hl.dsp.exec_cmd(
		"hyprscratch 'Jitsi Meet' '[float;size (monitor_w*0.8) (monitor_h*0.8);center] brave --profile-directory=Profile\\ 0 --app-id=foplpfnbfpoimnbjgapcnbbknadkhcje --remote-debugging-port=9692' persist lazy shiny"
	)
)

-- dmanke@gmail
hl.bind(
	"SUPER + I",
	hl.dsp.exec_cmd(
		"hyprscratch brave-mail.google.com__-Profile_0 'brave --profile-directory=Profile\\ 0 --app=https://mail.google.com --remote-debugging-port=9692' persist lazy"
	)
)

-- dustindschultz@gmail
hl.bind(
	"ALT + SUPER + I",
	hl.dsp.exec_cmd(
		"hyprscratch brave-mail.google.com__-Profile_4 'brave --profile-directory=Profile\\ 4 --app=https://mail.google.com --remote-debugging-port=9283' persist lazy"
	)
)

-- dustin@mulletware Zoho
hl.bind(
	"CTRL + SUPER + I",
	hl.dsp.exec_cmd(
		"hyprscratch 'Zoho Mail' 'brave --profile-directory=Profile\\ 0 --app-id=ilnnabaccafamopchccjobpmmpmdnope --remote-debugging-port=9692' persist lazy"
	)
)

-- Special Char/Icon/Emoji picker
hl.bind(
	"SUPER + E",
	hl.dsp.exec_cmd(
		"hyprscratch 'chars' '[float;size (monitor_w*0.55) (monitor_h*0.72);move (monitor_w*0.225) (monitor_h*0.14)] alacritty --title chars -e /home/dustin/.config/hypr/custom/scripts/charpick' persist lazy shiny"
	)
)

-- Cliphist clipboard manager
hl.bind(
	"SUPER + Return",
	hl.dsp.exec_cmd(
		"hyprscratch 'cliphist' '[float;size (monitor_w*0.6) (monitor_h*0.8);move (monitor_w*0.2) (monitor_h*0.1)] alacritty --title cliphist -e zsh -c \"source ~/.config/zsh/clipboard.zsh && clh 300\"' persist lazy shiny"
	)
)

-- Neovide Obsidian Vault
hl.bind(
	"SUPER + Semicolon",
	hl.dsp.exec_cmd(
		"hyprscratch neovide-obsidian-vault '[float;size (monitor_w*0.34) (monitor_h*0.65);move (monitor_w*0.29) (monitor_h*0.19)] /home/dustin/.config/hypr/scripts/obsidian-vault.sh' lazy shiny"
	)
)

-- Claude Desktop
hl.bind(
	"SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch Claude '[size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] claude-desktop' persist lazy"
	)
)

-- ChatGPT (dmanke)
hl.bind(
	"ALT + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch 'brave-www.chatgpt.com__-Profile_4' '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 4 --app=https://www.chatgpt.com --debugging-port=9283' persist lazy"
	)
)

-- ChatGPT (dustindschultz)
hl.bind(
	"CTRL + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch 'brave-www.chatgpt.com__-Profile_0' '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 0 --app=https://www.chatgpt.com --remote-debugging-port=9692' persist lazy"
	)
)

-- AI Studio (dmanke)
hl.bind(
	"CTRL + ALT + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch brave-gmnjgfglkfehpaoeommhkckmmpccipbj-Profile_0 '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 0 --app-id=gmnjgfglkfehpaoeommhkckmmpccipbj --remote-debugging-port=9692' persist lazy"
	)
)

-- AI Studio (mulletware)
hl.bind(
	"CTRL + ALT + SHIFT + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch brave-gmnjgfglkfehpaoeommhkckmmpccipbj-Profile_1 '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 1 --app-id=gmnjgfglkfehpaoeommhkckmmpccipbj --remote-debugging-port=9922' persist lazy"
	)
)

-- Looking Glass for Windows VM
hl.bind("SUPER + R", function()
	hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/hypr/custom/scripts/ensure-qmk-win.sh")

	hl.dispatch(
		hl.dsp.exec_cmd(
			"hyprscratch looking-glass-client 'env __NV_DISABLE_EXPLICIT_SYNC=1 /usr/bin/looking-glass-client' persist lazy"
		)
	)
end)
