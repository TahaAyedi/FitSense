package com.coresense.fitsense;

import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.Manifest;
import android.content.pm.PackageManager;
import androidx.core.content.ContextCompat;
import androidx.core.app.ActivityCompat;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {

    private static final int REQUEST_ACTIVITY_PERMISSION = 1001;
    private MethodChannel.Result permissionResultPending = null;

    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        MethodChannel channel = new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), "fitsense/settings");
        channel.setMethodCallHandler((call, result) -> {
            if (call.method.equals("openAppSettings")) {
                Intent intent = new Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS);
                intent.setData(Uri.parse("package:" + getPackageName()));
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
                startActivity(intent);
                result.success(true);
            } else if (call.method.equals("requestActivityPermission")) {
                // Request ACTIVITY_RECOGNITION runtime permission on Android Q (API 29) and above
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    result.success(true);
                    return;
                }

                if (ContextCompat.checkSelfPermission(this, Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED) {
                    result.success(true);
                    return;
                }

                // Request permission and store the pending result to reply later
                permissionResultPending = result;
                ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.ACTIVITY_RECOGNITION}, REQUEST_ACTIVITY_PERMISSION);
            } else {
                result.notImplemented();
            }
        });
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQUEST_ACTIVITY_PERMISSION && permissionResultPending != null) {
            boolean granted = false;
            if (grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                granted = true;
            }
            permissionResultPending.success(granted);
            permissionResultPending = null;
        }
    }
}
