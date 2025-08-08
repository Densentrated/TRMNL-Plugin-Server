use actix_web::{HttpResponse, Result};
use serde_json::json;

pub async fn viet_learn_lang() -> Result<HttpResponse> {
    Ok(HttpResponse::Ok().json(json!({
        "message": "Welcome to Vietnamese Language Learning API",
        "endpoint": "viet-learn-lang",
        "status": "active"
    })))
}
