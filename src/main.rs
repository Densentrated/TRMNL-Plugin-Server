use actix_web::{App, HttpServer, web};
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

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    // Load environment variables from .env file
    dotenv().ok();

    // Get configuration from environment variables with defaults
    let host = env::var("HOST").unwrap_or_else(|_| "127.0.0.1".to_string());
    let port = env::var("PORT").unwrap_or_else(|_| "8080".to_string());
    let bind_address = format!("{}:{}", host, port);

    // run the poller
    let cache: tasks::poller::Cache = Arc::new(RwLock::new(tasks::poller::CacheStruct::default()));
    let (shutdown_tx, shutdown_rx) = watch::channel(false);
    let cache_for_server = cache.clone();
    let cache_for_poller = cache.clone();
    let poller_handle = tokio::spawn(async move {
        run_poller(cache_for_poller, shutdown_rx, Duration::from_secs(15)).await;
    });

    // run the server
    println!("Starting Actix Web Server on http://{}", bind_address);
    let server_result = HttpServer::new(move || {
        App::new()
            .app_data(web::Data::new(cache_for_server.clone()))
            .route("/viet-learn-lang", web::get().to(viet_learn_lang_handler))
    })
    .bind(&bind_address)?
    .run()
    .await;

    // Signal shutdown to poller
    let _ = shutdown_tx.send(true);
    let _ = poller_handle.await;

    server_result
}
