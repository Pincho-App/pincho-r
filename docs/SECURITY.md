# Security Policy

## Reporting Vulnerabilities

If you discover a security vulnerability, please report it responsibly:

1. **Do not** open a public issue
2. Email security@pincho.app with details
3. Include steps to reproduce if possible

## Encryption

The library supports AES-128-CBC encryption for notification content. This uses SHA1-based key derivation for compatibility with the Pincho mobile app. The encryption is designed for content privacy, not as a cryptographic security boundary.

## Token Security

- Never commit API tokens to version control
- Use environment variables (`PINCHO_TOKEN`) or `.Renviron` files
- Add `.Renviron` to your `.gitignore`
- Rotate tokens if compromised via the Pincho app settings

## Dependencies

This package depends on well-maintained, widely-used R packages:
- httr2 (Posit/RStudio)
- R6 (Posit/RStudio)
- rlang (Posit/RStudio)
- openssl (rOpenSci / Jeroen Ooms)
