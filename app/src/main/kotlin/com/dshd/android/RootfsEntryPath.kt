@file:Suppress("ReturnCount")

package com.dshd.android

/**
 * Pure path rules for the tar importer.
 *
 * Kept free of Android APIs so the traversal rules can be covered by JVM unit
 * tests. The installer uses these helpers before it creates a file, directory,
 * symlink or hard link inside the staging tree.
 */
object RootfsEntryPath {
  /**
   * Absolute symlink targets must stay inside the Linux rootfs. These top-level
   * directories exist in the Ubuntu userland; Android-readable/writable paths
   * such as /data, /sdcard, /storage and /mnt are deliberately not allowed.
   */
  private val ABSOLUTE_LINK_ROOTS = setOf(
    "bin", "boot", "dev", "etc", "home", "lib", "lib64", "media", "opt",
    "proc", "root", "run", "sbin", "srv", "sys", "tmp", "usr", "var"
  )

  /**
   * The published `fixed22-nativepdf` rootfs still contains absolute links into
   * the Cortex app that provisioned it. They are dangling inside DSHD but must
   * not make first install fail. Allow exactly that legacy prefix; other
   * app-data and shared-storage targets stay rejected.
   */
  private const val LEGACY_CORTEX_PREFIX =
    "/data/user/0/org.cortex.terminal/files/cortex/"

  /**
   * Normalizes a tar entry name to a relative path.
   *
   * Returns null for empty names, absolute paths, NUL bytes and any name that
   * contains a `..` component. Rejecting every `..` is stricter than resolving
   * it, and removes the whole class of "inside the staging dir today, outside
   * tomorrow" bugs.
   */
  fun normalize(name: String): String? {
    if (name.indexOf('\u0000') >= 0) return null
    var value = name.replace('\\', '/')
    while (value.startsWith("./")) value = value.substring(2)
    if (value.isEmpty() || value == "." || value.startsWith("/")) return null
    val parts = value.split('/')
    val out = ArrayList<String>(parts.size)
    for (part in parts) {
      when (part) {
        "", "." -> continue
        ".." -> return null
        else -> out.add(part)
      }
    }
    return if (out.isEmpty()) null else out.joinToString("/")
  }

  /**
   * True when [link] cannot be used to write outside the rootfs tree.
   *
   * Symlink targets are relative to the directory containing the link. For a
   * relative target we walk the components and reject anything that would climb
   * above the staging root. Absolute targets are only accepted under a known
   * Linux rootfs top-level directory.
   */
  fun safeLink(entry: String, link: String): Boolean {
    if (link.isEmpty() || link.indexOf('\u0000') >= 0) return false
    val normalized = link.replace('\\', '/')
    if (normalized.startsWith("/")) {
      val parts = normalized.split('/').filter { it.isNotEmpty() && it != "." }
      if (parts.isEmpty() || parts.any { it == ".." }) return false
      val absolute = "/" + parts.joinToString("/")
      if (absolute.startsWith(LEGACY_CORTEX_PREFIX)) return true
      return parts.first() in ABSOLUTE_LINK_ROOTS
    }
    var depth = entry.split('/').size - 1
    for (part in normalized.split('/')) {
      when (part) {
        "", "." -> continue
        ".." -> {
          depth--
          if (depth < 0) return false
        }
        else -> depth++
      }
    }
    return true
  }

  /** True when an ancestor of [entry] was already created as a symlink. */
  fun hasSymlinkAncestor(symlinks: Set<String>, entry: String): Boolean {
    var index = entry.indexOf('/')
    while (index > 0) {
      if (symlinks.contains(entry.substring(0, index))) return true
      index = entry.indexOf('/', index + 1)
    }
    return false
  }
}
