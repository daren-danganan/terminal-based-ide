//! Runs the real launcher in a pretend folder, where a small script stands in
//! for Neovim and records how it was called. ../tests/session_test.sh covers
//! detaching and reattaching with the real Neovim.
#![cfg(unix)]

use std::fs;
use std::os::unix::fs::{symlink, PermissionsExt};
use std::os::unix::net::UnixListener;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Mutex, MutexGuard};

// One test at a time: a program that is still being copied for one test can't
// be started while another test starts its own.
static ONE: Mutex<()> = Mutex::new(());

struct Folder(PathBuf, #[allow(dead_code)] MutexGuard<'static, ()>);

impl Folder {
    fn new() -> Self {
        let turn = ONE.lock().unwrap_or_else(|e| e.into_inner());
        static NEXT: AtomicUsize = AtomicUsize::new(0);
        let n = NEXT.fetch_add(1, Ordering::Relaxed);
        let root = PathBuf::from(format!("/tmp/nvl {}-{n}", std::process::id())); // with a space
        let bin = root.join("tools/nvim-0.13.0/bin");
        fs::create_dir_all(&bin).unwrap();
        fs::create_dir_all(root.join("state/sessions")).unwrap();
        fs::create_dir_all(root.join("lib")).unwrap();
        fs::write(root.join("state/env"), "JAVA_HOME=/java\nFIRST=/node/bin\nFIRST=/java/bin\nLAST=/compiler\n").unwrap();
        let stub = bin.join("nvim");
        fs::write(&stub, "#!/bin/sh\n{ echo \"args:$*\"; env; echo end; } >> \"$NV_ROOT/calls\"\nexit ${STUB_EXIT:-0}\n").unwrap();
        fs::set_permissions(&stub, fs::Permissions::from_mode(0o755)).unwrap();
        fs::copy(env!("CARGO_BIN_EXE_nv"), root.join("nv")).unwrap();
        Folder(root, turn)
    }
    fn run(&self, program: &Path, args: &[&str], env: &[(&str, &str)]) -> Output {
        Command::new(program)
            .args(args)
            .env_clear()
            .env("PATH", "/usr/bin:/bin")
            .env("SHELL", "/bin/sh")
            .envs(env.iter().copied())
            .output()
            .unwrap()
    }
    fn nv(&self, args: &[&str]) -> Output {
        self.run(&self.0.join("nv"), args, &[])
    }
    fn calls(&self) -> Vec<String> {
        let text = fs::read_to_string(self.0.join("calls")).unwrap_or_default();
        text.split("end\n").filter(|c| !c.is_empty()).map(String::from).collect()
    }
    fn socket(&self, name: &str) -> PathBuf {
        self.0.join(format!("state/sessions/{name}.sock"))
    }
}
impl Drop for Folder {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

fn line<'a>(call: &'a str, name: &str) -> Option<&'a str> {
    call.lines().find_map(|l| l.strip_prefix(name)?.strip_prefix('='))
}

#[test]
fn checks_the_computer_then_starts_a_new_session() {
    let f = Folder::new();
    assert!(f.nv(&["work"]).status.success());
    let calls = f.calls();
    assert_eq!(calls.len(), 2);
    assert!(calls[0].contains("lib/setup.lua ensure"), "{}", calls[0]);
    let socket = f.socket("work");
    assert!(calls[1].starts_with(&format!("args:--listen {} +NvShell\n", socket.display())), "{}", calls[1]);
    assert_eq!(line(&calls[1], "NV_SESSION"), Some("work"));
    assert!(f.0.join("state/sessions/work.name").exists());
}

#[test]
fn the_first_session_is_called_main() {
    let f = Folder::new();
    f.nv(&[]);
    assert_eq!(line(&f.calls()[1], "NV_SESSION"), Some("main"));
}

#[test]
fn returns_to_a_session_that_is_running() {
    let f = Folder::new();
    let _server = UnixListener::bind(f.socket("work")).unwrap();
    f.nv(&["work"]);
    assert!(f.calls()[1].starts_with(&format!("args:--remote-ui --server {}\n", f.socket("work").display())));
}

#[test]
fn stops_when_something_is_missing() {
    let f = Folder::new();
    let out = f.run(&f.0.join("nv"), &["work"], &[("STUB_EXIT", "1")]);
    assert!(!out.status.success());
    assert_eq!(f.calls().len(), 1, "Neovim must not start");
}

