#![deny(unsafe_op_in_unsafe_fn)]

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::ffi::{CStr, CString};
use std::fs::File;
use std::io::{BufReader, Read};
use std::os::raw::c_char;

/// Free a C string previously returned by this library.
///
/// # Safety
/// `ptr` must be null or a pointer returned by one of the `mcid_*` functions.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn mcid_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        unsafe {
            let _ = CString::from_raw(ptr);
        }
    }
}

fn cstr_to_string(ptr: *const c_char) -> Option<String> {
    if ptr.is_null() {
        return None;
    }
    let s = unsafe { CStr::from_ptr(ptr) }.to_str().ok()?;
    Some(s.to_owned())
}

fn into_c_string(s: String) -> *mut c_char {
    CString::new(s).unwrap_or_default().into_raw()
}

/// Core version string for diagnostics.
#[unsafe(no_mangle)]
pub extern "C" fn mcid_core_version() -> *mut c_char {
    into_c_string("1.3.0-rust".to_owned())
}

/// Compute lowercase hex SHA-256 of a local file using buffered streaming I/O.
/// Returns empty string on error.
#[unsafe(no_mangle)]
pub extern "C" fn mcid_sha256_file(path_ptr: *const c_char) -> *mut c_char {
    let Some(path) = cstr_to_string(path_ptr) else {
        return into_c_string(String::new());
    };
    let hash = compute_sha256_file(&path).unwrap_or_default();
    into_c_string(hash)
}

pub fn compute_sha256_file(path: &str) -> std::io::Result<String> {
    let file = File::open(path)?;
    let mut reader = BufReader::with_capacity(64 * 1024, file);
    let mut hasher = Sha256::new();
    let mut buffer = [0u8; 64 * 1024];
    loop {
        let count = reader.read(&mut buffer)?;
        if count == 0 {
            break;
        }
        hasher.update(&buffer[..count]);
    }
    Ok(hex::encode(hasher.finalize()))
}

/// Validate an external URL strictly. Allows only http:// or https:// with a non-empty host.
/// Returns sanitized URL string, or empty string if rejected.
#[unsafe(no_mangle)]
pub extern "C" fn mcid_validate_url(url_ptr: *const c_char) -> *mut c_char {
    let Some(raw) = cstr_to_string(url_ptr) else {
        return into_c_string(String::new());
    };
    into_c_string(validate_url(&raw).unwrap_or_default())
}

fn is_blocked_host(host_no_port: &str) -> bool {
    let h = host_no_port.trim_matches(['[', ']']);
    if h == "localhost"
        || h.ends_with(".localhost")
        || h.ends_with(".local")
        || h == "::1"
        || h == "0.0.0.0"
    {
        return true;
    }
    if let Ok(ip) = h.parse::<std::net::Ipv4Addr>() {
        return ip.is_loopback()
            || ip.is_private()
            || ip.is_link_local()
            || ip.is_unspecified()
            || ip.is_multicast();
    }
    if let Ok(ip) = h.parse::<std::net::Ipv6Addr>() {
        return ip.is_loopback() || ip.is_unspecified() || ip.is_multicast();
    }
    // Reject alternate IPv4 forms (e.g. 127.1, 0x7f.0.0.1, 0177.0.0.1, decimal IP)
    let parts: Vec<&str> = h.split('.').collect();
    if parts.iter().all(|p| {
        !p.is_empty()
            && (p.chars().all(|c| c.is_ascii_digit())
                || p.starts_with("0x")
                || p.starts_with("0X"))
    }) {
        return true;
    }
    false
}

pub fn validate_url(raw: &str) -> Option<String> {
    let trimmed = raw.trim();
    if trimmed.is_empty() || trimmed.len() > 2048 {
        return None;
    }
    // Reject control chars, whitespace, or backslash tricks
    if trimmed
        .chars()
        .any(|c| c.is_control() || c.is_whitespace() || c == '\\')
    {
        return None;
    }
    let lower = trimmed.to_ascii_lowercase();
    let rest = lower.strip_prefix("https://")?;
    let authority = rest.split(['/', '?', '#']).next().unwrap_or("");
    if authority.is_empty() || authority.contains('@') {
        return None;
    }
    let host = authority.split(':').next().unwrap_or("");
    if host.is_empty()
        || !host.contains('.')
        || host.starts_with('.')
        || host.ends_with('.')
        || host.contains("..")
        || is_blocked_host(host)
    {
        return None;
    }
    Some(trimmed.to_owned())
}

