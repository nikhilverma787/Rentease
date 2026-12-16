import { configureApiClient } from '../api/client'
import { AuthStore } from './auth/AuthStore'
import { PropertyStore } from './property/PropertyStore'
import { UiStore } from './ui/UiStore'

export class RootStore {
  authStore: AuthStore
  propertyStore: PropertyStore
  uiStore: UiStore

  constructor() {
    this.authStore = new AuthStore()
    this.propertyStore = new PropertyStore(this.authStore)
    this.uiStore = new UiStore()

    configureApiClient(
      () => ({
        csrfToken: this.authStore.csrfToken,
        propertyId: this.authStore.user?.role === 'property_admin' ? this.propertyStore.activePropertyId : null,
        occupancyId: this.authStore.user?.role === 'primary_resident' ? this.propertyStore.activeOccupancyId : null,
      }),
      (token) => {
        this.authStore.setCsrfToken(token)
      },
    )
  }
}

export const rootStore = new RootStore()
