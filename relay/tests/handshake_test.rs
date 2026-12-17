//! Tests for the two waits that happen before a peer is authenticated.
//!
//! Both are bounds on a socket nobody has authenticated yet, so a client that
//! connects and then goes quiet must not pin a task (and a file descriptor)
//! until TCP notices. The waits come from `AppState`, so these tests shrink them
//! to 150 ms; production runs 5 s and 10 s.

mod common;

use std::future::Future;
use std::time::{Duration, Instant};

use base64::{Engine as _, engine::general_purpose::STANDARD as B64};
use common::start_relay_with_timeouts;
use ed25519_dalek::SigningKey;
use futures_util::{SinkExt, StreamExt};
use relay::HandshakeTimeouts;
use serde_json::json;
use tokio_tungstenite::{connect_async, tungstenite::Message};

/// Short enough to keep the suite fast, long enough that a scheduling hiccup
/// cannot make the relay look like it hung up early.
fn fast_timeouts() -> HandshakeTimeouts {
    HandshakeTimeouts {
        hello: Duration::from_millis(150),
        auth: Duration::from_millis(150),
    }
}

/// The observed hang-up: tungstenite reports either a Close frame, a clean end,
/// or a reset because the relay dropped the socket without closing it. All three
/// mean the relay stopped waiting; only the timing distinguishes them from a
/// hang.
async fn expect_hangup<T>(what: &str, next: impl Future<Output = Option<T>>) {
    let started = Instant::now();
    let _ = tokio::time::timeout(Duration::from_secs(2), next)
        .await
        .unwrap_or_else(|_| panic!("the relay never stopped waiting for the {what}"));
    let waited = started.elapsed();
    assert!(
        waited >= Duration::from_millis(100),
        "hung up after {waited:?}, before the configured timeout - closure came from somewhere else"
    );
}

/// A socket that connects and never sends `hello` is closed by the relay.
#[tokio::test]
async fn silent_peer_is_closed_by_the_hello_timeout() {
    let port = start_relay_with_timeouts(fast_timeouts()).await;
    let (mut ws, _) = connect_async(format!("ws://127.0.0.1:{port}"))
        .await
        .expect("WS upgrade must succeed");

    expect_hangup("hello", async { ws.next().await.map(|_| ()) }).await;
}

/// A peer that sends a valid `hello`, receives the challenge and then never
/// answers it is closed by the relay.
///
/// This is the auth await that used to be unbounded: before, the task and socket
/// stayed alive until TCP gave up, which for a suspended phone can be minutes or
/// longer.
#[tokio::test]
async fn stalled_auth_is_closed_by_the_auth_timeout() {
    let port = start_relay_with_timeouts(fast_timeouts()).await;
    let (mut ws, _) = connect_async(format!("ws://127.0.0.1:{port}"))
        .await
        .expect("WS upgrade must succeed");

    let signing = SigningKey::generate(&mut rand::thread_rng());
    ws.send(Message::text(
        json!({
            "type": "hello",
            "pubkey": B64.encode(signing.verifying_key().to_bytes()),
            "room_id": "main",
        })
        .to_string(),
    ))
    .await
    .unwrap();

    // The challenge proves the relay reached step 3. Going silent after it is
    // the only reason it can hang up.
    let challenge = tokio::time::timeout(Duration::from_secs(2), ws.next())
        .await
        .expect("challenge must arrive")
        .expect("stream must stay open")
        .expect("challenge frame must be readable");
    assert!(
        challenge.to_text().unwrap().contains("challenge"),
        "expected a challenge, got {challenge:?}"
    );

    expect_hangup("auth", async { ws.next().await.map(|_| ()) }).await;
}