#[derive(Deserialize)]
struct RawItem {
    id: serde_json::Value,
    #[serde(default)]
    judul: String,
    #[serde(default)]
    kategori: String,
    #[serde(default)]
    desk: String,
    #[serde(default)]
    downloads: u64,
    #[serde(default)]
    featured: bool,
    #[serde(default)]
    tags: Vec<String>,
}

#[derive(Serialize)]
struct RankedId {
    id: String,
    score: u32,
}

/// Filter and rank catalog items by query, category, and popularity/featured flags.
/// Returns JSON array of matched item IDs in ranked order.
#[unsafe(no_mangle)]
pub extern "C" fn mcid_rank_items(
    items_json_ptr: *const c_char,
    query_ptr: *const c_char,
    category_ptr: *const c_char,
) -> *mut c_char {
    let items_json = cstr_to_string(items_json_ptr).unwrap_or_default();
    let query = cstr_to_string(query_ptr).unwrap_or_default();
    let category = cstr_to_string(category_ptr).unwrap_or_default();
    let ids = rank_items(&items_json, &query, &category);
    let out = serde_json::to_string(&ids).unwrap_or_else(|_| "[]".to_owned());
    into_c_string(out)
}

fn parse_raw_items_resilient(items_json: &str) -> Vec<RawItem> {
    let Ok(serde_json::Value::Array(arr)) = serde_json::from_str::<serde_json::Value>(items_json) else {
        return Vec::new();
    };
    let mut out = Vec::with_capacity(arr.len());
    for val in arr {
        let Some(obj) = val.as_object() else { continue; };
        let Some(id_val) = obj.get("id").filter(|v| !v.is_null()) else { continue; };
        let id_str = match id_val {
            serde_json::Value::String(s) if !s.trim().is_empty() => s.clone(),
            serde_json::Value::Number(n) => n.to_string(),
            _ => continue,
        };
        let get_str = |k: &str| obj.get(k).and_then(|v| v.as_str()).unwrap_or("").to_owned();
        let downloads = obj
            .get("downloads")
            .and_then(|v| v.as_f64())
            .filter(|d| d.is_finite() && *d > 0.0)
            .map(|d| d as u64)
            .unwrap_or(0);
        let featured = obj.get("featured").and_then(|v| v.as_bool()).unwrap_or(false);
        let tags = obj
            .get("tags")
            .and_then(|v| v.as_array())
            .map(|a| {
                a.iter()
                    .filter_map(|t| t.as_str().map(|s| s.to_owned()))
                    .collect()
            })
            .unwrap_or_default();
        out.push(RawItem {
            id: serde_json::Value::String(id_str),
            judul: get_str("judul"),
            kategori: get_str("kategori"),
            desk: get_str("desk"),
            downloads,
            featured,
            tags,
        });
    }
    out
}

pub fn rank_items(items_json: &str, query: &str, category: &str) -> Vec<String> {
    let items = parse_raw_items_resilient(items_json);
    if items.is_empty() {
        return Vec::new();
    }
    let q = query.trim().to_lowercase();
    let cat = category.trim().to_lowercase();
    let tokens: Vec<&str> = if q.is_empty() {
        Vec::new()
    } else {
        q.split_whitespace().collect()
    };

    let mut ranked: Vec<RankedId> = Vec::new();
    for item in items {
        if !cat.is_empty() && cat != "semua" && item.kategori.to_lowercase() != cat {
            continue;
        }
        let title_l = item.judul.to_lowercase();
        let desk_l = item.desk.to_lowercase();
        let tags_l: Vec<String> = item.tags.iter().map(|t| t.to_lowercase()).collect();

        let mut score: u32 = if item.featured { 25 } else { 0 };
        score = score.saturating_add((item.downloads.min(500) / 10) as u32);

        if !tokens.is_empty() {
            let mut matched_all = true;
            for tok in &tokens {
                let mut tok_hit = false;
                if title_l == q {
                    score = score.saturating_add(120);
                    tok_hit = true;
                } else if title_l.starts_with(tok) {
                    score = score.saturating_add(60);
                    tok_hit = true;
                } else if title_l.contains(tok) {
                    score = score.saturating_add(40);
                    tok_hit = true;
                }
                if tags_l.iter().any(|t| t.contains(tok)) {
                    score = score.saturating_add(25);
                    tok_hit = true;
                }
                if desk_l.contains(tok) {
                    score = score.saturating_add(10);
                    tok_hit = true;
                }
                if !tok_hit {
                    matched_all = false;
                    break;
                }
            }
            if !matched_all {
                continue;
            }
        }

        let id_str = match item.id {
            serde_json::Value::String(s) => s,
            other => other.to_string(),
        };
        ranked.push(RankedId { id: id_str, score });
    }

    ranked.sort_by(|a, b| b.score.cmp(&a.score).then_with(|| a.id.cmp(&b.id)));
    ranked.into_iter().map(|r| r.id).collect()
}


