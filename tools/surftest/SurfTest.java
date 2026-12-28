import android.graphics.ImageFormat;
import android.media.*;
import android.os.*;
import java.nio.ByteBuffer;
/** Decodes a small H.264 clip, moves the output to a second surface halfway, and counts pictures on each. args: clip */
public class SurfTest {
    static int[] got = new int[2];
    static ImageReader reader(final int k, Handler h) {
        ImageReader r = ImageReader.newInstance(320, 240, ImageFormat.PRIVATE, 4);
        r.setOnImageAvailableListener(new ImageReader.OnImageAvailableListener() { public void onImageAvailable(ImageReader x) {
            try { Image i = x.acquireNextImage(); if (i != null) { got[k]++; i.close(); } } catch (Throwable t) { } } }, h);
        return r;
    }
    public static void main(String[] a) {
        int rc = 0;
        try {
            Looper.prepareMainLooper();
            java.io.BufferedReader m = new java.io.BufferedReader(new java.io.FileReader("/proc/self/maps")); String q, g = "?";
            while ((q = m.readLine()) != null) if (q.endsWith("/libgui.so")) g = q.substring(q.indexOf('/'));
            m.close(); System.out.println("using " + g);
            HandlerThread ht = new HandlerThread("img"); ht.start(); Handler h = new Handler(ht.getLooper());
            ImageReader r1 = reader(0, h), r2 = reader(1, h);
            MediaExtractor e = new MediaExtractor(); e.setDataSource(a[0]); e.selectTrack(0); MediaFormat f = e.getTrackFormat(0);
            MediaCodec c = MediaCodec.createDecoderByType(f.getString(MediaFormat.KEY_MIME)); System.out.println("decoder " + c.getName());
            c.configure(f, r1.getSurface(), null, 0); c.start();
            MediaCodec.BufferInfo bi = new MediaCodec.BufferInfo(); int n = 0; boolean in = false, out = false, moved = false; long end = System.currentTimeMillis() + 15000;
            while (!out && System.currentTimeMillis() < end) {
                if (!in) { int i = c.dequeueInputBuffer(5000); if (i >= 0) { ByteBuffer b = c.getInputBuffer(i); int s = e.readSampleData(b, 0);
                    if (s < 0) { c.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM); in = true; } else { c.queueInputBuffer(i, 0, s, e.getSampleTime(), 0); e.advance(); } } }
                int o = c.dequeueOutputBuffer(bi, 5000);
                if (o >= 0) { out = (bi.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0; c.releaseOutputBuffer(o, bi.size > 0); n++; Thread.sleep(15);
                    if (n == 20 && !moved) { moved = true; try { c.setOutputSurface(r2.getSurface()); System.out.println("move to second window: OK"); } catch (Throwable t) { System.out.println("move to second window: FAILED " + t); rc = 3; break; } } }
            }
            Thread.sleep(300); System.out.println("pictures in window 1: " + got[0] + ", window 2: " + got[1]);
            if (rc == 0 && got[1] < 10) rc = 4;
        } catch (Throwable t) { System.out.println("test problem: " + t); t.printStackTrace(System.out); rc = 5; }
        System.out.println("rc=" + rc); System.out.flush(); Runtime.getRuntime().halt(rc);
    }
}
