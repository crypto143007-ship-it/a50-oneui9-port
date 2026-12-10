# Face unlock (2.6): A51 front end on the A50 engine

Working as of 2026-12-09 with shim **v14** (md5 see build.sh output): enroll + live preview + unlock.
v13 test: 4/4 unlocks with the chroma swap vs 0/5 without. One UI "Brighten screen" helps in the dark.

## Chain (all baked into vendor; the face HAL does not see APatch/magisk overlays)
Android 17 framework
 -> /vendor/lib64/libFaceService.so      A51 AIDL front end, patched (camfix2, md5 95138fec)
 -> /vendor/lib64/libsecfr_engine.so     THIS SHIM (exports android::FaceEngine, 28 methods)
 -> /vendor/lib64/libsecfr_engin5.so     A505F stock C engine, renamed (SONAME/NEEDED patched,
                                         /system/bio/tee -> /vendor/tee, model -> libsecfr_mode5.so)
 -> /vendor/tee/5345435f4652 + 42494f535542  A505F stock TAs

## Build
`bash face/shim/build.sh` -> copy libsecfr_engine.so to ~/cmp/v17/lib64/ -> build.sh vendor.
Stub sources in shim/stubs (export-only, for linking).

## Key findings (see comments in faceshim.cpp)
- **Chroma order**: the A51 camera's YUV buffer has U/V where the A50 engine expects V/U (NV21).
  Face detection works either way (luma only), but matching/liveness rejects every frame (ret 3,
  then 100). Shim copies each frame and swaps the chroma bytes (uv=1, default). Re-enroll after changing it.
- Frame format: A50 engine wants its own enum, YUV = 0 (A50 setFrameFormat: 0x23->0, 0x20->4, 0x21->5).
  Passing the HAL format gave ret 7 forever.
- Rotation 270 = camera's own value. Frames are non-secure dmabuf fds (auth frames say sec=1 but
  passing secure kills the TA: -1004).
- Enroll gid must be the USER id (from generateChallenge), not the face id the A51 front end passes.
  Auth tries user id, then face id, then 1 (old enrollments).
- Enroll: state reset to 0 per frame (ecarry=0, default, same as the A50 service). The earlier
  'carry-over matches better' result was noise from the chroma bug; ecarry=1 can stall enrollment.
- Auth: state reset per frame, re-call while state==3. Results: 3000 match -> verify (sec_fr_engine_authenticated),
  100 reject, ret 3/4 = miss, 2 = no face, 7 = position hint.
- A51 auth order initTemplate -> sendTemplate -> initAuth is mapped to A50
  init_authenticate -> send_template -> cache/send_hat_hmackey.
- Preview: A51 calls FaceEngine::getPreviewFrame; shim copies the camera dmabuf into the vector.
- updateTemplate returns -1 on purpose (never rewrites the saved template).

## Debug props (no flash; read at enroll/auth start)
debug.ur.face.fmt (0) | rot (-1 = camera) | sec (0; -1 = camera flag) | gid | gain (110, 0=off) | ecarry (0) | uv (1)
Log tag: UR_faceshim
