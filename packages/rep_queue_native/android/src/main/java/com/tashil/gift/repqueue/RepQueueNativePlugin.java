package com.tashil.gift.repqueue;

import android.content.Context;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyPermanentlyInvalidatedException;
import android.security.keystore.KeyProperties;

import androidx.annotation.NonNull;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.security.GeneralSecurityException;
import java.security.Key;
import java.security.KeyStore;
import java.security.SecureRandom;
import java.util.Arrays;

import javax.crypto.AEADBadTagException;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.BinaryMessenger;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.StandardMethodCodec;

/**
 * TAG-271: seals the photos and customer data of receipts that wait on the
 * phone. A random AES key does the work (a Keystore key is slow on a photo);
 * that key is saved only wrapped by a key that never leaves the Keystore.
 *
 * Sealed bytes: version (1), IV (12), ciphertext with its GCM tag.
 */
public final class RepQueueNativePlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private static final String ALIAS = "rep_queue_v1";
    private static final String TRANSFORM = "AES/GCM/NoPadding";
    private static final byte VERSION = 1;
    private static final int IV_BYTES = 12;
    private static final int TAG_BITS = 128;

    /** One key for the process: the app and WorkManager's engine share it. */
    private static byte[] dataKey;

    private Context context;
    private MethodChannel channel;

    private static final class KeyLostException extends GeneralSecurityException {
        KeyLostException(Throwable cause) {
            super(cause == null ? "no key" : cause.getClass().getSimpleName());
        }
    }

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        BinaryMessenger messenger = binding.getBinaryMessenger();
        // Not on the main thread: a photo takes some milliseconds.
        channel = new MethodChannel(
                messenger,
                "tashil/rep_queue",
                StandardMethodCodec.INSTANCE,
                messenger.makeBackgroundTaskQueue());
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        try {
            switch (call.method) {
                case "encrypt":
                    result.success(encrypt((byte[]) call.arguments));
                    break;
                case "decrypt":
                    result.success(decrypt((byte[]) call.arguments));
                    break;
                case "isOnline":
                    result.success(isOnline());
                    break;
                case "freeBytes":
                    result.success(context.getFilesDir().getUsableSpace());
                    break;
                default:
                    result.notImplemented();
            }
        } catch (KeyLostException e) {
            result.error("key_lost", e.getMessage(), null);
        } catch (Exception e) {
            // The type only: never the bytes.
            result.error("failed", e.getClass().getSimpleName(), null);
        }
    }

    private boolean isOnline() {
        ConnectivityManager manager =
                (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
        Network network = manager == null ? null : manager.getActiveNetwork();
        NetworkCapabilities can = network == null ? null : manager.getNetworkCapabilities(network);
        return can != null
                && can.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                && can.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED);
    }

    private byte[] encrypt(byte[] plain) throws GeneralSecurityException, IOException {
        byte[] key;
        try {
            key = dataKey(true);
        } catch (KeyLostException e) {
            // What the old key sealed is lost already; new receipts are not.
            key = newDataKey();
        }
        byte[] iv = new byte[IV_BYTES];
        new SecureRandom().nextBytes(iv);
        Cipher cipher = Cipher.getInstance(TRANSFORM);
        cipher.init(Cipher.ENCRYPT_MODE, new SecretKeySpec(key, "AES"),
                new GCMParameterSpec(TAG_BITS, iv));
        byte[] body = cipher.doFinal(plain);
        byte[] out = new byte[1 + IV_BYTES + body.length];
        out[0] = VERSION;
        System.arraycopy(iv, 0, out, 1, IV_BYTES);
        System.arraycopy(body, 0, out, 1 + IV_BYTES, body.length);
        return out;
    }

    private byte[] decrypt(byte[] sealed) throws GeneralSecurityException, IOException {
        if (sealed.length <= 1 + IV_BYTES || sealed[0] != VERSION) {
            throw new KeyLostException(null);
        }
        Cipher cipher = Cipher.getInstance(TRANSFORM);
        cipher.init(Cipher.DECRYPT_MODE, new SecretKeySpec(dataKey(false), "AES"),
                new GCMParameterSpec(TAG_BITS, sealed, 1, IV_BYTES));
        try {
            return cipher.doFinal(sealed, 1 + IV_BYTES, sealed.length - 1 - IV_BYTES);
        } catch (AEADBadTagException e) {
            throw new KeyLostException(e);
        }
    }

    private File keyFile() {
        return new File(context.getNoBackupFilesDir(), "rep_queue.key");
    }

    private byte[] dataKey(boolean create) throws GeneralSecurityException, IOException {
        synchronized (RepQueueNativePlugin.class) {
            if (dataKey != null) return dataKey;
            File file = keyFile();
            if (!file.exists()) {
                if (!create) throw new KeyLostException(null);
                return newDataKey();
            }
            Key wrapper = keyStore().getKey(ALIAS, null);
            if (wrapper == null) throw new KeyLostException(null);
            byte[] wrapped = read(file);
            if (wrapped.length <= IV_BYTES) throw new KeyLostException(null);
            Cipher cipher = Cipher.getInstance(TRANSFORM);
            try {
                cipher.init(Cipher.DECRYPT_MODE, wrapper,
                        new GCMParameterSpec(TAG_BITS, wrapped, 0, IV_BYTES));
                dataKey = cipher.doFinal(wrapped, IV_BYTES, wrapped.length - IV_BYTES);
            } catch (KeyPermanentlyInvalidatedException | AEADBadTagException e) {
                throw new KeyLostException(e);
            }
            return dataKey;
        }
    }

    private byte[] newDataKey() throws GeneralSecurityException, IOException {
        synchronized (RepQueueNativePlugin.class) {
            KeyGenerator generator =
                    KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
            generator.init(new KeyGenParameterSpec.Builder(ALIAS,
                    KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .setKeySize(256)
                    .build());
            SecretKey wrapper = generator.generateKey();
            byte[] fresh = new byte[32];
            new SecureRandom().nextBytes(fresh);
            // The Keystore picks the IV itself.
            Cipher cipher = Cipher.getInstance(TRANSFORM);
            cipher.init(Cipher.ENCRYPT_MODE, wrapper);
            byte[] iv = cipher.getIV();
            byte[] body = cipher.doFinal(fresh);
            if (iv.length != IV_BYTES) throw new GeneralSecurityException("iv");
            byte[] wrapped = Arrays.copyOf(iv, IV_BYTES + body.length);
            System.arraycopy(body, 0, wrapped, IV_BYTES, body.length);
            write(keyFile(), wrapped);
            dataKey = fresh;
            return fresh;
        }
    }

    private static KeyStore keyStore() throws GeneralSecurityException, IOException {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        return store;
    }

    private static byte[] read(File file) throws IOException {
        byte[] bytes = new byte[(int) file.length()];
        try (FileInputStream in = new FileInputStream(file)) {
            int at = 0;
            while (at < bytes.length) {
                int n = in.read(bytes, at, bytes.length - at);
                if (n < 0) throw new IOException("short key file");
                at += n;
            }
        }
        return bytes;
    }

    private static void write(File file, byte[] bytes) throws IOException {
        File temp = new File(file.getPath() + ".tmp");
        try (FileOutputStream out = new FileOutputStream(temp)) {
            out.write(bytes);
            out.getFD().sync();
        }
        if (!temp.renameTo(file)) throw new IOException("key file not saved");
    }
}
