-- ═══════════════════════════════════════════════════════════════════════════
-- SCRATCHPADS
-- ═══════════════════════════════════════════════════════════════════════════

hl.on("hyprland.start", function()
	hl.exec_cmd("hyprscratch init clean spotless")
end)

hl.bind(
	"ALT + Space",
	hl.dsp.exec_cmd(
		"hyprscratch terminal '[float;size (monitor_w*0.997) (monitor_h*0.997);move (monitor_w*0.0017) (monitor_h*0.0017)] alacritty -e tmux new-session -A -s main' persist lazy"
	)
)

hl.bind(
	"SUPER + B",
	hl.dsp.exec_cmd(
		"hyprscratch btop '[float;size (monitor_w*0.62) (monitor_h*0.62);center] kitty --title btop -e btop' persist sticky"
	)
)
hl.bind(
	"ALT + SUPER + C",
	hl.dsp.exec_cmd("hyprscratch Calculator '[float;size 400px 600px] /usr/bin/gnome-calculator' lazy shiny")
)
hl.bind(
	"SUPER + U",
	hl.dsp.exec_cmd(
		"hyprscratch ClickUp 'brave --profile-directory=Profile\\ 0 --app-id=edcmabgkbicempmpgmniellhbjopafjh --remote-debugging-port=9692' persist lazy"
	)
)
hl.bind(
	"SUPER + M",
	hl.dsp.exec_cmd(
		"hyprscratch brave-fjfnihdkbmkholglpghpnmnbijmeedij-Profile_0 '[float;size (monitor_w*0.8) (monitor_h*0.8);center] brave --profile-directory=Profile\\ 0 --app-id=fjfnihdkbmkholglpghpnmnbijmeedij --remote-debugging-port=9692' persist"
	)
)
hl.bind(
	"ALT + SUPER + M",
	hl.dsp.exec_cmd(
		"hyprscratch Signal '[float;size (monitor_w*0.42) (monitor_h*0.42);center] signal-desktop' persist lazy shiny"
	)
)
hl.bind(
	"SUPER + Y",
	hl.dsp.exec_cmd(
		"hyprscratch 'YouTube Music' 'brave --profile-directory=Profile\\ 0 --app-id=fjfnihdkbmkholglpghpnmnbijmeedij --remote-debugging-port=9692' persist lazy"
	)
)
hl.bind(
	"SUPER + V",
	hl.dsp.exec_cmd(
		"hyprscratch limoni-voice '[float;size (monitor_w*0.4) (monitor_h*0.5);move (monitor_w*0.6) (monitor_h*0.6)] alacritty --title limoni-voice -e zsh -c limoni-voice' persist lazy shiny"
	)
)
hl.bind(
	"SUPER + I",
	hl.dsp.exec_cmd(
		"hyprscratch brave-mail.google.com__-Profile_0 'brave --profile-directory=Profile\\ 0 --app=https://mail.google.com --remote-debugging-port=9692' persist lazy"
	)
)
hl.bind(
	"ALT + SUPER + I",
	hl.dsp.exec_cmd(
		"hyprscratch brave-mail.google.com__-Profile_4 'brave --profile-directory=Profile\\ 4 --app=https://mail.google.com --remote-debugging-port=9283' persist lazy"
	)
)
hl.bind(
	"CTRL + SUPER + I",
	hl.dsp.exec_cmd(
		"hyprscratch 'Zoho Mail' 'brave --profile-directory=Profile\\ 0 --app-id=ilnnabaccafamopchccjobpmmpmdnope --remote-debugging-port=9692' persist lazy"
	)
)

hl.bind(
	"SUPER + E",
	hl.dsp.exec_cmd(
		"hyprscratch 'chars' '[float;size (monitor_w*0.55) (monitor_h*0.72);move (monitor_w*0.225) (monitor_h*0.14)] alacritty --title chars -e /home/dustin/.config/hypr/custom/scripts/charpick' persist lazy shiny"
	)
)

hl.bind(
	"SUPER + Return",
	hl.dsp.exec_cmd(
		"hyprscratch 'cliphist' '[float;size (monitor_w*0.6) (monitor_h*0.8);move (monitor_w*0.2) (monitor_h*0.1)] alacritty --title cliphist -e zsh -c \"source ~/.config/zsh/clipboard.zsh && clh 300\"' persist lazy shiny"
	)
)

hl.bind(
	"SUPER + Semicolon",
	hl.dsp.exec_cmd(
		"hyprscratch neovide-obsidian-vault '[float;size (monitor_w*0.34) (monitor_h*0.65);move (monitor_w*0.29) (monitor_h*0.19)] /home/dustin/.config/hypr/scripts/obsidian-vault.sh' lazy shiny"
	)
)

hl.bind(
	"SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch Claude '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] claude-desktop' persist lazy"
	)
)

hl.bind(
	"ALT + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch 'www.chatgpt.com_/' '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 4 --app=https://www.chatgpt.com --debugging-port=9283' persist lazy"
	)
)

hl.bind(
	"CTRL + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch 'www.chatgpt.com_/' '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 0 --app=https://www.chatgpt.com --remote-debugging-port=9692' persist lazy"
	)
)

hl.bind(
	"CTRL + ALT + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch brave-mojogeknlbnppmajemmkcfkilgaapppk-Profile_0 '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 0 --app-id=mojogeknlbnppmajemmkcfkilgaapppk --remote-debugging-port=9692' persist lazy"
	)
)

hl.bind(
	"CTRL + ALT + SHIFT + SUPER + A",
	hl.dsp.exec_cmd(
		"hyprscratch brave-mojogeknlbnppmajemmkcfkilgaapppk-Profile_1 '[float;size (monitor_w*0.8) (monitor_h*0.995);move 0 (monitor_h*-0.012)] brave --profile-directory=Profile\\ 1 --app-id=mojogeknlbnppmajemmkcfkilgaapppk --remote-debugging-port=9922' persist lazy"
	)
)

hl.bind("SUPER + R", function()
	hl.dsp.exec_cmd(os.getenv("HOME") .. "/.config/hypr/custom/scripts/ensure-qmk-win.sh")
	hl.dsp.exec_cmd(
		"hyprscratch looking-glass-client '[fullscreen]  	env __NV_DISABLE_EXPLICIT_SYNC=1 /usr/bin/looking-glass-client' persist lazy"
	)
end)
