// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

/** Largest profile the console will read, so a bad link cannot fill memory. */
export const MAX_PROFILE_BYTES = 1_000_000

const TOO_LARGE = 'The profile is larger than 1 MB.'

/** Only https links are accepted, so a profile is never fetched over a plain connection. */
export function secureProfileUrl(input: string): URL {
  let url: URL
  try {
    url = new URL(input.trim())
  } catch {
    throw new Error('Enter a full https:// link.')
  }
  if (url.protocol !== 'https:') throw new Error('Only https:// links can be used.')
  return url
}

/** Reads a response body as text and stops as soon as it passes the profile limit. */
export async function readProfileText(response: Response): Promise<string> {
  if (!response.body) throw new Error('The site returned an empty profile.')
  const reader = response.body.getReader()
  const decoder = new TextDecoder()
  let text = ''
  let total = 0
  while (true) {
    const result = await reader.read()
    if (result.done) break
    total += result.value.byteLength
    if (total > MAX_PROFILE_BYTES) {
      await reader.cancel()
      throw new Error(TOO_LARGE)
    }
    text += decoder.decode(result.value, { stream: true })
  }
  return text + decoder.decode()
}
