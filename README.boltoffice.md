# BoltOffice downstream build

This is the BoltOffice web-editor downstream branch, based on upstream tag `cp-26.04.5-2` (commit `42745e44dd8530fac7acd5f46cb7571ceea63c6a`), corresponding to the initial CODE 26.04.5.2 pilot. All upstream license files, third-party notices and copyright attribution remain intact.

## Branding
The source defaults identify the application as BoltOffice, link to BoltHub, and suppress the default product logo in a no-vendor-welcome build. The integration host will label text documents BoltWriter and spreadsheets BoltSheets. No license enforcement, supported feature restrictions, or attribution logic is removed. The public source branch contains no private BoltHub application data, tokens or credentials.

## Build/release gates
Build out of the upstream release source, using the upstream supported no-vendor-welcome configuration (do not supply a vendor welcome URL); verify configure defaults and generated configuration. Use the upstream release's compatible engine and packaging recipe. Keep upstream copyright notices accessible. Verify UI name, about notices, desktop/mobile rendering, Writer/Sheets editing, saving, permissions, and package SBOM before publishing a new digest. Do not replace the currently deployed stock pilot image until these gates pass. Do not enable presentation file launch in the BoltHub integration.

Record the resulting image digest and build provenance. Review upstream security fixes periodically and rebase the downstream changes rather than importing untested main-branch snapshots.
