package com.mendix.nativetemplate;

import android.os.Build;
import android.os.Bundle;

import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatDelegate;

import com.mendix.mendixnative.activity.MendixReactActivity;
import com.mendix.mendixnative.config.AppUrl;
import com.mendix.mendixnative.react.MendixApp;
import com.mendix.mendixnative.react.MxConfiguration;
import com.zoontek.rnbootsplash.RNBootSplash;
// BEGIN SECURITY ADDITION (Debugger APIs) & ADDITION (Frida Detection)
// Reason: Android runtime debugger detection & Detect runtime instrumentation frameworks
import android.os.Debug;
import android.os.Process;
import java.io.BufferedReader;
import java.io.InputStreamReader;
// END SECURITY ADDITION

public class MainActivity extends MendixReactActivity {
    // BEGIN SECURITY ADDITION (Frida Detection Function)
// Reason: Detects Frida server and instrumentation processes

    private boolean isFridaDetected() {

        String[] suspiciousKeywords = {
            "frida",
            "frida-server",
            "frida-agent",
            "gadget",
            "xposed"
        };

        try {

            java.lang.Process process
                    = Runtime.getRuntime().exec("ps");

            BufferedReader reader
                    = new BufferedReader(
                            new InputStreamReader(process.getInputStream())
                    );

            String line;

            while ((line = reader.readLine()) != null) {

                String processLine = line.toLowerCase();

                for (String keyword : suspiciousKeywords) {

                    if (processLine.contains(keyword)) {
                        return true;
                    }
                }
            }

            reader.close();
            process.destroy();

        } catch (Exception ignored) {

        }

        return false;
    }

// END SECURITY ADDITION
    @Override
    protected void onCreate(@Nullable Bundle savedInstanceState) {
        RNBootSplash.init(this, R.style.BootTheme);
        this.getLifecycle().addObserver(new MendixActivityObserver(this));
        boolean hasDeveloperSupport = ((MainApplication) getApplication()).getUseDeveloperSupport();
        mendixApp = new MendixApp(AppUrl.getUrlFromResource(this), MxConfiguration.WarningsFilter.none, hasDeveloperSupport, false);
        super.onCreate(savedInstanceState);
        // BEGIN SECURITY CHECK (Anti Debug + Frida)
// Reason: Block runtime instrumentation in production

        if (!BuildConfig.DEBUG) {

            // Debugger detection
            if (Debug.isDebuggerConnected()
                    || Debug.waitingForDebugger()) {

                Process.killProcess(Process.myPid());
                System.exit(0);
            }

            // Frida detection
            if (isFridaDetected()) {

                Process.killProcess(Process.myPid());
                System.exit(0);
            }

        }

// END SECURITY CHECK
        // Checks the current theme and apply the correct style (Backwards compatible)
        boolean isDarkMode;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            isDarkMode = getResources().getConfiguration().isNightModeActive();
        } else {
            isDarkMode = AppCompatDelegate.getDefaultNightMode() == AppCompatDelegate.MODE_NIGHT_YES;
        }
        setTheme(isDarkMode ? R.style.AppTheme : R.style.AppTheme_Dark);
    }
}
