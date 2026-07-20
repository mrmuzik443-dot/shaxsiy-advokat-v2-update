# Build Environment Report

**Project:** Shaxsiy Advokat V2  
**Date:** 2026-07-20  
**Command failing:** `flutter build apk` / `flutter build apk --debug`  
**Scope:** Environment diagnosis only (no application source changes)

---

## Exact failure

```
Exception in thread "main" javax.net.ssl.SSLHandshakeException: (certificate_unknown)
PKIX path building failed:
sun.security.provider.certpath.SunCertPathBuilderException:
unable to find valid certification path to requested target
  at org.gradle.wrapper.Download.downloadInternal(Download.java:58)
  at org.gradle.wrapper.Install.createDist(Install.java:48)
  at org.gradle.wrapper.GradleWrapperMain.main(GradleWrapperMain.java:61)

Running Gradle task 'assembleDebug'...
Gradle task assembleDebug failed with exit code 1
```

**Root cause:** The Gradle Wrapper cannot download  
`https://services.gradle.org/distributions/gradle-8.11.1-all.zip`  
because the **Java trust store does not trust the TLS certificate** presented by `services.gradle.org` (or by an intercepting proxy).

This is **not** an Flutter/Dart compile error and **not** an Android app source problem.

Confirmed independently with a Java HTTPS probe to the same URL:

```
FAIL=javax.net.ssl.SSLHandshakeException: (certificate_unknown) PKIX path building failed
```

PowerShell `Invoke-WebRequest` to the same host also fails TLS authentication on this machine.

---

## Checklist results

### 1. Gradle version

| Item | Value |
|------|--------|
| Wrapper URL | `gradle-8.11.1-all.zip` |
| File | `android/gradle/wrapper/gradle-wrapper.properties` |
| AGP | `8.9.2` (`android/settings.gradle.kts`) |
| Kotlin plugin | `2.2.20` |
| Local Gradle dist cache | **Empty** (`%USERPROFILE%\.gradle\wrapper\dists` has no installed distribution) |

Gradle itself never starts; failure happens while **fetching** the distribution.

### 2. Java version

| Item | Value |
|------|--------|
| Runtime | Java **21.0.11** LTS (Oracle) |
| Binary | `C:\Program Files\Common Files\Oracle\Java\javapath\java.exe` |
| `JAVA_HOME` | **Not set** (empty) |
| Flutter JDK resolution | PATH javapath shim (doctor warning: prefer explicit `--jdk-dir`) |
| App `jvmTarget` | JVM 17 (compatible with JDK 21) |

Java version is fine for AGP 8.9 / Gradle 8.11. The problem is **TLS trust**, not Java major version mismatch.

### 3. Android SDK

| Item | Value |
|------|--------|
| Flutter doctor SDK | `D:\Android\Sdk` |
| `android/local.properties` | `sdk.dir=D:\\Android\\Sdk` |
| Also present | `C:\Users\NSB\AppData\Local\Android\Sdk` |
| Platforms | `android-36.1` |
| Build-tools | `36.1.0`, `37.0.0` |
| `ANDROID_HOME` / `ANDROID_SDK_ROOT` | **Not set** (Flutter still finds SDK via `local.properties`) |

Android SDK is available and usable.

### 4. Gradle wrapper

| Item | Value |
|------|--------|
| Wrapper properties | Present and valid |
| `distributionUrl` | `https://services.gradle.org/distributions/gradle-8.11.1-all.zip` |
| Cached zip/dist | **Missing** → wrapper must download every build |

### 5. SSL certificate issue — **PRIMARY CAUSE**

| Probe | Result |
|-------|--------|
| Gradle Wrapper download | `SSLHandshakeException` / PKIX path failure |
| Java `HttpsURLConnection` to Gradle | Same PKIX failure |
| PowerShell HTTPS to Gradle | TLS authentication failure |

Typical causes on Windows corporate machines:

1. **SSL inspection / antivirus MITM** (custom root CA not imported into Java `cacerts`)
2. Incomplete / corrupted Java CA store for this JDK install
3. Network appliance rewriting HTTPS without trusting Java’s default roots

Flutter’s own “Network resources” check can still pass while **Java/Gradle** fails, because they use different TLS stacks/trust stores.

### 6. Network connectivity

| Check | Result |
|-------|--------|
| `flutter doctor` Network resources | **OK** |
| Reachability of Gradle CDN over HTTPS from Java | **Fails at TLS handshake** |

Connectivity exists; certificate validation fails.

### 7. Android licenses

| Check | Result |
|-------|--------|
| `flutter doctor` Android toolchain | **All Android licenses accepted** |

Licenses are **not** the reason APK build fails.

### 8. Environment variables

| Variable | Value |
|----------|--------|
| `JAVA_HOME` | empty |
| `ANDROID_HOME` | empty |
| `ANDROID_SDK_ROOT` | empty |
| `HTTP_PROXY` / `HTTPS_PROXY` | empty |
| `JAVA_TOOL_OPTIONS` | empty |
| `SSL_CERT_FILE` | empty |

Empty Android env vars are mitigated by `local.properties`. Empty `JAVA_HOME` is suboptimal but not the direct crash; the direct crash is Java SSL trust during Gradle download.

### Flutter doctor summary

- Flutter / Android toolchain / Chrome / Network: OK  
- Visual Studio (Windows desktop): missing (irrelevant for APK)  
- Licenses: accepted  

---

## Why `flutter build apk` fails (one sentence)

**Gradle Wrapper cannot install Gradle 8.11.1 because Java rejects the HTTPS certificate for `services.gradle.org` (`PKIX path building failed`), so `assembleDebug` never runs.**

---

## Minimal fix required

Do **one** of the following (smallest first):

### Option A — Preferred minimal fix (manual Gradle install)

1. Download on a machine/browser that trusts the cert (or after fixing CA):  
   `https://services.gradle.org/distributions/gradle-8.11.1-all.zip`
2. Place it where the wrapper expects (hash folder under):  
   `%USERPROFILE%\.gradle\wrapper\dists\gradle-8.11.1-all\<hash>\`
3. Or extract manually so Gradle does not need to download.
4. Re-run: `flutter build apk --release`

If the same SSL MITM blocks Google Maven later, you will also need Option B.

### Option B — Fix Java trust store (correct long-term fix if corporate SSL inspection)

1. Export the intercepting / corporate root CA (or the missing intermediate).
2. Import into the JDK used by Flutter:

```bat
keytool -importcert -alias corp-root -file corporate-root.cer ^
  -keystore "%JAVA_HOME%\lib\security\cacerts" -storepass changeit
```

3. Set a real JDK home (recommended):

```bat
setx JAVA_HOME "C:\Program Files\Java\jdk-21"
flutter config --jdk-dir="C:\Program Files\Java\jdk-21"
```

4. Re-run `flutter build apk --release`.

### Option C — Use Android Studio’s bundled JDK

Point Flutter at Android Studio’s JBR (often has a healthier CA set / managed updates):

```bat
flutter config --jdk-dir="C:\Program Files\Android\Android Studio\jbr"
```

Then rebuild.

---

## What is NOT broken

- Flutter SDK 3.44.0 / Dart 3.12.0  
- Android SDK / build-tools / licenses  
- Project `pubspec` / Dart compile (`flutter analyze` was clean)  
- AGP / Gradle version pairing in the project files  

---

## Recommended verification after fix

```bat
flutter doctor -v
java -version
dir %USERPROFILE%\.gradle\wrapper\dists
flutter build apk --release
```

Success criteria: Gradle task progresses past “Downloading https://services.gradle.org/…” without `SSLHandshakeException`, then produces:

`build\app\outputs\flutter-apk\app-release.apk`