/// Clean GitHub release changelog markdown: normalizes CRLF and strips auto-generated footer links.
#[unsafe(no_mangle)]
pub extern "C" fn mcid_clean_changelog_md(md_ptr: *const c_char) -> *mut c_char {
    let raw = cstr_to_string(md_ptr).unwrap_or_default();
    into_c_string(clean_changelog_md(&raw))
}

pub fn clean_changelog_md(raw: &str) -> String {
    let mut out = Vec::new();
    for line in raw.replace("\r\n", "\n").replace('\r', "\n").lines() {
        let trimmed = line.trim();
        let lower = trimmed.to_ascii_lowercase();
        if lower.starts_with("**full changelog**:") || lower.starts_with("full changelog:") {
            continue;
        }
        if trimmed.starts_with("<!--") && trimmed.ends_with("-->") {
            continue;
        }
        out.push(line.trim_end().to_owned());
    }
    while out.first().is_some_and(|l| l.trim().is_empty()) {
        out.remove(0);
    }
    while out.last().is_some_and(|l| l.trim().is_empty()) {
        out.pop();
    }
    out.join("\n")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_validate_url_security() {
        assert!(validate_url("https://hub.mcid.web.id/download").is_some());
        assert!(validate_url("http://example.com/file.mcaddon").is_none());
        assert!(validate_url("https://hub.mcid.web.id@evil.example/x").is_none());
        assert!(validate_url("https://127.0.0.1/admin").is_none());
        assert!(validate_url("https://192.168.1.1/test").is_none());
        assert!(validate_url("javascript:alert(1)").is_none());
        assert!(validate_url("file:///etc/passwd").is_none());
        assert!(validate_url("intent://scan/#Intent;end").is_none());
        assert!(validate_url("https://bad host.com").is_none());
        assert!(validate_url("https://localhost").is_none());
    }


    #[test]
    fn test_clean_changelog_md() {
        let raw = "\r\n## Yang Baru\r\n- Fix download\r\n**Full Changelog**: https://github.com/XyvennDev/mcidapk-rust/compare/v1.0.5...v1.0.6\r\n";
        let cleaned = clean_changelog_md(raw);
        assert!(cleaned.contains("## Yang Baru"));
        assert!(!cleaned.contains("Full Changelog"));
    }

    #[test]
    fn test_rank_items() {
        let data = r#"[
            {"id":"1","judul":"Shader Ultra","kategori":"Texture Pack","desk":"HD","downloads":100,"featured":false,"tags":["hd"]},
            {"id":"2","judul":"Addon Naga","kategori":"Addon","desk":"Boss naga keren","downloads":300,"featured":true,"tags":["naga","dragon"]},
            {"id":"3","judul":"Map Kota","kategori":"Map","desk":"Kota modern","downloads":50,"featured":false,"tags":["city"]}
        ]"#;
        let ids = rank_items(data, "naga", "Semua");
        assert_eq!(ids, vec!["2".to_owned()]);
        let all_addon = rank_items(data, "", "Addon");
        assert_eq!(all_addon, vec!["2".to_owned()]);
    }

    #[test]
    fn test_rank_items_resilient_with_malformed_entry() {
        let data = r#"[
            {"judul":"No ID","kategori":"Addon"},
            {"id":"10","judul":"Good Map","kategori":"Map","desk":null,"downloads":-5,"tags":["ok",123]},
            {"id":"11","judul":"Float DL","kategori":"Map","desk":"Bagus","downloads":12.7}
        ]"#;
        let ids = rank_items(data, "", "Map");
        assert_eq!(ids.len(), 2);
        assert!(ids.contains(&"10".to_owned()));
        assert!(ids.contains(&"11".to_owned()));
    }

    #[test]
    fn test_validate_url_alternate_loopback() {
        assert!(validate_url("https://127.1/admin").is_none());
        assert!(validate_url("https://0x7f.0.0.1/admin").is_none());
        assert!(validate_url("https://0177.0.0.1/admin").is_none());
    }
}
