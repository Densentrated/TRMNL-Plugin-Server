use actix_web::{App, HttpResponse, HttpServer, web};
use actix_web_prom::PrometheusMetricsBuilder;

use dotenv::dotenv;
use std::env;
use std::sync::Arc;
use tokio::sync::{RwLock, watch};
use tokio::time::Duration;

mod routes;
mod tasks;
mod util;

use routes::viet_lang_learn::viet_learn_lang_handler;
use tasks::poller::run_poller;

// Health check endpoint
async fn health() -> HttpResponse {
    HttpResponse::Ok().body("Server is healthy")
}

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    // Initialize logging
    println!("🚀 Starting Chan's Terminal Server...");

    // Load environment variables from .env file
    if dotenv().is_ok() {
        println!("✅ Loaded environment variables from .env file");
    } else {
        println!("⚠️  No .env file found, using defaults");
    }

    // Validate CSV file on startup
    println!("📄 Validating CSV data file...");
    if let Err(err) = util::csv_reader::validate_csv_file() {
        eprintln!("❌ CSV validation failed: {:#}", err);
        eprintln!("💡 Make sure the DATA_DIR environment variable points to the correct directory");
        eprintln!("💡 Expected file: DATA_DIR/viet_lang_learn.csv");
        return Err(std::io::Error::new(
            std::io::ErrorKind::NotFound,
            format!("CSV validation failed: {}", err),
        ));
    }
    println!("✅ CSV file validation successful");

    // Get configuration from environment variables with defaults
    let host = env::var("HOST").unwrap_or_else(|_| "127.0.0.1".to_string());
    let port = env::var("PORT").unwrap_or_else(|_| "8080".to_string());
    let bind_address = format!("{}:{}", host, port);

    println!("🔧 Configuration:");
    println!("   Host: {}", host);
    println!("   Port: {}", port);

    // Initialize cache and poller
    println!("📊 Initializing cache...");
    let cache: tasks::poller::Cache = Arc::new(RwLock::new(tasks::poller::CacheStruct::default()));
    let (shutdown_tx, shutdown_rx) = watch::channel(false);
    let cache_for_server = cache.clone();
    let cache_for_poller = cache.clone();

    println!("⏰ Starting background poller (updates every 5 minutes)...");
    let poller_handle = tokio::spawn(async move {
        run_poller(cache_for_poller, shutdown_rx, Duration::from_secs(300)).await;
    });

    // Setup Prometheus metrics
    println!("📈 Setting up Prometheus metrics...");
    let prometheus = match PrometheusMetricsBuilder::new("actix_api")
        .endpoint("/metrics")
        .build()
    {
        Ok(metrics) => {
            println!("✅ Prometheus metrics initialized at /metrics");
            metrics
        }
        Err(err) => {
            eprintln!("❌ Failed to create Prometheus metrics: {}", err);
            return Err(std::io::Error::new(
                std::io::ErrorKind::Other,
                format!("Prometheus setup failed: {}", err),
            ));
        }
    };

    // Start the HTTP server
    println!("🌐 Starting HTTP server on http://{}", bind_address);
    println!("📍 Available endpoints:");
    println!("   GET  /health - Health check");
    println!("   GET  /viet-learn-lang - Vietnamese learning endpoint");
    println!("   GET  /metrics - Prometheus metrics");

    let server_result = HttpServer::new(move || {
        App::new()
            .wrap(prometheus.clone())
            .service(web::resource("/health").to(health))
            .app_data(web::Data::new(cache_for_server.clone()))
            .route("/viet-learn-lang", web::get().to(viet_learn_lang_handler))
    })
    .bind(&bind_address)
    .map_err(|err| {
        eprintln!("❌ Failed to bind to address {}: {}", bind_address, err);
        err
    })?
    .run()
    .await;

    // Cleanup: Signal shutdown to poller
    println!("🛑 Shutting down server...");
    if let Err(err) = shutdown_tx.send(true) {
        eprintln!("⚠️  Failed to send shutdown signal: {}", err);
    }

    // Wait for poller to finish
    match poller_handle.await {
        Ok(_) => println!("✅ Poller task completed"),
        Err(err) => eprintln!("⚠️  Poller task failed: {}", err),
    }

    match server_result {
        Ok(_) => {
            println!("✅ Server shut down cleanly");
            Ok(())
        }
        Err(err) => {
            eprintln!("❌ Server error: {}", err);
            Err(err)
        }
    }
}
