use std::collections::HashMap;
use std::net::SocketAddr;
use std::time::{SystemTime, UNIX_EPOCH};

use axum::extract::ws::{Message, WebSocket, WebSocketUpgrade};
use axum::extract::{ConnectInfo, State};
use axum::response::Response;
use base64::{Engine as _, engine::general_purpose::STANDARD as B64};
use futures_util::{SinkExt, StreamExt};
use tokio::sync::mpsc;
use tokio::time::{self, Duration};
use tracing::{debug, info, warn};

use crate::AppState;
use crate::auth::challenge::{
    AUTH_TIMEOUT_MS, HELLO_TIMEOUT_MS, challenge_line, gen_nonce, parse_hello, verify_auth,
};
use crate::log_safe::{bounded, tail};
use crate::protocol::outer::{OuterEnvelope, parse_line};
use crate::rooms::{RoomMeta, RoomMetaPatch};

/// Axum route handler: validates the WebSocket upgrade and hands the upgraded
/// socket to `handle_peer`, which owns the connection for its lifetime.
pub async fn ws_handler(
    ws: WebSocketUpgrade,
    ConnectInfo(addr): ConnectInfo<SocketAddr>,
    State(state): State<AppState>,
) -> Response {
    ws.on_upgrade(move |socket| handle_peer(socket, addr, state))
}

/// Concrete sink type from `WebSocket::split`, named so [send_or_log] can take
/// it by reference.
type PeerSink = futures_util::stream::SplitSink<WebSocket, Message>;

/// Per-connection counters, reported on teardown. They answer "was this
/// connection alive, and was the peer actually receiving?" without needing a
/// packet capture.
#[derive(Default)]
struct ConnStats {
    rx_text: u64,
    rx_control: u64,
    tx_text: u64,
    tx_ping: u64,
    rx_pong: u64,
    forwarded: u64,
    dropped: u64,
}

/// The kind of a WebSocket frame — a closed set of strings.
///
/// A peer that has not authenticated yet must not be able to choose the text
/// of a log field: formatting the frame itself (`frame = ?other`) wrote an
/// arbitrary-length binary payload into the log.
fn frame_kind(msg: &Message) -> &'static str {
    match msg {
        Message::Text(_) => "text",
        Message::Binary(_) => "binary",
        Message::Ping(_) => "ping",
        Message::Pong(_) => "pong",
        Message::Close(_) => "close",
    }
}

/// Payload size of a frame, for the "it sent the wrong kind" log lines. The
/// size is the only property of the payload worth logging.
fn frame_bytes(msg: &Message) -> usize {
    match msg {
        Message::Text(text) => text.len(),
        Message::Binary(bytes) => bytes.len(),
        Message::Ping(bytes) | Message::Pong(bytes) => bytes.len(),
        Message::Close(frame) => frame.as_ref().map_or(0, |f| f.reason.len()),
    }
}

/// `sink.send` with the error surfaced, tagged with the connection it belongs
/// to. The plain `is_err()` form threw the reason away, which made every
/// teardown indistinguishable from every other — the root of the "connection
/// keeps dropping" investigation that motivated these logs. Without the peer
/// and room tags the line was also unattributable: it said *a* send had failed,
/// not whose.
async fn send_or_log(
    sink: &mut PeerSink,
    msg: Message,
    what: &str,
    peer: &str,
    room: &str,
) -> Result<(), ()> {
    let kind = frame_kind(&msg);
    match sink.send(msg).await {
        Ok(()) => Ok(()),
        Err(e) => {
            warn!(
                peer = %peer,
                room = %room,
                what = %what,
                kind = %kind,
                err = %e,
                "send failed, closing peer"
            );
            Err(())
        }
    }
}

