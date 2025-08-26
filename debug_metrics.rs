use actix_web::{App, HttpResponse, HttpServer, web};
use actix_web_prom::PrometheusMetricsBuilder;

async fn health() -> HttpResponse {
    HttpResponse::Ok().body("Server is healthy")
}

async fn debug_routes() -> HttpResponse {
    HttpResponse::Ok().body("Available routes: /health, /metrics, /debug")
}

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    println!("Creating Prometheus metrics...");
    let prometheus = PrometheusMetricsBuilder::new("debug_api")
        .endpoint("/metrics")
        .build()
        .expect("Failed to create Prometheus metrics");

    println!("Prometheus metrics created successfully");
    println!("Starting debug server on http://127.0.0.1:10802");

    HttpServer::new(move || {
        println!("Configuring app...");
        let app = App::new()
            .wrap(prometheus.clone())
            .service(web::resource("/health").to(health))
            .service(web::resource("/debug").to(debug_routes));

        println!("App configured with routes: /health, /debug, /metrics (via middleware)");
        app
    })
    .bind("127.0.0.1:10802")?
    .run()
    .await
}
