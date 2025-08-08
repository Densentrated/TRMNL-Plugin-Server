use actix_web::{App, HttpServer, web};

mod routes;

use routes::viet_lang_learn::viet_learn_lang;

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    println!("Starting Actix Web Server on http://localhost:8080");

    HttpServer::new(|| App::new().route("/viet-learn-lang", web::get().to(viet_learn_lang)))
        .bind("127.0.0.1:8080")?
        .run()
        .await
}
