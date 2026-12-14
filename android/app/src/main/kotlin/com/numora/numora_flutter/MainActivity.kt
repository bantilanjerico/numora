package com.numora.numora_flutter

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        migrateFromReactNativeAsyncStorage()
        super.onCreate(savedInstanceState)
    }

    /**
     * One-time bridge from the React Native NUMORA app's private AsyncStorage
     * (SQLite file "RKStorage", table catalystLocalStorage) into Flutter's
     * shared_preferences ("FlutterSharedPreferences").
     *
     * Runs only when the RN database exists and only for keys not already
     * present — Flutter data is never clobbered. The original RKStorage file
     * is left untouched, so nothing the RN app saved is ever deleted.
     */
    private fun migrateFromReactNativeAsyncStorage() {
        try {
            val app = applicationContext
            val dbFile = app.getDatabasePath("RKStorage")
            if (!dbFile.exists()) {
                Log.i("NumoraMigrate", "No RN AsyncStorage database found; nothing to migrate")
                return
            }
            val prefs = app.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val marker = "numora_migrated_from_rn"
            if (prefs.contains(marker)) {
                Log.i("NumoraMigrate", "RN AsyncStorage already migrated; skipping")
                return
            }
            var migrated = 0
            var skipped = 0
            val db = SQLiteDatabase.openDatabase(dbFile.path, null, SQLiteDatabase.OPEN_READONLY)
            try {
                val cursor = db.rawQuery("SELECT `key`, `value` FROM catalystLocalStorage", null)
                cursor.use {
                    val editor = prefs.edit()
                    while (it.moveToNext()) {
                        val key = it.getString(0)
                        val value = it.getString(1)
                        if (!prefs.contains(key)) {
                            editor.putString(key, value)
                            migrated++
                        } else {
                            skipped++
                        }
                    }
                    editor.putString(marker, System.currentTimeMillis().toString())
                    editor.apply()
                }
            } finally {
                db.close()
            }
            Log.i("NumoraMigrate", "Migrated $migrated RN AsyncStorage keys into Flutter storage ($skipped existing keys kept)")
        } catch (e: Exception) {
            Log.w("NumoraMigrate", "RN AsyncStorage migration skipped: ${e.message}")
        }
    }
}
