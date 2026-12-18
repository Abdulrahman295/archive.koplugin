# 05: Reliable downloads

**What to build:** Downloads cope with real-world conditions. A reader can cancel a download, retry a failed one, start a download with Wi-Fi off and have it continue once online, and is warned before overwriting an existing file. Large scans on slow Wi-Fi don't get cut off, and errors are understandable.

**Blocked by:** 02

**Status:** ready-for-human

Spec: ../spec.md

- [x] Cancelling a download stops it and deletes the .part file
- [x] A failed download deletes the .part file and offers Retry
- [ ] With Wi-Fi off, the network manager prompts and the search or download resumes when online
- [x] An existing target file triggers a confirm (overwrite or cancel)
- [ ] Book downloads use a stall (block) timeout only, never a total timeout; a long download on slow Wi-Fi completes
- [x] Timeout, network and HTTP errors show readable messages

## Comments

**2026-12-18 (agent):** Implemented. Two boxes can only be ticked on a device, so this is now `ready-for-human`. They're folded into the 08 checklist.

- Cancel: tapping the progress dialog asks "Cancel this download?". Cancelling kills the subprocess, reaps it, and deletes the `.part`. Checked in the emulator runtime against a 29.8 MB file: `.part` gone, no target file, dialog closed.
- Failure: the `.part` is deleted and a "Download failed: <reason>" box offers **Retry** (checked with a real 404, Retry runs again).
- Overwrite: an existing target asks "Overwrite / Cancel" before anything starts.
- Wi-Fi: search, details, download and retry all go through `NetworkMgr:runWhenOnline`, which prompts to turn Wi-Fi on and re-runs the action once online. **Not testable in the emulator** (no Wi-Fi toggle there); check on the Kindle.
- Timeouts: `Transport.download` sets `socketutil:set_timeout(30, -1)`. That's a 30 s stall timeout and no total timeout, using LuaSocket's plain file sink rather than `socketutil.file_sink`. **A long download on slow Wi-Fi still needs a real-device check.**
- Messages: `Transport.describeError` / `describeStatus` turn LuaSocket codes and HTTP statuses into readable text (timeout, no network / DNS, connection failed, 404, 401/403, 5xx).
