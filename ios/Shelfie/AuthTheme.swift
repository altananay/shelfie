import SwiftUI
import UIKit

enum AuthTheme {
  static let background = Color(red: 0.969, green: 0.945, blue: 0.906)
  static let ink = Color(red: 0.118, green: 0.102, blue: 0.090)
  static let secondary = Color(red: 0.420, green: 0.388, blue: 0.353)
  static let accent = Color(red: 0.722, green: 0.259, blue: 0.059)
  static let field = Color(red: 1.000, green: 0.992, blue: 0.976)
  static let border = Color(red: 0.541, green: 0.506, blue: 0.459)
  static let divider = Color(red: 0.894, green: 0.847, blue: 0.788)
  static let error = Color(red: 0.651, green: 0.165, blue: 0.125)
  static let navy = Color(red: 0.173, green: 0.243, blue: 0.400)
  static let purple = Color(red: 0.427, green: 0.310, blue: 0.490)
  static let brown = Color(red: 0.541, green: 0.353, blue: 0.231)
  static let green = Color(red: 0.184, green: 0.431, blue: 0.322)
  static let statusSuccess = Color(red: 0.114, green: 0.349, blue: 0.243)
  static let statusWarning = Color(red: 0.529, green: 0.267, blue: 0.059)

  static let title = Font.system(.largeTitle, design: .rounded, weight: .bold)
  static let subtitle = Font.system(.title3, design: .default)
  static let label = Font.system(.caption, design: .default, weight: .bold)
  static let body = Font.body
  static let button = Font.headline
  static let small = Font.footnote
}

struct BrandMark: View {
  var body: some View {
    HStack(alignment: .bottom, spacing: 5) {
      bar(height: 42, color: AuthTheme.navy)
      bar(height: 62, color: AuthTheme.purple)
      bar(height: 38, color: AuthTheme.brown)
      bar(height: 54, color: AuthTheme.green)
    }
    .frame(height: 62, alignment: .bottom)
    .accessibilityHidden(true)
  }

  private func bar(height: CGFloat, color: Color) -> some View {
    RoundedRectangle(cornerRadius: 3)
      .fill(color)
      .frame(width: 20, height: height)
  }
}

struct AuthScreen<Content: View>: View {
  let content: Content

  init(@ViewBuilder content: () -> Content) {
    self.content = content()
  }

  var body: some View {
    ZStack {
      AuthTheme.background.ignoresSafeArea()
      ScrollView {
        content
          .frame(maxWidth: 520, alignment: .leading)
          .padding(.horizontal, 24)
          .padding(.vertical, 32)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .scrollDismissesKeyboard(.interactively)
    }
  }
}

struct AuthFieldLabel: View {
  let text: String

  var body: some View {
    Text(text.uppercased())
      .font(AuthTheme.label)
      .tracking(0.6)
      .foregroundStyle(AuthTheme.secondary)
  }
}

struct AuthTextField: View {
  let label: String
  let placeholder: String
  @Binding var text: String
  var contentType: UITextContentType?
  var keyboard: UIKeyboardType = .default
  var error: String?

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      AuthFieldLabel(text: label)
      TextField(placeholder, text: $text)
        .textContentType(contentType)
        .keyboardType(keyboard)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .font(AuthTheme.body)
        .foregroundStyle(AuthTheme.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 56)
        .background(AuthTheme.field)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
          RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(error == nil ? AuthTheme.border : AuthTheme.error, lineWidth: error == nil ? 1 : 1.5)
        }
        .accessibilityLabel(label)

      if let error {
        Text(error)
          .font(AuthTheme.small)
          .foregroundStyle(AuthTheme.error)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

struct AuthPasswordField: View {
  private enum FocusedField: Hashable {
    case secure
    case visible
  }

  let label: String
  @Binding var text: String
  var contentType: UITextContentType = .password
  var error: String?
  @State private var isVisible = false
  @FocusState private var focusedField: FocusedField?

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      AuthFieldLabel(text: label)

      HStack(spacing: 8) {
        ZStack(alignment: .leading) {
          SecureField("Parola", text: $text)
            .textContentType(contentType)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .font(AuthTheme.body)
            .foregroundStyle(AuthTheme.ink)
            .focused($focusedField, equals: .secure)
            .opacity(isVisible ? 0 : 1)
            .allowsHitTesting(!isVisible)
            .accessibilityHidden(isVisible)
            .accessibilityLabel(label)

          TextField("Parola", text: $text)
            .textContentType(contentType)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .font(AuthTheme.body)
            .foregroundStyle(AuthTheme.ink)
            .focused($focusedField, equals: .visible)
            .opacity(isVisible ? 1 : 0)
            .allowsHitTesting(isVisible)
            .accessibilityHidden(!isVisible)
            .accessibilityLabel(label)
        }

        Button {
          let hadFocus = focusedField != nil
          isVisible.toggle()
          if hadFocus {
            focusedField = isVisible ? .visible : .secure
          }
        } label: {
          Text(isVisible ? "Gizle" : "Göster")
            .font(.callout.weight(.semibold))
            .foregroundStyle(AuthTheme.accent)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
          isVisible ? "\(label) alanını gizle" : "\(label) alanını göster")
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
      .frame(minHeight: 56)
      .background(AuthTheme.field)
      .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
          .stroke(error == nil ? AuthTheme.border : AuthTheme.error, lineWidth: error == nil ? 1 : 1.5)
      }

      if let error {
        Text(error)
          .font(AuthTheme.small)
          .foregroundStyle(AuthTheme.error)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

struct AuthPrimaryButton: View {
  let title: String
  let busy: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Group {
        if busy {
          ProgressView()
            .tint(.white)
        } else {
          Text(title)
            .font(AuthTheme.button)
        }
      }
      .frame(maxWidth: .infinity, minHeight: 56)
      .fixedSize(horizontal: false, vertical: true)
    }
    .buttonStyle(.plain)
    .foregroundStyle(.white)
    .background(AuthTheme.accent, in: Capsule())
    .disabled(busy)
    .accessibilityLabel(title)
  }
}

struct AuthSecondaryButton: View {
  let title: String
  let systemImage: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Label(title, systemImage: systemImage)
        .font(AuthTheme.button)
        .frame(maxWidth: .infinity, minHeight: 52)
        .fixedSize(horizontal: false, vertical: true)
    }
    .buttonStyle(.plain)
    .foregroundStyle(AuthTheme.ink)
    .background(AuthTheme.field, in: Capsule())
    .overlay {
      Capsule().stroke(AuthTheme.border, lineWidth: 1)
    }
    .accessibilityLabel(title)
  }
}

struct AuthErrorText: View {
  let message: String

  var body: some View {
    HStack(alignment: .top, spacing: 8) {
      Image(systemName: "exclamationmark.circle.fill")
      Text(message)
        .fixedSize(horizontal: false, vertical: true)
    }
    .font(AuthTheme.small)
    .foregroundStyle(AuthTheme.error)
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Hata: \(message)")
  }
}

struct AuthLoadingView: View {
  var body: some View {
    VStack(spacing: 20) {
      BrandMark()
      ProgressView()
        .tint(AuthTheme.accent)
      Text("Yükleniyor…")
        .font(AuthTheme.body)
        .foregroundStyle(AuthTheme.secondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AuthTheme.background.ignoresSafeArea())
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Hesap durumu yükleniyor")
  }
}
