package com.dshd.android

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class RootfsEntryPathTest {
  @Test
  fun acceptsPlainRelativeNames() {
    assertEquals("usr/lib/libc.so", RootfsEntryPath.normalize("usr/lib/libc.so"))
    assertEquals("usr/lib/libc.so", RootfsEntryPath.normalize("./usr//lib/libc.so"))
    assertEquals("usr", RootfsEntryPath.normalize("usr/"))
  }

  @Test
  fun rejectsTraversalAndAbsoluteNames() {
    assertNull(RootfsEntryPath.normalize(".."))
    assertNull(RootfsEntryPath.normalize("usr/../../data"))
    assertNull(RootfsEntryPath.normalize("/etc/passwd"))
    assertNull(RootfsEntryPath.normalize(""))
    assertNull(RootfsEntryPath.normalize("."))
    assertNull(RootfsEntryPath.normalize("usr/\u0000/x"))
    // Backslashes are normalized, so Windows-style traversal is still rejected.
    assertNull(RootfsEntryPath.normalize("..\\..\\data"))
  }

  @Test
  fun acceptsLinksThatStayInsideTheRootfs() {
    assertTrue(RootfsEntryPath.safeLink("usr/bin/foo", "../lib/foo"))
    assertTrue(RootfsEntryPath.safeLink("usr/bin/foo", "bar"))
    assertTrue(RootfsEntryPath.safeLink("lib", "usr/lib"))
    assertTrue(RootfsEntryPath.safeLink("lib", "/usr/lib"))
    // The published sanitized rootfs still carries these Cortex-era links.
    assertTrue(
      RootfsEntryPath.safeLink(
        "etc/alternatives/unlzma",
        "/data/user/0/org.cortex.terminal/files/cortex/usr/bin/unxz"
      )
    )
  }

  @Test
  fun rejectsLinksThatEscapeTheRootfs() {
    assertFalse(RootfsEntryPath.safeLink("usr/bin", "../../../../data/user/0/x"))
    assertFalse(RootfsEntryPath.safeLink("usr", "../.."))
    assertFalse(RootfsEntryPath.safeLink("lib", "/data/user/0/com.dshd.android/files"))
    assertFalse(RootfsEntryPath.safeLink("lib", "/sdcard/Download"))
    assertFalse(
      RootfsEntryPath.safeLink(
        "lib",
        "/data/user/0/com.dshd.android/files/rootfs/home"
      )
    )
    assertFalse(RootfsEntryPath.safeLink("lib", "usr/../../data"))
    assertFalse(RootfsEntryPath.safeLink("lib", ""))
  }

  @Test
  fun detectsWritesThroughCreatedSymlinks() {
    val links = setOf("lib", "usr/lib")
    assertTrue(RootfsEntryPath.hasSymlinkAncestor(links, "lib/x86_64/libc.so"))
    assertTrue(RootfsEntryPath.hasSymlinkAncestor(links, "usr/lib/node"))
    assertFalse(RootfsEntryPath.hasSymlinkAncestor(links, "usr/bin/node"))
    assertFalse(RootfsEntryPath.hasSymlinkAncestor(links, "libx/y"))
  }
}
