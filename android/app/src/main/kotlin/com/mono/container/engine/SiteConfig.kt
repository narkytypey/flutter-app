package com.mono.container.engine

/**
 * Mirrors the map [com.mono.container's Dart `ChannelContainerEngine.open`]
 * sends across the `com.mono.container/engine` method channel — one field
 * per key, same names. This is the only shape Kotlin knows about a site.
 */
data class SiteConfig(
    val siteId: String,
    val profileId: String,
    val url: String,
    val proxyMode: String,
    val proxyHost: String?,
    val proxyPort: Int?,
    val blockWebRtc: Boolean,
    val blockTrackers: Boolean,
    val antiFingerprinting: Boolean,
    val allowCamera: Boolean,
    val allowMicrophone: Boolean,
    val allowLocation: Boolean,
    val allowClipboard: Boolean,
    val userAgentMode: String,
    val forceDark: Boolean,
    val pageZoom: Int,
    val customCss: String,
    val customJs: String,
    val wipeOnExit: Boolean,
    /** The open vault's enabled filter lists' `||host^` rules, by category.
     *  Chosen by Dart; empty blocks nothing. */
    val filterRules: Map<String, List<String>> = emptyMap(),
    /** The library scripts applied to this site, in library order. */
    val userScripts: List<InjectedScript> = emptyList(),
    /** The login typed for this site's proxy, or null. Redacted when printed. */
    val proxyLogin: ProxyLogin? = null,
    /** Use [perSiteLogin] instead of [proxyLogin] (spec §2.1). */
    val proxyLoginPerSite: Boolean = false,
    /** Privacy-controls spec §1. Missing is Safest (§1.5), so a config built
     *  without one fails closed. */
    val securityLevel: SecurityLevel = SecurityLevel.SAFEST,
    /** Whether this build offers built-in Tor (Dart's `torAvailable`). Missing
     *  is off, so a Tor site is refused rather than opened on a guess. */
    val torAvailable: Boolean = false,
)

/** Built-in Tor spec §5.4: on Tor, WebRTC is always blocked, whatever the site stored. */
fun SiteConfig.withTorShields(): SiteConfig =
    if (proxyMode == "tor" && !blockWebRtc) copy(blockWebRtc = true) else this

/** One library script as Dart sends it: `kind` is `css` or `js`. */
data class InjectedScript(val kind: String, val code: String, val atDocumentStart: Boolean)

/** Reads the `userScripts` argument. An entry without a kind or code is
 *  skipped rather than failing the whole open. */
fun injectedScriptsFrom(raw: List<Map<String, Any?>>?): List<InjectedScript> =
    raw.orEmpty().mapNotNull { entry ->
        val kind = entry["kind"] as? String ?: return@mapNotNull null
        val code = entry["code"] as? String ?: return@mapNotNull null
        InjectedScript(kind, code, entry["atDocumentStart"] as? Boolean ?: false)
    }

/** Wraps a string for safe embedding inside injected JavaScript. */
fun String.asJsString(): String {
    val escaped = this
        .replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("\n", "\\n")
        .replace("\r", "")
    return "'$escaped'"
}

fun userAgentFor(mode: String, context: android.content.Context): String = when (mode) {
    "desktop" -> "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
    "minimal" -> "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36"
    else -> android.webkit.WebSettings.getDefaultUserAgent(context)
}
