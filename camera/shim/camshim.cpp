// Helper for Samsung's older libsecimaging_pdk.camera.samsung.so (A50 copy) on Android 17.
//
// 1) It calls MediaPlayer(const AttributionSourceState&); Android 17's libmedia only has the version with an
//    audio_session_t. Forward with AUDIO_SESSION_ALLOCATE (0), AOSP's default for that argument.
//
// 2) It calls android::SurfaceTexture methods on the object behind a Java SurfaceTexture. In Android 17 that object
//    is a LegacySurfaceTexture (see ASurfaceTexture_route* in libnativedisplay), with a different layout, so
//    detachFromContext() waited forever on a bogus mutex and Effects > Filters froze. tools/camlib_fix.py renames
//    those 7 imports to SurfaceTexturL (same length); they are forwarded here to LegacySurfaceTexture.
enum audio_session_t : int {};
namespace android {
namespace content { class AttributionSourceState; }
class MediaPlayer {
public:
    MediaPlayer(const content::AttributionSourceState& a, audio_session_t s);
    MediaPlayer(const content::AttributionSourceState& a);
};
MediaPlayer::MediaPlayer(const content::AttributionSourceState& a)
    : MediaPlayer(a, static_cast<audio_session_t>(0)) {}

class LegacySurfaceTexture {
public:
    int detachFromContext();
    int attachToContext(unsigned int tex);
    unsigned int getCurrentTransform() const;
    int updateTexImage();
    unsigned long getFrameNumber();
    void getTransformMatrix(float* m);
    long getTimestamp();
};
class SurfaceTexturL {
    LegacySurfaceTexture* l() const { return reinterpret_cast<LegacySurfaceTexture*>(const_cast<SurfaceTexturL*>(this)); }
public:
    int detachFromContext();
    int attachToContext(unsigned int tex);
    unsigned int getCurrentTransform() const;
    int updateTexImage();
    unsigned long getFrameNumber();
    void getTransformMatrix(float* m);
    long getTimestamp();
};
int SurfaceTexturL::detachFromContext() { return l()->detachFromContext(); }
int SurfaceTexturL::attachToContext(unsigned int t) { return l()->attachToContext(t); }
unsigned int SurfaceTexturL::getCurrentTransform() const { return l()->getCurrentTransform(); }
int SurfaceTexturL::updateTexImage() { return l()->updateTexImage(); }
unsigned long SurfaceTexturL::getFrameNumber() { return l()->getFrameNumber(); }
void SurfaceTexturL::getTransformMatrix(float* m) { l()->getTransformMatrix(m); }
long SurfaceTexturL::getTimestamp() { return l()->getTimestamp(); }
}
