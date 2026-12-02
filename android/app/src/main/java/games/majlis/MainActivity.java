package games.majlis;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.net.Uri;
import android.os.Bundle;
import android.provider.MediaStore;
import android.view.WindowManager;
import androidx.core.content.FileProvider;
import com.google.zxing.BinaryBitmap;
import com.google.zxing.RGBLuminanceSource;
import com.google.zxing.common.HybridBinarizer;
import com.google.zxing.qrcode.QRCodeReader;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;
import java.io.File;
import java.io.InputStream;

public class MainActivity extends FlutterActivity {
    private MethodChannel.Result pending;
    private File photo;
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }
    @Override public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "games.majlis/device")
          .setMethodCallHandler((call, result) -> {
            try {
                switch (call.method) {
                    case "read":
                        result.success(getPreferences(MODE_PRIVATE).getString("seat", null)); break;
                    case "save":
                        getPreferences(MODE_PRIVATE).edit().putString("seat", (String)call.arguments).apply();
                        result.success(null); break;
                    case "share":
                        Intent share = new Intent(Intent.ACTION_SEND).setType("text/plain");
                        share.putExtra(Intent.EXTRA_TEXT, (String)call.arguments);
                        startActivity(Intent.createChooser(share, "دعوة إلى المجلس"));
                        result.success(null); break;
                    case "camera": case "image":
                        if (pending != null) { result.error("busy","أغلق نافذة التصوير أولاً",null); break; }
                        Intent pick;
                        if (call.method.equals("camera")) {
                            File dir = new File(getCacheDir(), "invites");
                            dir.mkdirs();
                            photo = new File(dir,"invite.jpg");
                            Uri uri = FileProvider.getUriForFile(this, getPackageName()+".camera", photo);
                            pick = new Intent(MediaStore.ACTION_IMAGE_CAPTURE);
                            pick.putExtra(MediaStore.EXTRA_OUTPUT, uri);
                            pick.setClipData(ClipData.newRawUri("QR", uri));
                            pick.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION);
                        } else {
                            pick = new Intent(Intent.ACTION_OPEN_DOCUMENT).setType("image/*").addCategory(Intent.CATEGORY_OPENABLE);
                        }
                        startActivityForResult(pick, call.method.equals("camera") ? 43 : 44);
                        pending = result; break;
                    default: result.notImplemented();
                }
            } catch (Exception e) { result.error("device","تعذّر فتح الأداة على هذا الجهاز",null); }
        });
    }
    @Override protected void onActivityResult(int request, int code, Intent data) {
        super.onActivityResult(request, code, data);
        if ((request != 43 && request != 44) || pending == null) return;
        MethodChannel.Result result = pending;
        pending = null;
        if (code != Activity.RESULT_OK) {result.success(null);return;}
        Uri image = request == 43 ? Uri.fromFile(photo) : data == null ? null : data.getData();
        new Thread(() -> {
            try {
                BitmapFactory.Options opts = new BitmapFactory.Options();
                opts.inJustDecodeBounds = true;
                try (InputStream src=getContentResolver().openInputStream(image)) { BitmapFactory.decodeStream(src,null,opts); }
                opts.inSampleSize=1;
                while (Math.max(opts.outHeight,opts.outWidth)/opts.inSampleSize > 2048) opts.inSampleSize *= 2;
                opts.inJustDecodeBounds=false;
                Bitmap b;
                try (InputStream src=getContentResolver().openInputStream(image)) { b=BitmapFactory.decodeStream(src,null,opts); }
                int w=b.getWidth(), h=b.getHeight();
                int[] rgb=new int[w*h];
                b.getPixels(rgb,0,w,0,0,w,h);
                b.recycle();
                String link=new QRCodeReader().decode(new BinaryBitmap(new HybridBinarizer(new RGBLuminanceSource(w,h,rgb)))).getText();
                runOnUiThread(() -> result.success(link));
            } catch (Exception e) {runOnUiThread(() -> result.error("qr","تعذّرت قراءة الرمز. قرّبه وأعد التصوير.",null));}
        }).start();
    }
}
