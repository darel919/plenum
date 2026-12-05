// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { ref } from 'vue'
import { fitCurve } from '~/core/audio/autoeq'
import { parseEqualizerApo, parsePeqJson } from '~/core/audio/peq'

/** Turns pasted EqualizerAPO text or a JSON filter list into ten device gains. */
export function useAutoEqCompiler() {
  const source = ref('')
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

  return { source, gains, error, compile }
}
