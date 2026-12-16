import React, { useEffect } from 'react'
import { StoreProvider, useStores } from './providers/StoreProvider'
import { AppRouter } from './router'

const Bootstrapper: React.FC = () => {
  const { authStore } = useStores()

  useEffect(() => {
    void authStore.bootstrap()
  }, [authStore])

  return <AppRouter />
}

export const App: React.FC = () => (
  <StoreProvider>
    <Bootstrapper />
  </StoreProvider>
)

export default App
