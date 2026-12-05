// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { ref } from 'vue'
import { fitCurve } from '~/core/audio/autoeq'
import { parseEqualizerApo, parsePeqJson } from '~/core/audio/peq'
import { readProfileText, secureProfileUrl } from '~/core/audio/profileUrl'

/** Turns EqualizerAPO text or a JSON filter list, pasted or downloaded, into ten device gains. */
export function useAutoEqCompiler() {
  const source = ref('')
  const link = ref('')
  const gains = ref<number[] | null>(null)
  const error = ref<string | null>(null)

  function compile(): void {
    const text = source.value.trim()
    try {
      const profile = text.startsWith('[') || text.startsWith('{') ? parsePeqJson(text) : parseEqualizerApo(text)
      gains.value = fitCurve(profile)
      error.value = null
    } catch (failure) {
      gains.value = null
      error.value = failure instanceof Error ? failure.message : 'This profile could not be read.'
    }
  }

  /** Downloads the profile at `link` over https into `source`, then compiles it. */
  async function download(): Promise<void> {
    try {
      const response = await fetch(secureProfileUrl(link.value))
      if (!response.ok) throw new Error(`The site answered ${response.status}.`)
      source.value = await readProfileText(response)
      compile()
    } catch (failure) {
      gains.value = null
      error.value = downloadFailure(failure)
    }
  }

  return { source, link, gains, error, compile, download }
}

/** A browser blocks cross-origin reads with a TypeError, which says nothing about the profile itself. */
function downloadFailure(failure: unknown): string {
  if (failure instanceof TypeError) return 'The site does not let this page read the profile.'
  return failure instanceof Error ? failure.message : 'The profile could not be downloaded.'
}
