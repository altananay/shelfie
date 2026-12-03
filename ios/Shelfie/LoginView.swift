import SwiftUI

struct LoginView: View {
  let viewModel: AuthViewModel

  @State private var identifier = ""
  @State private var password = ""
  @State private var localError: String?

  var body: some View {
    AuthScreen {
      VStack(alignment: .leading, spacing: 24) {
        BrandMark()

        VStack(alignment: .leading, spacing: 8) {
          Text("Tekrar hoş geldin")
            .font(AuthTheme.title)
            .foregroundStyle(AuthTheme.ink)
          Text("Hesabına giriş yap.")
            .font(AuthTheme.subtitle)
            .foregroundStyle(AuthTheme.secondary)
        }

        VStack(alignment: .leading, spacing: 16) {
          AuthTextField(
            label: "E-posta veya kullanıcı adı",
            placeholder: "e-posta veya kullanıcı adı",
            text: $identifier,
            contentType: .username
          )

          AuthPasswordField(label: "Şifre", text: $password)

          if let message = localError ?? viewModel.error?.message {
            AuthErrorText(message: message)
          }

          AuthPrimaryButton(title: "Giriş yap", busy: viewModel.isBusy) {
            submit()
          }

          if viewModel.faceIDEnabled {
            AuthSecondaryButton(
              title: "Face ID ile giriş yap",
              systemImage: "faceid"
            ) {
              Task { await viewModel.loginWithFaceID() }
            }
            .disabled(viewModel.isBusy)
          }
        }
      }
    }
  }

  private func submit() {
    localError = nil
    if identifier.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty {
      localError = "E-posta/kullanıcı adı ve parola gerekli."
      return
    }
    Task {
      await viewModel.login(identifier: identifier, password: password)
    }
  }
}
