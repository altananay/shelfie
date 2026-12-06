import ShelfieKit
import SwiftUI

struct LibraryDetailView: View {
  let viewModel: LibraryDetailViewModel
  let backTitle: String
  let onSaved: @MainActor () async -> Void

  init(
    viewModel: LibraryDetailViewModel,
    backTitle: String = "Kütüphane",
    onSaved: @escaping @MainActor () async -> Void
  ) {
    self.viewModel = viewModel
    self.backTitle = backTitle
    self.onSaved = onSaved
  }

  @Environment(\.dismiss) private var dismiss
  @FocusState private var reviewFocused: Bool
  @State private var ratingDraft = RatingDraft()
  @State private var proText = ""
  @State private var conText = ""
  @FocusState private var pointFocus: RatingPointKind?

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Button {
          dismiss()
        } label: {
          HStack(spacing: 4) {
            Image(systemName: "chevron.left")
            Text(backTitle)
          }
          .font(.subheadline.weight(.semibold))
        }
        .buttonStyle(.plain)
        .foregroundStyle(AuthTheme.accent)
        .padding(.top, 8)
        .accessibilityIdentifier("library-detail-back")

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
          rankedButton
          statusSection
          ratingSection
          reviewSection
          pointsSection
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
        Button("Bitti") {
          reviewFocused = false
          pointFocus = nil
        }
        .font(.subheadline.weight(.semibold))
      }
    }
    .task {
      await viewModel.load()
      if let rating = viewModel.rating {
        ratingDraft.set(rating)
      } else {
        ratingDraft.clear()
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

  private var rankedButton: some View {
    Button {
      Task { await viewModel.addToRanked() }
    } label: {
      Label(
        viewModel.rankedAdded ? "En İyiler’de" : "En İyiler’e ekle",
        systemImage: viewModel.rankedAdded ? "star.fill" : "star")
        .font(.subheadline.weight(.semibold))
    }
    .foregroundStyle(viewModel.rankedAdded ? AuthTheme.secondary : AuthTheme.accent)
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
    .background(AuthTheme.field, in: Capsule())
    .overlay { Capsule().stroke(AuthTheme.border, lineWidth: 1) }
    .buttonStyle(.plain)
    .disabled(viewModel.isAddingToRanked || viewModel.rankedAdded)
    .accessibilityHint("Bu kaydı türünün En İyiler listesine ekler")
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
        if ratingDraft.hasRating {
          Text(String(format: "%.1f", ratingDraft.value))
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

      Slider(
        value: Binding(
          get: { ratingDraft.value },
          set: { ratingDraft.set($0) }),
        in: 0...10,
        step: 0.5)
      .tint(AuthTheme.accent)
      .accessibilityLabel("Puan")
      .accessibilityValue(
        ratingDraft.hasRating
          ? "\(String(format: "%.1f", ratingDraft.value)) / 10"
          : "Puan verilmedi")

      if ratingDraft.hasRating {
        Button("Puanı kaldır") {
          ratingDraft.clear()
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

  private var pointsSection: some View {
    VStack(alignment: .leading, spacing: 14) {
      pointSection(.pro, text: $proText)
      pointSection(.con, text: $conText)
      Text("Artı/eksiler anında kaydedilir.")
        .font(.caption)
        .foregroundStyle(AuthTheme.secondary)
    }
  }

  private func pointSection(
    _ kind: RatingPointKind, text: Binding<String>
  ) -> some View {
    let points = viewModel.points.filter { $0.kind == kind }
    let tint = kind == .pro
      ? Color(red: 0.16, green: 0.46, blue: 0.30)
      : Color(red: 0.72, green: 0.28, blue: 0.16)
    return VStack(alignment: .leading, spacing: 8) {
      HStack {
        Label(
          kind == .pro ? "ARTILAR" : "EKSİLER",
          systemImage: kind == .pro ? "plus.circle.fill" : "minus.circle.fill")
          .font(.caption.weight(.semibold))
          .foregroundStyle(tint)
        Spacer()
        Text("\(points.count)")
          .font(.caption2)
          .foregroundStyle(AuthTheme.secondary)
      }

      if points.isEmpty {
        Text(kind == .pro ? "Henüz artı yok." : "Henüz eksi yok.")
          .font(AuthTheme.small)
          .foregroundStyle(AuthTheme.secondary)
      } else {
        ForEach(points) { point in
          HStack(alignment: .top, spacing: 8) {
            Image(systemName: kind == .pro ? "plus" : "minus")
              .font(.caption.weight(.bold))
              .foregroundStyle(tint)
              .padding(.top, 3)
            Text(point.text)
              .font(AuthTheme.body)
              .foregroundStyle(AuthTheme.ink)
              .frame(maxWidth: .infinity, alignment: .leading)
            Button {
              Task { await viewModel.deletePoint(point) }
            } label: {
              Image(systemName: "xmark")
                .font(.caption.weight(.bold))
                .foregroundStyle(AuthTheme.secondary)
                .padding(6)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isMutatingPoint)
            .accessibilityLabel("\(kind.label) maddesini sil")
          }
          .padding(.vertical, 3)
        }
      }

      HStack(spacing: 8) {
        TextField(
          kind.placeholder,
          text: Binding(
            get: { text.wrappedValue },
            set: { if $0.count <= 200 { text.wrappedValue = $0 } }))
          .focused($pointFocus, equals: kind)
          .font(AuthTheme.body)
          .padding(.horizontal, 10)
          .padding(.vertical, 9)
          .background(AuthTheme.background, in: Capsule())
          .overlay { Capsule().stroke(AuthTheme.border, lineWidth: 1) }
          .submitLabel(.done)
          .onSubmit { Task { await addPoint(kind, text: text) } }
          .accessibilityLabel(kind.placeholder)
        Button("Ekle") {
          Task { await addPoint(kind, text: text) }
        }
        .font(.caption.weight(.bold))
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(tint, in: Capsule())
        .buttonStyle(.plain)
        .disabled(
          text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || viewModel.isMutatingPoint)
        .accessibilityLabel("\(kind.label) ekle")
      }
    }
  }

  private func addPoint(_ kind: RatingPointKind, text: Binding<String>) async {
    if await viewModel.addPoint(kind: kind, text: text.wrappedValue) {
      text.wrappedValue = ""
      pointFocus = nil
    }
  }

  private var saveButton: some View {
    AuthPrimaryButton(title: "Kaydet", busy: viewModel.isSaving) {
      viewModel.rating = ratingDraft.payload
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


/// Slider/clear state is kept outside the observable view model so dragging does not mutate
/// the detail on every frame, and clearing cannot be re-raised as a 0.0 rating.
struct RatingDraft: Equatable {
  private(set) var value = 0.0
  private(set) var hasRating = false

  var payload: Double? { hasRating ? value : nil }

  mutating func set(_ newValue: Double) {
    value = newValue
    hasRating = true
  }

  mutating func clear() {
    value = 0
    hasRating = false
  }
}
