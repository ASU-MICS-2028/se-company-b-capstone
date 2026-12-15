import { BrowserRouter } from 'react-router'
import { AppRoutes } from './app/AppRoutes'
import { AuthProvider } from './features/auth/AuthProvider'
import { I18nProvider } from './i18n/I18nProvider'

export default function App() {
  return (
    <I18nProvider>
      <AuthProvider>
        <BrowserRouter>
          <AppRoutes />
        </BrowserRouter>
      </AuthProvider>
    </I18nProvider>
  )
}
