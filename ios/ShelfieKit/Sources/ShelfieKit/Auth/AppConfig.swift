import Foundation

public enum AppConfig {
  public static var apiBaseURL: URL {
    if let raw = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
      let url = URL(string: raw)
    {
      return url
    }
    return URL(string: "http://127.0.0.1:8080")!
  }
}
