import SwiftUI

struct LoginView: View {
  let viewModel: AuthViewModel

  @State private var identifier = ""
  @State private var password = ""
  @State private var localError: String?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Text("Shelfie")
          .font(.largeTitle.bold())
        Text("Giriş yap")
          .font(.headline)
        Text("E-posta veya kullanıcı adınla devam et.")
          .foregroundStyle(.secondary)

        TextField("E-posta veya kullanıcı adı", text: $identifier)
          .textContentType(.username)
          .textInputAutocapitalization(.never)
          .autocorrectionDisabled()
          .textFieldStyle(.roundedBorder)
          .accessibilityLabel("E-posta veya kullanıcı adı")

        SecureField("Parola", text: $password)
          .textFieldStyle(.roundedBorder)
          .accessibilityLabel("Parola")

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
            Text("Giriş yap")
          }
        }
        .buttonStyle(.borderedProminent)
        .disabled(viewModel.isBusy)
        .accessibilityLabel("Giriş yap")

        if viewModel.faceIDEnabled {
          Button("Face ID ile giriş yap") {
            Task { await viewModel.loginWithFaceID() }
          }
          .buttonStyle(.bordered)
          .disabled(viewModel.isBusy)
          .accessibilityLabel("Face ID ile giriş yap")
        }
      }
      .padding()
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
