package dev.getlogby.keyguardprobe;

import android.app.Activity;
import android.content.ComponentName;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.ServiceInfo;
import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.text.method.ScrollingMovementMethod;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

public class MainActivity extends Activity {
    private TextView output;
    private final StringBuilder report = new StringBuilder();

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(24, 24, 24, 24);
        TextView title = new TextView(this);
        title.setText("Keyguard / Passkey Diagnostic");
        title.setTextSize(20);
        title.setGravity(Gravity.CENTER_VERTICAL);
        root.addView(title);

        Button run = new Button(this);
        run.setText("重新扫描");
        root.addView(run);
        output = new TextView(this);
        output.setTextSize(13);
        output.setTextIsSelectable(true);
        output.setMovementMethod(new ScrollingMovementMethod());
        ScrollView scroll = new ScrollView(this);
        scroll.addView(output);
        root.addView(scroll, new LinearLayout.LayoutParams(-1, 0, 1));
        setContentView(root);
        run.setOnClickListener(v -> scan());
        scan();
    }

    private void line(String s) { report.append(s).append("\n"); }

    private void scan() {
        report.setLength(0);
        line("=== DEVICE ===");
        line("Manufacturer: " + Build.MANUFACTURER);
        line("Model: " + Build.MODEL);
        line("Android: " + Build.VERSION.RELEASE + " (SDK " + Build.VERSION.SDK_INT + ")");
        line("Build: " + Build.FINGERPRINT);
        line("Security patch: " + Build.VERSION.SECURITY_PATCH);
        line("");
        line("=== AUTOFILL ===");
        String autofill = Settings.Secure.getString(getContentResolver(), "autofill_service");
        line("Settings.Secure.autofill_service: " + (autofill == null ? "(null)" : autofill));
        line("");
        inspect("com.artemchep.keyguard");
        inspect("com.google.android.gms");
        inspect("com.google.android.apps.credentialmanager");
        line("=== GMS ACTION RESOLUTION ===");
        resolve("com.google.android.gms.auth.api.credentials.PICKER");
        queryServices("com.google.android.gms.fido.fido2.privileged.START");
        queryServices("com.google.android.gms.fido.fido2.regular.START");
        queryServices("com.google.android.gms.fido.fido2.firstparty.START");
        line("");
        line("=== NOTES ===");
        line("This app only reads PackageManager metadata and the configured Autofill component.");
        line("It does NOT invoke or emulate Chrome's privileged FIDO2 request.");
        line("A listed CredentialProviderService proves registration metadata only, not Android 12 system dispatch support.");
        output.setText(report.toString());
    }

    private void inspect(String pkg) {
        line("=== PACKAGE: " + pkg + " ===");
        try {
            PackageInfo pi;
            if (Build.VERSION.SDK_INT >= 33) {
                pi = getPackageManager().getPackageInfo(pkg,
                    PackageManager.PackageInfoFlags.of(PackageManager.GET_SERVICES));
            } else {
                pi = getPackageManager().getPackageInfo(pkg, PackageManager.GET_SERVICES);
            }
            line("versionName: " + pi.versionName);
            line("versionCode: " + (Build.VERSION.SDK_INT >= 28 ? pi.getLongVersionCode() : pi.versionCode));
            if (pi.services == null) {
                line("services: (none)");
                return;
            }
            boolean found = false;
            for (ServiceInfo si : pi.services) {
                String permission = si.permission == null ? "" : si.permission;
                if (permission.contains("CREDENTIAL_PROVIDER") ||
                    permission.contains("AUTOFILL")) {
                    found = true;
                    line("service: " + si.name);
                    line("  permission: " + permission);
                    line("  exported: " + si.exported);
                    line("  enabled: " + si.enabled);
                }
            }
            if (!found) line("No CredentialProvider/Autofill service declared.");
        } catch (PackageManager.NameNotFoundException e) {
            line("Package not visible or not installed.");
        } catch (Exception e) {
            line("ERROR: " + e.getClass().getSimpleName() + ": " + e.getMessage());
        }
        line("");
    }

    private void queryServices(String action) {
        Intent intent = new Intent(action);
        try {
            java.util.List<android.content.pm.ResolveInfo> list =
                getPackageManager().queryIntentServices(intent, 0);
            if (list.isEmpty()) {
                line(action + " -> (no matching services)");
            } else {
                for (android.content.pm.ResolveInfo ri : list) {
                    ServiceInfo si = ri.serviceInfo;
                    line(action + " -> " + si.packageName + "/" + si.name);
                }
            }
        } catch (Exception e) {
            line(action + " -> ERROR " + e.getMessage());
        }
    }

    private void resolve(String action) {
        Intent intent = new Intent(action);
        try {
            ComponentName c = intent.resolveActivity(getPackageManager());
            line(action + " -> " + (c == null ? "(no activity)" : c.flattenToShortString()));
        } catch (Exception e) {
            line(action + " -> ERROR " + e.getMessage());
        }
    }
}
