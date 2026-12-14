import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

// Override when 8000/5173 are taken by another project: API_PORT=8001 WEB_PORT=5174 npm run dev
const apiPort = process.env.API_PORT ?? '8000'
const webPort = Number(process.env.WEB_PORT ?? 5173)

export default defineConfig({
  plugins: [react()],
  server: {
    port: webPort,
    strictPort: true, // fail loudly instead of silently picking another port
    proxy: { '/api': `http://localhost:${apiPort}` },
  },
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/setupTests.ts'],
  },
})
