import SwiftUI

struct SetupView: View {
  let viewModel: AuthViewModel

  @State private var email = ""
  @State private var username = ""
  @State private var password = ""
  @State private var confirmation = ""
  @State private var localError: String?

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
            keyboard: .emailAddress
          )

          AuthTextField(
            label: "Kullanıcı adı",
            placeholder: "kullanıcı adın",
            text: $username,
            contentType: .username
          )

          AuthPasswordField(
            label: "Şifre",
            text: $password,
            contentType: .newPassword
          )

          Text("En az 8 karakter.")
            .font(AuthTheme.small)
            .foregroundStyle(AuthTheme.secondary)

          AuthPasswordField(
            label: "Şifre tekrar",
            text: $confirmation,
            contentType: .newPassword
          )

          if let message = localError ?? viewModel.error?.message {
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
    localError = nil
    let normalizedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
    if email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      || normalizedUsername.isEmpty
      || password.isEmpty
    {
      localError = "Tüm alanları doldurun."
      return
    }
    guard password == confirmation else {
      localError = "Parolalar eşleşmiyor."
      return
    }
    Task {
      await viewModel.setup(email: email, username: normalizedUsername, password: password)
    }
  }
}
