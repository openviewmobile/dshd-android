package com.dshd.android

import java.io.File
import java.nio.file.Files
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ProviderConfigTest {
  private fun rootfs(): File = Files.createTempDirectory("dshd-provider").toFile()

  @Test
  fun writeProfileNormalizesUrlAndQuotesValues() {
    val root = rootfs()
    ProviderConfig.writeProfile(root, " https://api.example.com/v1/// ", "model'one")

    assertEquals("https://api.example.com/v1", ProviderConfig.readBaseUrl(root))
    assertEquals("model'one", ProviderConfig.readModel(root))
    val patch = ProviderConfig.patchFile(root).readText()
    assertTrue(patch.contains("baseURL: 'https://api.example.com/v1'"))
    // A single quote is doubled inside the YAML single-quoted scalar.
    assertTrue(patch.contains("model: 'model''one'"))
  }

  @Test
  fun blankUrlIsRejected() {
    val root = rootfs()
    try {
      ProviderConfig.writeProfile(root, "  ", "m")
      throw AssertionError("expected IOException")
    } catch (expected: Exception) {
      assertTrue(expected.message!!.contains("base URL"))
    }
  }

  @Test
  fun stripProviderKeyRemovesPlaintextButKeepsOtherRefs() {
    val root = rootfs()
    val credentials = ProviderConfig.credentialsFile(root)
    credentials.parentFile!!.mkdirs()
    credentials.writeText(
      "version: 1\nrecords:\n  other: keep\n  ${ProviderConfig.PROVIDER_ENV}: 'secret'\nrefs:\n"
    )

    ProviderConfig.stripProviderKey(root)

    val text = credentials.readText()
    assertFalse(text.contains("secret"))
    assertFalse(text.contains(ProviderConfig.PROVIDER_ENV))
    assertTrue(text.contains("other: keep"))
    assertTrue(text.contains("refs:"))
  }

  @Test
  fun readStoredKeyAcceptsPlainAndQuotedYamlValues() {
    val root = rootfs()
    val credentials = ProviderConfig.credentialsFile(root)
    credentials.parentFile!!.mkdirs()

    credentials.writeText("refs:\n  ${ProviderConfig.PROVIDER_ENV}: sk-plain\n")
    assertEquals("sk-plain", ProviderConfig.readStoredKey(root))

    credentials.writeText("refs:\n  ${ProviderConfig.PROVIDER_ENV}: 'sk-quoted'\n")
    assertEquals("sk-quoted", ProviderConfig.readStoredKey(root))
  }

  @Test
  fun writeRequiresAnApiKey() {
    val root = rootfs()
    try {
      ProviderConfig.write(root, "https://api.example.com/v1", " ", "m")
      throw AssertionError("expected IOException")
    } catch (expected: Exception) {
      assertTrue(expected.message!!.contains("API key"))
    }
  }
}
