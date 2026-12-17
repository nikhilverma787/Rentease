import { makeAutoObservable } from 'mobx'

export interface ToastMessage {
  id: number
  type: 'success' | 'error' | 'info'
  message: string
}

export class UiStore {
  toasts: ToastMessage[] = []
  sidebarOpen = false
  unreadNotificationsCount = 0
  private nextId = 1

  constructor() {
    makeAutoObservable(this)
  }

  setUnreadNotificationsCount(count: number) {
    this.unreadNotificationsCount = count
  }

  toggleSidebar() {
    this.sidebarOpen = !this.sidebarOpen
  }

  closeSidebar() {
    this.sidebarOpen = false
  }

  notify(message: string, type: 'success' | 'error' | 'info' = 'info') {
    const id = this.nextId++
    this.toasts.push({ id, type, message })
    setTimeout(() => this.dismissToast(id), 4500)
  }

  dismissToast(id: number) {
    this.toasts = this.toasts.filter((t) => t.id !== id)
  }
}
