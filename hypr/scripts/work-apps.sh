#!/usr/bin/env bash
# super+W — open the "work" app set:
#   - Microsoft Teams PWA  (Vivaldi "Work"/Default profile)
#   - Outlook PWA          (Vivaldi "Work"/Default profile)
#   - Vivaldi browser window in the Work profile
#   - alacritty at /mnt/data/src with `pi` running
#
# Vivaldi profiles on this box: Default = "Work", "Profile 1" = "Personal".
set -u

V=/opt/vivaldi/vivaldi
PROFILE=Default            # the "Work" profile
TEAMS_ID=ompifgpmddkgmclendfeacglnodjjndh
OUTLOOK_ID=faolnafnngnfdaknnbpnkhgohbobgegn
DEVDIR=/mnt/data/src

# setsid -f → fully detach each child so it survives this script exiting
launch() { setsid -f "$@" >/dev/null 2>&1; }

launch "$V" --profile-directory="$PROFILE" --app-id="$TEAMS_ID"
launch "$V" --profile-directory="$PROFILE" --app-id="$OUTLOOK_ID"
launch "$V" --profile-directory="$PROFILE"
launch alacritty --working-directory "$DEVDIR" -e bash -lc 'pi; exec bash -l'
