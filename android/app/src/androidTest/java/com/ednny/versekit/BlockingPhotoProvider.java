package com.ednny.versekit;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.net.Uri;
import android.os.Bundle;
import android.os.ParcelFileDescriptor;
import java.io.FileNotFoundException;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

/** A pipe that never delivers data, used only by the synthetic test package. */
public final class BlockingPhotoProvider extends ContentProvider {
    private final List<ParcelFileDescriptor> writers = new ArrayList<>();
    private volatile int opens;

    @Override public boolean onCreate() { return true; }
    @Override public ParcelFileDescriptor openFile(Uri uri, String mode) throws FileNotFoundException {
        try {
            ParcelFileDescriptor[] pipe = ParcelFileDescriptor.createPipe();
            if ("/image".equals(uri.getPath())) {
                new Thread(() -> {
                    android.graphics.Bitmap bitmap = android.graphics.Bitmap.createBitmap(2, 2, android.graphics.Bitmap.Config.ARGB_8888);
                    try (java.io.OutputStream out = new ParcelFileDescriptor.AutoCloseOutputStream(pipe[1])) {
                        bitmap.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, out);
                    } catch (IOException ignored) {
                    } finally { bitmap.recycle(); }
                }).start();
            } else {
                synchronized (writers) { writers.add(pipe[1]); opens++; }
            }
            return pipe[0];
        } catch (IOException error) {
            throw new FileNotFoundException("Could not create synthetic pipe");
        }
    }
    @Override public Bundle call(String method, String arg, Bundle extras) {
        Bundle result = new Bundle();
        result.putInt("opens", opens);
        return result;
    }
    @Override public String getType(Uri uri) { return "image/png"; }
    @Override public Cursor query(Uri uri, String[] projection, String selection, String[] selectionArgs, String sortOrder) { return null; }
    @Override public Uri insert(Uri uri, ContentValues values) { return null; }
    @Override public int delete(Uri uri, String selection, String[] selectionArgs) { return 0; }
    @Override public int update(Uri uri, ContentValues values, String selection, String[] selectionArgs) { return 0; }
}
