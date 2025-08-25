# Test Documentation

This document describes the test suite for the chans_trmnl_server, focusing on the `/metrics` endpoint tests.

## Overview

The test suite ensures that the Prometheus metrics endpoint (`/metrics`) works correctly with the Actix Web server. The tests are located in `tests/endpoint-tests.rs` and use the `actix-web` testing framework.

## Test Structure

### Dependencies
- `actix-web` with test utilities
- `actix-web-prom` for Prometheus metrics middleware
- Standard Rust testing framework

### Test Setup
Each test creates a minimal Actix Web application with:
- Prometheus metrics middleware configured to expose metrics at `/metrics`
- A simple health check endpoint at `/health` for generating test traffic
- Test service initialization using `test::init_service()`

## Test Cases

### 1. `test_metrics_endpoint_exists`
**Purpose**: Verifies that the `/metrics` endpoint exists and returns a 200 OK status.
**What it tests**: Basic endpoint availability.

### 2. `test_metrics_endpoint_returns_content`
**Purpose**: Ensures the metrics endpoint returns valid UTF-8 content.
**What it tests**: Response content validity (may be empty initially).

### 3. `test_metrics_after_health_request`
**Purpose**: Tests metrics collection after making requests to other endpoints.
**What it tests**: 
- Makes a request to `/health` to generate metrics
- Verifies metrics endpoint still responds correctly
- Checks that response is valid UTF-8

### 4. `test_metrics_content_type`
**Purpose**: Verifies that the metrics endpoint sets appropriate HTTP headers.
**What it tests**: Presence of `content-type` header in response.

### 5. `test_metrics_multiple_requests`
**Purpose**: Tests metrics collection after multiple requests.
**What it tests**:
- Makes multiple requests to generate metrics data
- Verifies metrics endpoint responds correctly
- Ensures response is not empty

### 6. `test_health_endpoint_works_with_metrics`
**Purpose**: Ensures other endpoints work correctly when metrics middleware is enabled.
**What it tests**: Health endpoint functionality with metrics middleware active.

### 7. `test_metrics_post_method`
**Purpose**: Tests how the metrics endpoint handles different HTTP methods.
**What it tests**: POST requests to `/metrics` (expects 200, 404, or 405 status codes).

### 8. `test_metrics_prometheus_format`
**Purpose**: Verifies metrics response format when data is present.
**What it tests**:
- Generates metrics through multiple requests
- Checks for Prometheus-style format indicators (if content exists)

### 9. `test_metrics_endpoint_different_paths`
**Purpose**: Ensures metrics are only available at the correct path.
**What it tests**:
- Wrong path (`/metrics-wrong`) returns 404
- Correct path (`/metrics`) returns 200

### 10. `test_metrics_concurrent_requests`
**Purpose**: Tests metrics endpoint under multiple sequential requests.
**What it tests**: Multiple requests to `/metrics` endpoint in sequence.

## Running Tests

### Run all tests:
```bash
cargo test
```

### Run only the metrics endpoint tests:
```bash
cargo test --test endpoint-tests
```

### Run with output:
```bash
cargo test -- --nocapture
```

## Expected Behavior

### Successful Tests
All tests should pass, indicating that:
- The `/metrics` endpoint is properly configured
- Prometheus middleware is working correctly
- The endpoint responds to HTTP requests appropriately
- Metrics collection doesn't interfere with other endpoints

### Common Issues
1. **Empty Metrics Response**: The metrics endpoint may return empty content initially, which is normal.
2. **HTTP Method Support**: Only GET requests are guaranteed to work; other methods may return 404 or 405.
3. **Content Type**: The response should have appropriate headers set by the Prometheus middleware.

## Integration with Main Application

These tests use a simplified version of the main application setup:
- Creates the same Prometheus middleware configuration
- Uses a basic health endpoint similar to the main app
- Tests the same `/metrics` endpoint path used in production

The tests ensure that the metrics functionality integrated into `src/main.rs` works correctly without requiring the full application stack (database, complex routing, etc.).

## Notes

- Tests are designed to be deterministic and don't rely on external dependencies
- Each test creates its own isolated application instance
- Tests verify both positive cases (correct behavior) and edge cases (wrong paths, different HTTP methods)
- The test suite is compatible with CI/CD pipelines and automated testing environments