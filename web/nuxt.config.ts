// Copyright (C) 2026 darel919. All rights reserved.
// SPDX-License-Identifier: AGPL-3.0-only

// Zero-backend static build: `nuxt generate` writes plain files that any static host or
// file server can serve. The source link is required by AGPL-3.0 section 13 when the
// console is served over a network; set NUXT_PUBLIC_SOURCE_URL to the repository you publish.
export default defineNuxtConfig({
  compatibilityDate: '2026-01-01',
  ssr: false,
  devtools: { enabled: false },
  modules: ['@nuxt/ui', '@pinia/nuxt', '@vite-pwa/nuxt'],
  css: ['~/assets/css/main.css'],
  nitro: { preset: 'static' },
  runtimeConfig: {
    public: {
      sourceUrl: process.env.NUXT_PUBLIC_SOURCE_URL ?? '',
    },
  },
  app: {
    head: {
      title: 'EarFun Studio Control',
      htmlAttrs: { lang: 'en' },
      meta: [
        { name: 'viewport', content: 'width=device-width, initial-scale=1, viewport-fit=cover' },
        { name: 'theme-color', content: '#0a84ff' },
        { name: 'description', content: 'Control the EarFun Air Pro 4i from your browser. Runs entirely on your device.' },
      ],
      link: [{ rel: 'icon', type: 'image/svg+xml', href: '/icon.svg' }],
    },
  },
  pwa: {
    registerType: 'autoUpdate',
    manifest: {
      name: 'EarFun Studio Control',
      short_name: 'EarFun Studio',
      description: 'Control the EarFun Air Pro 4i from your browser.',
      theme_color: '#0a84ff',
      background_color: '#000000',
      display: 'standalone',
      icons: [{ src: '/icon.svg', sizes: 'any', type: 'image/svg+xml', purpose: 'any' }],
    },
    generateSW: {
      globPatterns: ['**/*.{js,css,html,svg,json,woff2}'],
      navigateFallback: '/',
    },
    client: { installPrompt: false },
    devOptions: { enabled: false },
  },
  vite: {
    server: { fs: { allow: ['..'] } },
  },
})