/// Owns one peer's WebSocket connection: hello/challenge/auth → register →
/// routing loop (forwarding outer envelopes + handling presence/rooms control
/// frames + sending 25 s keepalive pings) → unregister on disconnect.
async fn handle_peer(socket: WebSocket, peer_addr: SocketAddr, state: AppState) {
    let peer_addr = peer_addr.to_string();
    let (mut sink, mut stream) = socket.split();

    // Every step of the handshake is logged, so "the client shows reconnecting"
    // can be answered with *where* it stopped: upgrade accepted → hello →
    // challenge → auth. Before this, the pre-auth phase was near-silent (a
    // single `_ =>` arm covered timeout, clean end and stream error alike), and
    // step 3 below returned without logging anything at all.
    debug!(addr = %peer_addr, "websocket upgrade accepted");

    // ── 1. Wait for hello (with timeout) ──────────────────────────────────
    let hello_result =
        tokio::time::timeout(Duration::from_millis(HELLO_TIMEOUT_MS), stream.next()).await;

    let hello_text = match hello_result {
        Ok(Some(Ok(Message::Text(t)))) => t,
        Ok(Some(Ok(other))) => {
            warn!(
                addr = %peer_addr,
                frame = frame_kind(&other),
                bytes = frame_bytes(&other),
                "expected a text hello, closing"
            );
            return;
        }
        Ok(Some(Err(e))) => {
            warn!(addr = %peer_addr, err = %e, "stream error before hello, closing");
            return;
        }
        Ok(None) => {
            warn!(addr = %peer_addr, "stream ended before hello, closing");
            return;
        }
        Err(_) => {
            warn!(
                addr = %peer_addr,
                timeout_ms = HELLO_TIMEOUT_MS,
                "no hello within timeout, closing"
            );
            return;
        }
    };
    debug!(addr = %peer_addr, "hello received");

    let vk = match parse_hello(&hello_text) {
        Ok(vk) => vk,
        Err(e) => {
            warn!(addr = %peer_addr, err = %e, "bad hello, closing");
            return;
        }
    };

    // ── 2. Send challenge ─────────────────────────────────────────────────
    let (nonce, nonce_b64) = gen_nonce();
    if sink
        .send(Message::Text(challenge_line(&nonce_b64)))
        .await
        .is_err()
    {
        warn!(addr = %peer_addr, "failed to send challenge, closing");
        return;
    }
    debug!(addr = %peer_addr, "challenge sent, awaiting auth");

    // ── 3. Receive and verify auth ────────────────────────────────────────
    // Bounded by AUTH_TIMEOUT_MS: this await used to be unbounded, so a client
    // that went away between the challenge and its reply left the task and the
    // socket alive until TCP noticed.
    let auth_text = match time::timeout(Duration::from_millis(AUTH_TIMEOUT_MS), stream.next()).await
    {
        Ok(Some(Ok(Message::Text(t)))) => t,
        Ok(Some(Ok(other))) => {
            warn!(
                addr = %peer_addr,
                frame = frame_kind(&other),
                bytes = frame_bytes(&other),
                "expected a text auth, closing"
            );
            return;
        }
        Ok(Some(Err(e))) => {
            warn!(addr = %peer_addr, err = %e, "stream error while awaiting auth, closing");
            return;
        }
        Ok(None) => {
            warn!(addr = %peer_addr, "stream ended while awaiting auth, closing");
            return;
        }
        Err(_) => {
            warn!(
                addr = %peer_addr,
                timeout_ms = AUTH_TIMEOUT_MS,
                "no auth within timeout, closing"
            );
            return;
        }
    };

    if let Err(e) = verify_auth(&nonce, &vk, &auth_text) {
        warn!(addr = %peer_addr, err = %e, "auth failed, closing");
        let _ = sink.send(Message::Close(None)).await;
        return;
    }

    let peer_id = B64.encode(vk.to_bytes());
    let peer_short = tail(&peer_id, 8);

    // Extract room_id and room_meta from hello (auth handled separately above).
    let room_meta = {
        let hello: serde_json::Value =
            serde_json::from_str(&hello_text).unwrap_or(serde_json::Value::Null);
        let room_id = hello
            .get("room_id")
            .and_then(|v| v.as_str())
            .unwrap_or("main")
            .to_string();
        let room_meta_val = hello.get("room_meta");
        let name = room_meta_val
            .and_then(|m| m.get("name"))
            .and_then(|v| v.as_str())
            .map(String::from);
        let cwd = room_meta_val
            .and_then(|m| m.get("cwd"))
            .and_then(|v| v.as_str())
            .map(String::from);
        let model = room_meta_val
            .and_then(|m| m.get("model"))
            .and_then(|v| v.as_str())
            .map(String::from);
        let thinking = room_meta_val
            .and_then(|m| m.get("thinking"))
            .and_then(|v| v.as_str())
            .map(String::from);
        let working = room_meta_val
            .and_then(|m| m.get("working"))
            .and_then(|v| v.as_bool())
            .unwrap_or(false);
        let started_at = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .as_millis() as i64;
        RoomMeta {
            room_id,
            name,
            cwd,
            model,
            thinking,
            working,
            started_at,
        }
    };
    let room_id = room_meta.room_id.clone();

    info!(peer = %peer_short, room = %room_id, addr = %peer_addr, "authenticated");

    let registry = state.registry.clone();
    let presence = state.presence.clone();
    let rooms = state.rooms.clone();
    let mesh = state.mesh.clone();
    let mesh_auth = state.mesh_auth.clone();
    let metrics = state.metrics.clone();

    let (tx, mut rx) = mpsc::unbounded_channel::<Message>();
    let conn_id = registry.register(peer_id.clone(), room_meta, tx).await;

    // Per-conn dedup state for control-frame replies. Suppress identical
    // re-emits of `presence` (single cache slot — there's only one
    // subscription set per conn) and `rooms` (one slot per target peer).
    let mut last_presence_resp: Option<String> = None;
    let mut last_rooms_resp: HashMap<String, String> = HashMap::new();

    // ── 4. Routing loop ───────────────────────────────────────────────────
    // Send a WS Ping every 25 s so NAT/LB idle timers don't close the connection.
    // First tick fires after 25 s (not immediately).
    let mut heartbeat = time::interval_at(
        time::Instant::now() + Duration::from_secs(25),
        Duration::from_secs(25),
    );

    // ── connection diagnostics ────────────────────────────────────────────
    // `reason` records which way the loop below exited and `stats` counts what
    // moved. Both are reported by the single `disconnected` line at the end,
    // so a teardown is never anonymous — previously every `break` discarded
    // its error and the log carried no cause at all.
    let mut stats = ConnStats::default();
    // Assigned on every exit path below; the loop only ever ends via a `break`
    // that sets it, which the compiler verifies.
    let reason: &str;
    debug!(
        peer = %peer_short,
        room = %room_id,
        addr = %peer_addr,
        "routing loop started"
    );

    'routing: loop {
        tokio::select! {
            item = stream.next() => {
                match item {
                    None => {
                        reason = "peer_stream_ended";
                        break;
                    }
                    Some(Err(e)) => {
                        // The one that matters most: a network-level death
                        // (reset, protocol error, half-open timeout) lands here
                        // and used to be swallowed by `Some(Err(_))`.
                        reason = "peer_stream_error";
                        warn!(peer = %peer_short, err = %e, "stream error, closing peer");
                        break;
                    }
                    Some(Ok(msg)) => {
                        let text = match msg {
                            Message::Text(t) => t,
                            Message::Close(cf) => {
                                // Code plus a bounded reason: the reason is
                                // peer-supplied text (WebSocket caps it at 123
                                // bytes, but it is still only `debug`).
                                let (code, why) = match &cf {
                                    Some(frame) => {
                                        (frame.code, bounded(&frame.reason, 24).into_owned())
                                    }
                                    None => (0, String::new()),
                                };
                                reason = "client_close";
                                debug!(peer = %peer_short, code, reason = %why, "close frame received");
                                break;
                            }
                            // Ping frames are answered automatically by axum's WS;
                            // Pong frames are the peer's answer to our keepalive.
                            Message::Ping(_) => continue,
                            Message::Pong(_) => {
                                stats.rx_pong += 1;
                                debug!(
                                    peer = %peer_short,
                                    pongs = stats.rx_pong,
                                    "pong received"
                                );
                                continue;
                            }
                            Message::Binary(_) => continue, // ignore binary
                        };
                        stats.rx_text += 1;

                        // Parse as JSON to check for relay control frames.
                        let frame: serde_json::Value = match serde_json::from_str(&text) {
                            Ok(v) => v,
                            Err(e) => {
                                warn!(peer = %peer_short, err = %e, "invalid json, dropping");
                                continue;
                            }
                        };

                        // Frames with a top-level "type" are handled by the relay itself.
                        if let Some(t) = frame.get("type").and_then(|v| v.as_str()) {
                            stats.rx_control += 1;
                            // Peer-chosen string: bounded before it reaches a
                            // log line, so it cannot add volume or forge one.
                            let frame_type = bounded(t, 32);
                            debug!(peer = %peer_short, frame_type = %frame_type, "control frame");
                            let peers: Vec<String> = frame
                                .get("peers")
                                .and_then(|v| v.as_array())
                                .map(|arr| {
                                    arr.iter()
                                        .filter_map(|v| v.as_str().map(String::from))
                                        .collect()
                                })
                                .unwrap_or_default();

                            match t {
                                // ── presence control frames (plano 12) ──
                                "subscribe_presence" => {
                                    presence.subscribe(peer_id.clone(), peers.clone()).await;
                                    // Backfill: push peer_online for any already-online
                                    // peers in the list, so subscribers don't have to
                                    // call presence_check to discover current state.
                                    registry.backfill_presence(&peer_id, &peers);
                                }
                                "unsubscribe_presence" => {
                                    presence.unsubscribe(&peer_id, peers).await;
                                }
                                "presence_check" => {
                                    let states = presence
                                        .snapshot(&peers, |p| registry.is_online(p))
                                        .await;
                                    let resp = serde_json::json!({
                                        "type": "presence",
                                        "states": states,
                                    })
                                    .to_string();
                                    // Dedup: skip reply if identical to the
                                    // previous one we sent on this conn. The
                                    // first reply always goes through (cache
                                    // is None until the first emit).
                                    if last_presence_resp.as_deref() == Some(resp.as_str()) {
                                        metrics.inc_presence_suppressed(1);
                                    } else {
                                        last_presence_resp = Some(resp.clone());
                                        if send_or_log(
                                            &mut sink,
                                            Message::Text(resp),
                                            "presence",
                                            &peer_short,
                                            &room_id,
                                        )
                                        .await
                                        .is_err()
                                        {
                                            reason = "tx_failed";
                                            break;
                                        }
                                        stats.tx_text += 1;
                                        metrics.inc_presence_emitted(1);
                                    }
                                }

                                // ── rooms control frames (plano 17) ──
                                "subscribe_rooms" => {
                                    rooms.subscribe(peer_id.clone(), peers).await;
                                }
                                "unsubscribe_rooms" => {
                                    rooms.unsubscribe(&peer_id, peers).await;
                                }
                                "rooms_check" => {
                                    for target_peer in &peers {
                                        let active_rooms = registry.rooms_of(target_peer);
                                        let resp = serde_json::json!({
                                            "type": "rooms",
                                            "peer": target_peer,
                                            "rooms": active_rooms,
                                        })
                                        .to_string();
                                        // Dedup per (conn, target_peer):
                                        // first reply always sent; subsequent
                                        // identical snapshots dropped.
                                        if last_rooms_resp.get(target_peer) == Some(&resp) {
                                            metrics.inc_rooms_suppressed(1);
                                            continue;
                                        }
                                        last_rooms_resp.insert(target_peer.clone(), resp.clone());
                                        if send_or_log(
                                            &mut sink,
                                            Message::Text(resp),
                                            "rooms",
                                            &peer_short,
                                            &room_id,
                                        )
                                        .await
                                        .is_err()
                                        {
                                            reason = "tx_failed";
                                            break 'routing;
                                        }
                                        stats.tx_text += 1;
                                        metrics.inc_rooms_emitted(1);
                                    }
                                }

                                // ── room meta update (plano 18 + 28 + 32) ──
                                // `meta.model`, `meta.thinking` and
                                // `meta.working` are patched independently: a
                                // field absent from `meta` is *left alone* on
                                // the room (not cleared). For the nullable
                                // string fields, an explicit `null` clears
                                // them. `working` is a plain bool, so it only
                                // ever toggles — a non-bool/absent value leaves
                                // it untouched. Mirrors the JSON Merge Patch
                                // shape clients already produce.
                                "room_meta_update" => {
                                    let target_room = frame
                                        .get("room_id")
                                        .and_then(|v| v.as_str())
                                        .unwrap_or(&room_id)
                                        .to_string();
                                    let meta_obj = frame
                                        .get("meta")
                                        .and_then(|v| v.as_object());
                                    let model_patch = meta_obj
                                        .and_then(|m| m.get("model"))
                                        .map(|v| v.as_str().map(String::from));
                                    let thinking_patch = meta_obj
                                        .and_then(|m| m.get("thinking"))
                                        .map(|v| v.as_str().map(String::from));
                                    let working_patch = meta_obj
                                        .and_then(|m| m.get("working"))
                                        .and_then(|v| v.as_bool());
                                    let patch = RoomMetaPatch {
                                        model: model_patch,
                                        thinking: thinking_patch,
                                        working: working_patch,
                                    };
                                    if !registry
                                        .update_room_meta(&peer_id, &target_room, patch)
                                        .await
                                    {
                                        warn!(
                                            peer = %peer_short,
                                            room = %target_room,
                                            "room_meta_update for unknown (peer, room), dropping"
                                        );
                                    }
                                }

                                // ── Pi-to-Pi envelope forward (plano 25 W-A) ──
                                "pi_envelope" => {
                                    use crate::handlers::pi_forward::{
                                        PiForwardResult, handle_pi_envelope,
                                    };
                                    match handle_pi_envelope(
                                        &peer_id,
                                        &frame,
                                        &registry,
                                        mesh.clone(),
                                        mesh_auth.clone(),
                                    )
                                    .await
                                    {
                                        // Count what this connection actually moved. These
                                        // arms used to be silent, so a session that consisted
                                        // only of `pi_envelope` traffic reported
                                        // forwarded=0 dropped=0 on teardown.
                                        PiForwardResult::Forwarded => {
                                            stats.forwarded += 1;
                                        }
                                        PiForwardResult::TransportError(err_msg) => {
                                            stats.dropped += 1;
                                            // The reason was previously only ever sent to
                                            // the sender, so a Pi reported "denied" while
                                            // the relay said nothing at all about why the
                                            // frame was refused. Metadata only — the
                                            // envelope body is never inspected here.
                                            let why = match &err_msg {
                                                Message::Text(text) => serde_json::from_str::<
                                                    serde_json::Value,
                                                >(
                                                    text
                                                )
                                                .ok()
                                                .and_then(|value| {
                                                    value
                                                        .get("envelope")
                                                        .and_then(|env| env.get("body"))
                                                        .and_then(|body| body.get("reason"))
                                                        .and_then(|reason| reason.as_str())
                                                        .map(str::to_owned)
                                                })
                                                .unwrap_or_else(|| "unknown".to_owned()),
                                                _ => "unknown".to_owned(),
                                            };
                                            // A destination that is simply not connected is
                                            // the normal state for a closed phone app: the
                                            // sender already receives the same
                                            // `transport_error`, and the extension reannounces
                                            // every minute, so a WARN here was ~500
                                            // lines/hour of nothing. Keep WARN for the
                                            // reasons that mean the frame was wrong (auth,
                                            // shape) — and bound the value either way.
                                            let why = bounded(&why, 32);
                                            if why == "offline" {
                                                debug!(
                                                    peer = %peer_short,
                                                    reason = %why,
                                                    "pi_envelope destination offline"
                                                );
                                            } else {
                                                warn!(
                                                    peer = %peer_short,
                                                    reason = %why,
                                                    "pi_envelope rejected"
                                                );
                                            }
                                            if send_or_log(
                                                &mut sink,
                                                err_msg,
                                                "pi_forward_error",
                                                &peer_short,
                                                &room_id,
                                            )
                                            .await
                                            .is_err()
                                            {
                                                reason = "tx_failed";
                                                break;
                                            }
                                            stats.tx_text += 1;
                                        }
                                    }
                                }

                                _ => {
                                    warn!(
                                        peer = %peer_short,
                                        frame_type = %frame_type,
                                        "unknown control frame type, dropping"
                                    );
                                }
                            }
                            continue; // do not fall through to envelope path
                        }

                        // No "type" field → outer envelope (opaque routing).
                        match parse_line(&text) {
                            Err(e) => {
                                warn!(peer = %peer_short, err = %e, "invalid envelope, dropping");
                            }
                            Ok(env) => {
                                let ct_len = env.ct.len();
                                let dest_peer = env.peer;
                                let dest_room = env.room;
                                // `env.peer` is whatever the sender put in the JSON: not
                                // validated, not necessarily ASCII. Cutting it at byte
                                // `len - 8` panicked inside a multi-byte sequence.
                                let dest_tail = tail(&dest_peer, 8);
                                // Rewrite: recipient sees sender's peer_id + sender's room_id.
                                let rewritten = OuterEnvelope {
                                    peer: peer_id.clone(),
                                    room: room_id.clone(),
                                    ct: env.ct,
                                };
                                let fwd_line = serde_json::to_string(&rewritten)
                                    .expect("OuterEnvelope serialisation is infallible");
                                // Skip-sender: pass our own conn_id so multi-device
                                // Owners don't echo their own outbound messages.
                                if registry.forward(
                                    &dest_peer,
                                    &dest_room,
                                    Message::Text(fwd_line),
                                    conn_id,
                                ) {
                                    stats.forwarded += 1;
                                } else {
                                    stats.dropped += 1;
                                    warn!(
                                        from = %peer_short,
                                        dest = %dest_tail,
                                        room = %bounded(&dest_room, 32),
                                        bytes = ct_len,
                                        "dest (peer, room) not found, dropping",
                                    );
                                }
                            }
                        }
                    }
                }
            }
            result = rx.recv() => {
                match result {
                    Some(msg) => {
                        if send_or_log(&mut sink, msg, "outbound", &peer_short, &room_id)
                            .await
                            .is_err()
                        {
                            reason = "tx_failed";
                            break;
                        }
                        stats.tx_text += 1;
                    }
                    None => {
                        reason = "outbound_channel_closed";
                        break;
                    }
                }
            }
            _ = heartbeat.tick() => {
                // Count the ping only once it is on the wire. It used to be
                // incremented (and logged as "sent") before the send, so a
                // heartbeat that failed still told the teardown line the peer
                // had been given a chance to answer.
                if send_or_log(
                    &mut sink,
                    Message::Ping(Vec::new()),
                    "heartbeat",
                    &peer_short,
                    &room_id,
                )
                .await
                .is_err()
                {
                    reason = "heartbeat_failed";
                    break;
                }
                stats.tx_ping += 1;
                debug!(
                    peer = %peer_short,
                    pings = stats.tx_ping,
                    pongs = stats.rx_pong,
                    "heartbeat ping sent"
                );
            }
        }
    }

    registry.unregister(&peer_id, &room_id, conn_id).await;
    rooms.unsubscribe_all(&peer_id).await;
    // The single line that explains how this connection ended. `reason` is one
    // of: client_close, peer_stream_ended, peer_stream_error, tx_failed,
    // heartbeat_failed, outbound_channel_closed.
    info!(
        peer = %peer_short,
        room = %room_id,
        addr = %peer_addr,
        reason = %reason,
        rx_text = stats.rx_text,
        rx_control = stats.rx_control,
        tx_text = stats.tx_text,
        tx_ping = stats.tx_ping,
        rx_pong = stats.rx_pong,
        forwarded = stats.forwarded,
        dropped = stats.dropped,
        "disconnected"
    );
}
