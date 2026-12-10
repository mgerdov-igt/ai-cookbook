---
name: app-screenshot
description: Capture a screenshot of the running app and return the saved PNG path - a native Windows app window matched by title at the correct display scale, or the screen of a connected Android device or emulator over ADB (woken first, named after the open app). Use for "screenshot the app", "capture the Flutter window", "grab a screenshot of the VS Code window", "take an Android screenshot", "screenshot the emulator". Not for browser pages (use the browser screenshot tool).
compatibility: Windows PowerShell. Android needs adb (platform-tools) and a connected device or emulator.
metadata:
  suite: ai-sdlc
  sdlc-stage: util
---

# App screenshot

Capture the running app as a PNG and return the saved path. Pick the target from the request: a Windows window, or an Android device.

`<skill-folder>` below is the folder that holds this `SKILL.md`.

## Windows app window

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill-folder>\scripts\capture-windows.ps1" -Match "<window-title>"
```

Optional: `-OutDir "C:/some/dir"`, `-WaitMs 500`. If several windows match, narrow `-Match`.

Exit codes: `0` success, `2` no match, `3` `GetWindowRect` failed, `4` zero-size window, `5` `PrintWindow` failed.

## Android device or emulator

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "<skill-folder>\scripts\capture-android.ps1" [-DeviceId "emulator-5554"]
```

Optional: `-DeviceId` (else the first connected device in `device` state), `-OutDir` (default `%TEMP%\gsd-screenshots`). The script wakes the device first and names the file after the open app.

Exit codes: `0` success, `2` adb not found, `3` no connected device, `4` requested device not found, `5` foreground app not detected, `6` capture failed on the device, `7` pull to this machine failed, `8` unexpected error (reported).

## Output and safety

- The last printed line is the full PNG path; other messages print before it.
- Do not read the PNG bytes into the chat unless the user asks to inspect the image.
