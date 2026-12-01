package com.shelfie.shared.web;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Locale;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/** Rejects declared/chunked bodies over 32 KB; content-type-less bodies are 415 later. */
@Component
public class RequestSizeLimitFilter extends OncePerRequestFilter {

  static final long MAX_BYTES = 32 * 1024;

  @Override
  protected void doFilterInternal(
      HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
      throws ServletException, IOException {
    if (hasBody(request) && isOversizedOrUnbounded(request)) {
      reject(response);
      return;
    }
    filterChain.doFilter(request, response);
  }

  private static boolean hasBody(HttpServletRequest request) {
    return switch (request.getMethod()) {
      case "GET", "HEAD", "OPTIONS", "TRACE" -> false;
      default -> true;
    };
  }

  private static boolean isOversizedOrUnbounded(HttpServletRequest request) {
    long length = request.getContentLengthLong();
    String transferEncoding = request.getHeader("Transfer-Encoding");
    boolean chunked =
        transferEncoding != null && transferEncoding.toLowerCase(Locale.ROOT).contains("chunked");
    // A missing length plus a content type is an unbounded body (HTTP/2/raw); a bodyless
    // logout/delete has neither. A missing length without a content type is treated as no body.
    boolean unboundedWithContentType = length < 0 && request.getContentType() != null;
    return length > MAX_BYTES || chunked || unboundedWithContentType;
  }

  private static void reject(HttpServletResponse response) throws IOException {
    response.setStatus(413);
    response.setContentType("application/problem+json");
    response
        .getWriter()
        .write(
            "{\"type\":\"about:blank\",\"title\":\"Payload Too Large\",\"status\":413,"
                + "\"code\":\"PAYLOAD_TOO_LARGE\"}");
  }
}
