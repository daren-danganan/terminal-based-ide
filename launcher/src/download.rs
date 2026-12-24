//! Downloads Neovim, with the `curl` and `tar` that Windows, macOS and Linux
//! all come with.

use crate::Result;
use sha2::{Digest, Sha256};
use std::fs;
use std::path::Path;
use std::process::Command;

pub const NEOVIM: &str = "0.13.0";

/// The published archive for this computer, and its SHA-256.
fn archive() -> Result<(&'static str, &'static str)> {
    Ok(match (std::env::consts::OS, std::env::consts::ARCH) {
        ("windows", "x86_64") => ("nvim-win64.zip", "9d740f043722c2c400d36d8ca3fd2e56b8b4438c2dc52e4070111a91194537b8"),
        ("macos", "aarch64") => ("nvim-macos-arm64.tar.gz", "e7370c530d093f0e3091fb49a0251f541bfa2dcadc09f39acc78521e0f011c47"),
        ("macos", "x86_64") => ("nvim-macos-x86_64.tar.gz", "3762e9267659514fd361f3bed754be47ac28b416c4fa83098c88ff2a286eee79"),
        ("linux", "x86_64") => ("nvim-linux-x86_64.tar.gz", "c5729f72f4e1928b5a986237f6b9e0751471724734389c3d6110dab857a805a0"),
        (os, arch) => return Err(format!("{os} on {arch} is not supported")),
    })
}

pub fn neovim(root: &Path) -> Result<()> {
    let tools = root.join("tools");
    let folder = tools.join(format!("nvim-{NEOVIM}"));
    if folder.exists() {
        return Ok(());
    }
    let (name, sum) = archive()?;
    eprintln!("nv: downloading Neovim {NEOVIM}");
    let fail = |e: std::io::Error| format!("can't save Neovim: {e}");
    let cache = root.join("cache");
    let unpacked = tools.join("nvim-unpacking"); // renamed once complete
    fs::create_dir_all(&cache).map_err(fail)?;
    if unpacked.exists() {
        fs::remove_dir_all(&unpacked).map_err(fail)?;
    }
    fs::create_dir_all(&unpacked).map_err(fail)?;

    let file = cache.join(name);
    let url = format!("https://github.com/neovim/neovim/releases/download/v{NEOVIM}/{name}");
    run(Command::new("curl").args(["-fsSL", "--retry", "3", "-o"]).arg(&file).arg(url), "download Neovim")?;
    if !matches(&fs::read(&file).map_err(fail)?, sum) {
        return Err("the Neovim download does not match its expected checksum".into());
    }
    // Windows' own tar reads zip files; one from Git for Windows does not.
    let tar = match std::env::var_os("SystemRoot") {
        Some(windows) if cfg!(windows) => Path::new(&windows).join("System32").join("tar.exe"),
        _ => "tar".into(),
    };
    run(Command::new(tar).arg("-xf").arg(&file).arg("--strip-components=1").arg("-C").arg(&unpacked), "unpack Neovim")?;
    fs::rename(&unpacked, &folder).map_err(fail)
}

fn matches(data: &[u8], sum: &str) -> bool {
    Sha256::digest(data).iter().map(|b| format!("{b:02x}")).collect::<String>() == sum
}

fn run(command: &mut Command, what: &str) -> Result<()> {
    match command.status() {
        Ok(status) if status.success() => Ok(()),
        Ok(_) => Err(format!("could not {what}")),
        Err(e) => Err(format!("could not {what}: {e}")),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn spots_a_changed_download() {
        let sum = "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824";
        assert!(matches(b"hello", sum));
        assert!(!matches(b"hell0", sum));
    }
}
