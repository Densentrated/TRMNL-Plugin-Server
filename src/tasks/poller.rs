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
    let row_num = Utc::now().with_timezone(&Pacific).day() as i32 % 1000;
    let cvr = csv_reader::get_viet_csv_row(row_num);
    Ok(CacheStruct {
        current_viet_row: cvr,
    })
}

pub async fn run_poller(cache: Cache, mut shutdown_rx: watch::Receiver<bool>, interval: Duration) {
    let mut ticker = time::interval(interval);
    if let Err(err) = update_once(&cache).await {
        eprintln!("[poller] initial update failed: {err:#}");
    }

    loop {
        tokio::select! {
            _ = ticker.tick() => {
                if let Err(err) = update_once(&cache).await {
                    eprintln!("[poller] update failed: {err:#}");
                }
            }
            changed = shutdown_rx.changed() => {
                if changed.is_err() {
                    eprintln!("[poller] shutdown signal received");
                    break;
                }
                if *shutdown_rx.borrow() {
                    eprintln!("[poller] shutdown signal received");
                    break;
                }
            }
        }
    }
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
