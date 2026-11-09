# Apple revoke worker

When someone deletes their Body Layers account, Apple requires the app to revoke their
Sign in with Apple token (App Review guideline 5.1.1(v)). Revoking needs a signed
request using a private key that must not ship inside the app, so this small Cloudflare
Worker does it. Cloudflare's free plan covers it.

## One-time setup

1. **Create a Sign in with Apple key.** In [Certificates, Identifiers & Profiles → Keys](https://developer.apple.com/account/resources/authkeys/list),
   add a key, enable **Sign in with Apple**, configure it for the `com.louisyoong.humanatlas`
   App ID, and download the `.p8` file. Note the **Key ID**. You can only download it once.
2. **Deploy the worker** (needs a free Cloudflare account):

   ```sh
   cd server/apple-revoke-worker
   npx wrangler login
   npx wrangler secret put APPLE_TEAM_ID       # M9VG7M352C
   npx wrangler secret put APPLE_KEY_ID        # from step 1
   npx wrangler secret put APPLE_PRIVATE_KEY   # paste the whole .p8 file contents
   npx wrangler deploy
   ```

3. **Point the app at it.** Put the deployed URL (for example
   `https://body-layers-apple-revoke.<you>.workers.dev`) in `AccountRevokeURL` in
   `project.yml`, then run `xcodegen generate`.

Until `AccountRevokeURL` is set, deleting an account still removes the profile from iCloud
and signs out, but skips the revoke step. Set it before submitting to the App Store.

## API

`POST /` with JSON `{"authorizationCode": "<fresh code from Sign in with Apple>"}`.
Returns `204` on success, or `400`/`502` on failure. The app shows an error and doesn't
delete anything if this fails.
