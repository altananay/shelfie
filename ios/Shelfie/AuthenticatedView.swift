import ShelfieKit
import SwiftUI

struct AuthenticatedView: View {
  let account: Account
  let viewModel: AuthViewModel

  @State private var confirmDelete = false

  var body: some View {
    VStack(spacing: 0) {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          Text(account.username)
            .font(.headline)
          Text(account.email)
            .font(.caption)
            .foregroundStyle(.secondary)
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
          Image(systemName: "person.crop.circle")
            .font(.title2)
            .accessibilityLabel("Hesap menüsü")
        }
        .disabled(viewModel.isBusy)
      }
      .padding()
      Divider()
      HealthView()
    }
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
        Text(message)
          .font(.footnote)
          .padding(12)
          .background(.thinMaterial, in: Capsule())
          .padding()
          .accessibilityLabel("Hata: \(message)")
      }
    }
  }
}
