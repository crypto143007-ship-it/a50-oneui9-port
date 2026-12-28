#!/bin/bash
# Put a 2 minute test song on the phone for Bluetooth tests (home-made, free to use). Remove: adb shell rm /sdcard/Music/ur_test_song.mp3
R=$(cd "$(dirname "$0")/.." && pwd); F=/sdcard/Music/ur_test_song.mp3
adb push "$R/tools/testmedia/ur_test_song.mp3" $F >/dev/null 2>&1 || { echo "!! could not copy the song - is the phone connected and unlocked?"; exit 1; }
adb shell content call --uri content://media --method scan_file --arg $F >/dev/null 2>&1 || adb shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d file://$F >/dev/null 2>&1
echo "song is on the phone: Bluetooth Test Song, by Ultimate ROM"
