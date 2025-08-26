// functions to read viet_lang_learn csv

use anyhow::{Context, Result};
use std::env;
use std::path::Path;

pub struct VietCsvRow {
    pub vietnamese: String,
    pub english: String,
    pub vietnamese_sentence: String,
    pub english_sentence: String,
}

impl Default for VietCsvRow {
    fn default() -> Self {
        VietCsvRow {
            vietnamese: "Xin chào".to_string(),
            english: "Hello".to_string(),
            vietnamese_sentence: "Xin chào, bạn có khỏe không?".to_string(),
            english_sentence: "Hello, how are you?".to_string(),
        }
    }
}

pub fn get_viet_csv_row(row_num: i32) -> VietCsvRow {
    match get_viet_csv_row_safe(row_num) {
        Ok(row) => row,
        Err(err) => {
            eprintln!("[csv_reader] Failed to read row {}: {:#}", row_num, err);
            eprintln!("[csv_reader] Falling back to default row");
            VietCsvRow::default()
        }
    }
}

fn get_csv_file_path() -> String {
    // Check for environment variable first
    if let Ok(data_dir) = env::var("DATA_DIR") {
        return format!("{}/viet_lang_learn.csv", data_dir);
    }

    // Fallback to different possible locations
    let possible_paths = [
        "/app/data/viet_lang_learn.csv",     // Docker production path
        "src/storage/viet_lang_learn.csv",   // Development path
        "./src/storage/viet_lang_learn.csv", // Alternative development path
        "storage/viet_lang_learn.csv",       // Simplified path
        "./storage/viet_lang_learn.csv",     // Alternative simplified path
    ];

    for path in &possible_paths {
        if Path::new(path).exists() {
            return path.to_string();
        }
    }

    // Return the primary expected path even if it doesn't exist
    // This will cause a clear error message
    "/app/data/viet_lang_learn.csv".to_string()
}

fn get_viet_csv_row_safe(row_num: i32) -> Result<VietCsvRow> {
    // Ensure row_num is non-negative
    if row_num < 0 {
        return Ok(VietCsvRow::default());
    }

    let csv_path = get_csv_file_path();

    if !Path::new(&csv_path).exists() {
        return Err(anyhow::anyhow!(
            "CSV file not found at: {}. Make sure DATA_DIR environment variable is set correctly or the file exists.",
            csv_path
        ));
    }

    let mut reader = csv::Reader::from_path(&csv_path)
        .with_context(|| format!("Failed to open CSV file at: {}", csv_path))?;

    // Get all records first to check bounds
    let records: Result<Vec<_>, _> = reader.records().collect();
    let records = records.context("Failed to read CSV records")?;

    if records.is_empty() {
        return Err(anyhow::anyhow!("CSV file is empty"));
    }

    // Check if the requested row exists
    let row_index = row_num as usize;
    if row_index >= records.len() {
        // If row is out of bounds, use modulo to wrap around
        let safe_index = row_index % records.len();
        eprintln!(
            "[csv_reader] Row {} out of bounds (max: {}), using row {} instead",
            row_num,
            records.len() - 1,
            safe_index
        );
        return get_row_from_record(&records[safe_index], safe_index as i32);
    }

    get_row_from_record(&records[row_index], row_num)
}

fn get_row_from_record(record: &csv::StringRecord, row_num: i32) -> Result<VietCsvRow> {
    // Check if record has enough fields
    if record.len() < 4 {
        return Err(anyhow::anyhow!(
            "Row {} has only {} fields, expected 4",
            row_num,
            record.len()
        ));
    }

    Ok(VietCsvRow {
        vietnamese: record.get(0).unwrap_or("Không có").trim().to_string(),
        english: record.get(1).unwrap_or("N/A").trim().to_string(),
        vietnamese_sentence: record
            .get(2)
            .unwrap_or("Không có câu ví dụ.")
            .trim()
            .to_string(),
        english_sentence: record
            .get(3)
            .unwrap_or("No example sentence.")
            .trim()
            .to_string(),
    })
}

// Helper function to get the total number of rows (excluding header)
pub fn get_csv_row_count() -> Result<usize> {
    let csv_path = get_csv_file_path();

    if !Path::new(&csv_path).exists() {
        return Err(anyhow::anyhow!(
            "CSV file not found at: {}. Make sure DATA_DIR environment variable is set correctly.",
            csv_path
        ));
    }

    let mut reader = csv::Reader::from_path(&csv_path)
        .with_context(|| format!("Failed to open CSV file at: {}", csv_path))?;

    Ok(reader.records().count())
}

// Helper function to validate CSV file on startup
pub fn validate_csv_file() -> Result<()> {
    let csv_path = get_csv_file_path();
    println!("[csv_reader] Validating CSV file at: {}", csv_path);

    if !Path::new(&csv_path).exists() {
        return Err(anyhow::anyhow!(
            "CSV file not found at: {}. Make sure the file exists and DATA_DIR is set correctly.",
            csv_path
        ));
    }

    let mut reader = csv::Reader::from_path(&csv_path)
        .with_context(|| format!("Failed to open CSV file at: {}", csv_path))?;

    let headers = reader.headers()?;
    if headers.len() < 4 {
        return Err(anyhow::anyhow!(
            "CSV file has {} columns, expected at least 4",
            headers.len()
        ));
    }

    let record_count = reader.records().count();
    println!(
        "[csv_reader] CSV validation successful: {} records found",
        record_count
    );

    Ok(())
}
