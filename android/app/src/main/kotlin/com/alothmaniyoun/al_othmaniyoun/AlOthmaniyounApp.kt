package com.alothmaniyoun.al_othmaniyoun

import android.app.Application

class AlOthmaniyounApp : Application() {
    override fun onCreate() {
        super.onCreate()
        // Pre-create all custom notification channels at process startup so
        // FCM background/terminated notifications always play the exact custom tone.
        NotificationChannelHelper.ensureAllChannels(this)
    }
}
