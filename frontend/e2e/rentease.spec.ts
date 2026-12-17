import { expect, test, type Page } from '@playwright/test'

async function login(page: Page, email: string, password = 'RentEase@123') {
  await page.goto('/login')
  await page.getByLabel('Email').fill(email)
  await page.getByLabel('Password').fill(password)
  await page.getByRole('button', { name: /sign in/i }).click()
}

async function logout(page: Page) {
  await page.getByRole('button', { name: /sign out/i }).click()
  await expect(page.getByLabel('Email')).toBeVisible()
}

test.describe('RentEase End-to-End Scenarios', () => {
  test('Role-based sign-in, dashboards, property switcher, and route guards', async ({ page }) => {
    // Super Admin
    await login(page, 'superadmin@rentease.local')
    await expect(page.getByText('Platform Overview')).toBeVisible()
    await page.goto('/property')
    await expect(page).toHaveURL(/\/admin/)
    await logout(page)

    // Property Admin + Property Switcher
    await login(page, 'admin@rentease.local')
    await expect(page.getByText(/Green Residency Dashboard/i)).toBeVisible()
    await page.locator('#property-switcher').selectOption({ label: 'Sunrise Apartments (SUNRISE-APT)' })
    await expect(page.getByText(/Sunrise Apartments Dashboard/i)).toBeVisible()
    await logout(page)

    // Primary Resident
    await login(page, 'resident@rentease.local')
    await expect(page.getByText(/Welcome home/i)).toBeVisible()
    await page.goto('/admin')
    await expect(page).toHaveURL(/\/resident/)
    await logout(page)
  })

  test('Super Admin creates property, creates property admin, and assigns admin', async ({ page }) => {
    const stamp = Date.now()
    const propName = `E2E Estate ${stamp}`
    const propCode = `E2E-${stamp}`
    const adminEmail = `e2e-admin-${stamp}@test.local`

    await login(page, 'superadmin@rentease.local')
    await expect(page.getByText('Platform Overview')).toBeVisible()

    // Create property
    await page.getByRole('link', { name: 'Properties' }).click()
    await page.getByRole('button', { name: /\+ new property/i }).click()
    await page.getByLabel('Property Name').fill(propName)
    await page.getByLabel('Property Code').fill(propCode)
    await page.getByLabel('City').fill('Bengaluru')
    await page.getByRole('button', { name: 'Create Property' }).click()
    await expect(page.getByText(propName)).toBeVisible()

    // Create property admin
    await page.getByRole('link', { name: 'Property Admins' }).click()
    await page.getByRole('button', { name: /\+ new property admin/i }).click()
    await page.getByLabel('Full Name').fill(`Admin ${stamp}`)
    await page.getByLabel('Email').fill(adminEmail)
    await page.getByLabel(/Initial Password/i).fill('RentEase@123')
    await page.getByRole('dialog').getByRole('button', { name: 'Create' }).click()
    await expect(page.getByText(adminEmail)).toBeVisible()

    // Assign admin to property
    await page.getByRole('link', { name: 'Properties' }).click()
    const row = page.locator('tr', { hasText: propName })
    await row.getByRole('button', { name: 'Assign Admin' }).click()
    await page.getByLabel('Property Admin').selectOption({ label: `Admin ${stamp} (${adminEmail})` })
    await page.getByRole('dialog').getByRole('button', { name: 'Assign' }).click()
    await expect(row.getByText(`Admin ${stamp}`)).toBeVisible()

    await logout(page)
  })

  test('Full household, document, policy, partial billing/payment, and occupancy closure workflow', async ({ page }) => {
    const stamp = Date.now()
    const unit1 = `U1-${stamp}`
    const unit2 = `U2-${stamp}`
    const residentEmail = `res-${stamp}@test.local`
    const residentName = `Resident ${stamp}`
    const docReqName = `E2E ID ${stamp}`
    const policyTitle = `E2E Rules ${stamp}`
    const utrRef = `UTR${stamp}`

    // 1. Property Admin sets up units, resident occupancy, doc requirement, policy, and bill
    await login(page, 'admin@rentease.local')
    await expect(page.getByText(/Green Residency Dashboard/i)).toBeVisible()

    await page.getByRole('link', { name: 'Buildings & Units' }).click()
    for (const unitNumber of [unit1, unit2]) {
      await page.getByRole('button', { name: /\+ add unit/i }).click()
      await page.getByLabel('Unit Number / Name').fill(unitNumber)
      await page.getByRole('button', { name: 'Create Unit' }).click()
      await expect(page.getByText(unitNumber)).toBeVisible()
    }

    // Assign household to unit1
    const unitRow = page.locator('tr', { hasText: unit1 })
    await unitRow.getByRole('button', { name: 'Assign Household' }).click()
    await page.getByLabel('Primary Resident Name').fill(residentName)
    await page.getByLabel('Primary Resident Email').fill(residentEmail)
    await page.getByLabel(/Initial Password/i).fill('RentEase@123')
    await page.getByRole('dialog').getByRole('button', { name: 'Assign Household' }).click()
    await expect(unitRow.getByText('occupied')).toBeVisible()

    // Create dynamic document requirement targeting primary_resident
    await page.getByRole('link', { name: 'Doc Requirements' }).click()
    await page.getByRole('button', { name: /\+ new requirement/i }).click()
    await page.getByLabel('Document Name').fill(docReqName)
    await page.getByLabel('Applies To').selectOption('primary_resident')
    await page.getByRole('button', { name: 'Create Requirement' }).click()
    await expect(page.getByText(docReqName)).toBeVisible()

    // Create & publish policy
    await page.getByRole('link', { name: 'Policies' }).click()
    await page.getByRole('button', { name: /\+ new policy/i }).click()
    await page.getByLabel('Policy Title').fill(policyTitle)
    await page.getByLabel('Policy Content').fill('Keep hallways clear at all times.')
    await page.getByRole('button', { name: 'Save Draft' }).click()
    const policyRow = page.locator('tr', { hasText: policyTitle })
    await policyRow.getByRole('button', { name: 'Publish' }).click()
    await expect(policyRow.getByText('published')).toBeVisible()

    // Create dynamic bill for the new household (Rs 5000)
    await page.getByRole('link', { name: 'Bills' }).click()
    await page.getByRole('button', { name: /\+ create bill/i }).click()
    await page.getByLabel('Active Household / Occupancy').selectOption({ label: `Unit ${unit1} — ${residentName}` })
    await page.locator('input[placeholder="Amount ₹"]').first().fill('5000')
    await page.getByRole('dialog').getByRole('button', { name: 'Create Bill' }).click()
    const billRow = page.locator('tr', { hasText: unit1 })
    await expect(billRow.getByText('₹5,000.00').first()).toBeVisible()

    await logout(page)

    // 2. Primary Resident adds family member, uploads PDF document, acknowledges policy, submits partial payment
    await login(page, residentEmail)
    await expect(page.getByText(new RegExp(`Welcome home — Unit ${unit1}`))).toBeVisible()

    await page.getByRole('link', { name: 'My Household' }).click()
    await page.getByRole('button', { name: /\+ add family member/i }).click()
    await page.getByLabel('Full Name').fill(`Spouse ${stamp}`)
    await page.getByLabel('Relationship').fill('Spouse')
    await page.getByRole('button', { name: 'Add Member' }).click()
    await expect(page.getByText(`Spouse ${stamp}`)).toBeVisible()

    // Upload valid PDF document
    await page.getByRole('link', { name: 'My Documents' }).click()
    const docRow = page.locator('tr', { hasText: docReqName })
    await docRow.getByRole('button', { name: /upload document/i }).click()
    await page.locator('#doc-file').setInputFiles({
      name: 'aadhaar.pdf',
      mimeType: 'application/pdf',
      buffer: Buffer.from('%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\n%%EOF\n'),
    })
    await page.getByRole('dialog').getByRole('button', { name: 'Upload' }).click()
    await expect(docRow.getByText('submitted')).toBeVisible()

    // Acknowledge policy
    await page.getByRole('link', { name: 'Policies' }).click()
    const resPolicyCard = page.locator('.card', { hasText: policyTitle })
    await resPolicyCard.getByRole('button', { name: 'Acknowledge Policy' }).click()
    await expect(resPolicyCard.getByText('approved')).toBeVisible()

    // Submit partial payment (Rs 2000 out of Rs 5000)
    await page.getByRole('link', { name: 'Bills & Payments' }).click()
    await page.getByRole('button', { name: 'Submit Payment' }).first().click()
    await page.getByLabel('Amount Paid (₹)').fill('2000')
    await page.getByLabel('Transaction Reference / UTR').fill(utrRef)
    await page.getByRole('button', { name: 'Submit Confirmation' }).click()
    await expect(page.locator('tr', { hasText: utrRef }).getByText('submitted')).toBeVisible()

    await logout(page)

    // 3. Property Admin approves document, verifies partial payment, and transfers household to unit2
    await login(page, 'admin@rentease.local')

    await page.getByRole('link', { name: 'Document Review' }).click()
    const reviewRow = page.locator('tr', { hasText: unit1 }).filter({ hasText: docReqName })
    await reviewRow.getByRole('button', { name: 'Approve' }).click()
    await expect(reviewRow.getByText('approved')).toBeVisible()

    await page.getByRole('link', { name: 'Payment Verification' }).click()
    const payRow = page.locator('tr', { hasText: utrRef })
    await payRow.getByRole('button', { name: 'Verify' }).click()
    await expect(payRow.getByText('verified')).toBeVisible()

    // Verify bill reflects partial payment (Rs 3000 outstanding)
    await page.getByRole('link', { name: 'Bills' }).click()
    const updatedBillRow = page.locator('tr', { hasText: unit1 })
    await expect(updatedBillRow.getByText('₹3,000.00')).toBeVisible()
    await expect(updatedBillRow.getByText('partially paid')).toBeVisible()

    // Transfer household to unit2
    await page.getByRole('link', { name: 'Households & Occupancies' }).click()
    const occRow = page.locator('tr', { hasText: unit1 })
    await occRow.getByRole('button', { name: 'Transfer Unit' }).click()
    await page.getByLabel('Destination Unit').selectOption({ label: `${unit2} (flat)` })
    await page.getByRole('button', { name: 'Confirm Transfer' }).click()
    await expect(page.locator('tr', { hasText: unit2 }).getByText('active')).toBeVisible()
    await expect(page.locator('tr', { hasText: unit1 }).getByText('closed')).toBeVisible()

    await logout(page)
  })

  test('Isolated AI Helper displays privacy notice and public FAQs when disabled', async ({ page }) => {
    await login(page, 'resident@rentease.local')
    await page.getByRole('link', { name: 'AI Helper' }).click()
    await expect(page.getByText(/never accesses resident, document, policy, billing, or payment records/i)).toBeVisible()
    await expect(page.getByText(/AI_ENABLED=false/i)).toBeVisible()
    await expect(page.getByText(/What is an Occupancy in RentEase\?/i)).toBeVisible()
    await logout(page)
  })
})
