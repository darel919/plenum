// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { onScopeDispose, ref } from 'vue'

/** Live level of the microphone the browser is using, in dBFS. Nothing is recorded or sent. */
export function useMicMeter() {
  const active = ref(false)
  const levelDb = ref(-120)
  const error = ref<string | null>(null)
  let context: AudioContext | null = null
  let stream: MediaStream | null = null
  let frame = 0

  async function start(): Promise<void> {
    if (active.value) return
    try {
      stream = await navigator.mediaDevices.getUserMedia({ audio: true })
      context = new AudioContext()
      const analyser = context.createAnalyser()
      analyser.fftSize = 2048
      context.createMediaStreamSource(stream).connect(analyser)
      const samples = new Float32Array(analyser.fftSize)
      const measure = (): void => {
        analyser.getFloatTimeDomainData(samples)
        let sum = 0
        for (const value of samples) sum += value * value
        levelDb.value = 20 * Math.log10(Math.max(Math.sqrt(sum / samples.length), 1e-6))
        frame = requestAnimationFrame(measure)
      }
      measure()
      active.value = true
      error.value = null
    } catch (failure) {
      stop()
      error.value = failure instanceof Error ? failure.message : 'The microphone is not available.'
    }
  }

  function stop(): void {
    cancelAnimationFrame(frame)
    stream?.getTracks().forEach((track) => track.stop())
    void context?.close()
    stream = null
    context = null
    active.value = false
    levelDb.value = -120
  }

  onScopeDispose(stop)
  return { active, levelDb, error, start, stop }
}
