// Link-time stand-ins only (never shipped): let libcamshim.so link without the ROM's own libraries.
extern "C" {
#ifdef MEDIA
void _ZN7android11MediaPlayerC1ERKNS_7content22AttributionSourceStateE15audio_session_t() {}
void _ZN7android11MediaPlayerC2ERKNS_7content22AttributionSourceStateE15audio_session_t() {}
#else
#define L(x) void _ZN7android20LegacySurfaceTexture##x() {}
L(17detachFromContextEv) L(15attachToContextEj) L(14updateTexImageEv) L(14getFrameNumberEv) L(18getTransformMatrixEPf) L(12getTimestampEv)
void _ZNK7android20LegacySurfaceTexture19getCurrentTransformEv() {}
#endif
}
