use std::{
    collections::HashMap,
    sync::Arc,
    time::{Duration, Instant},
};

use tokio::sync::Mutex;

#[derive(Clone, Default)]
pub struct RateLimiter {
    buckets: Arc<Mutex<HashMap<String, Vec<Instant>>>>,
}

impl RateLimiter {
    pub fn new() -> Self {
        Self::default()
    }

    pub async fn check(&self, key: &str, max_requests: usize, window: Duration) -> bool {
        let now = Instant::now();
        let mut map = self.buckets.lock().await;
        if map.len() > 2048 {
            map.retain(|_, hits| hits.iter().any(|t| now.duration_since(*t) < window));
        }

        let hits = map.entry(key.to_string()).or_default();
        hits.retain(|t| now.duration_since(*t) < window);
        if hits.len() >= max_requests {
            return false;
        }
        hits.push(now);
        true
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[tokio::test]
    async fn test_rate_limiter_enforces_and_resets() {
        let limiter = RateLimiter::new();
        let win = Duration::from_millis(60);

        assert!(limiter.check("k1", 2, win).await);
        assert!(limiter.check("k1", 2, win).await);
        assert!(!limiter.check("k1", 2, win).await);
        assert!(limiter.check("k2", 2, win).await);

        tokio::time::sleep(Duration::from_millis(70)).await;
        assert!(limiter.check("k1", 2, win).await);
    }
}
