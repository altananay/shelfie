import SwiftUI

struct SetupView: View {
  let viewModel: AuthViewModel

  @State private var email = ""
  @State private var username = ""
  @State private var password = ""
  @State private var confirmation = ""
  @State private var emailError: String?
  @State private var usernameError: String?
  @State private var passwordError: String?
  @State private var confirmationError: String?

  var body: some View {
    AuthScreen {
      VStack(alignment: .leading, spacing: 24) {
        BrandMark()

        VStack(alignment: .leading, spacing: 8) {
          Text("Hesap oluştur")
            .font(AuthTheme.title)
            .foregroundStyle(AuthTheme.ink)
          Text("Film, dizi, kitap ve oyunların tek rafta.")
            .font(AuthTheme.subtitle)
            .foregroundStyle(AuthTheme.secondary)
        }

        VStack(alignment: .leading, spacing: 16) {
          AuthTextField(
            label: "E-posta",
            placeholder: "ornek@eposta.com",
            text: $email,
            contentType: .emailAddress,
            keyboard: .emailAddress,
            error: emailError
          )

          AuthTextField(
            label: "Kullanıcı adı",
            placeholder: "kullanıcı adın",
            text: $username,
            contentType: .username,
            error: usernameError
          )

          AuthPasswordField(
            label: "Parola",
            text: $password,
            contentType: .newPassword,
            error: passwordError
          )

          Text("En az 8 karakter.")
            .font(AuthTheme.small)
            .foregroundStyle(AuthTheme.secondary)

          AuthPasswordField(
            label: "Parola tekrar",
            text: $confirmation,
            contentType: .newPassword,
            error: confirmationError
          )

          if let message = viewModel.error?.message {
            AuthErrorText(message: message)
          }
        }

        AuthPrimaryButton(title: "Hesap oluştur", busy: viewModel.isBusy) {
          submit()
        }
      }
    }
  }

  private func submit() {
    emailError = nil
    usernameError = nil
    passwordError = nil
    confirmationError = nil

    let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    let normalizedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

    if normalizedEmail.isEmpty {
      emailError = "E-posta gerekli."
    } else if !Self.isValidEmail(normalizedEmail) {
      emailError = "Geçerli bir e-posta girin."
    }
    if normalizedUsername.isEmpty {
      usernameError = "Kullanıcı adı gerekli."
    } else if !Self.isValidUsername(normalizedUsername) {
      usernameError = "Kullanıcı adı 3-30 karakter; harf, rakam ve _ kullanın."
    }
    if password.isEmpty {
      passwordError = "Parola gerekli."
    } else if password.count < 8 {
      passwordError = "En az 8 karakter."
    }
    if confirmation.isEmpty {
      confirmationError = "Parola tekrarı gerekli."
    } else if password != confirmation {
      confirmationError = "Parolalar eşleşmiyor."
    }

    guard
      emailError == nil, usernameError == nil, passwordError == nil,
      confirmationError == nil
    else { return }

    Task {
      await viewModel.setup(
        email: normalizedEmail, username: normalizedUsername, password: password)
    }
  }

  private static func isValidEmail(_ value: String) -> Bool {
    value.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#, options: .regularExpression) != nil
  }

  private static func isValidUsername(_ value: String) -> Bool {
    value.range(of: #"^[a-z0-9_]{3,30}$"#, options: .regularExpression) != nil
  }
}
