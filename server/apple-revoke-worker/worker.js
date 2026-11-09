// Revokes a user's Sign in with Apple token when they delete their Body Layers account
// (App Review guideline 5.1.1(v)). The app sends a fresh authorization code; this worker
// exchanges it for a refresh token and revokes it. It needs our Sign in with Apple
// private key, which is why this can't happen inside the app.
//
// Secrets (set with `wrangler secret put`): APPLE_TEAM_ID, APPLE_KEY_ID, APPLE_PRIVATE_KEY.
// Variable (wrangler.toml): APPLE_CLIENT_ID — the app's bundle ID.

export default {
  async fetch(request, env) {
    if (request.method !== "POST") {
      return new Response("Method not allowed", { status: 405 });
    }

    let code;
    try {
      ({ authorizationCode: code } = await request.json());
    } catch {
      return new Response("Invalid JSON", { status: 400 });
    }
    if (typeof code !== "string" || code.length === 0) {
      return new Response("Missing authorizationCode", { status: 400 });
    }

    const clientSecret = await makeClientSecret(env);
    const form = (fields) =>
      new URLSearchParams({ client_id: env.APPLE_CLIENT_ID, client_secret: clientSecret, ...fields });

    // 1. Exchange the authorization code for a refresh token.
    const tokenResponse = await fetch("https://appleid.apple.com/auth/token", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: form({ grant_type: "authorization_code", code }),
    });
    if (!tokenResponse.ok) {
      return new Response("Token exchange failed", { status: 502 });
    }
    const { refresh_token: refreshToken } = await tokenResponse.json();
    if (!refreshToken) {
      return new Response("No refresh token returned", { status: 502 });
    }

    // 2. Revoke it, which removes the app from the user's Sign in with Apple list.
    const revokeResponse = await fetch("https://appleid.apple.com/auth/revoke", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: form({ token: refreshToken, token_type_hint: "refresh_token" }),
    });
    if (!revokeResponse.ok) {
      return new Response("Revoke failed", { status: 502 });
    }

    return new Response(null, { status: 204 });
  },
};

// Apple's client secret is a short-lived ES256 JWT signed with the .p8 key.
async function makeClientSecret(env) {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "ES256", kid: env.APPLE_KEY_ID };
  const payload = {
    iss: env.APPLE_TEAM_ID,
    iat: now,
    exp: now + 300,
    aud: "https://appleid.apple.com",
    sub: env.APPLE_CLIENT_ID,
  };
  const signingInput = `${base64url(JSON.stringify(header))}.${base64url(JSON.stringify(payload))}`;

  const pem = env.APPLE_PRIVATE_KEY.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const keyData = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    keyData,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
  // WebCrypto returns the raw r||s signature, which is exactly what JWT ES256 expects.
  const signature = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    key,
    new TextEncoder().encode(signingInput),
  );
  return `${signingInput}.${base64url(signature)}`;
}

function base64url(input) {
  const bytes = typeof input === "string" ? new TextEncoder().encode(input) : new Uint8Array(input);
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}
