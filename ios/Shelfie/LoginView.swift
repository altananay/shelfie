import SwiftUI

struct LoginView: View {
  let viewModel: AuthViewModel

  @State private var identifier = ""
  @State private var password = ""
  @State private var identifierError: String?
  @State private var passwordError: String?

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
            contentType: .username,
            error: identifierError
          )

          AuthPasswordField(
            label: "Parola",
            text: $password,
            error: passwordError
          )

          if let message = viewModel.error?.message {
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
    identifierError = nil
    passwordError = nil

    let normalizedIdentifier = identifier.trimmingCharacters(in: .whitespacesAndNewlines)
    if normalizedIdentifier.isEmpty {
      identifierError = "E-posta veya kullanıcı adı gerekli."
    }
    if password.isEmpty {
      passwordError = "Parola gerekli."
    }
    guard identifierError == nil, passwordError == nil else { return }

    Task {
      await viewModel.login(identifier: normalizedIdentifier, password: password)
    }
  }
}
