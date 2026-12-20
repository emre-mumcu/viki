package net.mumcu.viki

import android.app.KeyguardManager
import android.app.backup.BackupAgent
import android.app.backup.BackupDataInput
import android.app.backup.BackupDataOutput
import android.app.backup.FullBackupDataOutput
import android.content.Context
import android.os.Build
import android.os.ParcelFileDescriptor
import java.io.File

/**
 * Android's own backup to the Google account of the user. The records are only
 * handed over if the user agreed and Android encrypts them end to end.
 */
class CloudBackup : BackupAgent() {
    override fun onFullBackup(data: FullBackupDataOutput) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return
        val flags = data.transportFlags
        when {
            // Copying to a new phone never passes through the cloud.
            flags and FLAG_DEVICE_TO_DEVICE_TRANSFER != 0 -> super.onFullBackup(data)
            !Reminders.settings(this).optBoolean("cloud") -> replaceOldCopy(data)
            flags and FLAG_CLIENT_SIDE_ENCRYPTION_ENABLED != 0 -> super.onFullBackup(data)
        }
    }

    /** An empty file takes the place of records backed up before it was switched off. */
    private fun replaceOldCopy(data: FullBackupDataOutput) {
        val empty = File(filesDir, "backup-off")
        empty.writeText("")
        fullBackupFile(empty, data)
    }

    // Only used by the older key/value backup, which Viki does not take part in.
    override fun onBackup(old: ParcelFileDescriptor?, data: BackupDataOutput?, new: ParcelFileDescriptor?) = Unit
    override fun onRestore(data: BackupDataInput?, version: Int, new: ParcelFileDescriptor?) = Unit

    companion object {
        /** Encryption needs Android 9 and a screen lock. */
        fun isPossible(c: Context) = Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
            c.getSystemService(KeyguardManager::class.java).isDeviceSecure
    }
}
