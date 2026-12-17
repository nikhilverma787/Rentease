import { defineConfig } from '@playwright/test'
import fs from 'node:fs'

const systemChrome = '/usr/bin/google-chrome'
const launchOptions =
  !process.env.CI && fs.existsSync(systemChrome)
    ? { executablePath: systemChrome }
    : undefined

export default defineConfig({
  testDir: './e2e',
  timeout: 60_000,
  retries: process.env.CI ? 1 : 0,
  fullyParallel: false,
  workers: 1,
  reporter: process.env.CI ? [['list'], ['html', { open: 'never' }]] : 'list',
  use: {
    baseURL: process.env.E2E_BASE_URL || 'http://127.0.0.1:5173',
    headless: true,
    launchOptions,
    screenshot: 'only-on-failure',
    trace: 'on-first-retry',
  },
})
