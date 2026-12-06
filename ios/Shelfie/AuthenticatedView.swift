import ShelfieKit
import SwiftUI

struct AuthenticatedView: View {
  let account: Account
  let viewModel: AuthViewModel

  @State private var confirmDelete = false
  @State private var selectedTab: AppTab = .library
  @State private var libraryViewModel: LibraryViewModel
  @State private var searchViewModel: SearchViewModel
  @State private var listsViewModel: ListsViewModel
  @State private var rankedListViewModel: RankedListViewModel

  private enum AppTab: Hashable {
    case library
    case search
    case lists
    case ranked
  }

  init(account: Account, viewModel: AuthViewModel) {
    self.account = account
    self.viewModel = viewModel
    let token = viewModel.currentAccessToken ?? ""
    let refresh: @MainActor () async -> String? = { await viewModel.refreshedAccessToken() }
    _libraryViewModel = State(
      initialValue: LibraryViewModel(client: CatalogClient(), accessToken: token, refresh: refresh))
    _searchViewModel = State(
      initialValue: SearchViewModel(client: CatalogClient(), accessToken: token, refresh: refresh))
    _listsViewModel = State(
      initialValue: ListsViewModel(client: CatalogClient(), accessToken: token, refresh: refresh))
    _rankedListViewModel = State(
      initialValue: RankedListViewModel(client: CatalogClient(), accessToken: token, refresh: refresh))
  }

  var body: some View {
    VStack(spacing: 0) {
      accountBar
      Rectangle()
        .fill(AuthTheme.divider)
        .frame(height: 1)

      TabView(selection: $selectedTab) {
        LibraryView(viewModel: libraryViewModel) {
          selectedTab = .search
        }
        .tabItem {
          Label("Kütüphane", systemImage: "rectangle.stack")
        }
        .tag(AppTab.library)

        SearchView(viewModel: searchViewModel) {
          await libraryViewModel.load()
        }
        .tabItem {
          Label("Ara", systemImage: "magnifyingglass")
        }
        .tag(AppTab.search)

        ListsView(viewModel: listsViewModel)
          .tabItem {
            Label("Listeler", systemImage: "line.3.horizontal")
          }
          .tag(AppTab.lists)

        RankedListsView(viewModel: rankedListViewModel)
          .tabItem {
            Label("En İyiler", systemImage: "star")
          }
          .tag(AppTab.ranked)
      }
      .tint(AuthTheme.accent)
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
