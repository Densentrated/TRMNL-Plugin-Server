use crate::tasks::poller::Cache;
use actix_web::{HttpResponse, Result, web};
use serde_json::json;

pub async fn viet_learn_lang_handler(cache: web::Data<Cache>) -> Result<HttpResponse> {
    let guard = cache.read().await;
    let vietnamese = guard.current_viet_row.vietnamese.clone();
    let english = guard.current_viet_row.english.clone();
    let sentence = guard.current_viet_row.vietnamese_sentence.clone();
    let translated_sentence = guard.current_viet_row.english_sentence.clone();
    drop(guard);

    Ok(HttpResponse::Ok().json(json!({
        "word": vietnamese,
        "word-translated": english,
        "sentence": sentence,
        "sentence-translated": translated_sentence,
        "endpoint": "viet-learn-lang",
        "status": "active"
    })))
}
