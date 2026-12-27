#!/usr/bin/env python3
"""Which codecs from the 2.7 wish list does the phone really have?  Usage: python3 tools/codec_check.py
Read-only, no root needed. Phone on adb."""
import re, subprocess, sys

def sh(*a):
    r = subprocess.run(["adb", "shell", *a], capture_output=True, text=True, errors="replace")
    return r.stdout.replace("\r", "")

VIDEO = [("H.264 (AVC)", "video/avc"), ("H.265 (HEVC)", "video/hevc"), ("AV1", "video/av01"),
         ("VP8", "video/x-vnd.on2.vp8"), ("VP9", "video/x-vnd.on2.vp9"), ("MPEG-4", "video/mp4v-es"),
         ("H.266 (VVC)", "video/vvc")]
AUDIO = [("MP3", "audio/mpeg"), ("AAC / HE-AAC", "audio/mp4a-latm"), ("FLAC", "audio/flac"), ("Opus", "audio/opus"),
         ("Vorbis", "audio/vorbis"), ("PCM (WAV)", "audio/raw"), ("WMA", "wma"), ("AMR-NB", "audio/3gpp"),
         ("AMR-WB", "audio/amr-wb"), ("APE", r"(?<![a-z])ape(?![a-z])|monkey"), ("DSD (DSF/DFF)", "dsd|dsf|dff"), ("MIDI", "midi")]
BT = [("SBC", "sbc"), ("AAC", "aac"), ("aptX", r"aptx"), ("LDAC", "ldac"), ("SSC (Seamless)", r"ssc|samsung.?(hd|scalable|seamless)"),
      ("LC3", "lc3")]

def codecs(dump):
    """{mime: {codec names}} for decoders."""
    out, mime = {}, None
    for l in dump.splitlines():
        m = re.search(r"[Mm]edia type '([^']+)'", l)
        if m: mime = m[1].lower(); out.setdefault(mime, set()); continue
        m = re.search(r'^\s*(?:Decoder|Codec)\s+"([^"]+)"', l)
        if m and mime and "encoder" not in m[1].lower(): out[mime].add(m[1])
    return out

def kind(names):
    sw = [n for n in names if re.search(r"android|google|ffmpeg|\.sw\.|sec\.", n, re.I)]
    hw = [n for n in names if n not in sw and ".secure" not in n]
    return ("hardware" if hw else "software"), (sorted(hw) or sorted(sw))[0]

def main():
    if "device" not in subprocess.run(["adb", "get-state"], capture_output=True, text=True).stdout:
        sys.exit("phone not connected (adb)")
    c, ext, bt = codecs(sh("dumpsys", "media.player")), sh("dumpsys", "media.extractor"), sh("dumpsys", "bluetooth_manager")
    libs = sh("ls /system/lib64 /system/lib64/extractors /vendor/lib64 /apex/com.android.bt/lib64 2>/dev/null")
    print(f"ROM: {sh('getprop', 'ro.build.display.id').strip()}   decoder types found: {len(c)}")
    if not c: print("!! could not read the codec list - paste this to Claude")
    for title, want in (("VIDEO", VIDEO), ("AUDIO", AUDIO)):
        print(f"\n{title}")
        for name, pat in want:
            exact = "/" in pat
            hit = set().union(*[v for k, v in c.items() if (k == pat if exact else re.search(pat, k))] or [set()])
            if hit: print(f"  yes      {name:16} {'%s  %s' % kind(hit)}"); continue
            e = None if exact else re.search(r"^[^:\n]*(?:%s)[^:\n]*extractor(?=:)" % pat, ext, re.I | re.M)
            f = [] if exact else [x for x in libs.split() if re.search(r"(^|[_.]|lib|sec|dec)(%s)" % pat, x, re.I)][:3]
            print(f"  {'maybe' if e or f else 'MISSING':8} {name:16} {'file reader or library only: ' + (e[0].strip()[:60] if e else ', '.join(f)) if e or f else ''}")
    print("\nBLUETOOTH")
    lines = [l for l in bt.splitlines() if re.search(r"codec", l, re.I)]
    for name, pat in BT:
        used = any(re.search(r"(?<![a-z])(?:%s)" % pat, l, re.I) for l in lines)
        f = [x for x in libs.split() if re.search(pat, x, re.I) and re.search(r"enc|dec|codec|bt|ldac|lc3|aptx|ssc", x, re.I)][:3]
        print(f"  {'yes' if used else 'maybe' if f else 'MISSING':8} {name:16} {'offered by Bluetooth' if used else 'library only: ' + ', '.join(f) if f else ''}")
    print("  raw Bluetooth codec lines:")
    for l in sorted(set(x.strip()[:150] for x in lines))[:14]: print("    " + l)
    if not lines: print("  (turn Bluetooth on and run again for a proper Bluetooth answer)")

if __name__ == "__main__": main()
