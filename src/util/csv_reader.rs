// functions to read viet_lang_learn csv

pub struct VietCsvRow {
    pub vietnamese: String,
    pub english: String,
    pub vietnamese_sentence: String,
    pub english_sentence: String,
}

pub fn get_viet_csv_row(row_num: i32) -> VietCsvRow {
    let mut reader = csv::Reader::from_path("src/storage/viet_lang_learn.csv").unwrap();
    let row = reader.records().nth(row_num as usize).unwrap().unwrap();
    VietCsvRow {
        vietnamese: row[0].to_string(),
        english: row[1].to_string(),
        vietnamese_sentence: row[2].to_string(),
        english_sentence: row[3].to_string(),
    }
}
