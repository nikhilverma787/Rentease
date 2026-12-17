import React, { createContext, useContext } from 'react'
import { rootStore, RootStore } from '../../stores/RootStore'

const StoreContext = createContext<RootStore>(rootStore)

export const StoreProvider: React.FC<{ store?: RootStore; children: React.ReactNode }> = ({
  store = rootStore,
  children,
}) => <StoreContext.Provider value={store}>{children}</StoreContext.Provider>

// eslint-disable-next-line react-refresh/only-export-components
export function useStores(): RootStore {
  return useContext(StoreContext)
}
