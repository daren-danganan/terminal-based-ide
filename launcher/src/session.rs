//! Session names and addresses. lib/sessions.lua does the same inside Neovim,
//! so the two must agree.

use crate::Result;
use std::fs;
use std::path::{Path, PathBuf};

pub fn valid(name: &str) -> bool {
    let word = |c: char| c.is_ascii_alphanumeric() || c == '_';
    name.starts_with(word) && name.chars().all(|c| word(c) || c == '-')
}

pub struct Sessions {
    dir: PathBuf,
}

impl Sessions {
    pub fn new(root: &Path) -> Self {
        Sessions { dir: root.join("state").join("sessions") }
    }

    #[cfg(unix)]
    pub fn address(&self, name: &str) -> Result<PathBuf> {
        let path = self.dir.join(format!("{name}.sock"));
        if path.as_os_str().len() > 100 {
            return Err("this folder's path is too long for a session; move it somewhere shorter".into());
        }
        Ok(path)
    }
    #[cfg(windows)]
    pub fn address(&self, name: &str) -> Result<PathBuf> {
        let user = std::env::var("USERNAME").unwrap_or_default();
        Ok(PathBuf::from(format!(r"\\.\pipe\nv-{user}-{name}")))
    }

    pub fn alive(&self, name: &str) -> bool {
        self.address(name).is_ok_and(|address| answers(&address))
    }

    /// Leaves the name where `running` and lib/sessions.lua look.
    pub fn register(&self, name: &str) -> Result<()> {
        fs::create_dir_all(&self.dir).map_err(|e| format!("can't create {}: {e}", self.dir.display()))?;
        #[cfg(unix)]
        {
            use std::os::unix::fs::PermissionsExt;
            let _ = fs::set_permissions(&self.dir, fs::Permissions::from_mode(0o700));
        }
        fs::write(self.dir.join(format!("{name}.name")), "").map_err(|e| format!("can't save the session name: {e}"))
    }

    pub fn running(&self) -> Vec<String> {
        let mut names: Vec<String> = fs::read_dir(&self.dir)
            .into_iter()
            .flatten()
            .filter_map(|entry| entry.ok()?.file_name().to_str()?.strip_suffix(".name").map(String::from))
            .filter(|name| self.alive(name))
            .collect();
        names.sort();
        names
    }
}

#[cfg(unix)]
fn answers(address: &Path) -> bool {
    std::os::unix::net::UnixStream::connect(address).is_ok()
}

#[cfg(windows)]
fn answers(address: &Path) -> bool {
    const PIPE_BUSY: i32 = 231;
    match fs::OpenOptions::new().read(true).write(true).open(address) {
        Ok(_) => true,
        Err(e) => e.raw_os_error() == Some(PIPE_BUSY),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names_are_simple_words() {
        for good in ["main", "a", "my-work_2"] {
            assert!(valid(good), "{good}");
        }
        for bad in ["", "-l", "a/b", "a b", "é", "a.b"] {
            assert!(!valid(bad), "{bad}");
        }
    }
}