#[test]
fn lists_only_sessions_that_are_running() {
    let f = Folder::new();
    for name in ["old", "work"] {
        fs::write(f.0.join(format!("state/sessions/{name}.name")), "").unwrap();
    }
    let _server = UnixListener::bind(f.socket("work")).unwrap();
    assert_eq!(String::from_utf8_lossy(&f.nv(&["-l"]).stdout), "work\n");
}

#[test]
fn refuses_odd_names_and_nesting() {
    let f = Folder::new();
    for name in ["../x", "a b", "-x", ""] {
        assert_eq!(f.nv(&[name]).status.code(), Some(2), "{name:?}");
    }
    let nested = f.run(&f.0.join("nv"), &["work"], &[("NVIM", "/some/socket")]);
    assert!(String::from_utf8_lossy(&nested.stderr).contains("already inside Neovim"));
    assert!(f.calls().is_empty());
}

#[test]
fn help_works_before_setup_and_starts_nothing() {
    let f = Folder::new();
    for word in ["--help", "-h", "help"] {
        let out = f.nv(&[word]);
        let text = String::from_utf8_lossy(&out.stdout).into_owned();
        assert_eq!(out.status.code(), Some(0), "{word}");
        for part in ["nv --update", "Ctrl+\\ d", "Space k", "Space h", &format!("{}/GUIDE.md", f.0.display()), &format!("{}/KEYS.md", f.0.display())] {
            assert!(text.contains(part), "{word}: no {part:?} in:\n{text}");
        }
    }
    assert!(f.calls().is_empty());
    assert!(!f.0.join("bin").exists());
}

#[test]
fn passes_update_and_doctor_to_setup() {
    let f = Folder::new();
    f.nv(&["--update"]);
    f.nv(&["--doctor"]);
    assert!(f.calls()[0].contains("lib/setup.lua update"));
    assert!(f.calls()[1].contains("lib/setup.lua doctor"));
}

#[test]
fn works_through_a_link_from_elsewhere() {
    let f = Folder::new();
    let link = f.0.join("link");
    symlink(f.0.join("nv"), &link).unwrap();
    let elsewhere = PathBuf::from(format!("/tmp/nvl-link-{}", std::process::id()));
    let _ = fs::remove_file(&elsewhere);
    symlink(&link, &elsewhere).unwrap();
    assert!(f.run(&elsewhere, &["work"], &[]).status.success());
    fs::remove_file(elsewhere).unwrap();
    assert_eq!(f.calls().len(), 2);
}

#[test]
fn neovim_gets_this_folder_and_its_shells_get_yours_back() {
    let f = Folder::new();
    f.nv(&["work"]);
    let mine = [("XDG_CONFIG_HOME", "/mine"), ("JAVA_HOME", "/my java")];
    assert!(f.run(&f.0.join("bin/nvim"), &["a file.txt"], &mine).status.success());
    let call = f.calls().pop().unwrap();
    let root = f.0.display();
    assert!(call.starts_with("args:a file.txt\n"));
    assert_eq!(line(&call, "XDG_CONFIG_HOME"), Some(format!("{root}/config").as_str()));
    assert_eq!(line(&call, "XDG_DATA_HOME"), Some(format!("{root}/data").as_str()));
    assert_eq!(line(&call, "JAVA_HOME"), Some("/java"));
    assert_eq!(line(&call, "PATH"), Some("/node/bin:/java/bin:/usr/bin:/bin:/compiler"));

    // What Neovim passes on to a shell is what the stand-in just recorded.
    let inherited: Vec<(&str, &str)> = call.lines().skip(1).filter_map(|l| l.split_once('=')).collect();
    let shell = f.0.join("bin/shell");
    let out = f.run(&shell, &["-c", "echo \"$XDG_CONFIG_HOME|${XDG_DATA_HOME-unset}|$JAVA_HOME|$PATH\""], &inherited);
    assert_eq!(String::from_utf8_lossy(&out.stdout), format!("/mine|unset|/my java|{root}/bin:/usr/bin:/bin\n"));
    let out = f.run(&shell, &["--run", "printenv", "JAVA_HOME"], &inherited);
    assert_eq!(String::from_utf8_lossy(&out.stdout), "/my java\n");
}
