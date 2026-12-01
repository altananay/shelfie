import SwiftUI

struct AuthRootView: View {
  @State private var viewModel: AuthViewModel

  init(viewModel: AuthViewModel = AuthViewModel()) {
    _viewModel = State(initialValue: viewModel)
  }

  var body: some View {
    Group {
      switch viewModel.state {
      case .loading:
        ProgressView("Yükleniyor…")
          .accessibilityLabel("Hesap durumu yükleniyor")
      case .setup:
        SetupView(viewModel: viewModel)
      case .login:
        LoginView(viewModel: viewModel)
      case .authenticated(let account):
        AuthenticatedView(account: account, viewModel: viewModel)
      }
    }
    .task { await viewModel.bootstrap() }
  }
}
