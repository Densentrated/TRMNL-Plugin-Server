use actix_web::{App, HttpServer, web};
use dotenv::dotenv;
use std::env;

mod routes;

use routes::viet_lang_learn::viet_learn_lang;

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    // Load environment variables from .env file
    dotenv().ok();

    // Get configuration from environment variables with defaults
    let host = env::var("HOST").unwrap_or_else(|_| "127.0.0.1".to_string());
    let port = env::var("PORT").unwrap_or_else(|_| "8080".to_string());
    let bind_address = format!("{}:{}", host, port);

    println!("Starting Actix Web Server on http://{}", bind_address);

    HttpServer::new(|| App::new().route("/viet-learn-lang", web::get().to(viet_learn_lang)))
        .bind(&bind_address)?
        .run()
        .await
}
