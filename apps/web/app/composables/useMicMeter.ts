// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

import { onScopeDispose, ref, shallowRef } from 'vue'
import { SPECTRUM_BARS, spectrumBars } from '~/core/audio/spectrum'

/** Live level and spectrum of the microphone the browser is using. Samples stay in this tab. */
export function useMicMeter() {
  const active = ref(false)
  const levelDb = ref(-120)
  const spectrum = ref<number[]>([])
  const error = ref<string | null>(null)
  const stream = shallowRef<MediaStream | null>(null)
  let context: AudioContext | null = null
  let frame = 0

  async function start(): Promise<void> {
    if (active.value) return
    try {
      const input = await navigator.mediaDevices.getUserMedia({ audio: true })
      stream.value = input
      context = new AudioContext()
      const analyser = context.createAnalyser()
      analyser.fftSize = 2048
      context.createMediaStreamSource(input).connect(analyser)
      measureEachFrame(analyser)
      active.value = true
      error.value = null
    } catch (failure) {
      stop()
      error.value = failure instanceof Error ? failure.message : 'The microphone is not available.'
    }
  }

  function measureEachFrame(analyser: AnalyserNode): void {
    const samples = new Float32Array(analyser.fftSize)
    const bins = new Uint8Array(analyser.frequencyBinCount)
    const measure = (): void => {
      analyser.getFloatTimeDomainData(samples)
      levelDb.value = levelOf(samples)
      analyser.getByteFrequencyData(bins)
      spectrum.value = spectrumBars(bins, SPECTRUM_BARS)
      frame = requestAnimationFrame(measure)
    }
    measure()
  }

  function stop(): void {
    cancelAnimationFrame(frame)
    stream.value?.getTracks().forEach((track) => track.stop())
    void context?.close()
    stream.value = null
    context = null
    active.value = false
    levelDb.value = -120
    spectrum.value = []
  }

  onScopeDispose(stop)
  return { active, levelDb, spectrum, error, stream, start, stop }
}

/** Root-mean-square level of the samples, in dBFS. */
function levelOf(samples: Float32Array): number {
  let sum = 0
  for (const value of samples) sum += value * value
  return 20 * Math.log10(Math.max(Math.sqrt(sum / samples.length), 1e-6))
}
