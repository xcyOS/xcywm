//! syndr was called xcywm until 2026-12-12. A user who ran it under the old
//! name keeps their config and session by having the old directories moved
//! once, at startup, before anything reads them.

use std::path::{Path, PathBuf};

pub const LEGACY_NAME: &str = "xcywm";
pub const NAME: &str = "syndr";

/// Move `base/xcywm` to `base/syndr` for each base where the old directory
/// exists and the new one does not. Returns the moves that were made.
pub fn migrate_dirs(bases: &[PathBuf]) -> Vec<(PathBuf, PathBuf)> {
    let mut moved = Vec::new();
    for base in bases {
        let old = base.join(LEGACY_NAME);
        let new = base.join(NAME);
        if old.is_dir() && !new.exists() && !old.is_symlink() && std::fs::rename(&old, &new).is_ok()
        {
            moved.push((old, new));
        }
    }
    moved
}

/// `$XDG_CONFIG_HOME` and `$XDG_STATE_HOME`, each with its `$HOME` fallback.
pub fn user_bases() -> Vec<PathBuf> {
    let home = std::env::var_os("HOME").map(PathBuf::from);
    let xdg = |var: &str, fallback: &str| {
        std::env::var_os(var)
            .map(PathBuf::from)
            .filter(|p| p.is_absolute())
            .or_else(|| home.as_deref().map(|h: &Path| h.join(fallback)))
    };
    [
        xdg("XDG_CONFIG_HOME", ".config"),
        xdg("XDG_STATE_HOME", ".local/state"),
    ]
    .into_iter()
    .flatten()
    .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn scratch(tag: &str) -> PathBuf {
        let dir = std::env::temp_dir().join(format!("syndr-legacy-{tag}-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        dir
    }

    #[test]
    fn moves_old_dir_when_new_is_absent() {
        let base = scratch("move");
        std::fs::create_dir_all(base.join(LEGACY_NAME)).unwrap();
        std::fs::write(base.join(LEGACY_NAME).join("config.toml"), "x").unwrap();
        let moved = migrate_dirs(std::slice::from_ref(&base));
        assert_eq!(moved.len(), 1);
        assert!(!base.join(LEGACY_NAME).exists());
        assert_eq!(
            std::fs::read_to_string(base.join(NAME).join("config.toml")).unwrap(),
            "x"
        );
        std::fs::remove_dir_all(base).unwrap();
    }

    #[test]
    fn keeps_both_when_new_already_exists() {
        let base = scratch("keep");
        std::fs::create_dir_all(base.join(LEGACY_NAME)).unwrap();
        std::fs::create_dir_all(base.join(NAME)).unwrap();
        assert!(migrate_dirs(std::slice::from_ref(&base)).is_empty());
        assert!(base.join(LEGACY_NAME).exists());
        std::fs::remove_dir_all(base).unwrap();
    }

    #[test]
    fn nothing_to_do_without_old_dir() {
        let base = scratch("none");
        assert!(migrate_dirs(std::slice::from_ref(&base)).is_empty());
        assert!(!base.join(NAME).exists());
        std::fs::remove_dir_all(base).unwrap();
    }
}
