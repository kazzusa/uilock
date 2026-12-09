package com.example.uilock

import android.app.Activity
import android.os.Bundle

class HomeActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        SessionEngine.evaluate(this, openFocus = false, announce = false)

        val focusOn = SessionStore(this).activeAt(System.currentTimeMillis()) != null
        if (focusOn || !Launchers.openNormalLauncher(this)) {
            Launchers.openFocus(this)
        }

        finish() // Theme.NoDisplay activities must finish before onResume.
    }
}
