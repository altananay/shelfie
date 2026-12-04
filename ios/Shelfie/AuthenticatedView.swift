import ShelfieKit
import SwiftUI

struct AuthenticatedView: View {
  let account: Account
  let viewModel: AuthViewModel

  @State private var confirmDelete = false

  var body: some View {
    VStack(spacing: 0) {
      accountBar
      Rectangle()
        .fill(AuthTheme.divider)
        .frame(height: 1)
      ScrollView {
        HealthView()
          .frame(maxWidth: .infinity)
      }
      .scrollIndicators(.hidden)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(AuthTheme.background.ignoresSafeArea())
    .alert("Hesabı sil?", isPresented: $confirmDelete) {
      Button("Vazgeç", role: .cancel) {}
      Button("Kalıcı olarak sil", role: .destructive) {
        Task { await viewModel.deleteAccount() }
      }
      .disabled(viewModel.isBusy)
    } message: {
      Text("Hesap, oturumlar ve bu hesaba bağlı veriler silinir; geri alınamaz.")
    }
    .overlay(alignment: .bottom) {
      if let message = viewModel.error?.message {
        AuthErrorText(message: message)
          .padding(12)
          .background(AuthTheme.field, in: RoundedRectangle(cornerRadius: 14))
          .padding()
      }
    }
  }

  private var accountBar: some View {
    HStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 2) {
        Text(account.username)
          .font(.headline)
          .foregroundStyle(AuthTheme.ink)
        Text(account.email)
          .font(.caption)
          .foregroundStyle(AuthTheme.secondary)
      }
      Spacer()
      Menu {
        if viewModel.faceIDEnabled {
          Button("Face ID ile girişi kapat") {
            viewModel.disableFaceID()
          }
        } else {
          Button("Face ID ile girişi aç") {
            Task { await viewModel.enableFaceID() }
          }
        }
        Button("Çıkış yap") {
          Task { await viewModel.logout() }
        }
        Button("Hesabı sil", role: .destructive) {
          confirmDelete = true
        }
      } label: {
        Image(systemName: "person.crop.circle.fill")
          .font(.system(size: 28))
          .foregroundStyle(AuthTheme.ink)
          .accessibilityLabel("Hesap menüsü")
      }
      .disabled(viewModel.isBusy)
    }
    .padding(.horizontal, 20)
    .padding(.vertical, 14)
    .background(AuthTheme.background)
  }
}
