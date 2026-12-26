package io.github.nickstupendous.tahoma2dmobile;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.UriPermission;
import android.database.Cursor;
import android.net.Uri;
import android.os.Bundle;
import android.os.Environment;
import android.provider.DocumentsContract;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.util.List;
import org.qtproject.qt.android.bindings.QtActivity;

public class TahomaMobileActivity extends QtActivity {
    public static volatile String lastImportedPath = "";
    public static volatile String preferredFolderPath = "";
    private static volatile Context appContext;
    private static volatile TahomaMobileActivity activeInstance;
    private static final String PREFS = "tahoma2d_prefs";
    private static final String KEY_TREE_URI = "preferred_tree_uri";
    private static final String KEY_TREE_PATH = "preferred_tree_path";
    private static final int REQ_PICK_TREE = 4202;

    private String resolveTreePosixPath(Uri treeUri) {
        try {
            String docId = DocumentsContract.getTreeDocumentId(treeUri);
            if (docId != null && docId.contains(":")) {
                String[] parts = docId.split(":", 2);
                String vol = parts[0];
                String rel = parts[1];
                if ("primary".equalsIgnoreCase(vol)) {
                    File base = Environment.getExternalStorageDirectory();
                    return rel.isEmpty() ? base.getAbsolutePath() : new File(base, rel).getAbsolutePath();
                }
                File ext = new File("/storage/" + vol, rel);
                return ext.getAbsolutePath();
            }
        } catch (Exception ignored) {}
        return "";
    }

