package com.shelfie.catalog;

import com.sun.net.httpserver.HttpServer;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;

final class ProviderHttpServer implements AutoCloseable {

  interface Responder {
    String respond(String path, String query) throws Exception;
  }

  private final HttpServer server;
  private volatile String lastUserAgent;

  ProviderHttpServer(Responder responder) throws IOException {
    server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
    server.createContext(
        "/",
        exchange -> {
          try {
            lastUserAgent = exchange.getRequestHeaders().getFirst("User-Agent");
            String body =
                responder.respond(
                    exchange.getRequestURI().getPath(), exchange.getRequestURI().getQuery());
            byte[] bytes = body.getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(200, bytes.length);
            exchange.getResponseBody().write(bytes);
          } catch (Exception exception) {
            byte[] bytes =
                ("{\"error\":\"" + exception.getMessage() + "\"}").getBytes(StandardCharsets.UTF_8);
            exchange.sendResponseHeaders(500, bytes.length);
            exchange.getResponseBody().write(bytes);
          } finally {
            exchange.close();
          }
        });
    server.start();
  }

  String baseUrl() {
    return "http://127.0.0.1:" + server.getAddress().getPort();
  }

  String lastUserAgent() {
    return lastUserAgent;
  }

  @Override
  public void close() {
    server.stop(0);
  }
}
