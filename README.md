# Chans Terminal Server

A simple Actix Web server with a Vietnamese language learning endpoint.

## Features

- Actix Web framework for high-performance HTTP server
- Single endpoint: `/viet-learn-lang`
- JSON responses
- Async/await support
- Modular route structure

## Project Structure

```
src/
├── main.rs              # Server setup and configuration
└── routes/
    ├── mod.rs           # Routes module declaration
    └── viet_lang_learn.rs   # Vietnamese language learning endpoint
```

## Dependencies

- `actix-web` - Web framework
- `tokio` - Async runtime
- `serde` - Serialization framework
- `serde_json` - JSON support

## Getting Started

### Prerequisites

- Rust (latest stable version)
- Cargo

### Installation

1. Clone the repository
2. Navigate to the project directory:
   ```bash
   cd chans_trmnl_server
   ```

3. Build the project:
   ```bash
   cargo build
   ```

### Running the Server

Start the server with:
```bash
cargo run
```

The server will start on `http://localhost:8080`

### API Endpoints

#### GET `/viet-learn-lang`

Returns information about the Vietnamese language learning endpoint.

**Response:**
```json
{
  "message": "Welcome to Vietnamese Language Learning API",
  "endpoint": "viet-learn-lang",
  "status": "active"
}
```

**Example:**
```bash
curl http://localhost:8080/viet-learn-lang
```

## Development

### Building
```bash
cargo build
```

### Running in development mode
```bash
cargo run
```

### Checking code
```bash
cargo check
```

## Code Organization

The project follows a modular structure:

- **`main.rs`**: Contains the server setup, configuration, and route registration
- **`routes/`**: Contains all route handlers organized by functionality
  - **`viet_lang_learn.rs`**: Handles the `/viet-learn-lang` endpoint

To add new endpoints, create new route modules in the `routes/` directory and register them in `main.rs`.

## License

This project is open source and available under the [MIT License](LICENSE).
