import SwiftUI

struct SetupView: View {
  let viewModel: AuthViewModel

  @State private var email = ""
  @State private var username = ""
  @State private var password = ""
  @State private var confirmation = ""
  @State private var localError: String?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Text("Shelfie")
          .font(.largeTitle.bold())
        Text("Yerel hesabını oluştur")
          .font(.headline)
        Text("Tek bir hesap; e-posta veya kullanıcı adıyla giriş yapacaksın.")
          .foregroundStyle(.secondary)

        TextField("E-posta", text: $email)
          .textContentType(.emailAddress)
          .keyboardType(.emailAddress)
          .textInputAutocapitalization(.never)
          .autocorrectionDisabled()
          .textFieldStyle(.roundedBorder)
          .accessibilityLabel("E-posta")

        TextField("Kullanıcı adı", text: $username)
          .textInputAutocapitalization(.never)
          .autocorrectionDisabled()
          .textFieldStyle(.roundedBorder)
          .accessibilityLabel("Kullanıcı adı")

        SecureField("Parola (en az 8 karakter)", text: $password)
          .textFieldStyle(.roundedBorder)
          .accessibilityLabel("Parola")

        SecureField("Parola tekrar", text: $confirmation)
          .textFieldStyle(.roundedBorder)
          .accessibilityLabel("Parola tekrar")

        if let message = localError ?? viewModel.error?.message {
          Text(message)
            .foregroundStyle(.red)
            .accessibilityLabel("Hata: \(message)")
        }

        Button {
          submit()
        } label: {
          if viewModel.isBusy {
            ProgressView()
          } else {
            Text("Hesabı oluştur")
          }
        }
        .buttonStyle(.borderedProminent)
        .disabled(viewModel.isBusy)
        .accessibilityLabel("Hesabı oluştur")
      }
      .padding()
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
