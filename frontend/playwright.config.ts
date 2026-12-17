import { defineConfig } from '@playwright/test'
import fs from 'node:fs'

const systemChrome = '/usr/bin/google-chrome'
const launchOptions = fs.existsSync(systemChrome) ? { executablePath: systemChrome } : undefined

export default defineConfig({
  testDir: './e2e',
  timeout: 60_000,
  fullyParallel: false,
  workers: 1,
  use: {
    baseURL: process.env.E2E_BASE_URL || 'http://127.0.0.1:5173',
    headless: true,
    launchOptions,
    trace: 'on-first-retry',
  },
})
