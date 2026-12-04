package com.shelfie.shared.parameters;

import java.util.Optional;
import org.springframework.stereotype.Service;

@Service
public class ParameterService {

  private final ParameterRepository repository;

  public ParameterService(ParameterRepository repository) {
    this.repository = repository;
  }

  /** Reads the current value on every call; no cache, so DB updates are picked up immediately. */
  public Optional<String> value(String name) {
    return repository.findValue(name).map(String::trim).filter(value -> !value.isBlank());
  }
}
