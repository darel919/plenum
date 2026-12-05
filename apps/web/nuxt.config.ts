// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

// Zero-backend static build: `nuxt generate` writes plain files that any static host or
// file server can serve. The source link is required by AGPL-3.0 section 13 when the
// console is served over a network. It defaults to the public repository; set
// NUXT_PUBLIC_SOURCE_URL to point it at a fork you publish.
export default defineNuxtConfig({
  compatibilityDate: '2026-01-01',
  ssr: false,
  devtools: { enabled: false },
  modules: ['@nuxt/ui', '@pinia/nuxt', '@vite-pwa/nuxt'],
  css: ['~/assets/css/main.css'],
  nitro: { preset: 'static' },
  runtimeConfig: {
    public: {
      sourceUrl: process.env.NUXT_PUBLIC_SOURCE_URL ?? 'https://github.com/darel919/plenum',
    },
  },
  app: {
    head: {
      title: 'Plenum',
      htmlAttrs: { lang: 'en' },
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1, viewport-fit=cover' },
        { name: 'theme-color', content: '#0a84ff' },
        { name: 'description', content: 'Control the EarFun Air Pro 4i from your browser. Runs entirely on your device.' },
      ],
      link: [{ rel: 'icon', type: 'image/svg+xml', href: '/icon.svg' }],
    },
  },
  // Only the static app shell is precached, so the console opens offline. Device traffic goes over Web Serial
  // and Bluetooth, never through the service worker.
  pwa: {
    registerType: 'autoUpdate',
    manifest: {
      name: 'Plenum',
      short_name: 'Plenum',
      description: 'Control the EarFun Air Pro 4i from your browser. Runs entirely on your device.',
      theme_color: '#0a84ff',
      display: 'standalone',
      icons: [{ src: '/icon.svg', sizes: 'any', type: 'image/svg+xml', purpose: 'any' }],
    },
    generateSW: { globPatterns: ['**/*.{js,css,html,svg}'] },
  },
  vite: {
    server: { fs: { allow: ['../..'] } },
  },
})
