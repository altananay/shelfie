package com.shelfie.shared.web;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/** The API accepts small JSON documents; 32 KB is the hard ceiling (docs/security.md). */
@Component
public class RequestSizeLimitFilter extends OncePerRequestFilter {

  static final long MAX_BYTES = 32 * 1024;

  @Override
  protected void doFilterInternal(
      HttpServletRequest request, HttpServletResponse response, FilterChain filterChain)
      throws ServletException, IOException {
    if (request.getContentLengthLong() > MAX_BYTES) {
      response.setStatus(413);
      response.setContentType("application/problem+json");
      response
          .getWriter()
          .write(
              "{\"type\":\"about:blank\",\"title\":\"Payload Too Large\",\"status\":413,"
                  + "\"code\":\"PAYLOAD_TOO_LARGE\"}");
      return;
    }
    filterChain.doFilter(request, response);
  }
}
