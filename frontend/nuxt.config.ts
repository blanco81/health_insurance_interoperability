// Configuracion de Nuxt. ECharts (Corte 5) y Cytoscape (Corte 3) se anaden
// en el corte que los usa.
export default defineNuxtConfig({
  compatibilityDate: '2024-11-01',
  devtools: { enabled: true },
  modules: ['@nuxt/ui'],
  css: ['~/assets/css/main.css'],
})
