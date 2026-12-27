import android.graphics.*;
import dalvik.system.PathClassLoader;
import java.lang.reflect.*;
/** Starts ArcSoft's object capture engine with one platform number and runs it on a drawn test picture. args: apk libdir platform */
public class OcTest {
    public static void main(String[] a) {
        try {
            ClassLoader l = new PathClassLoader(a[0], a[1], OcTest.class.getClassLoader());
            Class<?> c = l.loadClass("com.arcsoft.libobjectcapture.ArcObjectCaptureJNI");
            Class<?> r = l.loadClass("com.arcsoft.libobjectcapture.parameters.SD_RESULT");
            Object e = c.getConstructor().newInstance();
            System.out.println("version " + c.getMethod("OBJECT_CAPTURE_GetVersion").invoke(e));
            long t = System.nanoTime();
            Object i = c.getMethod("OBJECT_CAPTURE_Init", int.class).invoke(e, Integer.parseInt(a[2]));
            System.out.println("init=" + i + " ms=" + (System.nanoTime() - t) / 1000000);
            if (((Integer) i).intValue() != 0) { System.out.flush(); Runtime.getRuntime().halt(3); }
            Bitmap b = Bitmap.createBitmap(1080, 1080, Bitmap.Config.ARGB_8888);
            Canvas k = new Canvas(b); Paint p = new Paint(1);
            k.drawColor(0xff9fc6e8); p.setColor(0xff4f8a3c); k.drawRect(0, 760, 1080, 1080, p);
            p.setColor(0xffc8641e); k.drawOval(340, 480, 740, 900, p); k.drawCircle(540, 400, 150, p);
            Path q = new Path(); q.moveTo(410, 340); q.lineTo(420, 190); q.lineTo(510, 260); q.close(); q.moveTo(670, 340); q.lineTo(660, 190); q.lineTo(570, 260); q.close(); k.drawPath(q, p);
            p.setColor(0xffffffff); k.drawCircle(490, 390, 28, p); k.drawCircle(590, 390, 28, p); p.setColor(0xff000000); k.drawCircle(490, 390, 13, p); k.drawCircle(590, 390, 13, p);
            Object o = r.getConstructor().newInstance(); t = System.nanoTime();
            Object s = c.getMethod("OBJECT_CAPTURE_Process", Bitmap.class, r).invoke(e, b, o);
            System.out.println("process=" + s + " objects=" + r.getField("mSalientNum").getInt(o) + " ms=" + (System.nanoTime() - t) / 1000000);
            System.out.flush(); Runtime.getRuntime().halt(0);
        } catch (Throwable x) { while (x.getCause() != null) x = x.getCause(); System.out.println("failed: " + x); System.out.flush(); Runtime.getRuntime().halt(4); }
    }
}
