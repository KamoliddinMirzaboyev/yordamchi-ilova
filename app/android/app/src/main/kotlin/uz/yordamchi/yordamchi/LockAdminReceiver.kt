package uz.yordamchi.yordamchi

import android.app.admin.DeviceAdminReceiver

/** Needed only so that "lock the phone" can work (DevicePolicyManager.lockNow). */
class LockAdminReceiver : DeviceAdminReceiver()
