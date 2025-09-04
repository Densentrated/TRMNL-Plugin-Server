use crate::util::csv_reader;
use chrono::{Datelike, Utc};
use chrono_tz::US::Pacific;
use std::sync::Arc;
use tokio::sync::{RwLock, watch};
use tokio::time::{self, Duration};

pub struct CacheStruct {
    pub current_viet_row: csv_reader::VietCsvRow,
}

impl Default for CacheStruct {
    fn default() -> Self {
        // Use row 0 as default
        let default_row = csv_reader::get_viet_csv_row(0);
        CacheStruct {
            current_viet_row: default_row,
        }
    }
}

pub type Cache = Arc<RwLock<CacheStruct>>;

pub async fn update_cache() -> anyhow::Result<CacheStruct> {
    // Get current day and calculate a safe row number
    let current_day = Utc::now().with_timezone(&Pacific).day() as i32;

    // Try to get the actual CSV row count for safer bounds
    let row_count = csv_reader::get_csv_row_count().unwrap_or(1000);
    let row_num = if row_count > 0 {
        current_day % (row_count as i32)
    } else {
        0
    };

    println!(
        "[poller] Updating cache with row {} (day: {}, total rows: {})",
        row_num, current_day, row_count
    );

    let cvr = csv_reader::get_viet_csv_row(row_num);
    Ok(CacheStruct {
        current_viet_row: cvr,
    })
}

pub async fn run_poller(cache: Cache, mut shutdown_rx: watch::Receiver<bool>, interval: Duration) {
    let mut ticker = time::interval(interval);
    println!("[poller] Starting poller with interval: {:?}", interval);

    // Mark the initial value as seen to avoid immediate triggering
    shutdown_rx.borrow_and_update();

    // Perform initial update
    if let Err(err) = update_once(&cache).await {
        eprintln!("[poller] initial update failed: {err:#}");
        eprintln!("[poller] Server will continue with default values");
    } else {
        println!("[poller] Initial cache update successful");
    }

    loop {
        tokio::select! {
            _ = ticker.tick() => {
                if let Err(err) = update_once(&cache).await {
                    eprintln!("[poller] update failed: {err:#}");
                    eprintln!("[poller] Cache will retain previous values");
                } else {
                    println!("[poller] Cache updated successfully");
                }
            }
            changed = shutdown_rx.changed() => {
                if changed.is_err() {
                    println!("[poller] shutdown channel closed");
                    break;
                }
                if *shutdown_rx.borrow() {
                    println!("[poller] shutdown signal received");
                    break;
                }
            }
        }
    }
    println!("[poller] Poller task terminated");
}

async fn update_once(cache: &Cache) -> anyhow::Result<()> {
    let new_data = update_cache().await?;

    // Write the new snapshot atomically
    {
        let mut guard = cache.write().await;
        *guard = new_data;
    }

    Ok(())
}
