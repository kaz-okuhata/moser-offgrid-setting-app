# Security Policy

## Reporting a Vulnerability

**Off-Grid+** is an offline-first personal project with no backend servers, analytics, or user accounts.
If you discover a security or privacy issue (for example in BLE handling, credential storage, or the optional Web Basic Auth server), please report it responsibly:

- **Preferred**: Use GitHub's private vulnerability reporting via the **Security** tab → **Report a vulnerability** on this repository.
- **Alternative**: Open an issue without disclosing sensitive exploit details and ask for a private contact channel.

Please do **not** post live API keys, personal watch identifiers (`m1_user_id`), or exploit payloads in public issues.

## Security Design Highlights

- **Zero Telemetry / Zero Backend**: Watch commands are sent strictly over direct BLE.
- **Write-Only Encrypted AI Keys**: Optional BYOK API keys are stored in iOS Keychain (`first_unlock_this_device`) / Android Keystore and are never re-displayed after saving.
- **HTTPS-Only Custom AI Endpoints**: Plaintext `http://` is blocked for external Custom AI URLs (`localhost` / `127.0.0.1` exempt for local development).
- **No Cloud Backup of Local Secrets**: Android `android:allowBackup="false"` and `android:usesCleartextTraffic="false"` are explicitly enforced.
