package com.follow.clash.tether

internal object TetherLaunchCommands {
    private val SAFE_PACKAGE_REGEX = Regex("^[a-zA-Z0-9._]+$")
    private val SAFE_SECRET_REGEX = Regex("^[0-9a-fA-F]{16,128}$")
    private val SAFE_APP_PROC_REGEX = Regex("^app_process(32|64)?$")

    fun isValidPackageName(packageName: String?): Boolean =
        !packageName.isNullOrEmpty() && SAFE_PACKAGE_REGEX.matches(packageName)

    fun isValidSecret(secret: String?): Boolean =
        !secret.isNullOrEmpty() && SAFE_SECRET_REGEX.matches(secret)

    fun isSafePath(path: String?): Boolean =
        !path.isNullOrEmpty() && '\u0000' !in path

    fun posixSingleQuote(value: String): String =
        "'" + value.replace("'", "'\\''") + "'"

    private fun validateArgs(
        apkPath: String,
        libPath: String,
        appProc: String,
        packageName: String,
        secret: String,
    ): Boolean {
        if (!isSafePath(apkPath) || !isSafePath(libPath)) return false
        if (!SAFE_APP_PROC_REGEX.matches(appProc)) return false
        if (!isValidPackageName(packageName)) return false
        if (!isValidSecret(secret)) return false
        return true
    }

    fun buildRespawnCommand(
        apkPath: String,
        libPath: String,
        appProc: String,
        packageName: String,
        secret: String,
        logFile: String = "/data/local/tmp/flclash_tether.log",
    ): String? {
        if (!validateArgs(apkPath, libPath, appProc, packageName, secret) || !isSafePath(logFile)) {
            return null
        }
        val inner = "sleep 0.35; export CLASSPATH=${posixSingleQuote(apkPath)}; " +
            "exec $appProc ${posixSingleQuote("-Djava.library.path=$libPath")} /system/bin " +
            "--nice-name=$packageName:adb ${TetherMain::class.java.name} $packageName $secret"
        return "trap '' HUP TERM; (nohup setsid sh -c ${posixSingleQuote(inner)} " +
            "</dev/null >${posixSingleQuote(logFile)} 2>&1 &) &"
    }

    fun buildAdbLaunchCommand(
        apkPath: String,
        libPath: String,
        appProc: String,
        packageName: String,
        secret: String,
        logFile: String,
    ): String? {
        if (!validateArgs(apkPath, libPath, appProc, packageName, secret) || !isSafePath(logFile)) {
            return null
        }
        val inner = "export CLASSPATH=${posixSingleQuote(apkPath)}; " +
            "exec $appProc ${posixSingleQuote("-Djava.library.path=$libPath")} /system/bin " +
            "--nice-name=$packageName:adb ${TetherMain::class.java.name} $packageName $secret"
        return "trap '' HUP TERM; (nohup setsid sh -c ${posixSingleQuote(inner)} " +
            "</dev/null >${posixSingleQuote(logFile)} 2>&1 &) & echo launched uid=\$(id -u)"
    }

    fun buildRootLaunchScript(
        apkPath: String,
        libPath: String,
        appProc: String,
        packageName: String,
        secret: String,
        logFile: String,
    ): String? {
        if (!validateArgs(apkPath, libPath, appProc, packageName, secret) || !isSafePath(logFile)) {
            return null
        }
        val innerCmd = "(trap '' HUP; CLASSPATH=${posixSingleQuote(apkPath)} setsid $appProc " +
            "${posixSingleQuote("-Djava.library.path=$libPath")} /system/bin " +
            "--nice-name=$packageName:adb ${TetherMain::class.java.name} " +
            "$packageName $secret >${posixSingleQuote(logFile)} 2>&1 </dev/null &)"
        return """
            if su 2000 -c 'id -u' 2>/dev/null | grep -q '^2000$'; then
              su 2000 -c ${posixSingleQuote(innerCmd)}
            else
              $innerCmd
            fi
            exit 0
        """.trimIndent()
    }
}
