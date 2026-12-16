import { makeAutoObservable } from 'mobx'
import type { AuthStore } from '../auth/AuthStore'

export class PropertyStore {
  selectedPropertyId: number | null = null
  selectedOccupancyId: number | null = null
  private authStore: AuthStore

  constructor(authStore: AuthStore) {
    this.authStore = authStore
    makeAutoObservable(this)
  }

  get activePropertyId(): number | null {
    const list = this.authStore.properties
    if (this.selectedPropertyId && list.some((p) => p.id === this.selectedPropertyId)) {
      return this.selectedPropertyId
    }
    return list.length > 0 ? list[0].id : null
  }

  get activeOccupancyId(): number | null {
    const list = this.authStore.properties
    if (this.selectedOccupancyId && list.some((p) => p.occupancy_id === this.selectedOccupancyId)) {
      return this.selectedOccupancyId
    }
    const active = list.find((p) => p.occupancy_status === 'active') || list[0]
    return active?.occupancy_id ?? null
  }

  get activePropertyName(): string {
    const id = this.activePropertyId
    return this.authStore.properties.find((p) => p.id === id)?.name || 'Select Property'
  }

  selectProperty(propertyId: number) {
    this.selectedPropertyId = propertyId
  }

  selectOccupancy(occupancyId: number) {
    this.selectedOccupancyId = occupancyId
  }
}
