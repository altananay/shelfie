import ShelfieKit
import SwiftUI

struct LibraryDetailView: View {
  let viewModel: LibraryDetailViewModel
  let onSaved: @MainActor () async -> Void

  @Environment(\.dismiss) private var dismiss
  @FocusState private var reviewFocused: Bool
  @State private var ratingDraft = 0.0
  @State private var hasRatingDraft = false

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Button {
          dismiss()
        } label: {
          HStack(spacing: 4) {
            Image(systemName: "chevron.left")
            Text("Kütüphane")
          }
          .font(.subheadline.weight(.semibold))
        }
        .buttonStyle(.plain)
        .foregroundStyle(AuthTheme.accent)
        .padding(.top, 8)

        if viewModel.isLoading && viewModel.detail == nil {
          ProgressView("Yükleniyor…")
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
            .tint(AuthTheme.accent)
        } else if let error = viewModel.error, viewModel.detail == nil {
          AuthErrorText(message: error.message)
            .padding(.top, 20)
          Button("Yeniden dene") {
            Task { await viewModel.load() }
          }
          .buttonStyle(.borderedProminent)
          .tint(AuthTheme.accent)
        } else if let detail = viewModel.detail {
          header(detail)
          statusSection
          ratingSection
          reviewSection
          if let error = viewModel.error {
            AuthErrorText(message: error.message)
          }
          saveButton
        }
      }
      .padding(.horizontal, 20)
      .padding(.bottom, 30)
    }
    .scrollIndicators(.hidden)
    .scrollDismissesKeyboard(.interactively)
    .background(AuthTheme.background.ignoresSafeArea())
    .navigationBarBackButtonHidden(true)
    .toolbar(.hidden, for: .navigationBar)
    .toolbar {
      ToolbarItemGroup(placement: .keyboard) {
        Spacer()
        Button("Bitti") { reviewFocused = false }
          .font(.subheadline.weight(.semibold))
      }
    }
    .task {
      await viewModel.load()
      if let rating = viewModel.rating {
        ratingDraft = rating
        hasRatingDraft = true
      } else {
        ratingDraft = 0
        hasRatingDraft = false
      }
    }
  }

  private func header(_ detail: LibraryDetail) -> some View {
    HStack(alignment: .top, spacing: 14) {
      CatalogArtwork(
        title: detail.title, mediaType: detail.mediaType, coverUrl: detail.coverUrl)
      VStack(alignment: .leading, spacing: 5) {
        Text(detail.title)
          .font(AuthTheme.title)
          .foregroundStyle(AuthTheme.ink)
          .lineLimit(3)
        Text(metadata(detail))
          .font(AuthTheme.small)
          .foregroundStyle(AuthTheme.secondary)
      }
      Spacer(minLength: 0)
    }
    .padding(.top, 12)
  }

  private var statusSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("DURUM")
        .font(.caption.weight(.semibold))
        .foregroundStyle(AuthTheme.secondary)
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 6) {
          ForEach(LibraryStatus.allCases, id: \.self) { status in
            let selected = viewModel.status == status
            Button(status.label) { viewModel.status = status }
              .font(.caption.weight(.semibold))
              .padding(.horizontal, 10)
              .padding(.vertical, 8)
              .foregroundStyle(selected ? .white : AuthTheme.ink)
              .background(selected ? AuthTheme.ink : AuthTheme.field, in: Capsule())
              .buttonStyle(.plain)
              .accessibilityAddTraits(selected ? .isSelected : [])
          }
        }
      }
    }
  }

  private var ratingSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .firstTextBaseline, spacing: 4) {
        Text("PUAN")
          .font(.caption.weight(.semibold))
          .foregroundStyle(AuthTheme.secondary)
        Spacer()
        if hasRatingDraft {
          Text(String(format: "%.1f", ratingDraft))
            .font(.system(size: 34, weight: .bold, design: .rounded))
            .foregroundStyle(AuthTheme.accent)
          Text("/ 10")
            .font(AuthTheme.small)
            .foregroundStyle(AuthTheme.secondary)
        } else {
          Text("Puan verilmedi")
            .font(AuthTheme.small)
            .foregroundStyle(AuthTheme.secondary)
        }
      }

      Slider(value: $ratingDraft, in: 0...10, step: 0.5)
        .tint(AuthTheme.accent)
        .accessibilityLabel("Puan")
        .accessibilityValue(
          hasRatingDraft ? "\(String(format: "%.1f", ratingDraft)) / 10" : "Puan verilmedi")
        .onChange(of: ratingDraft) { _, _ in
          hasRatingDraft = true
        }

      if hasRatingDraft {
        Button("Puanı kaldır") {
          hasRatingDraft = false
          ratingDraft = 0
        }
        .font(AuthTheme.small)
        .foregroundStyle(AuthTheme.accent)
      }
    }
  }

  private var reviewSection: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("YORUM")
          .font(.caption.weight(.semibold))
          .foregroundStyle(AuthTheme.secondary)
        Spacer()
        Text("\(viewModel.review.count)/2000")
          .font(.caption2)
          .foregroundStyle(AuthTheme.secondary)
      }
      TextEditor(text: Binding(
        get: { viewModel.review },
        set: {
          if $0.count <= 2000 { viewModel.review = $0 }
        }))
        .focused($reviewFocused)
        .font(AuthTheme.body)
        .foregroundStyle(AuthTheme.ink)
        .scrollContentBackground(.hidden)
        .padding(8)
        .frame(minHeight: 120)
        .background(AuthTheme.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
          RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(AuthTheme.border, lineWidth: 1)
        }
        .accessibilityLabel("Yorum")
    }
  }

  private var saveButton: some View {
    AuthPrimaryButton(title: "Kaydet", busy: viewModel.isSaving) {
      viewModel.rating = hasRatingDraft ? ratingDraft : nil
      Task {
        if await viewModel.save() {
          await onSaved()
          dismiss()
        }
      }
    }
    .padding(.top, 4)
  }

  private func metadata(_ detail: LibraryDetail) -> String {
    [detail.mediaType.label, detail.year.map(String.init), detail.creator]
      .compactMap { $0 }
      .joined(separator: " · ")
  }
}
