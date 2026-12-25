# INFO: THIS IS STILL VERY WIP!

# Put ~/.local/bin in path for GUI (and neovim) apps
mkdir -p ~/.config/environment.d
echo "PATH=$HOME/.local/bin:$PATH" >> ~/.config/environment.d/00-user-path.conf
systemctl --user import-environment PATH

### Kmonad ###
# TODO:
# install Kmonad binary or compiler from source and place it in /usr/local/bin
mkdir -p ~/.config/systemd/user
cat > ~/.config/systemd/user/kmonad.service <<'EOF'
[Unit]
Description=KMonad Keyboard Remapper

[Service]
Type=simple
ExecStart=/usr/local/bin/kmonad /home/taras/.config/kmonad/config.kbd
Restart=on-failure
RestartSec=2
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now kmonad.service
systemctl --user status kmonad.service --no-pager -l
journalctl --user -u kmonad.service -b --no-pager -n 100

### tmux ###
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

### CPU temp throttling ###
sudo tee /etc/systemd/system/prochot_fix.service <<'EOF'
[Unit]
Description=Set PROCHOT offset to 3°C (97°C trip point)
After=multi-user.target

[Service]
Type=oneshot
# Wait 5 seconds for EC to initialize, then apply MSR write
ExecStart=/bin/bash -c "sleep 5 && /usr/bin/wrmsr -a 0x1a2 0x3000000"
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now prochot_fix.service

# Verify:
sudo rdmsr -f 29:24 -d 0x1a2 # Should return "3" (97°C trip)

### Emoji in Alacritty ###
# Fedora ships only the COLRv1 Noto Color Emoji, which Alacritty renders as blanks.
# Install the CBDT bitmap build instead (the COLRv1 file is rejected in fonts.conf).
mkdir -p ~/.local/share/fonts && curl -fL -o ~/.local/share/fonts/NotoColorEmoji-CBDT.ttf https://github.com/googlefonts/noto-emoji/raw/v2.047/fonts/NotoColorEmoji.ttf && fc-cache -f

### hyprpanel ###
# to reliably track CPU temp
ln -sfvn "$(find /sys/devices/platform/coretemp.0/hwmon/hwmon*/ -name "temp1_input")" /home/taras/.config/hyprpanel/avg_cpu_temp


### swww ###
mkdir -p ~/.config/systemd/user

tee ~/.config/systemd/user/random-wallpaper.service > /dev/null <<EOF
[Unit]
Description=Random wallpaper changer
After=graphical.target

[Service]
ExecStart=$HOME/.dotfiles/fedora/random_wallpaper.sh
Type=oneshot

[Install]
WantedBy=default.target
EOF

tee ~/.config/systemd/user/random-wallpaper.timer > /dev/null <<EOF
[Unit]
Description=Change wallpaper every 30 minutes

[Timer]
OnBootSec=30s
OnUnitActiveSec=10m
Unit=random-wallpaper.service

[Install]
WantedBy=timers.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now random-wallpaper.timer
systemctl --user start random-wallpaper.service


### monogdb-compass ###
# https://www.reddit.com/r/NixOS/comments/1j9kyv1/has_anyone_successfully_got_mongodb_compass_to/
# To make it remember passwords do this:
    # run: mongodb-compass --password-store="gnome-libsecret" --ignore-additional-command-line-flags
    # or
    # add this: --password-store="gnome-libsecret" --ignore-additional-command-line-flags
    # flag in .desktop application file


### turn off default power button behaviour ###
# https://askubuntu.com/questions/362914/how-to-prevent-the-power-button-to-shutdown-directly-the-system
