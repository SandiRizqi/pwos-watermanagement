// https://nuxt.com/docs/api/configuration/nuxt-config
export default defineNuxtConfig({
  compatibilityDate: '2025-07-15',
  devtools: { enabled: true },
    css: ['~/assets/css/main.css'],

  runtimeConfig: {
    public: {
      // Base host Laravel API (tanpa trailing slash). Path /api dan /storage ditambahkan di komponen.
      apiBase: process.env.NUXT_PUBLIC_API_BASE || 'https://api.palmwateros-tap.com'
    }
  },

  modules: ['@nuxtjs/color-mode', '@nuxt/ui', '@nuxtjs/leaflet']
})