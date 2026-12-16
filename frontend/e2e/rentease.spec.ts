import { expect, test } from '@playwright/test'

test.describe('RentEase Critical End-to-End Scenarios', () => {
  test('Super Admin, Property Admin, and Primary Resident sign-in and dashboards', async ({ page }) => {
    await page.goto('/login')
    await page.getByLabel('Email').fill('superadmin@rentease.local')
    await page.getByLabel('Password').fill('RentEase@123')
    await page.getByRole('button', { name: /sign in/i }).click()
    await expect(page.getByText('Platform Overview')).toBeVisible()
    await page.getByRole('button', { name: /sign out/i }).click()

    await page.getByLabel('Email').fill('admin@rentease.local')
    await page.getByLabel('Password').fill('RentEase@123')
    await page.getByRole('button', { name: /sign in/i }).click()
    await expect(page.getByText(/Green Residency Dashboard/i)).toBeVisible()
    await page.getByRole('button', { name: /sign out/i }).click()

    await page.getByLabel('Email').fill('resident@rentease.local')
    await page.getByLabel('Password').fill('RentEase@123')
    await page.getByRole('button', { name: /sign in/i }).click()
    await expect(page.getByText(/Welcome home/i)).toBeVisible()
  })
})
