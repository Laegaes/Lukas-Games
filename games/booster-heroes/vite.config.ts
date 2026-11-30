import { defineConfig } from 'vite';

// base './' damit das Spiel auch aus Unterordnern / als PWA laufen kann
export default defineConfig({
  base: './',
  server: { host: true, port: 5173 },
  build: { target: 'es2020', chunkSizeWarningLimit: 2000, assetsInlineLimit: 100_000_000, cssCodeSplit: false }
});
