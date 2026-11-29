# OTA info for UR Updater
`update.json` is read by the UR Updater app (updater/). For each release update:
version, versionCode (must be higher than the ROM's ro.ur.versioncode), date, security_patch,
filename, url (direct download), md5, size (bytes, from `stat -c %s`), changelog.
Google Drive direct link: https://drive.usercontent.google.com/download?id=<FILE_ID>&export=download&confirm=t
The ROM must set ro.ur.version / ro.ur.versioncode in system build.prop.
Build the app without Gradle: `cd updater && bash build.sh` (signs with ~/ur_rom.jks).