    private void activateTree(Uri treeUri) {
        String posix = resolveTreePosixPath(treeUri);
        preferredFolderPath = posix;
        getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_TREE_URI, treeUri.toString())
            .putString(KEY_TREE_PATH, posix)
            .apply();
        new Thread(() -> syncTreeToLocal(treeUri)).start();
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        appContext = getApplicationContext();
        activeInstance = this;
        String savedUri = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                              .getString(KEY_TREE_URI, "");
        preferredFolderPath = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                                  .getString(KEY_TREE_PATH, "");
        if (!savedUri.isEmpty()) {
            activateTree(Uri.parse(savedUri));
            return;
        }
        List<UriPermission> perms = getContentResolver().getPersistedUriPermissions();
        if (!perms.isEmpty()) {
            activateTree(perms.get(0).getUri());
            return;
        }
        Intent tree = new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE);
        tree.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION
                    | Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                    | Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION
                    | Intent.FLAG_GRANT_PREFIX_URI_PERMISSION);
        try {
            startActivityForResult(tree, REQ_PICK_TREE);
        } catch (Exception ignored) {}
    }

    private void syncTreeToLocal(Uri treeUri) {
        try {
            File outRoot = new File(getFilesDir(), "synced_tree");
            if (!outRoot.exists())
                outRoot.mkdirs();
            String rootDocId = DocumentsContract.getTreeDocumentId(treeUri);
            copyDocDir(treeUri, rootDocId, outRoot, 0);
        } catch (Exception ignored) {}
    }

    private void copyDocDir(Uri treeUri, String docId, File destDir, int depth) {
        if (depth > 4)
            return;
        Uri childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, docId);
        String[] proj = new String[] {
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE
        };
        try (Cursor c = getContentResolver().query(childrenUri, proj, null, null, null)) {
            if (c == null)
                return;
            while (c.moveToNext()) {
                String childId = c.getString(0);
                String name = c.getString(1);
                String mime = c.getString(2);
                if (name == null || name.isEmpty())
                    continue;
                String safeName = name.replace('/', '_');
                if (DocumentsContract.Document.MIME_TYPE_DIR.equals(mime)) {
                    File sub = new File(destDir, safeName);
                    if (!sub.exists())
                        sub.mkdirs();
                    copyDocDir(treeUri, childId, sub, depth + 1);
                } else {
                    String lower = safeName.toLowerCase();
                    if (lower.endsWith(".tnz") || lower.endsWith(".tlv") ||
                        lower.endsWith(".pli") || lower.endsWith(".png") ||
                        lower.endsWith(".jpg") || lower.endsWith(".jpeg") ||
                        lower.endsWith(".webp") || lower.endsWith(".ttf") ||
                        lower.endsWith(".otf")) {
                        Uri fileUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, childId);
                        File outFile = new File(destDir, safeName);
                        try (InputStream in = getContentResolver().openInputStream(fileUri);
                             FileOutputStream out = new FileOutputStream(outFile)) {
                            if (in != null) {
                                byte[] buf = new byte[8192];
                                int n;
                                while ((n = in.read(buf)) > 0)
                                    out.write(buf, 0, n);
                            }
                        } catch (Exception ignored) {}
                    }
                }
            }
        } catch (Exception ignored) {}
    }

    private String queryDisplayName(Uri uri) {
        try (Cursor c = getContentResolver().query(uri, null, null, null, null)) {
            if (c != null && c.moveToFirst()) {
                int idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                if (idx >= 0) {
                    String n = c.getString(idx);
                    if (n != null && !n.isEmpty())
                        return n;
                }
            }
        } catch (Exception ignored) {}
        return "imported_file";
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (resultCode != Activity.RESULT_OK)
            return;
        if (requestCode == REQ_CAPTURE_CAMERA &&
            pendingCameraFile != null && !pendingCameraFile.isEmpty()) {
            File camSrc = new File(pendingCameraFile);
            pendingCameraFile = "";
            if (camSrc.exists() && camSrc.length() > 0) {
                try {
                    File destDir = new File(getFilesDir(), "imported");
                    if (!destDir.exists())
                        destDir.mkdirs();
                    File dest = new File(destDir, "camera_frame.png");
                    try (java.io.FileInputStream in = new java.io.FileInputStream(camSrc);
                         FileOutputStream out = new FileOutputStream(dest)) {
                        byte[] buf = new byte[8192];
                        int n;
                        while ((n = in.read(buf)) > 0)
                            out.write(buf, 0, n);
                    }
                    lastImportedPath = dest.getAbsolutePath();
                    writeFileToPreferredTree(dest.getAbsolutePath(), "inputs", "image/png");
                } catch (Exception ignored) {}
                return;
            }
        }
        if (data == null)
            return;
        Uri uri = data.getData();
        if (uri == null)
            return;
        if (requestCode == REQ_PICK_TREE ||
            DocumentsContract.isTreeUri(uri)) {
            final int flags = data.getFlags()
                & (Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION);
            try {
                getContentResolver().takePersistableUriPermission(uri, flags);
            } catch (Exception ignored) {}
            activateTree(uri);
            return;
        }
        try {
            String name = queryDisplayName(uri).replace('/', '_');
            File destDir = new File(getFilesDir(), "imported");
            if (!destDir.exists())
                destDir.mkdirs();
            File outFile = new File(destDir, name);
            try (InputStream in = getContentResolver().openInputStream(uri);
                 FileOutputStream out = new FileOutputStream(outFile)) {
                if (in != null) {
                    byte[] buf = new byte[8192];
                    int n;
                    while ((n = in.read(buf)) > 0)
                        out.write(buf, 0, n);
                }
            }
            lastImportedPath = outFile.getAbsolutePath();
        } catch (Exception ignored) {}
    }

    private static String findChildDocId(Context ctx, Uri treeUri, String parentDocId, String targetName) {
        Uri childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId);
        String[] proj = new String[] {
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME
        };
        try (Cursor c = ctx.getContentResolver().query(childrenUri, proj, null, null, null)) {
            if (c != null) {
                while (c.moveToNext()) {
                    if (targetName.equals(c.getString(1)))
                        return c.getString(0);
                }
            }
        } catch (Exception ignored) {}
        return null;
    }

    public static boolean writeFileToPreferredTree(String localFilePath, String subdirName, String mimeType) {
        try {
            Context ctx = appContext;
            if (ctx == null || localFilePath == null || localFilePath.isEmpty())
                return false;
            String savedUri = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                                 .getString(KEY_TREE_URI, "");
            if (savedUri == null || savedUri.isEmpty())
                return false;
            File src = new File(localFilePath);
            if (!src.exists())
                return false;

            Uri treeUri = Uri.parse(savedUri);
            String targetDirDocId = DocumentsContract.getTreeDocumentId(treeUri);
            if (subdirName != null && !subdirName.isEmpty()) {
                String existingSub = findChildDocId(ctx, treeUri, targetDirDocId, subdirName);
                if (existingSub != null) {
                    targetDirDocId = existingSub;
                } else {
                    Uri parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, targetDirDocId);
                    Uri createdSub = DocumentsContract.createDocument(
                        ctx.getContentResolver(), parentUri,
                        DocumentsContract.Document.MIME_TYPE_DIR, subdirName);
                    if (createdSub != null)
                        targetDirDocId = DocumentsContract.getDocumentId(createdSub);
                }
            }

            String fileName = src.getName();
            String existingFileId = findChildDocId(ctx, treeUri, targetDirDocId, fileName);
            Uri destUri;
            if (existingFileId != null) {
                destUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, existingFileId);
            } else {
                Uri dirUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, targetDirDocId);
                destUri = DocumentsContract.createDocument(
                    ctx.getContentResolver(), dirUri,
                    (mimeType == null || mimeType.isEmpty()) ? "application/octet-stream" : mimeType,
                    fileName);
            }
            if (destUri == null)
                return false;

            try (java.io.FileInputStream in = new java.io.FileInputStream(src);
                 java.io.OutputStream out = ctx.getContentResolver().openOutputStream(destUri, "wt")) {
                if (out == null)
                    return false;
                byte[] buf = new byte[8192];
                int n;
                while ((n = in.read(buf)) > 0)
                    out.write(buf, 0, n);
                out.flush();
            }
            return true;
        } catch (Exception ignored) {
            return false;
        }
    }


    public static void openAppPermissionSettings() {
        try {
            Context ctx = appContext;
            if (ctx == null)
                return;
            Intent i = new Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS);
            i.setData(Uri.fromParts("package", ctx.getPackageName(), null));
            i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            ctx.startActivity(i);
        } catch (Exception ignored) {}
    }


    private static void argbToNv12(int[] argb, int width, int height, byte[] yuv) {
        final int frameSize = width * height;
        int yIndex = 0;
        int uvIndex = frameSize;
        for (int j = 0; j < height; j++) {
            for (int i = 0; i < width; i++) {
                int c = argb[j * width + i];
                int r = (c >> 16) & 0xff;
                int g = (c >> 8) & 0xff;
                int b = c & 0xff;
                int y = ((66 * r + 129 * g + 25 * b + 128) >> 8) + 16;
                int u = ((-38 * r - 74 * g + 112 * b + 128) >> 8) + 128;
                int v = ((112 * r - 94 * g - 18 * b + 128) >> 8) + 128;
                yuv[yIndex++] = (byte) Math.max(0, Math.min(255, y));
                if ((j & 1) == 0 && (i & 1) == 0 && uvIndex + 1 < yuv.length) {
                    yuv[uvIndex++] = (byte) Math.max(0, Math.min(255, u));
                    yuv[uvIndex++] = (byte) Math.max(0, Math.min(255, v));
                }
            }
        }
    }

    public static boolean encodePngListToMp4(String[] pngPaths, int[] frameHolds, int fps, String outMp4Path) {
        if (pngPaths == null || pngPaths.length == 0)
            return false;
        android.media.MediaCodec encoder = null;
        android.media.MediaMuxer muxer = null;
        try {
            final int width = 1280;
            final int height = 720;
            final int safeFps = Math.max(1, Math.min(60, fps));
            android.media.MediaFormat fmt = android.media.MediaFormat.createVideoFormat(
                android.media.MediaFormat.MIMETYPE_VIDEO_AVC, width, height);
            fmt.setInteger(android.media.MediaFormat.KEY_COLOR_FORMAT,
                android.media.MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420SemiPlanar);
            fmt.setInteger(android.media.MediaFormat.KEY_BIT_RATE, 4_000_000);
            fmt.setInteger(android.media.MediaFormat.KEY_FRAME_RATE, safeFps);
            fmt.setInteger(android.media.MediaFormat.KEY_I_FRAME_INTERVAL, 1);

            encoder = android.media.MediaCodec.createEncoderByType(android.media.MediaFormat.MIMETYPE_VIDEO_AVC);
            encoder.configure(fmt, null, null, android.media.MediaCodec.CONFIGURE_FLAG_ENCODE);
            encoder.start();

            File outFile = new File(outMp4Path);
            if (outFile.getParentFile() != null)
                outFile.getParentFile().mkdirs();
            if (outFile.exists())
                outFile.delete();

            muxer = new android.media.MediaMuxer(
                outMp4Path, android.media.MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            int trackIdx = -1;
            boolean muxerStarted = false;
            android.media.MediaCodec.BufferInfo info = new android.media.MediaCodec.BufferInfo();

            int[] argb = new int[width * height];
            byte[] nv12 = new byte[width * height * 3 / 2];
            long frameIndex = 0;

            for (int f = 0; f < pngPaths.length; f++) {
                android.graphics.Bitmap raw = android.graphics.BitmapFactory.decodeFile(pngPaths[f]);
                android.graphics.Bitmap composed = android.graphics.Bitmap.createBitmap(
                    width, height, android.graphics.Bitmap.Config.ARGB_8888);
                android.graphics.Canvas canvas = new android.graphics.Canvas(composed);
                canvas.drawColor(android.graphics.Color.WHITE);
                if (raw != null) {
                    canvas.drawBitmap(raw, null, new android.graphics.Rect(0, 0, width, height), null);
                    raw.recycle();
                }
                composed.getPixels(argb, 0, width, 0, 0, width, height);
                composed.recycle();
                argbToNv12(argb, width, height, nv12);

                int hold = (frameHolds != null && f < frameHolds.length) ? Math.max(1, frameHolds[f]) : 1;
                for (int h = 0; h < hold; h++) {
                    int inIdx = encoder.dequeueInputBuffer(10_000);
                    if (inIdx >= 0) {
                        java.nio.ByteBuffer inBuf = encoder.getInputBuffer(inIdx);
                        if (inBuf != null) {
                            inBuf.clear();
                            inBuf.put(nv12, 0, Math.min(nv12.length, inBuf.remaining()));
                        }
                        long ptsUs = (frameIndex * 1_000_000L) / safeFps;
                        encoder.queueInputBuffer(inIdx, 0, nv12.length, ptsUs, 0);
                        frameIndex++;
                    }
                    int outIdx = encoder.dequeueOutputBuffer(info, 10_000);
                    while (outIdx >= 0 || outIdx == android.media.MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        if (outIdx == android.media.MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                            trackIdx = muxer.addTrack(encoder.getOutputFormat());
                            muxer.start();
                            muxerStarted = true;
                        } else if (outIdx >= 0) {
                            java.nio.ByteBuffer outBuf = encoder.getOutputBuffer(outIdx);
                            if (muxerStarted && outBuf != null && info.size > 0 &&
                                (info.flags & android.media.MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                                outBuf.position(info.offset);
                                outBuf.limit(info.offset + info.size);
                                muxer.writeSampleData(trackIdx, outBuf, info);
                            }
                            encoder.releaseOutputBuffer(outIdx, false);
                        }
                        outIdx = encoder.dequeueOutputBuffer(info, 0);
                    }
                }
            }

            int eosIn = encoder.dequeueInputBuffer(10_000);
            if (eosIn >= 0) {
                encoder.queueInputBuffer(eosIn, 0, 0, (frameIndex * 1_000_000L) / safeFps,
                    android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM);
            }
            while (true) {
                int outIdx = encoder.dequeueOutputBuffer(info, 10_000);
                if (outIdx == android.media.MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    if (!muxerStarted) {
                        trackIdx = muxer.addTrack(encoder.getOutputFormat());
                        muxer.start();
                        muxerStarted = true;
                    }
                } else if (outIdx >= 0) {
                    java.nio.ByteBuffer outBuf = encoder.getOutputBuffer(outIdx);
                    if (muxerStarted && outBuf != null && info.size > 0 &&
                        (info.flags & android.media.MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                        outBuf.position(info.offset);
                        outBuf.limit(info.offset + info.size);
                        muxer.writeSampleData(trackIdx, outBuf, info);
                    }
                    encoder.releaseOutputBuffer(outIdx, false);
                    if ((info.flags & android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0)
                        break;
                } else {
                    break;
                }
            }
            if (muxerStarted)
                muxer.stop();
            writeFileToPreferredTree(outMp4Path, "outputs", "video/mp4");
            return outFile.exists() && outFile.length() > 0;
        } catch (Exception ignored) {
            return false;
        } finally {
            try { if (encoder != null) { encoder.stop(); encoder.release(); } } catch (Exception ignored) {}
            try { if (muxer != null) { muxer.release(); } } catch (Exception ignored) {}
        }
    }


    private static android.media.MediaRecorder activeRecorder = null;
    private static String activeAudioPath = "";

    public static boolean startMicRecording(String outM4aPath) {
        try {
            stopMicRecording();
            File f = new File(outM4aPath);
            if (f.getParentFile() != null)
                f.getParentFile().mkdirs();
            if (f.exists())
                f.delete();
            android.media.MediaRecorder rec = new android.media.MediaRecorder();
            rec.setAudioSource(android.media.MediaRecorder.AudioSource.MIC);
            rec.setOutputFormat(android.media.MediaRecorder.OutputFormat.MPEG_4);
            rec.setAudioEncoder(android.media.MediaRecorder.AudioEncoder.AAC);
            rec.setAudioEncodingBitRate(128000);
            rec.setAudioSamplingRate(44100);
            rec.setOutputFile(outM4aPath);
            rec.prepare();
            rec.start();
            activeRecorder = rec;
            activeAudioPath = outM4aPath;
            return true;
        } catch (Exception ignored) {
            activeRecorder = null;
            return false;
        }
    }

    public static String stopMicRecording() {
        String finished = activeAudioPath;
        if (activeRecorder != null) {
            try {
                activeRecorder.stop();
            } catch (Exception ignored) {}
            try {
                activeRecorder.release();
            } catch (Exception ignored) {}
            activeRecorder = null;
            if (finished != null && !finished.isEmpty())
                writeFileToPreferredTree(finished, "inputs", "audio/mp4");
        }
        return finished == null ? "" : finished;
    }

    public static boolean muxAudioIntoMp4(String videoMp4Path, String audioPath, String finalMp4Path) {
        return muxAudioTrimmedIntoMp4(videoMp4Path, audioPath, finalMp4Path, 0.0, 0.0);
    }

    public static boolean muxAudioTrimmedIntoMp4(
            String videoMp4Path, String audioPath, String finalMp4Path,
            double trimStartSec, double trimEndSec) {
        if (audioPath == null || audioPath.isEmpty() || !new File(audioPath).exists())
            return false;
        android.media.MediaExtractor vEx = new android.media.MediaExtractor();
        android.media.MediaExtractor aEx = new android.media.MediaExtractor();
        android.media.MediaMuxer mux = null;
        try {
            vEx.setDataSource(videoMp4Path);
            aEx.setDataSource(audioPath);
            int vSrc = -1;
            int aSrc = -1;
            for (int i = 0; i < vEx.getTrackCount(); i++) {
                String mime = vEx.getTrackFormat(i).getString(android.media.MediaFormat.KEY_MIME);
                if (mime != null && mime.startsWith("video/")) { vSrc = i; break; }
            }
            for (int i = 0; i < aEx.getTrackCount(); i++) {
                String mime = aEx.getTrackFormat(i).getString(android.media.MediaFormat.KEY_MIME);
                if (mime != null && mime.startsWith("audio/")) { aSrc = i; break; }
            }
            if (vSrc < 0 || aSrc < 0)
                return false;

            vEx.selectTrack(vSrc);
            aEx.selectTrack(aSrc);
            android.media.MediaFormat vFmt = vEx.getTrackFormat(vSrc);
            android.media.MediaFormat aFmt = aEx.getTrackFormat(aSrc);
            long videoDurUs = vFmt.containsKey(android.media.MediaFormat.KEY_DURATION)
                ? vFmt.getLong(android.media.MediaFormat.KEY_DURATION) : Long.MAX_VALUE;
            long startUs = Math.max(0L, (long) (trimStartSec * 1_000_000.0));
            long endUs = (trimEndSec > trimStartSec)
                ? Math.min(videoDurUs + startUs, (long) (trimEndSec * 1_000_000.0))
                : (startUs + videoDurUs);

            mux = new android.media.MediaMuxer(
                finalMp4Path, android.media.MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            int vDst = mux.addTrack(vFmt);
            int aDst = mux.addTrack(aFmt);
            mux.start();

            java.nio.ByteBuffer buf = java.nio.ByteBuffer.allocate(256 * 1024);
            android.media.MediaCodec.BufferInfo info = new android.media.MediaCodec.BufferInfo();

            while (true) {
                int sz = vEx.readSampleData(buf, 0);
                if (sz < 0) break;
                info.offset = 0;
                info.size = sz;
                info.presentationTimeUs = vEx.getSampleTime();
                info.flags = (vEx.getSampleFlags() & android.media.MediaExtractor.SAMPLE_FLAG_SYNC) != 0
                    ? android.media.MediaCodec.BUFFER_FLAG_KEY_FRAME : 0;
                mux.writeSampleData(vDst, buf, info);
                vEx.advance();
            }

            if (startUs > 0L)
                aEx.seekTo(startUs, android.media.MediaExtractor.SEEK_TO_CLOSEST_SYNC);
            long basePts = -1L;
            while (true) {
                int sz = aEx.readSampleData(buf, 0);
                if (sz < 0) break;
                long ts = aEx.getSampleTime();
                if (ts < startUs) {
                    aEx.advance();
                    continue;
                }
                if (ts > endUs)
                    break;
                if (basePts < 0L)
                    basePts = ts;
                info.offset = 0;
                info.size = sz;
                info.presentationTimeUs = Math.max(0L, ts - basePts);
                info.flags = 0;
                mux.writeSampleData(aDst, buf, info);
                aEx.advance();
            }
            mux.stop();
            writeFileToPreferredTree(finalMp4Path, "outputs", "video/mp4");
            return true;
        } catch (Exception ignored) {
            return false;
        } finally {
            vEx.release();
            aEx.release();
            try { if (mux != null) mux.release(); } catch (Exception ignored) {}
        }
    }

    public static String decodeAudioLipSyncCues(String audioPath, int frameCount, double gain) {
        final String[] shapes = {"X", "A", "B", "C", "D", "E", "F"};
        int count = Math.max(1, frameCount);
        double[] rms = new double[count];
        double[] zcr = new double[count];
        android.media.MediaExtractor ex = new android.media.MediaExtractor();
        android.media.MediaCodec dec = null;
        try {
            if (audioPath != null && !audioPath.isEmpty() && new File(audioPath).exists()) {
                ex.setDataSource(audioPath);
                int track = -1;
                android.media.MediaFormat fmt = null;
                for (int i = 0; i < ex.getTrackCount(); i++) {
                    android.media.MediaFormat f = ex.getTrackFormat(i);
                    String m = f.getString(android.media.MediaFormat.KEY_MIME);
                    if (m != null && m.startsWith("audio/")) {
                        track = i;
                        fmt = f;
                        break;
                    }
                }
                if (track >= 0 && fmt != null) {
                    ex.selectTrack(track);
                    String mime = fmt.getString(android.media.MediaFormat.KEY_MIME);
                    dec = android.media.MediaCodec.createDecoderByType(mime);
                    dec.configure(fmt, null, null, 0);
                    dec.start();
                    java.util.ArrayList<Short> pcm = new java.util.ArrayList<>();
                    android.media.MediaCodec.BufferInfo info = new android.media.MediaCodec.BufferInfo();
                    boolean eos = false;
                    while (true) {
                        if (!eos) {
                            int inIdx = dec.dequeueInputBuffer(5_000);
                            if (inIdx >= 0) {
                                java.nio.ByteBuffer inBuf = dec.getInputBuffer(inIdx);
                                int sampleSz = (inBuf != null) ? ex.readSampleData(inBuf, 0) : -1;
                                if (sampleSz < 0) {
                                    dec.queueInputBuffer(inIdx, 0, 0, 0L,
                                        android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                                    eos = true;
                                } else {
                                    dec.queueInputBuffer(inIdx, 0, sampleSz, ex.getSampleTime(), 0);
                                    ex.advance();
                                }
                            }
                        }
                        int outIdx = dec.dequeueOutputBuffer(info, 5_000);
                        if (outIdx >= 0) {
                            java.nio.ByteBuffer outBuf = dec.getOutputBuffer(outIdx);
                            if (outBuf != null && info.size >= 2) {
                                outBuf.order(java.nio.ByteOrder.LITTLE_ENDIAN);
                                int nShorts = info.size / 2;
                                for (int s = 0; s < nShorts && pcm.size() < 480_000; s++)
                                    pcm.add(outBuf.getShort());
                            }
                            dec.releaseOutputBuffer(outIdx, false);
                            if ((info.flags & android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0)
                                break;
                        } else if (eos && outIdx == android.media.MediaCodec.INFO_TRY_AGAIN_LATER) {
                            break;
                        }
                    }
                    int total = pcm.size();
                    if (total > 0) {
                        for (int b = 0; b < count; b++) {
                            int s0 = (int) (((long) b * total) / count);
                            int s1 = Math.min(total, (int) (((long) (b + 1) * total) / count));
                            double sumSq = 0.0;
                            int crossings = 0;
                            short prev = 0;
                            for (int k = s0; k < s1; k++) {
                                short v = pcm.get(k);
                                double norm = (v / 32768.0) * gain;
                                sumSq += norm * norm;
                                if ((v >= 0 && prev < 0) || (v < 0 && prev >= 0))
                                    crossings++;
                                prev = v;
                            }
                            int len = Math.max(1, s1 - s0);
                            rms[b] = Math.sqrt(sumSq / len);
                            zcr[b] = (double) crossings / len;
                        }
                    }
                }
            }
        } catch (Exception ignored) {
        } finally {
            ex.release();
            try { if (dec != null) { dec.stop(); dec.release(); } } catch (Exception ignored) {}
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < count; i++) {
            int idx;
            if (rms[i] < 0.015) idx = 0;          // X (closed silence)
            else if (rms[i] > 0.28) idx = 4;      // D (wide open vowel)
            else if (zcr[i] > 0.14) idx = 2;      // B (sibilant / consonant)
            else if (rms[i] > 0.16) idx = 3;      // C (mid open)
            else if (zcr[i] > 0.08) idx = 6;      // F (rounded / labiodental)
            else if (rms[i] > 0.07) idx = 5;      // E (mid rounded)
            else idx = 1;                         // A (lightly closed)
            if (i > 0) sb.append('|');
            sb.append('F').append(i + 1).append(':').append(shapes[idx]);
        }
        return sb.toString();
    }


    private static final int REQ_CAPTURE_CAMERA = 4209;

    private static String pendingCameraFile = "";

    public static void launchCameraCapture(String outPngPath) {
        try {
            Context ctx = appContext;
            if (ctx == null)
                return;
            File outFile = new File(outPngPath);
            if (outFile.getParentFile() != null)
                outFile.getParentFile().mkdirs();
            pendingCameraFile = outFile.getAbsolutePath();
            Uri photoUri = androidx.core.content.FileProvider.getUriForFile(
                ctx, ctx.getPackageName() + ".fileprovider", outFile);
            Intent cam = new Intent(android.provider.MediaStore.ACTION_IMAGE_CAPTURE);
            cam.putExtra(android.provider.MediaStore.EXTRA_OUTPUT, photoUri);
            cam.addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                       | Intent.FLAG_GRANT_READ_URI_PERMISSION
                       );
            TahomaMobileActivity act = activeInstance;
            if (act != null)
                act.startActivityForResult(cam, REQ_CAPTURE_CAMERA);
        } catch (Exception ignored) {}
    }

    public static boolean mixAudioTracksToM4a(String[] audioPaths, String outM4aPath) {
        if (audioPaths == null || audioPaths.length == 0)
            return false;
        java.util.ArrayList<short[]> decodedTracks = new java.util.ArrayList<>();
        int maxLen = 0;
        int sampleRate = 44100;
        for (String path : audioPaths) {
            if (path == null || path.isEmpty() || !new File(path).exists())
                continue;
            android.media.MediaExtractor ex = new android.media.MediaExtractor();
            android.media.MediaCodec dec = null;
            try {
                ex.setDataSource(path);
                int t = -1;
                android.media.MediaFormat fmt = null;
                for (int i = 0; i < ex.getTrackCount(); i++) {
                    android.media.MediaFormat f = ex.getTrackFormat(i);
                    String m = f.getString(android.media.MediaFormat.KEY_MIME);
                    if (m != null && m.startsWith("audio/")) { t = i; fmt = f; break; }
                }
                if (t < 0 || fmt == null)
                    continue;
                if (fmt.containsKey(android.media.MediaFormat.KEY_SAMPLE_RATE))
                    sampleRate = fmt.getInteger(android.media.MediaFormat.KEY_SAMPLE_RATE);
                ex.selectTrack(t);
                dec = android.media.MediaCodec.createDecoderByType(
                    fmt.getString(android.media.MediaFormat.KEY_MIME));
                dec.configure(fmt, null, null, 0);
                dec.start();
                java.util.ArrayList<Short> bufList = new java.util.ArrayList<>();
                android.media.MediaCodec.BufferInfo info = new android.media.MediaCodec.BufferInfo();
                boolean eos = false;
                while (true) {
                    if (!eos) {
                        int inIdx = dec.dequeueInputBuffer(5_000);
                        if (inIdx >= 0) {
                            java.nio.ByteBuffer ib = dec.getInputBuffer(inIdx);
                            int sz = (ib != null) ? ex.readSampleData(ib, 0) : -1;
                            if (sz < 0) {
                                dec.queueInputBuffer(inIdx, 0, 0, 0L,
                                    android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                                eos = true;
                            } else {
                                dec.queueInputBuffer(inIdx, 0, sz, ex.getSampleTime(), 0);
                                ex.advance();
                            }
                        }
                    }
                    int outIdx = dec.dequeueOutputBuffer(info, 5_000);
                    if (outIdx >= 0) {
                        java.nio.ByteBuffer ob = dec.getOutputBuffer(outIdx);
                        if (ob != null && info.size >= 2) {
                            ob.order(java.nio.ByteOrder.LITTLE_ENDIAN);
                            int ns = info.size / 2;
                            for (int s = 0; s < ns && bufList.size() < 1_323_000; s++)
                                bufList.add(ob.getShort());
                        }
                        dec.releaseOutputBuffer(outIdx, false);
                        if ((info.flags & android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0)
                            break;
                    } else if (eos && outIdx == android.media.MediaCodec.INFO_TRY_AGAIN_LATER) {
                        break;
                    }
                }
                short[] arr = new short[bufList.size()];
                for (int i = 0; i < bufList.size(); i++)
                    arr[i] = bufList.get(i);
                if (arr.length > 0) {
                    decodedTracks.add(arr);
                    maxLen = Math.max(maxLen, arr.length);
                }
            } catch (Exception ignored) {
            } finally {
                ex.release();
                try { if (dec != null) { dec.stop(); dec.release(); } } catch (Exception ignored) {}
            }
        }
        if (decodedTracks.isEmpty() || maxLen == 0)
            return false;

        android.media.MediaCodec enc = null;
        android.media.MediaMuxer mux = null;
        try {
            File outFile = new File(outM4aPath);
            if (outFile.getParentFile() != null)
                outFile.getParentFile().mkdirs();
            if (outFile.exists())
                outFile.delete();
            android.media.MediaFormat encFmt = android.media.MediaFormat.createAudioFormat(
                android.media.MediaFormat.MIMETYPE_AUDIO_AAC, sampleRate, 1);
            encFmt.setInteger(android.media.MediaFormat.KEY_AAC_PROFILE,
                android.media.MediaCodecInfo.CodecProfileLevel.AACObjectLC);
            encFmt.setInteger(android.media.MediaFormat.KEY_BIT_RATE, 128_000);
            enc = android.media.MediaCodec.createEncoderByType(android.media.MediaFormat.MIMETYPE_AUDIO_AAC);
            enc.configure(encFmt, null, null, android.media.MediaCodec.CONFIGURE_FLAG_ENCODE);
            enc.start();
            mux = new android.media.MediaMuxer(
                outM4aPath, android.media.MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            int mTrack = -1;
            boolean started = false;
            android.media.MediaCodec.BufferInfo info = new android.media.MediaCodec.BufferInfo();
            int cursor = 0;
            final int chunkSamples = 1024;
            while (cursor < maxLen) {
                int inIdx = enc.dequeueInputBuffer(10_000);
                if (inIdx >= 0) {
                    java.nio.ByteBuffer ib = enc.getInputBuffer(inIdx);
                    if (ib != null) {
                        ib.clear();
                        ib.order(java.nio.ByteOrder.LITTLE_ENDIAN);
                        int n = Math.min(chunkSamples, maxLen - cursor);
                        for (int i = 0; i < n && ib.remaining() >= 2; i++) {
                            int sum = 0;
                            for (short[] tr : decodedTracks) {
                                if (cursor + i < tr.length)
                                    sum += tr[cursor + i];
                            }
                            short mixed = (short) Math.max(-32768, Math.min(32767, sum));
                            ib.putShort(mixed);
                        }
                        long pts = ((long) cursor * 1_000_000L) / sampleRate;
                        enc.queueInputBuffer(inIdx, 0, n * 2, pts, 0);
                        cursor += n;
                    }
                }
                int outIdx = enc.dequeueOutputBuffer(info, 0);
                while (outIdx >= 0 || outIdx == android.media.MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    if (outIdx == android.media.MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        mTrack = mux.addTrack(enc.getOutputFormat());
                        mux.start();
                        started = true;
                    } else if (outIdx >= 0) {
                        java.nio.ByteBuffer ob = enc.getOutputBuffer(outIdx);
                        if (started && ob != null && info.size > 0 &&
                            (info.flags & android.media.MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                            ob.position(info.offset);
                            ob.limit(info.offset + info.size);
                            mux.writeSampleData(mTrack, ob, info);
                        }
                        enc.releaseOutputBuffer(outIdx, false);
                    }
                    outIdx = enc.dequeueOutputBuffer(info, 0);
                }
            }
            int eosIdx = enc.dequeueInputBuffer(10_000);
            if (eosIdx >= 0)
                enc.queueInputBuffer(eosIdx, 0, 0, ((long) cursor * 1_000_000L) / sampleRate,
                    android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM);
            if (started)
                mux.stop();
            writeFileToPreferredTree(outM4aPath, "inputs", "audio/mp4");
            return outFile.exists() && outFile.length() > 0;
        } catch (Exception ignored) {
            return false;
        } finally {
            try { if (enc != null) { enc.stop(); enc.release(); } } catch (Exception ignored) {}
            try { if (mux != null) mux.release(); } catch (Exception ignored) {}
        }
    }

    public static String extractWaveformPeaks(String audioPath, int buckets) {
        int n = Math.max(8, Math.min(128, buckets));
        double[] peaks = new double[n];
        android.media.MediaExtractor ex = new android.media.MediaExtractor();
        android.media.MediaCodec dec = null;
        try {
            if (audioPath != null && !audioPath.isEmpty() && new File(audioPath).exists()) {
                ex.setDataSource(audioPath);
                int track = -1;
                android.media.MediaFormat fmt = null;
                for (int i = 0; i < ex.getTrackCount(); i++) {
                    android.media.MediaFormat f = ex.getTrackFormat(i);
                    String m = f.getString(android.media.MediaFormat.KEY_MIME);
                    if (m != null && m.startsWith("audio/")) {
                        track = i;
                        fmt = f;
                        break;
                    }
                }
                if (track >= 0 && fmt != null) {
                    ex.selectTrack(track);
                    dec = android.media.MediaCodec.createDecoderByType(
                        fmt.getString(android.media.MediaFormat.KEY_MIME));
                    dec.configure(fmt, null, null, 0);
                    dec.start();
                    java.util.ArrayList<Short> pcm = new java.util.ArrayList<>();
                    android.media.MediaCodec.BufferInfo info = new android.media.MediaCodec.BufferInfo();
                    boolean eos = false;
                    while (true) {
                        if (!eos) {
                            int inIdx = dec.dequeueInputBuffer(5_000);
                            if (inIdx >= 0) {
                                java.nio.ByteBuffer inBuf = dec.getInputBuffer(inIdx);
                                int sz = (inBuf != null) ? ex.readSampleData(inBuf, 0) : -1;
                                if (sz < 0) {
                                    dec.queueInputBuffer(inIdx, 0, 0, 0L,
                                        android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                                    eos = true;
                                } else {
                                    dec.queueInputBuffer(inIdx, 0, sz, ex.getSampleTime(), 0);
                                    ex.advance();
                                }
                            }
                        }
                        int outIdx = dec.dequeueOutputBuffer(info, 5_000);
                        if (outIdx >= 0) {
                            java.nio.ByteBuffer outBuf = dec.getOutputBuffer(outIdx);
                            if (outBuf != null && info.size >= 2) {
                                outBuf.order(java.nio.ByteOrder.LITTLE_ENDIAN);
                                int ns = info.size / 2;
                                for (int s = 0; s < ns && pcm.size() < 480_000; s++)
                                    pcm.add(outBuf.getShort());
                            }
                            dec.releaseOutputBuffer(outIdx, false);
                            if ((info.flags & android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0)
                                break;
                        } else if (eos && outIdx == android.media.MediaCodec.INFO_TRY_AGAIN_LATER) {
                            break;
                        }
                    }
                    int total = pcm.size();
                    if (total > 0) {
                        for (int b = 0; b < n; b++) {
                            int s0 = (int) (((long) b * total) / n);
                            int s1 = Math.min(total, (int) (((long) (b + 1) * total) / n));
                            double mx = 0.0;
                            for (int k = s0; k < s1; k++)
                                mx = Math.max(mx, Math.abs(pcm.get(k) / 32768.0));
                            peaks[b] = Math.min(1.0, mx);
                        }
                    }
                }
            }
        } catch (Exception ignored) {
        } finally {
            ex.release();
            try { if (dec != null) { dec.stop(); dec.release(); } } catch (Exception ignored) {}
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < n; i++) {
            if (i > 0) sb.append(',');
            sb.append(String.format(java.util.Locale.US, "%.3f", peaks[i]));
        }
        return sb.toString();
    }

    public static boolean muxAudioTrimmedGainIntoMp4(
            String videoMp4Path, String audioPath, String finalMp4Path,
            double trimStartSec, double trimEndSec, double gain) {
        if (Math.abs(gain - 1.0) < 0.02)
            return muxAudioTrimmedIntoMp4(videoMp4Path, audioPath, finalMp4Path, trimStartSec, trimEndSec);
        if (audioPath == null || audioPath.isEmpty() || !new File(audioPath).exists())
            return false;
        android.media.MediaExtractor decEx = new android.media.MediaExtractor();
        android.media.MediaCodec dec = null;
        android.media.MediaCodec enc = null;
        File tempM4a = new File(finalMp4Path + ".gain.m4a");
        android.media.MediaMuxer tmpMux = null;
        try {
            decEx.setDataSource(audioPath);
            int aTrack = -1;
            android.media.MediaFormat inFmt = null;
            for (int i = 0; i < decEx.getTrackCount(); i++) {
                android.media.MediaFormat f = decEx.getTrackFormat(i);
                String m = f.getString(android.media.MediaFormat.KEY_MIME);
                if (m != null && m.startsWith("audio/")) {
                    aTrack = i;
                    inFmt = f;
                    break;
                }
            }
            if (aTrack < 0 || inFmt == null)
                return muxAudioTrimmedIntoMp4(videoMp4Path, audioPath, finalMp4Path, trimStartSec, trimEndSec);

            int sampleRate = inFmt.containsKey(android.media.MediaFormat.KEY_SAMPLE_RATE)
                ? inFmt.getInteger(android.media.MediaFormat.KEY_SAMPLE_RATE) : 44100;
            int channels = inFmt.containsKey(android.media.MediaFormat.KEY_CHANNEL_COUNT)
                ? inFmt.getInteger(android.media.MediaFormat.KEY_CHANNEL_COUNT) : 1;

            decEx.selectTrack(aTrack);
            dec = android.media.MediaCodec.createDecoderByType(
                inFmt.getString(android.media.MediaFormat.KEY_MIME));
            dec.configure(inFmt, null, null, 0);
            dec.start();

            android.media.MediaFormat encFmt = android.media.MediaFormat.createAudioFormat(
                android.media.MediaFormat.MIMETYPE_AUDIO_AAC, sampleRate, channels);
            encFmt.setInteger(android.media.MediaFormat.KEY_AAC_PROFILE,
                android.media.MediaCodecInfo.CodecProfileLevel.AACObjectLC);
            encFmt.setInteger(android.media.MediaFormat.KEY_BIT_RATE, 128_000);
            enc = android.media.MediaCodec.createEncoderByType(android.media.MediaFormat.MIMETYPE_AUDIO_AAC);
            enc.configure(encFmt, null, null, android.media.MediaCodec.CONFIGURE_FLAG_ENCODE);
            enc.start();

            if (tempM4a.exists())
                tempM4a.delete();
            tmpMux = new android.media.MediaMuxer(
                tempM4a.getAbsolutePath(), android.media.MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4);
            int mTrack = -1;
            boolean mStarted = false;

            android.media.MediaCodec.BufferInfo decInfo = new android.media.MediaCodec.BufferInfo();
            android.media.MediaCodec.BufferInfo encInfo = new android.media.MediaCodec.BufferInfo();
            boolean decEos = false;
            boolean encEos = false;
            long startUs = Math.max(0L, (long) (trimStartSec * 1_000_000.0));
            long endUs = (trimEndSec > trimStartSec) ? (long) (trimEndSec * 1_000_000.0) : Long.MAX_VALUE;
            long outPts = 0L;

            while (!encEos) {
                if (!decEos) {
                    int inIdx = dec.dequeueInputBuffer(5_000);
                    if (inIdx >= 0) {
                        java.nio.ByteBuffer ib = dec.getInputBuffer(inIdx);
                        int sz = (ib != null) ? decEx.readSampleData(ib, 0) : -1;
                        if (sz < 0) {
                            dec.queueInputBuffer(inIdx, 0, 0, 0L,
                                android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                            decEos = true;
                        } else {
                            dec.queueInputBuffer(inIdx, 0, sz, decEx.getSampleTime(), 0);
                            decEx.advance();
                        }
                    }
                }
                int dOut = dec.dequeueOutputBuffer(decInfo, 5_000);
                if (dOut >= 0) {
                    java.nio.ByteBuffer db = dec.getOutputBuffer(dOut);
                    boolean isLast = (decInfo.flags & android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0;
                    if (db != null && decInfo.size >= 2 &&
                        decInfo.presentationTimeUs >= startUs && decInfo.presentationTimeUs <= endUs) {
                        db.order(java.nio.ByteOrder.LITTLE_ENDIAN);
                        int nSamples = decInfo.size / 2;
                        int eIn = enc.dequeueInputBuffer(10_000);
                        if (eIn >= 0) {
                            java.nio.ByteBuffer eb = enc.getInputBuffer(eIn);
                            if (eb != null) {
                                eb.clear();
                                eb.order(java.nio.ByteOrder.LITTLE_ENDIAN);
                                int written = 0;
                                for (int s = 0; s < nSamples && eb.remaining() >= 2; s++) {
                                    double scaled = db.getShort() * gain;
                                    short clamped = (short) Math.max(-32768.0, Math.min(32767.0, scaled));
                                    eb.putShort(clamped);
                                    written += 2;
                                }
                                enc.queueInputBuffer(eIn, 0, written, outPts, 0);
                                outPts += ((long) (written / (2 * Math.max(1, channels))) * 1_000_000L) / sampleRate;
                            }
                        }
                    }
                    dec.releaseOutputBuffer(dOut, false);
                    if (isLast) {
                        int eIn = enc.dequeueInputBuffer(10_000);
                        if (eIn >= 0)
                            enc.queueInputBuffer(eIn, 0, 0, outPts,
                                android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM);
                    }
                }
                int eOut = enc.dequeueOutputBuffer(encInfo, 0);
                while (eOut >= 0 || eOut == android.media.MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    if (eOut == android.media.MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        mTrack = tmpMux.addTrack(enc.getOutputFormat());
                        tmpMux.start();
                        mStarted = true;
                    } else if (eOut >= 0) {
                        java.nio.ByteBuffer ob = enc.getOutputBuffer(eOut);
                        if (mStarted && ob != null && encInfo.size > 0 &&
                            (encInfo.flags & android.media.MediaCodec.BUFFER_FLAG_CODEC_CONFIG) == 0) {
                            ob.position(encInfo.offset);
                            ob.limit(encInfo.offset + encInfo.size);
                            tmpMux.writeSampleData(mTrack, ob, encInfo);
                        }
                        enc.releaseOutputBuffer(eOut, false);
                        if ((encInfo.flags & android.media.MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0)
                            encEos = true;
                    }
                    eOut = enc.dequeueOutputBuffer(encInfo, 0);
                }
            }
            if (mStarted)
                tmpMux.stop();
            return muxAudioTrimmedIntoMp4(videoMp4Path, tempM4a.getAbsolutePath(), finalMp4Path, 0.0, 0.0);
        } catch (Exception ignored) {
            return muxAudioTrimmedIntoMp4(videoMp4Path, audioPath, finalMp4Path, trimStartSec, trimEndSec);
        } finally {
            decEx.release();
            try { if (dec != null) { dec.stop(); dec.release(); } } catch (Exception ignored) {}
            try { if (enc != null) { enc.stop(); enc.release(); } } catch (Exception ignored) {}
            try { if (tmpMux != null) tmpMux.release(); } catch (Exception ignored) {}
            if (tempM4a.exists())
                tempM4a.delete();
        }
    }

}
