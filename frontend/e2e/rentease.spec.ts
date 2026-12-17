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

test.describe('RentEase End-to-End Scenarios & Edge Cases', () => {
  test('Auth edge cases: validation, bad credentials, forgot/reset password, and suspended account lock', async ({ page }) => {
    const stamp = Date.now()
    const suspendedEmail = `susp-${stamp}@test.local`

    // Empty form validation
    await page.goto('/login')
    await page.getByRole('button', { name: /sign in/i }).click()
    await expect(page.getByText(/enter a valid email address/i)).toBeVisible()
    await expect(page.getByText(/password is required/i)).toBeVisible()

    // Wrong password error
    await page.getByLabel('Email').fill('admin@rentease.local')
    await page.getByLabel('Password').fill('WrongPass@999')
    await page.getByRole('button', { name: /sign in/i }).click()
    await expect(page.getByRole('alert')).toContainText(/invalid email or password/i)

    // Forgot password generic confirmation & invalid reset token
    await page.getByRole('link', { name: /forgot password/i }).click()
    await page.getByLabel('Email').fill('nonexistent@test.local')
    await page.getByRole('button', { name: /send reset link/i }).click()
    await expect(page.getByText(/reset instructions have been sent/i)).toBeVisible()

    await page.goto('/reset-password?token=invalid-expired-token')
    await page.getByLabel(/new password/i).fill('NewPassword@123')
    await page.getByRole('button', { name: 'Reset Password' }).click()
    await expect(page.getByRole('alert')).toContainText(/invalid or has expired/i)

    // Super Admin creates a user, suspends them, verifies login is blocked, then reactivates
    await login(page, 'superadmin@rentease.local')
    await expect(page.getByText('Platform Overview')).toBeVisible()

    await page.getByRole('link', { name: 'Property Admins' }).click()
    await page.getByRole('button', { name: /\+ new property admin/i }).click()
    await page.getByLabel('Full Name').fill(`Suspendable ${stamp}`)
    await page.getByLabel('Email').fill(suspendedEmail)
    await page.getByLabel(/Initial Password/i).fill('RentEase@123')
    await page.getByRole('dialog').getByRole('button', { name: 'Create' }).click()
    await expect(page.getByText(suspendedEmail)).toBeVisible()

    await page.getByRole('link', { name: 'User Management' }).click()
    const userRow = page.locator('tr', { hasText: suspendedEmail })
    await userRow.getByRole('button', { name: 'Suspend' }).click()
    await expect(userRow.getByText('suspended')).toBeVisible()
    await logout(page)

    // Suspended login fails
    await login(page, suspendedEmail)
    await expect(page.getByRole('alert')).toContainText(/suspended/i)

    // Reactivate & confirm login succeeds
    await login(page, 'superadmin@rentease.local')
    await page.getByRole('link', { name: 'User Management' }).click()
    await page.locator('tr', { hasText: suspendedEmail }).getByRole('button', { name: 'Reactivate' }).click()
    await expect(page.locator('tr', { hasText: suspendedEmail }).getByText('active')).toBeVisible()
    await logout(page)

    await login(page, suspendedEmail)
    await expect(page.getByText(/no active property assigned/i)).toBeVisible()
    await logout(page)
  })

  test('Invitation token acceptance edge case (invalid token + valid resident activation)', async ({ page }) => {
    const stamp = Date.now()
    const unitNum = `INV-${stamp}`
    const invitedEmail = `invited-${stamp}@test.local`

    // Invalid invitation token rejected
    await page.goto('/accept-invitation')
    await page.getByLabel('Invitation Token').fill('bogus-token-123')
    await page.getByLabel(/Password/i).fill('RentEase@123')
    await page.getByRole('button', { name: 'Activate Account' }).click()
    await expect(page.getByRole('alert')).toContainText(/invalid or has expired/i)

    // Admin invites resident without setting a password -> token banner appears
    await login(page, 'admin@rentease.local')
    await page.getByRole('link', { name: 'Buildings & Units' }).click()
    await page.getByRole('button', { name: /\+ add unit/i }).click()
    await page.getByLabel('Unit Number / Name').fill(unitNum)
    await page.getByRole('button', { name: 'Create Unit' }).click()

    await page.locator('tr', { hasText: unitNum }).getByRole('button', { name: 'Assign Household' }).click()
    await page.getByLabel('Primary Resident Name').fill(`Invited ${stamp}`)
    await page.getByLabel('Primary Resident Email').fill(invitedEmail)
    await page.getByRole('dialog').getByRole('button', { name: 'Assign Household' }).click()

    const banner = page.locator('.alert-info')
    await expect(banner).toContainText(`Resident invitation token for ${invitedEmail}:`)
    const bannerText = await banner.innerText()
    const token = bannerText.split(': ').pop()!.trim()
    await logout(page)

    // Resident activates via invitation token and lands directly on Resident Dashboard
    await page.goto(`/accept-invitation?token=${encodeURIComponent(token)}`)
    await page.getByLabel(/Password/i).fill('Activated@123')
    await page.getByRole('button', { name: 'Activate Account' }).click()
    await expect(page.getByText(new RegExp(`Welcome home — Unit ${unitNum}`))).toBeVisible()
    await logout(page)
  })

  test('Role-based sign-in, property switcher, route guards, and cross-tenant API rejection', async ({ page }) => {
    await login(page, 'superadmin@rentease.local')
    await expect(page.getByText('Platform Overview')).toBeVisible()
    await page.goto('/property')
    await expect(page).toHaveURL(/\/admin/)
    await logout(page)

    await login(page, 'admin@rentease.local')
    await expect(page.getByText(/Green Residency Dashboard/i)).toBeVisible()
    await page.locator('#property-switcher').selectOption({ label: 'Sunrise Apartments (SUNRISE-APT)' })
    await expect(page.getByText(/Sunrise Apartments Dashboard/i)).toBeVisible()

    // Forged property ID header for an unassigned property must return 403 Forbidden
    const forgedStatus = await page.evaluate(async () => {
      const res = await fetch('/api/v1/units', {
        credentials: 'include',
        headers: { 'X-Property-Id': '999999' },
      })
      return res.status
    })
    expect(forgedStatus).toBe(403)
    await logout(page)

    await login(page, 'resident@rentease.local')
    await expect(page.getByText(/Welcome home/i)).toBeVisible()
    await page.goto('/admin')
    await expect(page).toHaveURL(/\/resident/)
    await logout(page)
  })

  test('Document edge cases: invalid file blocked, resubmission request, v2 upload preserves v1 history, requirement archive', async ({ page }) => {
    const stamp = Date.now()
    const unitNum = `DOC-${stamp}`
    const residentEmail = `docres-${stamp}@test.local`
    const reqName = `Passport ${stamp}`

    await login(page, 'admin@rentease.local')
    await page.getByRole('link', { name: 'Buildings & Units' }).click()
    await page.getByRole('button', { name: /\+ add unit/i }).click()
    await page.getByLabel('Unit Number / Name').fill(unitNum)
    await page.getByRole('button', { name: 'Create Unit' }).click()

    await page.locator('tr', { hasText: unitNum }).getByRole('button', { name: 'Assign Household' }).click()
    await page.getByLabel('Primary Resident Name').fill(`Doc Resident ${stamp}`)
    await page.getByLabel('Primary Resident Email').fill(residentEmail)
    await page.getByLabel(/Initial Password/i).fill('RentEase@123')
    await page.getByRole('dialog').getByRole('button', { name: 'Assign Household' }).click()

    await page.getByRole('link', { name: 'Doc Requirements' }).click()
    await page.getByRole('button', { name: /\+ new requirement/i }).click()
    await page.getByLabel('Document Name').fill(reqName)
    await page.getByRole('button', { name: 'Create Requirement' }).click()
    await expect(page.getByText(reqName)).toBeVisible()
    await logout(page)

    // Resident tries uploading an executable -> rejected by server signature check
    await login(page, residentEmail)
    await page.getByRole('link', { name: 'My Documents' }).click()
    const docRow = page.locator('tr', { hasText: reqName })
    await docRow.getByRole('button', { name: /upload document/i }).click()
    await page.locator('#doc-file').setInputFiles({
      name: 'payload.exe',
      mimeType: 'application/octet-stream',
      buffer: Buffer.from('MZ\x90\x00\x03\x00\x00\x00'),
    })
    await page.getByRole('dialog').getByRole('button', { name: 'Upload' }).click()
    await expect(page.getByRole('alert')).toContainText(/not allowed/i)

    // Upload valid v1 PDF
    await page.locator('#doc-file').setInputFiles({
      name: 'passport_v1.pdf',
      mimeType: 'application/pdf',
      buffer: Buffer.from('%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\n%%EOF\n'),
    })
    await page.getByRole('dialog').getByRole('button', { name: 'Upload' }).click()
    await expect(docRow.getByText('submitted')).toBeVisible()
    await logout(page)

    // Admin requests resubmission with reason
    await login(page, 'admin@rentease.local')
    await page.getByRole('link', { name: 'Document Review' }).click()
    const revRow = page.locator('tr', { hasText: unitNum }).filter({ hasText: reqName })
    await revRow.getByRole('button', { name: 'Request Resubmission' }).click()
    await page.getByLabel('Reason').fill('Corner cut off in scan')
    await page.getByRole('button', { name: 'Submit Decision' }).click()
    await expect(revRow.getByText('resubmission required')).toBeVisible()
    await logout(page)

    // Resident sees rejection note and uploads v2
    await login(page, residentEmail)
    await page.getByRole('link', { name: 'My Documents' }).click()
    await expect(docRow.getByText(/Corner cut off in scan/i)).toBeVisible()
    await docRow.getByRole('button', { name: /upload new version/i }).click()
    await page.locator('#doc-file').setInputFiles({
      name: 'passport_v2.pdf',
      mimeType: 'application/pdf',
      buffer: Buffer.from('%PDF-1.4\n1 0 obj\n<< /Type /Catalog >>\nendobj\n%%EOF\n'),
    })
    await page.getByRole('dialog').getByRole('button', { name: 'Upload' }).click()
    await expect(docRow.getByText('v2: passport_v2.pdf')).toBeVisible()
    await logout(page)

    // Admin verifies 2 versions preserved, approves v2, and archives requirement
    await login(page, 'admin@rentease.local')
    await page.getByRole('link', { name: 'Document Review' }).click()
    await expect(revRow.getByText('2 version(s) stored')).toBeVisible()
    await revRow.getByRole('button', { name: 'Approve' }).click()
    await expect(revRow.getByText('approved')).toBeVisible()

    await page.getByRole('link', { name: 'Doc Requirements' }).click()
    const reqRow = page.locator('tr', { hasText: reqName })
    await reqRow.getByRole('button', { name: 'Archive' }).click()
    await expect(reqRow.getByText('archived')).toBeVisible()
    await logout(page)
  })

  test('Billing, draft->issue, payment rejection + resubmission, partial verification, policy archive, transfer & move-out, notifications', async ({ browser }) => {
    const stamp = Date.now()
    const unit1 = `B1-${stamp}`
    const unit2 = `B2-${stamp}`
    const residentEmail = `billres-${stamp}@test.local`
    const residentName = `BillRes ${stamp}`
    const policyTitle = `Archive Policy ${stamp}`
    const badUtr = `BADUTR${stamp}`
    const partUtr1 = `UTR1-${stamp}`
    const partUtr2 = `UTR2-${stamp}`

    const adminCtx = await browser.newContext()
    const residentCtx = await browser.newContext()
    const adminPage = await adminCtx.newPage()
    const residentPage = await residentCtx.newPage()

    try {
      await login(adminPage, 'admin@rentease.local')

      // Create 2 units and assign household to unit1
      await adminPage.getByRole('link', { name: 'Buildings & Units' }).click()
      for (const u of [unit1, unit2]) {
        await adminPage.getByRole('button', { name: /\+ add unit/i }).click()
        await adminPage.getByLabel('Unit Number / Name').fill(u)
        await adminPage.getByRole('button', { name: 'Create Unit' }).click()
      }
      await adminPage.locator('tr', { hasText: unit1 }).getByRole('button', { name: 'Assign Household' }).click()
      await adminPage.getByLabel('Primary Resident Name').fill(residentName)
      await adminPage.getByLabel('Primary Resident Email').fill(residentEmail)
      await adminPage.getByLabel(/Initial Password/i).fill('RentEase@123')
      await adminPage.getByRole('dialog').getByRole('button', { name: 'Assign Household' }).click()

      // Create policy, publish, then archive
      await adminPage.getByRole('link', { name: 'Policies' }).click()
      await adminPage.getByRole('button', { name: /\+ new policy/i }).click()
      await adminPage.getByLabel('Policy Title').fill(policyTitle)
      await adminPage.getByLabel('Policy Content').fill('Policy body text')
      await adminPage.getByRole('button', { name: 'Save Draft' }).click()
      const pRow = adminPage.locator('tr', { hasText: policyTitle })
      await pRow.getByRole('button', { name: 'Publish' }).click()
      await pRow.getByRole('button', { name: 'Archive' }).click()
      await adminPage.getByRole('dialog').getByRole('button', { name: 'Archive' }).click()
      await expect(pRow.getByText('archived')).toBeVisible()

      // Create a DRAFT bill first (unchecked "Issue immediately")
      await adminPage.getByRole('link', { name: 'Bills' }).click()
      await adminPage.getByRole('button', { name: /\+ create bill/i }).click()
      await adminPage.getByLabel('Active Household / Occupancy').selectOption({ label: `Unit ${unit1} — ${residentName}` })
      await adminPage.locator('input[placeholder="Amount ₹"]').first().fill('5000')
      await adminPage.getByLabel(/Issue immediately/i).uncheck()
      await adminPage.getByRole('dialog').getByRole('button', { name: 'Create Bill' }).click()

      const draftRow = adminPage.locator('tr', { hasText: unit1 })
      await expect(draftRow.getByText('draft')).toBeVisible()

      // Resident must NOT see draft bills
      await login(residentPage, residentEmail)
      await residentPage.getByRole('link', { name: 'Bills & Payments' }).click()
      await expect(residentPage.getByText('₹5,000.00')).toHaveCount(0)

      // Admin issues the draft bill
      await adminPage.locator('tr', { hasText: unit1 }).getByRole('button', { name: 'Issue Bill' }).click()
      await expect(adminPage.locator('tr', { hasText: unit1 }).getByText('issued')).toBeVisible()

      // Resident sees bill, reads notification, submits payment that gets rejected
      await residentPage.getByRole('link', { name: 'Notifications' }).click()
      await expect(residentPage.getByText(/New Bill Issued/i)).toBeVisible()
      await residentPage.getByRole('button', { name: 'Mark All Read' }).click()

      await residentPage.getByRole('link', { name: 'Bills & Payments' }).click()
      await expect(residentPage.getByText('₹5,000.00').first()).toBeVisible()
      await residentPage.getByRole('button', { name: 'Submit Payment' }).first().click()
      await residentPage.getByLabel('Amount Paid (₹)').fill('5000')
      await residentPage.getByLabel('Transaction Reference / UTR').fill(badUtr)
      await residentPage.getByRole('button', { name: 'Submit Confirmation' }).click()
      await expect(residentPage.locator('tr', { hasText: badUtr }).getByText('submitted')).toBeVisible()

      // Admin rejects bad payment -> bill balance stays ₹5,000.00
      await adminPage.getByRole('link', { name: 'Payment Verification' }).click()
      await adminPage.locator('tr', { hasText: badUtr }).getByRole('button', { name: 'Reject' }).click()
      await adminPage.getByLabel('Rejection Reason').fill('UTR not found in bank statement')
      await adminPage.getByRole('button', { name: 'Confirm Reject' }).click()
      await expect(adminPage.locator('tr', { hasText: badUtr }).getByText('rejected')).toBeVisible()

      await adminPage.getByRole('link', { name: 'Bills' }).click()
      await expect(adminPage.locator('tr', { hasText: unit1 }).getByText('₹5,000.00').first()).toBeVisible()

      // Resident sees rejection reason and submits 2 partial payments (₹2000 + ₹3000)
      await residentPage.reload()
      await expect(residentPage.getByText('UTR not found in bank statement')).toBeVisible()

      await residentPage.getByRole('button', { name: 'Submit Payment' }).first().click()
      await residentPage.getByLabel('Amount Paid (₹)').fill('2000')
      await residentPage.getByLabel('Transaction Reference / UTR').fill(partUtr1)
      await residentPage.getByRole('button', { name: 'Submit Confirmation' }).click()

      await residentPage.getByRole('button', { name: 'Submit Payment' }).first().click()
      await residentPage.getByLabel('Amount Paid (₹)').fill('3000')
      await residentPage.getByLabel('Transaction Reference / UTR').fill(partUtr2)
      await residentPage.getByRole('button', { name: 'Submit Confirmation' }).click()

      // Admin verifies both payments -> bill transitions partially paid -> paid
      await adminPage.getByRole('link', { name: 'Payment Verification' }).click()
      await adminPage.locator('tr', { hasText: partUtr1 }).getByRole('button', { name: 'Verify' }).click()
      await expect(adminPage.locator('tr', { hasText: partUtr1 }).getByText('verified')).toBeVisible()
      await adminPage.locator('tr', { hasText: partUtr2 }).getByRole('button', { name: 'Verify' }).click()
      await expect(adminPage.locator('tr', { hasText: partUtr2 }).getByText('verified')).toBeVisible()

      await adminPage.getByRole('link', { name: 'Bills' }).click()
      const paidRow = adminPage.locator('tr', { hasText: unit1 })
      await expect(paidRow.getByText('₹0.00')).toBeVisible()
      await expect(paidRow.getByText('paid')).toBeVisible()

      // Transfer household to unit2, then close occupancy (move-out) on unit2
      await adminPage.getByRole('link', { name: 'Households & Occupancies' }).click()
      await adminPage.locator('tr', { hasText: unit1 }).getByRole('button', { name: 'Transfer Unit' }).click()
      await adminPage.getByLabel('Destination Unit').selectOption({ label: `${unit2} (flat)` })
      await adminPage.getByRole('button', { name: 'Confirm Transfer' }).click()
      await expect(adminPage.locator('tr', { hasText: unit2 }).getByText('active')).toBeVisible()

      await adminPage.locator('tr', { hasText: unit2 }).getByRole('button', { name: 'Close Occupancy' }).click()
      await adminPage.getByLabel(/Move-out Reason/i).fill('End of stay')
      await adminPage.getByRole('button', { name: 'Confirm Close Occupancy' }).click()
      await expect(adminPage.locator('tr', { hasText: unit2 }).getByText('closed')).toBeVisible()

      // Unit2 returns to available
      await adminPage.getByRole('link', { name: 'Buildings & Units' }).click()
      await expect(adminPage.locator('tr', { hasText: unit2 }).getByText('available')).toBeVisible()
    } finally {
      await adminCtx.close()
      await residentCtx.close()
    }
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
