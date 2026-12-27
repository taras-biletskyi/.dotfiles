#!/bin/bash
# Layouts (us,ru,ua) are declared in the Hyprland input config; just cycle them.
# `switchxkblayout` works on both Hyprland <= 0.56 and >= 0.57 (`hyprctl keyword` is gone in 0.57).
hyprctl switchxkblayout all next
