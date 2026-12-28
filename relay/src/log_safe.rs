//! Formatting for values that an unauthenticated peer controls.
//!
//! Both problems here are the same problem: until the handshake completes, the
//! peer decides what the relay is about to write.
//!
//! * **Volume.** A frame `type`, a close reason or a URL path is arbitrary text
//!   the client chooses. Logging it verbatim lets one connection write
//!   megabytes into the log — amplification, and a way to bury the line that
//!   actually matters.
//! * **Forgery.** `tracing` writes field values verbatim, control characters
//!   included, so a `\n` inside a `type` string starts a new, believable log
//!   line.
//!
//! [`bounded`] is the single entry point: truncate by characters (never by
//! bytes — slicing a `String` at a byte offset inside a multi-byte sequence
//! panics) and replace control characters.

use std::borrow::Cow;

/// Marker appended when a value is cut.
const TRUNCATED: &str = "...";

/// Replacement for a control character: visible, and not a line break.
const CONTROL: char = '\u{FFFD}';

/// Shrinks `value` to at most `max_chars` characters and replaces every
/// control character with U+FFFD.
///
/// Borrows when nothing has to change, so the ordinary short-and-clean frame
/// type costs no allocation.
pub fn bounded(value: &str, max_chars: usize) -> Cow<'_, str> {
    let clean = !value.chars().any(char::is_control);
    if clean && value.chars().count() <= max_chars {
        return Cow::Borrowed(value);
    }
    let mut out = String::with_capacity(value.len().min(max_chars) + TRUNCATED.len());
    for (index, ch) in value.chars().enumerate() {
        if index == max_chars {
            out.push_str(TRUNCATED);
            break;
        }
        out.push(if ch.is_control() { CONTROL } else { ch });
    }
    Cow::Owned(out)
}

/// The last `max_chars` characters of `value`, bounded like [`bounded`].
///
/// Peer identifiers are logged as their tail. That used to be cut with
/// `&value[value.len().saturating_sub(8)..]`, which panics whenever byte
/// `len - 8` lands inside a multi-byte sequence — the same defect as the
/// `/mesh/:hash` prefix, on an authenticated path this time.
pub fn tail(value: &str, max_chars: usize) -> Cow<'_, str> {
    let keep_from = value.chars().count().saturating_sub(max_chars);
    match value.char_indices().nth(keep_from) {
        Some((cut, _)) => bounded(&value[cut..], max_chars),
        // Empty value: there is nothing to cut.
        None => bounded(value, max_chars),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn short_clean_values_borrow_unchanged() {
        assert!(matches!(bounded("presence", 32), Cow::Borrowed(x) if x == "presence"));
    }

    #[test]
    fn truncation_counts_characters_not_bytes() {
        // `&"a€€€€"[..4]` would panic: byte 4 is inside the first `€`. This is
        // the shape of the `/mesh/:hash` bug, where the hash prefix was sliced
        // at byte 12.
        let value = "a€€€€";
        assert_eq!(bounded(value, 4), "a€€€...");
        assert_eq!(bounded(value, 12), value);
    }

    #[test]
    fn control_characters_cannot_forge_a_log_line() {
        let forged = "rooms\nINFO peer=deadbeef \"authenticated\"";
        let logged = bounded(forged, 48);
        assert!(!logged.contains('\n'));
        assert!(logged.starts_with("rooms\u{FFFD}INFO"));
    }

    #[test]
    fn zero_limit_yields_only_the_marker() {
        assert_eq!(bounded("anything", 0), "...");
        assert_eq!(bounded("", 0), "");
    }

    #[test]
    fn multibyte_values_survive_truncation_intact() {
        let long = "åäö€🚀".repeat(20);
        let logged = bounded(&long, 7);
        assert_eq!(logged.chars().count(), 7 + TRUNCATED.len());
        assert!(logged.ends_with(TRUNCATED));
    }

    #[test]
    fn tail_counts_characters_not_bytes() {
        // `&"a€€€€"[len - 8..]` panics: byte 5 is inside the second `€`.
        assert_eq!(tail("a€€€€", 8), "a€€€€");
        assert_eq!(tail("abcd€€€€", 8), "abcd€€€€");
        assert_eq!(tail("0123456789€€", 8), "456789€€");
        assert_eq!(tail("", 8), "");
    }
}
