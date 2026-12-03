**Media File Toolbox 🎥**
==========================

🧰 A toolbox for working with media - conversion, compression, applying effects, distorting, rotation, analyzing & playback issue fixes.

**Table of Contents**
--------------------

* 📜 [Scripts](#scripts)
* 🔳 [Quick commands, guides](#quick-commands,-guides)
* 📦 [Resources](#resources)

### 📜 Scripts
-----------

#### FFmpeg tools

The Bash tools are separate, small scripts. [media.sh](./media.sh) is their shared helper: it parses common options, gathers files, builds output paths, and logs FFmpeg runs. Run the tool you need directly:

```bash
bash pitch.sh --pitch 0.8 -R -e mp3 -vn "~/work" "/tmp/work1"
bash sus.sh --profile c3322 --video -R "~/videos" "/tmp/low-res"
bash aexciter.sh -R --log effects.log "~/music" "~/processed"
bash compress.sh --video-bitrate 2M -R -e mkv "~/videos" "~/compressed"
bash convert-audio.sh --codec mp3 -e mkv "~/source" "~/audio"
bash vidstab.sh --no-audio "~/clip.mp4" "~/stabilized.mp4"
bash normalize-audio.sh -R "~/music" "~/normalized"
bash remove-music-covers.sh --format ogg -R "~/music" "~/clean"
bash trim.sh --start 00:00:10 --duration 00:00:20 clip.mp4 trimmed.mp4
bash calculate-media-duration.sh -R "~/videos" durations.tsv
```

On Windows, use the native PowerShell 7+ VidStab command; `vidstab.sh` remains available to Bash users. [media.ps1](./media.ps1) provides the matching shared batch helper:

```powershell
.\vidstab.ps1 -Recursive -Extension mp4 -VideoBitrate 1500k -NoAudio "C:\Users\me\Videos" "C:\Users\me\Stabilized"
```

Common Bash options:

* `-R` / `--recursive` includes subfolders and preserves their layout in the output directory;
* `-e EXT` / `--extension EXT` filters by extension (repeatable or comma-separated);
* `-an` / `--no-audio` and `-vn` / `--no-video` omit streams where applicable;
* `--dry-run` prints commands without running FFmpeg;
* `--log FILE` tees timestamped output to a log file;
* `-y` overwrites existing outputs; by default existing files are skipped.

Run a Bash tool with `--help` for the shared options. Tool-specific options (such as `--pitch`, `--profile`, `--codec`, `--start`, and `--duration`) belong to that tool. PowerShell uses native parameter names, for example `-Recursive`, `-Extension`, `-NoAudio`, `-DryRun`, `-Overwrite`, and `-Log`. Bash 4+ is required for `.sh` scripts; PowerShell 7+ is required for `vidstab.ps1`. FFmpeg with the VidStab filters enabled is required for stabilization.

For a single input, an output path with a file extension is treated as an output file; a directory or extension-less output path is treated as an output directory. Directory inputs always write to an output directory.

* 📼 **ffmpeg** scripts for video and audio file manipulation:
  + 🗜️ Compressing and converting:
    - 🎵 [`convert-audio.sh`](./convert-audio.sh) *- Extract or convert audio;*
    - 🗜️ [`compress.sh`](./compress.sh) *- Compress video or audio;*
    - 📀 [`divx.sh`](./divx.sh) *- Encode DVD-player compatible content.*
  + ⏯️ Fixing playback issues:
    - 💽 [`remove-music-covers.sh`](./remove-music-covers.sh) *- Extract audio without embedded cover art;*
    - 🔉 [`normalize-audio.sh`](./normalize-audio.sh) *- Normalize loudness and add a fade-out;*
    - 📳 [`vidstab.sh`](./vidstab.sh) / [`vidstab.ps1`](./vidstab.ps1) *- Stabilize video.*
  + 🔄 Rotating and resizing:
     - 🔃 [`convert-to-vertical.sh`](./convert-to-vertical.sh) *- Prepare videos for vertical platforms;*
     - 📱 [`transform-c3322.sh`](./transform-c3322.sh) *- Rotate videos captured on the specific phone;*
     - [`add-black-bars.sh`](./add-black-bars.sh) *- Fit videos into a 16:9 frame.*
  + 📢 Distorting audio / masking it:
    - 🔊 [`aexciter.sh`](./aexciter.sh) → add the AEXCiter effect;
    - 👂 [`sus.sh`](./sus.sh) → create Nomi/C3322-style audio or video;
    - 🤫 [`pitch.sh`](./pitch.sh) → change audio pitch.
* ✏️ **Other** scripts for video editing and media file management:
  + 📹 Find videos by aspect ratio: [`list-selected-aspect-ratio-videos.sh`](./list-selected-aspect-ratio-videos.sh);
  + 🧮 Calculate media durations: [`calculate-media-duration.sh`](./calculate-media-duration.sh);
  + ✂️ Trim a video segment: [`trim.sh`](./trim.sh);
  + 📝 Convert filenames to lowercase with hyphens for repo archival compatibility: `rename-safe-ng.sh`.

### 🔳 Quick commands, guides
----------------

📋 Easy copy-paste commands and guides for installing FFmpeg, downloading copyright-free music from the *famous video platform* and fixing device-specific issues:

* 🔩 Learn how to streamline your workflow with optimized FFmpeg configurations: `ffmpeg-compress-multitasking.md`;
* 📈 Get the most out of AEXCiter's features with my comprehensive guide: `ffmpeg-aexciter-cli.md`;
* 🎵 Understand the ins and outs of FFmpeg's pitch adjustment: `ffmpeg-pitch-cli.md`;
* 💡 Quick reference guide to FFmpeg's Q-parameter settings: `ffmpeg-q-parameter.md`;
* 🔍 Dive deep into the world of VidStab with this expert guide: `ffmpeg-vidstab-guide-cli.md`;
* 💻 Resolve audio sync issues with these easy steps: `kazam-screencast-audio-delay-fix.png`;
* 📊 Learn how to resize video frames without losing quality: `scale-video-dimensions.md`;
* 🚀 Get started with yt-dlp, the ultimate video downloader: `yt-dlp-guide.md`.

### 📦 Resources
--------------

📂 In `materials` you'll find:
* 📝 A list of free sound effects: `get-free-sound-effects.txt`;
* 😱 Sources of scary horror music, suitable for creepypastas: `get-vlad-music.txt`;
* 🟩 Green background for chroma-key: `green-05ff00.jpg`;
* 🟥 Light red color from default KineMaster palette: `kinemaster-red-f34451.jpg`;
* ➡️ Figures: `circle.png`, `arrow-nobg.png`;
* 🎬 KineMaster watermark - transparent and ready to go: `kinemaster/`;
* 🛜 Media Offline templates (funny sometimes): `*media-offline`
* 🔔 Funny sounds from a cheap Chinese feature phone (Nomi i220): `call-ended.mp3`, `nomi-i220-call-sound.mp3`, `nomi-sms.mp3`.

Hope you'll find my collection useful. Have a nice day! 👌
