interface AlertRecord {
  id: string
  user_id: string
  type: string
  title: string
  message: string
  latitude: number
  longitude: number
}

interface WebhookPayload {
  type: 'INSERT'
  table: string
  record: AlertRecord
  schema: 'public'
}

const FIREBASE_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging'
const FIREBASE_TOKEN_URL = 'https://oauth2.googleapis.com/token'

type RuntimeEnv = {
  get(name: string): string | undefined
}

type RuntimeDeno = {
  env: RuntimeEnv
}

const deno = (globalThis as typeof globalThis & { Deno?: RuntimeDeno }).Deno

function getEnv(name: string) {
  return deno?.env.get(name)
}

export default {
  async fetch(req: Request) {
    if (req.method !== 'POST') {
      return new Response('Method not allowed', { status: 405 })
    }

    const payload = (await req.json()) as WebhookPayload

    // FIREBASE_PROJECT_ID and FIREBASE_SERVICE_ACCOUNT_JSON are custom
    // secrets you set yourself. SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY
    // are provided automatically by Supabase - no need to set them.
    const firebaseProjectId = getEnv('FIREBASE_PROJECT_ID')
    const firebaseServiceAccountJson = getEnv('FIREBASE_SERVICE_ACCOUNT_JSON')
    const supabaseUrl = getEnv('SUPABASE_URL')
    const supabaseServiceRoleKey = getEnv('SUPABASE_SERVICE_ROLE_KEY')

    if (!firebaseProjectId || !firebaseServiceAccountJson || !supabaseUrl || !supabaseServiceRoleKey) {
      return new Response('Missing function secrets', { status: 500 })
    }

    if (payload.record.type !== 'fall') {
      return new Response('Not a fall alert', { status: 200 })
    }

    // Find caregiver(s) linked to this blind user, then their FCM tokens
    const linksResp = await fetch(
      `${supabaseUrl}/rest/v1/caregiver_blind_users?blind_user_id=eq.${encodeURIComponent(
        payload.record.user_id
      )}&select=caregiver_id`,
      {
        headers: {
          apikey: supabaseServiceRoleKey,
          Authorization: `Bearer ${supabaseServiceRoleKey}`,
        },
      }
    )

    if (!linksResp.ok) {
      return new Response(await linksResp.text(), { status: linksResp.status })
    }

    const links = (await linksResp.json()) as Array<{ caregiver_id: string }>
    const caregiverIds = links.map((l) => l.caregiver_id).filter(Boolean)

    if (caregiverIds.length === 0) {
      return new Response('No caregivers linked to user', { status: 404 })
    }

    const inList = caregiverIds.map(encodeURIComponent).join(',')
    const tokenResponse = await fetch(
      `${supabaseUrl}/rest/v1/caregiver_tokens?user_id=in.(${inList})&select=fcm_token`,
      {
        headers: {
          apikey: supabaseServiceRoleKey,
          Authorization: `Bearer ${supabaseServiceRoleKey}`,
        },
      }
    )

    if (!tokenResponse.ok) {
      return new Response(await tokenResponse.text(), { status: tokenResponse.status })
    }

    const tokenRows = (await tokenResponse.json()) as Array<{ fcm_token: string }>
    const fcmTokens = tokenRows.map((r) => r.fcm_token).filter(Boolean)

    if (fcmTokens.length === 0) {
      return new Response('No caregiver token found', { status: 404 })
    }

    const accessToken = await getFirebaseAccessToken(firebaseServiceAccountJson)

    const sendPromises = fcmTokens.map((fcmToken) =>
      fetch(`https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: fcmToken,
            notification: {
              title: payload.record.title,
              body: payload.record.message,
            },
            data: {
              latitude: String(payload.record.latitude),
              longitude: String(payload.record.longitude),
              type: 'fall',
              alert_id: String(payload.record.id),
              user_id: String(payload.record.user_id),
            },
          },
        }),
      })
    )

    const results = await Promise.all(sendPromises)
    const texts = await Promise.all(results.map((r) => r.text()))

    return new Response(JSON.stringify({ results: texts }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    })
  },
}

async function getFirebaseAccessToken(serviceAccountJson: string) {
  const serviceAccount = JSON.parse(serviceAccountJson) as {
    client_email: string
    private_key: string
  }

  const privateKey = serviceAccount.private_key.replace(/\\n/g, '\n')
  const now = Math.floor(Date.now() / 1000)

  const header = base64UrlEncode(JSON.stringify({ alg: 'RS256', typ: 'JWT' }))
  const claims = base64UrlEncode(
    JSON.stringify({
      iss: serviceAccount.client_email,
      scope: FIREBASE_SCOPE,
      aud: FIREBASE_TOKEN_URL,
      iat: now,
      exp: now + 3600,
    })
  )

  const signingInput = `${header}.${claims}`
  const key = await importPrivateKey(privateKey)
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(signingInput)
  )

  const assertion = `${signingInput}.${base64UrlEncodeBytes(new Uint8Array(signature))}`

  const tokenResponse = await fetch(FIREBASE_TOKEN_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  })

  if (!tokenResponse.ok) {
    throw new Error(`Failed to mint Firebase access token: ${await tokenResponse.text()}`)
  }

  const tokenJson = (await tokenResponse.json()) as { access_token?: string }

  if (!tokenJson.access_token) {
    throw new Error('Firebase access token response was missing access_token')
  }

  return tokenJson.access_token
}

async function importPrivateKey(privateKeyPem: string) {
  const keyData = pemToArrayBuffer(privateKeyPem)
  return await crypto.subtle.importKey(
    'pkcs8',
    keyData,
    {
      name: 'RSASSA-PKCS1-v1_5',
      hash: 'SHA-256',
    },
    false,
    ['sign']
  )
}

function pemToArrayBuffer(pem: string) {
  const base64 = pem
    .replace(/-----BEGIN PRIVATE KEY-----/g, '')
    .replace(/-----END PRIVATE KEY-----/g, '')
    .replace(/\s+/g, '')

  const binary = atob(base64)
  const bytes = new Uint8Array(binary.length)

  for (let index = 0; index < binary.length; index += 1) {
    bytes[index] = binary.charCodeAt(index)
  }

  return bytes.buffer
}

function base64UrlEncode(value: string) {
  return base64UrlEncodeBytes(new TextEncoder().encode(value))
}

function base64UrlEncodeBytes(value: Uint8Array) {
  let binary = ''

  for (const byte of value) {
    binary += String.fromCharCode(byte)
  }

  return btoa(binary).replace(/=/g, '').replace(/\+/g, '-').replace(/\//g, '_')
}