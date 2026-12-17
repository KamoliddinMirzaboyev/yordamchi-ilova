package uz.yordamchi.yordamchi

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import kotlin.math.max
import kotlin.math.min

/** Plays 16-bit mono PCM (the synthesized voice). One sound at a time; a new one replaces the old. */
object PcmPlayer {
    @Volatile private var token = 0
    @Volatile private var track: AudioTrack? = null

    /** [done] is called when the sound has finished or was interrupted. */
    fun play(bytes: ByteArray, rate: Int, done: () -> Unit) {
        stop()
        val mine = ++token
        Thread {
            var t: AudioTrack? = null
            try {
                val minBuffer = AudioTrack.getMinBufferSize(
                    rate, AudioFormat.CHANNEL_OUT_MONO, AudioFormat.ENCODING_PCM_16BIT,
                )
                t = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ASSISTANT)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .build(),
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setSampleRate(rate)
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build(),
                    )
                    .setBufferSizeInBytes(max(minBuffer, 8192))
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .build()
                track = t
                t.play()
                var offset = 0
                while (offset < bytes.size && token == mine) {
                    val n = t.write(bytes, offset, min(8192, bytes.size - offset))
                    if (n <= 0) break
                    offset += n
                }
                // Wait until everything written has actually been played.
                val frames = bytes.size / 2
                var waited = 0
                while (token == mine && t.playbackHeadPosition < frames && waited < 60_000) {
                    Thread.sleep(20)
                    waited += 20
                }
            } catch (e: Exception) {
                // fall through: the caller only needs to know it ended
            } finally {
                try { t?.stop() } catch (_: Exception) {}
                t?.release()
                if (track === t) track = null
                done()
            }
        }.start()
    }

    fun stop() {
        token++
        try { track?.pause(); track?.flush() } catch (_: Exception) {}
    }
}
