import ShelfieKit
import SwiftUI

struct RankedListsView: View {
  let viewModel: RankedListViewModel

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 3) {
          Text("EN İYİLER")
            .font(.caption.weight(.semibold))
            .foregroundStyle(AuthTheme.secondary)
          Text(viewModel.title)
            .font(AuthTheme.title)
            .foregroundStyle(AuthTheme.ink)
          Text("Elle sıralama · tutup sürükle")
            .font(AuthTheme.small)
            .foregroundStyle(AuthTheme.secondary)
        }
        Spacer()
        Button {
          Task { await viewModel.saveOrder() }
        } label: {
          if viewModel.isSaving {
            ProgressView().tint(.white)
          } else {
            Text("Bitti")
              .font(.subheadline.weight(.semibold))
          }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(AuthTheme.accent, in: Capsule())
        .buttonStyle(.plain)
        .disabled(viewModel.isSaving || viewModel.isMutating || viewModel.isLoading || viewModel.entries.isEmpty)
        .accessibilityLabel("Sırayı kaydet")
      }
      .padding(.top, 18)

      typePicker

      if viewModel.isLoading && viewModel.entries.isEmpty {
        ProgressView("Yükleniyor…")
          .tint(AuthTheme.accent)
          .frame(maxWidth: .infinity)
          .padding(.top, 30)
      } else if let error = viewModel.error, viewModel.entries.isEmpty {
        AuthErrorText(message: error.message)
          .padding(.top, 10)
      } else if viewModel.entries.isEmpty {
        Text("Bu türde henüz En İyiler kaydı yok.\nBir kayıt detayından En İyiler’e ekle.")
          .font(AuthTheme.small)
          .foregroundStyle(AuthTheme.secondary)
          .padding(.top, 18)
      } else {
        rankedList
      }

      if let error = viewModel.error, !viewModel.entries.isEmpty {
        AuthErrorText(message: error.message)
      }
    }
    .padding(.horizontal, 20)
    .padding(.bottom, 8)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(AuthTheme.background.ignoresSafeArea())
    .onAppear { Task { await viewModel.load() } }
  }

  private var typePicker: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        ForEach(MediaType.allCases, id: \.self) { type in
          let selected = viewModel.selectedType == type
          Button(type.label) {
            Task { await viewModel.select(type) }
          }
          .font(.subheadline.weight(.semibold))
          .padding(.horizontal, 14)
          .padding(.vertical, 9)
          .foregroundStyle(selected ? .white : AuthTheme.ink)
          .background(selected ? AuthTheme.ink : AuthTheme.field, in: Capsule())
          .buttonStyle(.plain)
          .accessibilityAddTraits(selected ? .isSelected : [])
          .disabled(viewModel.isMutating || viewModel.isSaving || viewModel.isLoading)
        }
      }
    }
  }

  private var rankedList: some View {
    List {
      ForEach(Array(viewModel.entries.enumerated()), id: \.element.id) { index, entry in
        HStack(spacing: 10) {
          Text("\(index + 1)")
            .font(.headline.weight(.bold))
            .foregroundStyle(AuthTheme.secondary)
            .frame(width: 26, alignment: .trailing)
          CatalogArtwork(
            title: entry.item.title,
            mediaType: entry.item.mediaType,
            coverUrl: entry.item.coverUrl)
          VStack(alignment: .leading, spacing: 3) {
            Text(entry.item.title)
              .font(.headline)
              .foregroundStyle(AuthTheme.ink)
              .lineLimit(2)
            Text(entry.item.mediaType.label)
              .font(AuthTheme.small)
              .foregroundStyle(AuthTheme.secondary)
          }
        }
        .padding(.vertical, 5)
        .listRowBackground(AuthTheme.background)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(index + 1). \(entry.item.title), \(entry.item.mediaType.label)")
        .accessibilityAction(named: "Yukarı taşı") {
          guard index > 0 else { return }
          viewModel.move(from: IndexSet(integer: index), to: index - 1)
        }
        .accessibilityAction(named: "Aşağı taşı") {
          guard index < viewModel.entries.count - 1 else { return }
          viewModel.move(from: IndexSet(integer: index), to: index + 2)
        }
        .accessibilityAction(named: "Sil") {
          Task { await viewModel.remove(at: IndexSet(integer: index)) }
        }
      }
      .onMove { source, destination in
        viewModel.move(from: source, to: destination)
      }
      .onDelete { offsets in
        Task { await viewModel.remove(at: offsets) }
      }
    }
    .listStyle(.plain)
    .scrollContentBackground(.hidden)
    .disabled(viewModel.isSaving || viewModel.isMutating || viewModel.isLoading)
    .environment(\.editMode, .constant(.active))
    .accessibilityLabel("En İyiler sıralı listesi")
  }
}
