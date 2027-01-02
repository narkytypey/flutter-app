package com.mono.container

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * A vault opens only if the same PIN and salt give the same key for ever, so
 * a library update that changed [CryptoCore.deriveKek]'s output would lock
 * every existing vault. These values come from outside the app: the keys from
 * the reference Argon2 implementation (argon2-cffi), the slot from OpenSSL's
 * AES-GCM (Python's `cryptography`).
 */
class CryptoCoreTest {

    private val crypto = CryptoCore()
    private val salt = ByteArray(16) { it.toByte() }

    @Test fun `a PIN and salt give the reference implementation's key`() {
        assertEquals(KEK, crypto.deriveKek("123456", salt).hex())
    }

    @Test fun `a PIN outside ASCII is read as UTF-8`() {
        assertEquals(
            "6e8a3282b445ee9677a498e743c1b6e7c81d12e59a9a37f935f6117739691bdb",
            crypto.deriveKek("\u015fifre", salt).hex(),
        )
    }

    @Test fun `an existing vault slot still opens with its PIN, and only with it`() {
        val slot = SLOT.chunked(2).map { it.toInt(16).toByte() }.toByteArray()

        assertArrayEquals(ByteArray(32) { it.toByte() }, crypto.unwrap(crypto.deriveKek("123456", salt), slot))
        assertNull(crypto.unwrap(crypto.deriveKek("123457", salt), slot))
    }

    private fun ByteArray.hex() = joinToString("") { "%02x".format(it) }

    private companion object {
        /** Argon2id v1.3, m = 64 MiB, t = 3, p = 2, 32 bytes, for `123456` and [salt]. */
        const val KEK = "336b7068ac35f765aacec9821b813b13dcafa3295accd402ff09cb1e26518b5c"

        /** Bytes 0..31 sealed under [KEK]: nonce, ciphertext, tag, as [CryptoCore.wrap] lays them out. */
        const val SLOT = "6465666768696a6b6c6d6e6f" +
            "6dd2cbcfd34c1bb5112cd8a6e20757145a1a85c4575e9b07c946f9fb34ed3f25" +
            "654a76d463417719d811e5a48d445f6e"
    }
}
